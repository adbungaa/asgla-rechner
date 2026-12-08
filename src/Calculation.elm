module Calculation exposing (calculateAusgleichsanspruch, calculateBereitsGezahlterZusatzbedarf, calculateVerteilbarerBetrag, istNachrangig, verteileMangelfall)

import Constants exposing (getKindergeld, getRegelbedarf, getSelbstbehalt)
import Elternteil exposing (calculateEinkommen, calculateWeitereEinkuenfte, sumAbzugsposten)
import Kind exposing (calculateGesamtKindbedarf)
import Types exposing (Ergebnis, Kind, KindErgebnis, Model, Person(..), Selbstbehalt(..), ZusatzbedarfTyp)
import Utils.Format exposing (formatInputToFloat, renderSelbstbehaltBetrag)



-- Module for all calculations related to the Ausgleichsanspruch
-- verteilbarer Betrag (Eltern Einkommen - Selbstbehalt)


calculateVerteilbarerBetrag : Float -> Person -> Model -> Float
calculateVerteilbarerBetrag bereinigtesEinkommen person model =
    let
        selbstbehalt =
            renderSelbstbehaltBetrag (selbstbehaltVon person model)
                |> formatInputToFloat
                |> Maybe.withDefault 0
    in
    -- Wenn das bereinigte Einkommen kleiner oder gleich dem Selbstbehalt ist, ist der verteilbare Betrag 0
    max 0 (bereinigtesEinkommen - selbstbehalt)


selbstbehaltVon : Person -> Model -> Selbstbehalt
selbstbehaltVon person model =
    case person of
        Vater ->
            model.vater.selbstbehalt

        Mutter ->
            model.mutter.selbstbehalt


{-| Gegenüber nicht privilegierten volljährigen Kindern gilt der angemessene Selbstbehalt,
auch wenn für die übrigen Kinder der notwendige angesetzt ist.
-}
masseNachrang : Float -> Person -> Model -> Float
masseNachrang bereinigtesEinkommen person model =
    let
        mitAngemessenem =
            getSelbstbehalt model.jahr "Angemessen"
                |> formatInputToFloat
                |> Maybe.withDefault 0
                |> (\selbstbehalt -> max 0 (bereinigtesEinkommen - selbstbehalt))
    in
    case selbstbehaltVon person model of
        NotwendigErwerbstaetig _ ->
            mitAngemessenem

        NotwendigNichtErwerbstaetig _ ->
            mitAngemessenem

        _ ->
            calculateVerteilbarerBetrag bereinigtesEinkommen person model



-- percentage of anteil


calculateAnteil : Float -> Float -> Float
calculateAnteil verteilbarerBetrag verteilbarerBetragGesamt =
    -- Wenn der verteilbare Betrag negativ ist, setze ihn auf 0
    if verteilbarerBetragGesamt == 0 then
        0

    else
        verteilbarerBetrag / verteilbarerBetragGesamt


calculateBereitsGezahlterZusatzbedarf : Person -> List ZusatzbedarfTyp -> List ZusatzbedarfTyp -> List ZusatzbedarfTyp -> Float
calculateBereitsGezahlterZusatzbedarf person mehrbedarf sonderbedarf erbrachteLeistungen =
    let
        paidByPerson item =
            item.bezahltVon == Just person

        kosten item =
            formatInputToFloat item.kosten
                |> Maybe.withDefault 0
    in
    (mehrbedarf ++ sonderbedarf ++ erbrachteLeistungen)
        |> List.filter paidByPerson
        |> List.map kosten
        |> List.sum


{-| Rang nach § 1609 BGB: Minderjährige und privilegierte Volljährige gehen den übrigen Kindern vor.
-}
istNachrangig : Kind -> Bool
istNachrangig kind =
    kind.alter >= 18 && not (kind.alter <= 20 && kind.privilegiert)


{-| Mangelfall eines Elternteils. Je Kind wird (nachrangig, Einsatzbetrag) übergeben.
Zuerst werden die vorrangigen Kinder bedient, die nachrangigen erhalten den Rest.
Reicht das Geld innerhalb eines Rangs nicht, wird im Verhältnis der Einsatzbeträge gekürzt:
Verteilungsmasse / Summe der Einsätze * Einsatz.
-}
verteileMangelfall : { vorrang : Float, nachrang : Float } -> List ( Bool, Float ) -> List Float
verteileMangelfall masse einsaetze =
    let
        summe nachrangig =
            einsaetze
                |> List.filter (\( rang, _ ) -> rang == nachrangig)
                |> List.map Tuple.second
                |> List.sum

        kuerzen verfuegbar gesamt einsatz =
            -- halber Cent Toleranz gegen Float-Reste
            if gesamt <= verfuegbar + 0.005 then
                einsatz

            else
                einsatz * verfuegbar / gesamt

        rest =
            max 0 (masse.nachrang - min masse.vorrang (summe False))
    in
    List.map
        (\( nachrangig, einsatz ) ->
            if nachrangig then
                kuerzen rest (summe True) einsatz

            else
                kuerzen masse.vorrang (summe False) einsatz
        )
        einsaetze


