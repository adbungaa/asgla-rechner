module Rechenweg exposing
    ( Absatz(..)
    , AbsatzStil(..)
    , Aktion
    , Blatt
    , Block(..)
    , DeckelStatus(..)
    , HinweisArt(..)
    , Inline(..)
    , Marke
    , Rechenweg
    , Schritt
    , TransferZeile
    , Zeile
    , ZeilenArt(..)
    , berechne
    , deckelStatusVon
    , encode
    , eur0
    , kuerzelId
    )

{-| Der Rechenweg in vier Schritten als Daten.

Die Ansicht (View.Rechenweg) zeichnet daraus die farbige Fassung mit Links und Knöpfen,
der PDF-Export (public/pdf.js) eine schwarz-weiße Fassung aus derselben Beschreibung.
So können Anzeige und PDF nicht auseinanderlaufen.

-}

import Calculation exposing (calculateAusgleichsanspruch)
import Constants exposing (getEinkommensgruppe, getHoechstbetrag, getKindergeld, getTabellenObergrenze)
import Json.Encode as Encode
import Types exposing (AktionToggleViewComponent(..), Einkommensgruppe, HaftungsbetragQuelle(..), Model, Msg(..), Person(..), Selbstbehalt(..), StringFieldType, ZusatzbedarfTyp)
import Utils.Format exposing (formatEuroRounded, formatInputToFloat, renderSelbstbehaltBetrag)



-- TYPEN


{-| Textstück. `Verweis` und `Anker` sind Kürzel wie „1b Vater“: der Anker steht dort,
wo die Zahl entsteht, der Verweis springt dorthin. `NurAnsicht` erscheint nur in der App,
nicht im PDF (z. B. „Ihre Eingabe“: das PDF dient als sachliche Berechnungsübersicht, auch vor Gericht).
-}
type Inline
    = Text String
    | Fett String
    | Verweis String
    | Anker String
    | Skript String String
    | NurAnsicht String


type AbsatzStil
    = Fliesstext
    | Gleichung
    | Notiz


type Absatz
    = Satz AbsatzStil (List Inline)
    | AnteilBalken Float Float


type ZeilenArt
    = Einfach
    | Zwischen
    | Summe
    | Gekappt


type alias Zeile =
    { op : String
    , label : List Inline
    , herkunft : List Inline
    , betrag : String
    , art : ZeilenArt
    }


type alias Blatt =
    { person : Maybe Person
    , zeilen : List Zeile
    }


type HinweisArt
    = Warnung
    | Mangel
    | Info


type alias Aktion =
    { label : String
    , msg : Msg
    , primaer : Bool
    }


type alias TransferZeile =
    { wer : String
    , was : List Inline
    , herkunft : List Inline
    , betrag : String
    , summe : Bool
    }


type Block
    = Blaetter (List Blatt)
    | Formel (List Inline) (List Absatz)
    | Hinweis HinweisArt (List Inline) (List Absatz) (List Aktion)
    | Teil (List Inline) (List Absatz)
    | Transfer (List TransferZeile)
    | Endbox String String


type alias Schritt =
    { nr : Int
    , titel : String
    , kurz : String
    , intro : String
    , bloecke : List Block
    }


type alias Marke =
    { text : String
    , ziel : String
    }


type alias Rechenweg =
    { schritte : List Schritt
    , zahler : Person
    , empfaenger : Person
    , zahlbetrag : Int
    , satz : String
    , marken : List Marke
    , anteilVater : Float
    , anteilMutter : Float
    , bedarf : Float

    -- Vorbelegung für die individuelle Festsetzung: Obergrenze, falls sie greift, sonst der aktuelle Haftungsbetrag
    , vorschlagVater : Float
    , vorschlagMutter : Float
    }


type DeckelStatus
    = Offen
    | Uebernommen
    | Unter



-- SPRACHE


name : Person -> String
name p =
    case p of
        Vater ->
            "Vater"

        Mutter ->
            "Mutter"


der : Person -> String
der p =
    case p of
        Vater ->
            "der Vater"

        Mutter ->
            "die Mutter"


dem : Person -> String
dem p =
    case p of
        Vater ->
            "dem Vater"

        Mutter ->
            "der Mutter"


des : Person -> String
des p =
    case p of
        Vater ->
            "des Vaters"

        Mutter ->
            "der Mutter"


er : Person -> String
er p =
    case p of
        Vater ->
            "er"

        Mutter ->
            "sie"


ihm : Person -> String
ihm p =
    case p of
        Vater ->
            "ihm"

        Mutter ->
            "ihr"


sein : Person -> String
sein p =
    case p of
        Vater ->
            "sein"

        Mutter ->
            "ihr"


anderer : Person -> Person
anderer p =
    case p of
        Vater ->
            Mutter

        Mutter ->
            Vater


cap : String -> String
cap s =
    String.toUpper (String.left 1 s) ++ String.dropLeft 1 s


{-| Kürzel-Anker als HTML-id, z. B. "1b Vater" -> "d-1b-vater".
-}
kuerzelId : String -> String
kuerzelId kuerzel =
    "d-" ++ String.toLower (String.replace " " "-" kuerzel)



-- ZAHLEN


tausender : String -> String
tausender ganz =
    if String.length ganz <= 3 then
        ganz

    else
        tausender (String.dropRight 3 ganz) ++ "." ++ String.right 3 ganz


eur : Float -> String
eur x =
    let
        ( ganz, cent_ ) =
            case String.split "," (formatEuroRounded (abs x)) of
                [ g, c ] ->
                    ( g, c )

                _ ->
                    ( "0", "00" )
    in
    (if round (x * 100) < 0 then
        "−"

     else
        ""
    )
        ++ tausender ganz
        ++ ","
        ++ cent_
        ++ "\u{00A0}€"


{-| Betrag als zweiter Operand einer Rechnung: negative Werte in Klammern ("100 € − (−20 €)").
-}
eurOperand : Float -> String
eurOperand x =
    if round (x * 100) < 0 then
        "(" ++ eur x ++ ")"

    else
        eur x


eur0 : Int -> String
eur0 x =
    tausender (String.fromInt x) ++ "\u{00A0}€"