anderer : Person -> Person
anderer person =
    case person of
        Vater ->
            Mutter

        Mutter ->
            Vater


{-| Schneidet Float-Reste ab, damit das Aufrunden auf volle Euro keinen Euro zu viel ergibt.
-}
aufCent : Float -> Float
aufCent betrag =
    toFloat (round (betrag * 100)) / 100


calculateAusgleichsanspruch : Model -> Ergebnis
calculateAusgleichsanspruch model =
    let
        kindergeld =
            toFloat (getKindergeld (model.jahr |> String.trim))

        -- Bereinigung der Einkommen
        einkommenVater =
            calculateEinkommen model.vater

        einkommenMutter =
            calculateEinkommen model.mutter

        gesamtAbzugsVater =
            sumAbzugsposten model.vater.abzugsposten

        gesamtAbzugsMutter =
            sumAbzugsposten model.mutter.abzugsposten

        bereinigtesEinkommenVater =
            einkommenVater - gesamtAbzugsVater

        bereinigtesEinkommenMutter =
            einkommenMutter - gesamtAbzugsMutter

        verteilbarerBetragVater =
            calculateVerteilbarerBetrag bereinigtesEinkommenVater Vater model

        verteilbarerBetragMutter =
            calculateVerteilbarerBetrag bereinigtesEinkommenMutter Mutter model

        verteilbarerBetragGesamt =
            verteilbarerBetragVater + verteilbarerBetragMutter

        -- Haftungsanteile in %
        anteilVater =
            calculateAnteil verteilbarerBetragVater verteilbarerBetragGesamt

        anteilMutter =
            calculateAnteil verteilbarerBetragMutter verteilbarerBetragGesamt

        gesamtEinkommen =
            if anteilVater == 0 && anteilMutter == 0 then
                0

            else if anteilVater == 0 then
                bereinigtesEinkommenMutter

            else if anteilMutter == 0 then
                bereinigtesEinkommenVater

            else
                bereinigtesEinkommenVater
                    + bereinigtesEinkommenMutter

        -- 1. Bedarf und Einsatzbeträge jedes Kindes
        bedarf kind =
            let
                -- find regelbedarf for the given year, age, and ( ) gesamt Einkommen
                regelbedarf =
                    if kind.customRegelbedarf then
                        formatInputToFloat kind.regelbedarf

                    else
                        getRegelbedarf model.jahr gesamtEinkommen kind.alter

                gesamtbedarf =
                    case regelbedarf of
                        Just betrag ->
                            calculateGesamtKindbedarf betrag kind.einkuenfte kind.mehrbedarf kind.sonderbedarf (kindergeldAbzug kindergeld kind) kind.alter

                        Nothing ->
                            0
            in
            { kind = kind
            , regelbedarf = regelbedarf
            , gesamtbedarf = gesamtbedarf
            , einsatzVater = Maybe.withDefault (anteilVater * gesamtbedarf) kind.haftung.vaterUebernommen
            , einsatzMutter = Maybe.withDefault (anteilMutter * gesamtbedarf) kind.haftung.mutterUebernommen
            }

        bedarfe =
            List.map bedarf model.kinder

        -- 2. Mangelfall je Elternteil über alle Kinder
        haftungsbetraege person bereinigt einsatz =
            verteileMangelfall
                { vorrang = calculateVerteilbarerBetrag bereinigt person model
                , nachrang = masseNachrang bereinigt person model
                }
                (List.map (\b -> ( istNachrangig b.kind, einsatz b )) bedarfe)

        -- 3. Ausgleich je Kind
        kindErgebnisse =
            List.map3 (ausgleichFuerKind kindergeld anteilVater anteilMutter)
                bedarfe
                (haftungsbetraege Vater bereinigtesEinkommenVater .einsatzVater)
                (haftungsbetraege Mutter bereinigtesEinkommenMutter .einsatzMutter)

        -- 4. Saldierung der je Kind aufgerundeten Beträge (positiv: Vater zahlt)
        saldo =
            kindErgebnisse
                |> List.map
                    (\k ->
                        if k.zahler == Vater then
                            k.zahlbetrag

                        else
                            -k.zahlbetrag
                    )
                |> List.sum

        zahler =
            if saldo > 0 then
                Vater

            else if saldo < 0 then
                Mutter

            else
                List.head kindErgebnisse
                    |> Maybe.map .zahler
                    |> Maybe.withDefault Mutter
    in
    { einkommenVater = einkommenVater
    , weitereEinkuenfteVater = calculateWeitereEinkuenfte model.vater.weitereEinkuenfte
    , einkommenMutter = einkommenMutter
    , weitereEinkuenfteMutter = calculateWeitereEinkuenfte model.mutter.weitereEinkuenfte
    , bereinigtesEinkommenVater = bereinigtesEinkommenVater
    , bereinigtesEinkommenMutter = bereinigtesEinkommenMutter
    , gesamtEinkommen = gesamtEinkommen
    , gesamtAbzugVater = gesamtAbzugsVater
    , gesamtAbzugMutter = gesamtAbzugsMutter
    , haftungsanteilVater = anteilVater
    , haftungsanteilMutter = anteilMutter
    , verteilbarerBetragVater = verteilbarerBetragVater
    , verteilbarerBetragMutter = verteilbarerBetragMutter
    , verteilbarerBetragGesamt = verteilbarerBetragGesamt
    , kinder = kindErgebnisse
    , zahler = zahler
    , empfaenger = anderer zahler
    , zahlbetrag = abs saldo
    }