pct : Float -> String
pct q =
    formatEuroRounded (q * 100) ++ "\u{00A0}%"


cent : Float -> Int
cent x =
    round (x * 100)


zahl : String -> Float
zahl s =
    formatInputToFloat s |> Maybe.withDefault 0


bezeichnung : String -> String
bezeichnung s =
    if String.isEmpty (String.trim s) then
        "Ohne Bezeichnung"

    else
        String.trim s


posten : List StringFieldType -> List ( String, Float )
posten liste =
    liste
        |> List.map (\p -> ( bezeichnung p.bezeichnung, zahl p.kosten ))
        |> List.filter (\( _, betrag ) -> betrag /= 0)


zusatzPosten : List ZusatzbedarfTyp -> List ZusatzbedarfTyp
zusatzPosten =
    List.filter (\p -> zahl p.kosten /= 0)



-- OBERGRENZE RESIDENZMODELL


{-| Status der Obergrenze Residenzmodell für einen Elternteil, auf den Cent verglichen:
offen (Hinweis nötig), übernommen, individuell darunter festgesetzt oder gar kein Hinweis.
-}
deckelStatusVon : { uebernommen : Maybe Float, haftungsbetrag : Float, spiegel : Float, deckel : Float } -> Maybe DeckelStatus
deckelStatusVon w =
    case w.uebernommen of
        Just u ->
            if cent u == cent w.deckel then
                Just Uebernommen

            else if cent w.haftungsbetrag > cent w.deckel then
                Just Offen

            else if cent w.spiegel > cent w.deckel then
                Just Unter

            else
                Nothing

        Nothing ->
            if cent w.haftungsbetrag > cent w.deckel then
                Just Offen

            else
                Nothing



-- WERTE JE ELTERNTEIL


type alias Bezahlt =
    { art : String, bez : String, betrag : Float }


type alias Eltern =
    { person : Person
    , haupt : Float
    , weitere : List ( String, Float )
    , abzuege : List ( String, Float )
    , bereinigt : Float
    , sb : Float
    , sbText : String
    , sbEigen : Bool
    , angemessen : Bool
    , verteilbarRoh : Float
    , verteilbar : Float
    , q : Float
    , hBerechnet : Float
    , uebernommen : Maybe Float
    , hVor : Float
    , h : Float
    , begrenzt : Bool
    , bezahlt : List Bezahlt
    , kgZurechnung : Float
    , offen : Float
    , deckel : Float
    , deckelZeile : Maybe Einkommensgruppe
    , spiegel : Float
    }


berechne : Model -> Result String Rechenweg
berechne model =
    let
        e =
            calculateAusgleichsanspruch model
    in
    case e.regelbedarf of
        Nothing ->
            Err "Für diese Eingaben ist kein Regelbedarf hinterlegt. Bitte tragen Sie im Reiter „Kind“ einen individuellen Regelbedarf ein."

        Just regelbedarf ->
            Ok (aufbauen model e regelbedarf)


aufbauen : Model -> Types.Ergebnis -> Float -> Rechenweg
aufbauen model e regelbedarf =
    let
        jahr =
            String.trim model.jahr

        alter =
            model.kind.alter

        kg =
            toFloat (getKindergeld jahr)

        bedarf =
            e.gesamtKindbedarf_mitGetrageneZusatzbedarf

        kgAbzugDeckel =
            if alter < 18 then
                kg / 2

            else
                kg

        eltern person =
            let
                daten =
                    case person of
                        Vater ->
                            model.vater

                        Mutter ->
                            model.mutter

                wert vater mutter =
                    case person of
                        Vater ->
                            vater

                        Mutter ->
                            mutter

                bereinigt =
                    wert e.bereinigtesEinkommenVater e.bereinigtesEinkommenMutter

                sb =
                    zahl (renderSelbstbehaltBetrag daten.selbstbehalt)

                q =
                    wert e.haftungsanteilVater e.haftungsanteilMutter

                hVor =
                    wert e.haftungsbetragVaterVorBegrenzung e.haftungsbetragMutterVorBegrenzung

                h =
                    wert e.haftungsbetragVater e.haftungsbetragMutter

                bezahlt =
                    List.concatMap
                        (\( art, liste ) ->
                            zusatzPosten liste
                                |> List.filter (\p -> p.bezahltVon == Just person)
                                |> List.map (\p -> { art = art, bez = bezeichnung p.bezeichnung, betrag = zahl p.kosten })
                        )
                        [ ( "Mehrbedarf", model.kind.mehrbedarf ), ( "Sonderbedarf", model.kind.sonderbedarf ), ( "Erbrachte Leistung", model.kind.erbrachteLeistungen ) ]

                ( sbText, sbEigen, angemessen ) =
                    case daten.selbstbehalt of
                        Angemessen _ ->
                            ( "Angemessener Selbstbehalt", False, True )

                        NotwendigErwerbstaetig _ ->
                            ( "Notwendiger Selbstbehalt (erwerbstätig)", False, False )

                        NotwendigNichtErwerbstaetig _ ->
                            ( "Notwendiger Selbstbehalt (nicht erwerbstätig)", False, False )

                        Benutzerdefiniert _ ->
                            ( "Eigener Selbstbehalt", True, False )
            in
            { person = person
            , haupt = zahl daten.haupttaetigkeit
            , weitere = posten daten.weitereEinkuenfte
            , abzuege = posten daten.abzugsposten
            , bereinigt = bereinigt
            , sb = sb
            , sbText = sbText
            , sbEigen = sbEigen
            , angemessen = angemessen
            , verteilbarRoh = bereinigt - sb
            , verteilbar = wert e.verteilbarerBetragVater e.verteilbarerBetragMutter
            , q = q
            , hBerechnet = q * bedarf
            , uebernommen = wert model.haftungsbetragVaterUebernommen model.haftungsbetragMutterUebernommen
            , hVor = hVor
            , h = h
            , begrenzt = hVor > h
            , bezahlt = bezahlt
            , kgZurechnung =
                if model.kindergeldEmpfaenger == person then
                    kg / 2

                else
                    0
            , offen = wert e.anteilVaterGesamtbedarf e.anteilMutterGesamtbedarf
            , deckel = getHoechstbetrag jahr bereinigt alter |> Maybe.withDefault (regelbedarf - kgAbzugDeckel)
            , deckelZeile = getEinkommensgruppe jahr bereinigt alter |> Maybe.map Tuple.second
            , spiegel = wert model.haftungsbetragVaterSpiegel model.haftungsbetragMutterSpiegel |> Maybe.withDefault h
            }

        v =
            eltern Vater

        m =
            eltern Mutter

        von p =
            case p of
                Vater ->
                    v

                Mutter ->
                    m

        status p =
            let
                x =
                    von p
            in
            deckelStatusVon { uebernommen = x.uebernommen, haftungsbetrag = x.h, spiegel = x.spiegel, deckel = x.deckel }

        vges =
            v.verteilbar + m.verteilbar

        ungedeckt =
            max 0 (bedarf - vges)

        -- Gerechnet wird in Calculation.elm, hier wird nur erklärt
        berechtigt =
            e.anspruchsberechtigt

        verpflichtet =
            e.nichtanspruchsberechtigt

        differenz =
            e.differenzAnteil

        haelfte =
            e.auszugleichenderBetrag

        kgViertel =
            kg / 4

        kgEmpf =
            model.kindergeldEmpfaenger

        kgNichtEmpf =
            anderer kgEmpf

        ausgleich =
            Maybe.withDefault 0 e.ausgleichsanspruch

        zahler =
            if ausgleich < 0 then
                berechtigt

            else
                verpflichtet

        empfaenger =
            anderer zahler

        zahlbetrag =
            ceiling (toFloat (cent (abs ausgleich)) / 100)

        werte =
            { model = model
            , e = e
            , jahr = jahr
            , alter = alter
            , kg = kg
            , regelbedarf = regelbedarf
            , bedarf = bedarf
            , v = v
            , m = m
            , vges = vges
            , ungedeckt = ungedeckt
            }

        marken =
            List.concat
                [ if ungedeckt > 0 then
                    [ { text = "Mangelfall: " ++ eur ungedeckt ++ " ungedeckt", ziel = "schritt-3" } ]

                  else if v.begrenzt || m.begrenzt then
                    [ { text = "Begrenzung greift", ziel = "schritt-3" } ]

                  else
                    []
                , [ Vater, Mutter ]
                    |> List.filter (\p -> status p == Just Offen)
                    |> List.map (\p -> { text = "Obergrenze " ++ des p ++ " prüfen", ziel = "schritt-3" })
                , if v.q == 0 || m.q == 0 then
                    [ { text = "Ein Anteil ist 0\u{00A0}%", ziel = "schritt-1" } ]

                  else
                    []
                ]
    in
    { schritte =
        [ schritt1 werte
        , schritt2 werte
        , schritt3 werte status
        , schritt4
            { v = v
            , m = m
            , kg = kg
            , kgViertel = kgViertel
            , kgEmpf = kgEmpf
            , kgNichtEmpf = kgNichtEmpf
            , berechtigt = berechtigt
            , verpflichtet = verpflichtet
            , differenz = differenz
            , haelfte = haelfte
            , ausgleich = ausgleich
            , zahler = zahler
            , empfaenger = empfaenger
            , zahlbetrag = zahlbetrag
            }
        ]
    , zahler = zahler
    , empfaenger = empfaenger
    , zahlbetrag = zahlbetrag
    , satz =
        if zahlbetrag == 0 then
            "Keiner muss etwas zahlen."

        else
            cap (der zahler) ++ " zahlt " ++ dem empfaenger ++ " " ++ eur0 zahlbetrag ++ " pro Monat."
    , marken = marken
    , anteilVater = v.q
    , anteilMutter = m.q
    , bedarf = bedarf
    , vorschlagVater = vorschlag v
    , vorschlagMutter = vorschlag m
    }


vorschlag : Eltern -> Float
vorschlag x =
    if x.spiegel > x.deckel then
        x.deckel

    else
        x.h


type alias Werte =
    { model : Model
    , e : Types.Ergebnis
    , jahr : String
    , alter : Int
    , kg : Float
    , regelbedarf : Float
    , bedarf : Float
    , v : Eltern
    , m : Eltern
    , vges : Float
    , ungedeckt : Float
    }


zeile : String -> List Inline -> List Inline -> Float -> ZeilenArt -> Zeile
zeile op label herkunft betrag art =
    { op = op, label = label, herkunft = herkunft, betrag = eur betrag, art = art }



-- SCHRITT 1