{-| § 1612b Abs. 1 BGB: Bei Minderjährigen deckt das halbe, bei Volljährigen das volle Kindergeld den Bedarf.
-}
kindergeldAbzug : Float -> Kind -> Float
kindergeldAbzug kindergeld kind =
    if kind.alter < 18 then
        kindergeld / 2

    else
        kindergeld


ausgleichFuerKind :
    Float
    -> Float
    -> Float
    -> { kind : Kind, regelbedarf : Maybe Float, gesamtbedarf : Float, einsatzVater : Float, einsatzMutter : Float }
    -> Float
    -> Float
    -> KindErgebnis
ausgleichFuerKind kindergeld anteilVater anteilMutter b haftungsbetragVater haftungsbetragMutter =
    let
        kind =
            b.kind

        -- Verteilung des Betreuungsanteils (gleichmäßig) und des Baranteils (nach Haftungsanteil)
        -- Nur bei Minderjährigen wird Kindergeld zwischen den Eltern verrechnet. Volljährige
        -- haben keinen Betreuungsanteil, ihr Kindergeld deckt allein ihren eigenen Bedarf.
        elternKindergeld =
            if kind.alter < 18 then
                kindergeld

            else
                0

        betreuungsanteil =
            elternKindergeld / 4

        nachAnrechnung person haftungsbetrag =
            haftungsbetrag
                - calculateBereitsGezahlterZusatzbedarf person kind.mehrbedarf kind.sonderbedarf kind.erbrachteLeistungen
                + (if kind.kindergeldEmpfaenger == person then
                    elternKindergeld / 2

                   else
                    0
                  )

        anteilVaterNach =
            nachAnrechnung Vater haftungsbetragVater

        anteilMutterNach =
            nachAnrechnung Mutter haftungsbetragMutter

        -- Berechnung der Differenz der Anteile als absolute Differenz
        differenzAnteil =
            abs (anteilMutterNach - anteilVaterNach)

        auszugleichenderBetrag =
            differenzAnteil / 2

        anspruchsberechtigt =
            if anteilVaterNach > anteilMutterNach then
                Mutter

            else
                Vater

        -- Nur der Betreuungsanteil (Kindergeld / 4) wird noch verrechnet: Der Baranteil ist durch
        -- den Abzug beim Bedarf und die Zurechnung beim Empfänger bereits abgegolten.
        -- Positiv: der nicht Anspruchsberechtigte zahlt, negativ: die Richtung dreht sich.
        ausgleichsanspruch =
            if b.regelbedarf == Nothing then
                0

            else
                aufCent
                    (if anspruchsberechtigt /= kind.kindergeldEmpfaenger then
                        auszugleichenderBetrag + betreuungsanteil

                     else
                        auszugleichenderBetrag - betreuungsanteil
                    )

        zahler =
            if ausgleichsanspruch < 0 then
                anspruchsberechtigt

            else
                anderer anspruchsberechtigt
    in
    { regelbedarf = b.regelbedarf
    , gesamtbedarf = b.gesamtbedarf
    , nachrangig = istNachrangig kind
    , betreuungsanteil = betreuungsanteil
    , kindergeldAbzug = kindergeldAbzug kindergeld kind
    , kindergeldAnrechnung = elternKindergeld / 2
    , baranteilVater = elternKindergeld / 2 * anteilVater
    , baranteilMutter = elternKindergeld / 2 * anteilMutter
    , haftungsbetragVaterVorBegrenzung = b.einsatzVater
    , haftungsbetragMutterVorBegrenzung = b.einsatzMutter
    , haftungsbetragVater = haftungsbetragVater
    , haftungsbetragMutter = haftungsbetragMutter
    , anteilVaterGesamtbedarf = anteilVaterNach
    , anteilMutterGesamtbedarf = anteilMutterNach
    , differenzAnteil = differenzAnteil
    , auszugleichenderBetrag = auszugleichenderBetrag
    , ausgleichsanspruch = ausgleichsanspruch
    , anspruchsberechtigt = anspruchsberechtigt
    , nichtanspruchsberechtigt = anderer anspruchsberechtigt
    , zahler = zahler
    , empfaenger = anderer zahler
    , zahlbetrag = toFloat (ceiling (abs ausgleichsanspruch))
    }