schritt1 : Werte -> Schritt
schritt1 w =
    let
        blatt p =
            let
                x =
                    if p == Vater then
                        w.v

                    else
                        w.m

                sbHer =
                    [ Text x.sbText
                    , if x.sbEigen then
                        NurAnsicht " (Ihre Eingabe)"

                      else
                        Text (", Leitlinien " ++ w.jahr)
                    , Text (": so viel bleibt " ++ dem p ++ " für den eigenen Lebensunterhalt")
                    ]
            in
            { person = Just p
            , zeilen =
                [ if w.model.durchschnittseinkommen then
                    zeile "+" [ Text "Durchschnittliches Einkommen aus Haupttätigkeit" ] [ Text "Durchschnitt aus mehreren Monaten" ] x.haupt Einfach

                  else
                    zeile "+" [ Text "Einkommen aus Haupttätigkeit" ] [ NurAnsicht "Ihre Eingabe" ] x.haupt Einfach
                ]
                    ++ List.map (\( b, betrag ) -> zeile "+" [ Text b ] [ Text "weitere Einkunft", NurAnsicht ", Ihre Eingabe" ] betrag Einfach) x.weitere
                    ++ List.map (\( b, betrag ) -> zeile "−" [ Text b ] [ Text "Abzug", NurAnsicht ", Ihre Eingabe" ] betrag Einfach) x.abzuege
                    ++ [ zeile "=" [ Text "Bereinigtes Einkommen", Anker ("1a " ++ name p) ] [ Text "Einkommen minus Abzüge" ] x.bereinigt Zwischen
                       , zeile "−" [ Skript "sockelbetrag" "Selbstbehalt" ] sbHer x.sb Einfach
                       , zeile "="
                            [ Text "Verteilbarer Betrag", Anker ("1b " ++ name p) ]
                            (if x.verteilbarRoh < 0 then
                                [ Text ("Rechnerisch " ++ eur x.verteilbarRoh ++ ". Ein negativer Betrag wird mit 0\u{00A0}€ angesetzt, weil " ++ der p ++ " unter dem Selbstbehalt liegt.") ]

                             else
                                [ Text "steht für das Kind zur Verfügung" ]
                            )
                            x.verteilbar
                            Summe
                       ]
            }

        gleichung p =
            let
                x =
                    if p == Vater then
                        w.v

                    else
                        w.m
            in
            Satz Gleichung
                [ Text (name p ++ ": " ++ eur x.verteilbar ++ " ")
                , Verweis ("1b " ++ name p)
                , Text (" ÷ (" ++ eur w.v.verteilbar ++ " + " ++ eur w.m.verteilbar ++ ") = ")
                , Fett (pct x.q)
                ]

        anteil =
            if w.vges == 0 then
                [ Satz Fliesstext [ Text "Beide Eltern liegen unter ihrem Selbstbehalt. Es gibt nichts zu verteilen, deshalb sind beide Anteile ", Fett "0\u{00A0}%", Text "." ] ]

            else
                [ Satz Fliesstext [ Text "Anteil = eigener verteilbarer Betrag ÷ verteilbare Beträge beider Eltern zusammen" ]
                , gleichung Vater
                , gleichung Mutter
                , AnteilBalken w.v.q w.m.q
                ]
                    ++ (case ( w.v.q == 0, w.m.q == 0 ) of
                            ( True, False ) ->
                                [ Satz Fliesstext [ Text "Der Vater hat keinen verteilbaren Betrag. Deshalb trägt die Mutter den Bedarf allein (100\u{00A0}%)." ] ]

                            ( False, True ) ->
                                [ Satz Fliesstext [ Text "Die Mutter hat keinen verteilbaren Betrag. Deshalb trägt der Vater den Bedarf allein (100\u{00A0}%)." ] ]

                            _ ->
                                []
                       )
    in
    { nr = 1
    , titel = "Wie viel kann jeder Elternteil für das Kind aufbringen?"
    , kurz = "Vater " ++ pct w.v.q ++ " · Mutter " ++ pct w.m.q
    , intro = "Für jeden Elternteil wird ermittelt, wie viel Einkommen nach Abzügen bleibt und wie viel davon über dem eigenen Lebensbedarf (Selbstbehalt) liegt. Aus dem Verhältnis dieser Beträge ergibt sich, welchen Anteil jeder an den Kosten des Kindes trägt."
    , bloecke =
        [ Blaetter [ blatt Vater, blatt Mutter ]
        , Formel [ Skript "haftungsanteile" "Haftungsanteil", Anker "1c" ] anteil
        ]
    }



-- SCHRITT 2


schritt2 : Werte -> Schritt
schritt2 w =
    let
        kind =
            w.model.kind

        alterStufe =
            if w.alter <= 5 then
                "0–5 Jahre"

            else if w.alter <= 11 then
                "6–11 Jahre"

            else if w.alter <= 17 then
                "12–17 Jahre"

            else
                "ab 18 Jahre"

        summeBeider =
            w.v.bereinigt + w.m.bereinigt

        herkunft =
            if w.model.customRegelbedarf then
                Text "Individuell festgesetzt"
                    :: NurAnsicht " (Ihre Eingabe)"
                    :: Text "."
                    :: (case ( getEinkommensgruppe w.jahr summeBeider w.alter, getTabellenObergrenze w.jahr w.alter ) of
                            ( Nothing, Just grenze ) ->
                                [ Text (" Die Düsseldorfer Tabelle reicht nur bis " ++ eur0 grenze ++ ", die bereinigten Einkommen ergeben zusammen " ++ eur summeBeider ++ ".") ]

                            _ ->
                                []
                       )

            else
                let
                    gruppe =
                        case getEinkommensgruppe w.jahr w.e.gesamtEinkommen w.alter of
                            Just ( nr, g ) ->
                                "Düsseldorfer Tabelle " ++ w.jahr ++ ", Alter " ++ alterStufe ++ ", Einkommensgruppe " ++ String.fromInt nr ++ " (" ++ eur0 g.einkommenVon ++ " bis " ++ eur0 g.einkommenBis ++ "). "

                            Nothing ->
                                "Düsseldorfer Tabelle " ++ w.jahr ++ ", Alter " ++ alterStufe ++ ". "
                in
                Text gruppe
                    :: (case ( w.v.q == 0, w.m.q == 0 ) of
                            ( True, True ) ->
                                [ Text "Weil beide Eltern 0\u{00A0}% tragen, gilt die unterste Einkommensgruppe (Mindestbedarf)." ]

                            ( True, False ) ->
                                [ Text ("Gesucht wird nur mit dem bereinigten Einkommen der Mutter (" ++ eur w.m.bereinigt ++ " "), Verweis "1a Mutter", Text "), weil der Vater 0\u{00A0}% trägt." ]

                            ( False, True ) ->
                                [ Text ("Gesucht wird nur mit dem bereinigten Einkommen des Vaters (" ++ eur w.v.bereinigt ++ " "), Verweis "1a Vater", Text "), weil die Mutter 0\u{00A0}% trägt." ]

                            ( False, False ) ->
                                [ Text ("Gesucht wird mit beiden bereinigten Einkommen zusammen: " ++ eur w.v.bereinigt ++ " ")
                                , Verweis "1a Vater"
                                , Text (" + " ++ eur w.m.bereinigt ++ " ")
                                , Verweis "1a Mutter"
                                , Text (" = " ++ eur w.e.gesamtEinkommen ++ ".")
                                ]
                       )

        bezahltText p =
            case p.bezahltVon of
                Just person ->
                    "bezahlt von " ++ dem person ++ ", wird in Schritt 3 gutgeschrieben"

                Nothing ->
                    "noch von niemandem bezahlt"

        zusatzZeilen art liste =
            List.map (\p -> zeile "+" [ Text (art ++ ": " ++ bezeichnung p.bezeichnung) ] [ NurAnsicht "Ihre Eingabe, ", Text (bezahltText p) ] (zahl p.kosten) Einfach) (zusatzPosten liste)

        einkuenfte =
            posten kind.einkuenfte

        kindEink =
            List.sum (List.map Tuple.second einkuenfte)

        kindEinkAnr =
            if w.alter < 18 then
                kindEink / 2

            else
                kindEink

        namen =
            einkuenfte |> List.map (\( b, betrag ) -> b ++ " " ++ eur betrag) |> String.join ", "

        einkZeile =
            if kindEink /= 0 then
                [ zeile "−"
                    [ Skript "eigenes-einkommen-des-kindes" "Eigenes Einkommen des Kindes" ]
                    [ Text
                        (if w.alter < 18 then
                            namen ++ ". Bei minderjährigen Kindern zählt es zur Hälfte: " ++ eur kindEink ++ " ÷ 2."

                         else
                            namen ++ ". Bei volljährigen Kindern zählt es voll."
                        )
                    ]
                    kindEinkAnr
                    Einfach
                ]

            else
                []

        bedarfRoh =
            w.regelbedarf + List.sum (List.map (zahl << .kosten) (kind.mehrbedarf ++ kind.sonderbedarf)) - kindEinkAnr - (w.kg / 2)

        leistungen =
            zusatzPosten kind.erbrachteLeistungen

        jahreText =
            if w.alter == 1 then
                "1 Jahr"

            else
                String.fromInt w.alter ++ " Jahre"
    in
    { nr = 2
    , titel = "Was braucht das Kind im Monat? (" ++ jahreText ++ ")"
    , kurz = "Bedarf " ++ eur w.bedarf
    , intro = "Der Bedarf besteht aus dem Tabellenbetrag der Düsseldorfer Tabelle und zusätzlichen Kosten. Abgezogen werden eigenes Einkommen des Kindes und die Hälfte des Kindergelds."
    , bloecke =
        Blaetter
            [ { person = Nothing
              , zeilen =
                    (zeile "+" [ Skript "regelbedarf-grundbedarf" "Regelbedarf", Anker "2a" ] herkunft w.regelbedarf Einfach
                        :: zusatzZeilen "Mehrbedarf" kind.mehrbedarf
                    )
                        ++ zusatzZeilen "Sonderbedarf" kind.sonderbedarf
                        ++ einkZeile
                        ++ [ zeile "−" [ Text "Hälfte des Kindergelds" ] [ Text ("Kindergeld " ++ w.jahr ++ ": " ++ eur w.kg ++ " ÷ 2. Diese Hälfte ist für den Barbedarf des Kindes gedacht und senkt ihn.") ] (w.kg / 2) Einfach
                           , zeile "="
                                [ Text "Gesamtbedarf des Kindes", Anker "2b" ]
                                [ Text
                                    (if bedarfRoh < 0 then
                                        "Rechnerisch " ++ eur bedarfRoh ++ "; der Bedarf kann nicht unter 0\u{00A0}€ fallen."

                                     else
                                        "so viel kostet das Kind im Monat, verteilt auf beide Eltern"
                                    )
                                ]
                                w.bedarf
                                Summe
                           ]
              }
            ]
            :: (if List.isEmpty leistungen then
                    []

                else
                    [ Hinweis Info
                        [ Text "Erbrachte Leistungen" ]
                        [ Satz Fliesstext [ Text ("Erbrachte Leistungen (" ++ String.join ", " (List.map (bezeichnung << .bezeichnung) leistungen) ++ ") erhöhen den Bedarf nicht. Sie gehören zum Regelbedarf und werden in Schritt 3 als bereits geleistet gutgeschrieben.") ] ]
                        []
                    ]
               )
    }



-- SCHRITT 3


schritt3 : Werte -> (Person -> Maybe DeckelStatus) -> Schritt
schritt3 w status =
    let
        von p =
            if p == Vater then
                w.v

            else
                w.m

        blatt p =
            let
                x =
                    von p
            in
            { person = Just p
            , zeilen =
                [ zeile "" [ Text "Anteil am Bedarf" ] [ Text (pct x.q ++ " "), Verweis "1c", Text (" × " ++ eur w.bedarf ++ " "), Verweis "2b" ] x.hBerechnet Einfach ]
                    ++ (case x.uebernommen of
                            Just u ->
                                [ zeile "→"
                                    [ Text
                                        (if cent u == cent x.deckel then
                                            "Übernommen: Obergrenze Residenzmodell"

                                         else
                                            "Individuell festgesetzt"
                                        )
                                    ]
                                    [ Text "ersetzt den berechneten Anteil" ]
                                    u
                                    Einfach
                                ]

                            Nothing ->
                                []
                       )
                    ++ [ zeile ""
                            [ Text "Obergrenze: verteilbarer Betrag ", Verweis ("1b " ++ name p) ]
                            [ Text
                                (if x.begrenzt then
                                    eur x.hVor ++ " ist mehr, als " ++ er p ++ " verteilen kann: begrenzt"

                                 else
                                    eur x.hVor ++ " liegt darunter: keine Begrenzung"
                                )
                            ]
                            x.verteilbar
                            (if x.begrenzt then
                                Gekappt

                             else
                                Einfach
                            )
                       , zeile "=" [ Text "Haftungsbetrag", Anker ("3a " ++ name p) ] [ Text ("so viel muss " ++ der p ++ " zum Bedarf beitragen") ] x.h Zwischen
                       ]
                    ++ List.map (\b -> zeile "−" [ Text ("Schon bezahlt: " ++ b.bez) ] [ Text b.art, NurAnsicht ", Ihre Eingabe" ] b.betrag Einfach) x.bezahlt
                    ++ (if x.kgZurechnung > 0 then
                            [ zeile "+" [ Text "Halbes Kindergeld" ] [ Text (cap (der p) ++ " bekommt das Kindergeld ausgezahlt. Die Hälfte, die in Schritt 2 den Bedarf gesenkt hat, liegt also bei " ++ ihm p ++ " und wird hier zugerechnet.") ] x.kgZurechnung Einfach ]

                        else
                            []
                       )
                    ++ [ zeile "="
                            [ Text "Muss noch tragen", Anker ("3b " ++ name p) ]
                            (if x.offen < 0 then
                                [ Text ("Negativ: " ++ der p ++ " hat schon " ++ eur (negate x.offen) ++ " mehr geleistet als " ++ sein p ++ " Anteil.") ]

                             else
                                []
                            )
                            x.offen
                            Summe
                       ]
            }

        mangel =
            if w.ungedeckt > 0 then
                let
                    ang =
                        List.filter (\p -> (von p).angemessen) [ Vater, Mutter ]
                in
                [ Hinweis Mangel
                    [ Text "Mangelfall: Der Bedarf ist höher als das verteilbare Geld" ]
                    [ Satz Gleichung
                        [ Text ("Bedarf " ++ eur w.bedarf ++ " ")
                        , Verweis "2b"
                        , Text (" − verteilbar zusammen (" ++ eur w.v.verteilbar ++ " + " ++ eur w.m.verteilbar ++ ") = ")
                        , Fett (eur w.ungedeckt ++ " ungedeckt")
                        ]
                    , Satz Fliesstext
                        [ Text "Deshalb trägt jeder Elternteil höchstens seinen verteilbaren Betrag. "
                        , Text
                            (if List.isEmpty ang then
                                "Es sollte geprüft werden, ob weitere Hilfen, etwa Sozialleistungen, in Anspruch genommen werden können."

                             else
                                "Es kann in Betracht kommen, statt des angemessenen den notwendigen Selbstbehalt anzusetzen (" ++ String.join " und " (List.map des ang) ++ ")."
                            )
                        ]
                    ]
                    (List.map (\p -> { label = "Selbstbehalt " ++ des p ++ " ändern", msg = EditSelbstbehalt p, primaer = False }) ang)
                ]

            else
                [ Vater, Mutter ]
                    |> List.filter (\p -> (von p).begrenzt)
                    |> List.map
                        (\p ->
                            let
                                x =
                                    von p
                            in
                            Hinweis Warnung
                                [ Text ("Begrenzung " ++ des p) ]
                                [ Satz Fliesstext [ Text ("Der Haftungsbetrag " ++ des p ++ " (" ++ eur x.hVor ++ ") ist höher als " ++ sein p ++ " verteilbarer Betrag. Er wurde auf " ++ eur x.verteilbar ++ " begrenzt.") ] ]
                                []
                        )

        deckelHinweis p =
            let
                x =
                    von p

                kgText =
                    if w.alter < 18 then
                        "halbes"

                    else
                        "volles"

                kgAbzug =
                    if w.alter < 18 then
                        w.kg / 2

                    else
                        w.kg

                herleitung =
                    case x.deckelZeile of
                        Just z ->
                            [ Text ("Tabellenbetrag nach " ++ sein p ++ "em Einkommen allein (" ++ eur x.bereinigt ++ " ")
                            , Verweis ("1a " ++ name p)
                            , Text (", Gruppe " ++ eur0 z.einkommenVon ++ " bis " ++ eur0 z.einkommenBis ++ "): " ++ eur z.regelbedarf ++ " − " ++ kgText ++ " Kindergeld " ++ eur kgAbzug ++ " = ")
                            , Fett (eur x.deckel)
                            ]

                        Nothing ->
                            [ Text ("Regelbedarf " ++ eur w.regelbedarf ++ " − " ++ kgText ++ " Kindergeld " ++ eur kgAbzug ++ " = "), Fett (eur x.deckel) ]

                vorher =
                    [ Satz Fliesstext [ Text ("Würde das Kind nur bei " ++ dem (anderer p) ++ " leben, müsste " ++ der p ++ " höchstens so viel zahlen:") ]
                    , Satz Gleichung herleitung
                    ]

                titel zusatz =
                    [ Text "Obergrenze ", Skript "haftungsanteile" "Residenzmodell", Text (" " ++ des p ++ zusatz) ]

                zurueck label =
                    { label = label, msg = ResetHaftungsbetrag p, primaer = False }

                individuell =
                    { label =
                        if w.model.vorschlagHft then
                            "Individuelle Festsetzung ausblenden"

                        else
                            "Stattdessen Haftungsbeträge individuell festsetzen"
                    , msg = ToggleView ToggleVorschlagHft
                    , primaer = False
                    }
            in
            case status p of
                Just Uebernommen ->
                    [ Hinweis Info
                        (titel ": übernommen")
                        (vorher ++ [ Satz Fliesstext [ Text ("Statt des berechneten Haftungsbetrags (" ++ eur x.spiegel ++ ") gilt jetzt die Obergrenze von " ++ eur x.deckel ++ ".") ] ])
                        [ zurueck "Übernahme zurücknehmen" ]
                    ]

                Just Unter ->
                    [ Hinweis Info
                        (titel ": nicht nötig")
                        [ Satz Fliesstext [ Text ("Der Haftungsbetrag " ++ des p ++ " wurde individuell auf " ++ eur (Maybe.withDefault 0 x.uebernommen) ++ " festgesetzt. Das liegt unter der Obergrenze von " ++ eur x.deckel ++ ", eine Begrenzung ist daher nicht nötig.") ] ]
                        [ zurueck "Individuellen Betrag entfernen" ]
                    ]

                Just Offen ->
                    let
                        ind =
                            x.uebernommen /= Nothing
                    in
                    [ Hinweis Info
                        (titel "")
                        (vorher
                            ++ [ Satz Fliesstext
                                    [ Text
                                        ("Der "
                                            ++ (if ind then
                                                    "individuell festgesetzte"

                                                else
                                                    "berechnete"
                                               )
                                            ++ " Haftungsbetrag ("
                                            ++ eur x.h
                                            ++ ") liegt darüber. Im Wechselmodell soll niemand mehr zahlen als im Residenzmodell, deshalb kommt eine Begrenzung auf "
                                            ++ eur x.deckel
                                            ++ " in Betracht. "
                                        )
                                    , Fett "Status: noch nicht übernommen."
                                    , Text (" Das Ergebnis rechnet mit " ++ eur x.h ++ ".")
                                    ]
                               ]
                        )
                        ({ label = "Begrenzung auf " ++ eur x.deckel ++ " übernehmen", msg = ApplyHaftungsbetrag p x.deckel Vorschlag, primaer = True }
                            :: (if ind then
                                    [ zurueck "Individuellen Betrag entfernen" ]

                                else
                                    []
                               )
                            ++ [ individuell ]
                        )
                    ]

                Nothing ->
                    []
    in
    { nr = 3
    , titel = "Wie viel muss jeder tragen, und was hat er schon bezahlt?"
    , kurz = "Vater " ++ eur w.v.offen ++ " · Mutter " ++ eur w.m.offen
    , intro = "Der Bedarf aus Schritt 2 wird nach den Anteilen aus Schritt 1 aufgeteilt. Niemand muss mehr tragen als seinen verteilbaren Betrag. Was ein Elternteil schon direkt bezahlt hat, wird ihm gutgeschrieben."
    , bloecke = Blaetter [ blatt Vater, blatt Mutter ] :: mangel ++ deckelHinweis Vater ++ deckelHinweis Mutter
    }



-- SCHRITT 4


type alias Ausgleich =
    { v : Eltern
    , m : Eltern
    , kg : Float
    , kgViertel : Float
    , kgEmpf : Person
    , kgNichtEmpf : Person
    , berechtigt : Person
    , verpflichtet : Person
    , differenz : Float
    , haelfte : Float
    , ausgleich : Float
    , zahler : Person
    , empfaenger : Person
    , zahlbetrag : Int
    }


schritt4 : Ausgleich -> Schritt
schritt4 a =
    let
        offen p =
            if p == Vater then
                a.v.offen

            else
                a.m.offen

        hoch =
            a.verpflichtet

        tief =
            a.berechtigt

        teil1 =
            if cent a.differenz == 0 then
                [ Satz Fliesstext [ Text ("Beide müssen gleich viel tragen (" ++ eur a.v.offen ++ " "), Verweis "3b Vater", Text " ", Verweis "3b Mutter", Text "). Es gibt keinen Unterschied auszugleichen." ] ]

            else
                [ Satz Gleichung [ Text (cap (der hoch) ++ " muss noch " ++ eur (offen hoch) ++ " "), Verweis ("3b " ++ name hoch), Text (" tragen, " ++ der tief ++ " " ++ eur (offen tief) ++ " "), Verweis ("3b " ++ name tief), Text "." ]
                , Satz Gleichung [ Text ("Unterschied: " ++ eur (offen hoch) ++ " − " ++ eurOperand (offen tief) ++ " = "), Fett (eur a.differenz) ]
                ]

        teil2 =
            if cent a.differenz == 0 then
                []

            else
                [ Teil [ Text "Davon wird die Hälfte ausgeglichen ", Anker "4a" ]
                    (Satz Fliesstext [ Text "Im Wechselmodell zahlen beide im Alltag ungefähr gleich viel direkt für das Kind, etwa für Essen, Wohnen und Kleidung. Wer mehr tragen muss, gibt dem anderen deshalb die Hälfte des Unterschieds." ]
                        :: (if a.v.q == 0 && a.m.q == 0 then
                                [ Satz Fliesstext [ Text "Weil beide Eltern nicht leistungsfähig sind, wird auch die auf den Barunterhalt entfallende Hälfte des Kindergelds je zur Hälfte geteilt." ] ]

                            else
                                []
                           )
                        ++ [ Satz Gleichung [ Text (eur a.differenz ++ " ÷ 2 = "), Fett (eur a.haelfte), Text (" von " ++ name hoch ++ " an " ++ name tief) ]
                           , Satz Notiz [ Text ("Probe: " ++ eur (offen hoch) ++ " − " ++ eur a.haelfte ++ " = " ++ eur (offen hoch - a.haelfte) ++ " und " ++ eur (offen tief) ++ " + " ++ eur a.haelfte ++ " = " ++ eur (offen tief + a.haelfte) ++ ". Danach ist die Last gleich verteilt" ++ (if modBy 2 (cent a.differenz) == 1 then " (bis auf 1\u{00A0}Cent aus der Rundung)." else ".")) ]
                           ]
                    )
                ]

        teil3 =
            Teil [ Text "Kindergeld für die Betreuung ", Anker "4b" ]
                [ Satz Fliesstext
                    [ Text "Die andere Hälfte des Kindergelds gehört zur Betreuung. Weil beide das Kind gleich viel betreuen, steht jedem ein Viertel zu. "
                    , Text (cap (der a.kgEmpf) ++ " bekommt das Kindergeld und gibt " ++ dem a.kgNichtEmpf ++ " dieses Viertel ab.")
                    ]
                , Satz Gleichung [ Text (eur a.kg ++ " ÷ 4 = "), Fett (eur a.kgViertel), Text (" von " ++ name a.kgEmpf ++ " an " ++ name a.kgNichtEmpf) ]
                ]

        zahlungen =
            (if cent a.haelfte > 0 then
                [ { von = hoch, an = tief, betrag = a.haelfte, was = [ Text "Ausgleich ", Verweis "4a" ] } ]

             else
                []
            )
                ++ [ { von = a.kgEmpf, an = a.kgNichtEmpf, betrag = a.kgViertel, was = [ Text "Kindergeld-Viertel ", Verweis "4b" ] } ]

        rechnung =
            case zahlungen of
                [ erste, zweite ] ->
                    if erste.von == zweite.von then
                        "Beide Zahlungen gehen in dieselbe Richtung und werden addiert: " ++ eur erste.betrag ++ " + " ++ eur zweite.betrag ++ " = " ++ eur (abs a.ausgleich)

                    else
                        let
                            kgGroesser =
                                zweite.betrag > erste.betrag

                            ( gross, klein ) =
                                if kgGroesser then
                                    ( zweite, erste )

                                else
                                    ( erste, zweite )
                        in
                        "Die Zahlungen gehen in entgegengesetzte Richtungen und werden verrechnet: "
                            ++ eur gross.betrag
                            ++ " − "
                            ++ eur klein.betrag
                            ++ " = "
                            ++ eur (abs a.ausgleich)
                            ++ (if kgGroesser then
                                    ". Weil das Kindergeld-Viertel größer ist als der Ausgleich, dreht sich die Richtung um: " ++ der a.zahler ++ " zahlt."

                                else
                                    ""
                               )

                _ ->
                    "Es bleibt nur das Kindergeld-Viertel: " ++ eur a.kgViertel

        transfer =
            List.map (\z -> { wer = name z.von ++ " → " ++ name z.an, was = z.was, herkunft = [], betrag = eur z.betrag, summe = False }) zahlungen
                ++ [ { wer = name a.zahler ++ " → " ++ name a.empfaenger, was = [ Text "Verrechnet" ], herkunft = [ Text rechnung ], betrag = eur (abs a.ausgleich), summe = True }
                   , { wer = "", was = [ Text "Aufgerundet auf volle Euro" ], herkunft = [ Text "Unterhalt wird immer auf volle Euro aufgerundet." ], betrag = eur (toFloat a.zahlbetrag), summe = False }
                   ]
    in
    { nr = 4
    , titel = "Wer zahlt wem wie viel?"
    , kurz =
        if a.zahlbetrag == 0 then
            "Keine Zahlung"

        else
            name a.zahler ++ " → " ++ name a.empfaenger ++ " " ++ eur0 a.zahlbetrag
    , intro = "Verglichen wird, was beide noch tragen müssen. Dazu kommt der Ausgleich des Kindergelds für die Betreuung. Beides wird zu einer Zahlung zusammengefasst."
    , bloecke =
        Teil [ Text "Unterschied zwischen Vater und Mutter" ] teil1
            :: teil2
            ++ [ teil3
               , Teil [ Text "Zusammenfassung" ] []
               , Transfer transfer
               , Endbox
                    (if a.zahlbetrag == 0 then
                        "Keiner muss etwas zahlen."

                     else
                        cap (der a.zahler) ++ " zahlt " ++ dem a.empfaenger ++ " pro Monat"
                    )
                    (eur0 a.zahlbetrag)
               ]
    }



-- JSON FÜR DEN PDF-EXPORT (ohne Knöpfe und Farben)


encode : Rechenweg -> Encode.Value
encode rw =
    Encode.object
        [ ( "satz", Encode.string rw.satz )
        , ( "zahlbetrag", Encode.string (eur0 rw.zahlbetrag) )
        , ( "schritte", Encode.list encodeSchritt rw.schritte )
        ]


encodeSchritt : Schritt -> Encode.Value
encodeSchritt s =
    Encode.object
        [ ( "nr", Encode.int s.nr )
        , ( "titel", Encode.string s.titel )
        , ( "kurz", Encode.string s.kurz )
        , ( "intro", Encode.string s.intro )
        , ( "bloecke", Encode.list encodeBlock s.bloecke )
        ]


encodeInlines : List Inline -> Encode.Value
encodeInlines =
    let
        stueck typ s =
            Just (Encode.object [ ( "t", Encode.string typ ), ( "s", Encode.string s ) ])
    in
    List.filterMap
        (\i ->
            case i of
                Text s ->
                    stueck "text" s

                Fett s ->
                    stueck "fett" s

                Verweis s ->
                    stueck "kuerzel" s

                Anker s ->
                    stueck "kuerzel" s

                Skript _ s ->
                    stueck "text" s

                NurAnsicht _ ->
                    Nothing
        )
        >> Encode.list identity


absaetzeOhneBalken : List Absatz -> Encode.Value
absaetzeOhneBalken liste =
    liste
        |> List.filterMap
            (\absatz ->
                case absatz of
                    Satz stil inhalt ->
                        Just
                            (Encode.object
                                [ ( "stil"
                                  , Encode.string
                                        (case stil of
                                            Fliesstext ->
                                                "text"

                                            Gleichung ->
                                                "gleichung"

                                            Notiz ->
                                                "notiz"
                                        )
                                  )
                                , ( "inhalt", encodeInlines inhalt )
                                ]
                            )

                    AnteilBalken _ _ ->
                        Nothing
            )
        |> Encode.list identity


encodeBlock : Block -> Encode.Value
encodeBlock block =
    let
        typ t felder =
            Encode.object (( "typ", Encode.string t ) :: felder)
    in
    case block of
        Blaetter blaetter ->
            typ "blaetter"
                [ ( "blaetter"
                  , Encode.list
                        (\b ->
                            Encode.object
                                [ ( "titel", Encode.string (b.person |> Maybe.map name |> Maybe.withDefault "") )
                                , ( "zeilen"
                                  , Encode.list
                                        (\z ->
                                            Encode.object
                                                [ ( "op", Encode.string z.op )
                                                , ( "label", encodeInlines z.label )
                                                , ( "herkunft", encodeInlines z.herkunft )
                                                , ( "betrag", Encode.string z.betrag )
                                                , ( "art"
                                                  , Encode.string
                                                        (case z.art of
                                                            Einfach ->
                                                                ""

                                                            Zwischen ->
                                                                "zwischen"

                                                            Summe ->
                                                                "summe"

                                                            Gekappt ->
                                                                "gekappt"
                                                        )
                                                  )
                                                ]
                                        )
                                        b.zeilen
                                  )
                                ]
                        )
                        blaetter
                  )
                ]

        Formel titel inhalt ->
            typ "formel" [ ( "titel", encodeInlines titel ), ( "absaetze", absaetzeOhneBalken inhalt ) ]

        Hinweis art titel inhalt _ ->
            typ "hinweis"
                [ ( "art"
                  , Encode.string
                        (case art of
                            Warnung ->
                                "warnung"

                            Mangel ->
                                "mangel"

                            Info ->
                                "info"
                        )
                  )
                , ( "titel", encodeInlines titel )
                , ( "absaetze", absaetzeOhneBalken inhalt )
                ]

        Teil titel inhalt ->
            typ "teil" [ ( "titel", encodeInlines titel ), ( "absaetze", absaetzeOhneBalken inhalt ) ]

        Transfer zeilen ->
            typ "transfer"
                [ ( "zeilen"
                  , Encode.list
                        (\z ->
                            Encode.object
                                [ ( "wer", Encode.string z.wer )
                                , ( "was", encodeInlines z.was )
                                , ( "herkunft", encodeInlines z.herkunft )
                                , ( "betrag", Encode.string z.betrag )
                                , ( "summe", Encode.bool z.summe )
                                ]
                        )
                        zeilen
                  )
                ]

        Endbox text betrag ->
            typ "endbox" [ ( "text", Encode.string text ), ( "betrag", Encode.string betrag ) ]
