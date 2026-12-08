module ImportExport exposing (createQRCodeImage, decodeQRCodeData, encodeErgebnis, encodeModeltoQRCode, getQRCodeUrl)

import Calculation exposing (calculateAusgleichsanspruch, calculateVerteilbarerBetrag)
import Constants exposing (getKindergeld)
import Elternteil exposing (calculateEinkommen, calculateWeitereEinkuenfte, sumAbzugsposten)
import Kind exposing (leeresKind, maxKinder)
import Html exposing (Html)
import Html.Attributes
import Image
import Json.Decode as Decode
import Json.Encode as Encode
import QRCode
import Types exposing (Elternteil, HaftungsbetragQuelle(..), Kind, KindErgebnis, Model, Person(..), Selbstbehalt(..), StringFieldType, ZusatzbedarfTyp)
import Utils.Format exposing (formatEuroRounded, formatInputToFloat, personToString, stringToMaybePerson, stringToPerson)



-- Module Logic for Import & Export Functions
-- Encode Ergebnis für PDF-Erstellung mit Zwischenschritte and QR-Code URL


encodeErgebnis : Model -> Encode.Value
encodeErgebnis model =
    let
        ergebnis =
            calculateAusgleichsanspruch model

        qrCodeBase64 =
            getQRCodeUrl (encodeModeltoQRCode model)

        euro betrag =
            Encode.string (formatEuroRounded betrag)

        person =
            personToString >> Encode.string

        encodeElternteil elternteil =
            let
                p =
                    case elternteil of
                        Vater ->
                            model.vater

                        Mutter ->
                            model.mutter

                einkommen =
                    calculateEinkommen p

                abzuege =
                    sumAbzugsposten p.abzugsposten

                bereinigt =
                    einkommen - abzuege

                haftungsanteil =
                    case elternteil of
                        Vater ->
                            ergebnis.haftungsanteilVater * 100

                        Mutter ->
                            ergebnis.haftungsanteilMutter * 100
            in
            Encode.object
                [ ( "haupttaetigkeit", euro (Maybe.withDefault 0 (formatInputToFloat p.haupttaetigkeit)) )
                , ( "weitereEinkuenfte"
                  , Encode.list encodeStringFieldType
                        (p.weitereEinkuenfte
                            |> List.filter (\item -> not (String.isEmpty item.kosten))
                        )
                  )
                , ( "weitereEinkuenfteGesamt", euro (calculateWeitereEinkuenfte p.weitereEinkuenfte) )
                , ( "einkommen", euro einkommen )
                , ( "abzugsposten"
                  , Encode.list encodeStringFieldType
                        (p.abzugsposten
                            |> List.filter (\item -> not (String.isEmpty item.kosten))
                        )
                  )
                , ( "abzuegeGesamt", euro abzuege )
                , ( "bereinigtesEinkommen", euro bereinigt )
                , ( "selbstbehalt", encodeSelbstbehalt p.selbstbehalt )
                , ( "haftungsanteil", euro haftungsanteil )
                , ( "verteilbarerBetrag", euro (calculateVerteilbarerBetrag bereinigt elternteil model) )
                ]
    in
    Encode.object
        [ ( "jahr", Encode.string model.jahr )
        , ( "monat", Encode.string model.monat )
        , ( "vater", encodeElternteil Vater )
        , ( "mutter", encodeElternteil Mutter )
        , ( "gesamtEinkommen", euro ergebnis.gesamtEinkommen )
        , ( "verteilbarerBetragGesamt", euro ergebnis.verteilbarerBetragGesamt )
        , ( "gesamtbedarfAllerKinder", euro (List.sum (List.map .gesamtbedarf ergebnis.kinder)) )
        , ( "kinder"
          , Encode.list identity
                (List.map2 (encodeKindErgebnis (getKindergeld model.jahr)) model.kinder ergebnis.kinder)
          )
        , ( "zahler", person ergebnis.zahler )
        , ( "empfaenger", person ergebnis.empfaenger )
        , ( "zahlbetrag", euro ergebnis.zahlbetrag )
        , ( "qrCodeBase64"
          , case qrCodeBase64 of
                Just base64 ->
                    Encode.string base64

                Nothing ->
                    Encode.null
          )
        , ( "freitext", Encode.string model.freitext )
        ]


{-| Angaben und Rechenschritte eines Kindes für die PDF-Erstellung.
-}
encodeKindErgebnis : Int -> Kind -> KindErgebnis -> Encode.Value
encodeKindErgebnis kindergeld kind ergebnis =
    let
        euro betrag =
            Encode.string (formatEuroRounded betrag)

        person =
            personToString >> Encode.string

        summe posten =
            List.sum (List.map (\item -> formatInputToFloat item.kosten |> Maybe.withDefault 0) posten)

        ausgefuellt posten =
            List.filter (\item -> not (String.isEmpty item.kosten)) posten

        haftung =
            kind.haftung

        -- Wurde der Vorschlag (Deckelung auf den Residenzmodell-Betrag) übernommen?
        gedeckelt spiegel uebernommen =
            Encode.bool
                (haftung.quelle
                    == Just Vorschlag
                    && Maybe.withDefault False (Maybe.map2 (>) spiegel uebernommen)
                )
    in
    Encode.object
        [ ( "kindsalter", Encode.int kind.alter )
        , ( "regelbedarf", euro (Maybe.withDefault 0 ergebnis.regelbedarf) )
        , ( "customRegelbedarf", Encode.bool kind.customRegelbedarf )
        , ( "nachrangig", Encode.bool ergebnis.nachrangig )
        , ( "kindeinkuenfte", Encode.list encodeStringFieldType (ausgefuellt kind.einkuenfte) )
        , ( "einkuenfteGesamt", euro (summe kind.einkuenfte) )
        , ( "mehrbedarf", Encode.list encodeZusatzbedarf (ausgefuellt kind.mehrbedarf) )
        , ( "sonderbedarf", Encode.list encodeZusatzbedarf (ausgefuellt kind.sonderbedarf) )
        , ( "erbrachteLeistungen", Encode.list encodeZusatzbedarf (ausgefuellt kind.erbrachteLeistungen) )
        , ( "mehrbedarfSum", euro (summe kind.mehrbedarf) )
        , ( "sonderbedarfSum", euro (summe kind.sonderbedarf) )
        , ( "zusatzbedarfSum", euro (summe kind.mehrbedarf + summe kind.sonderbedarf) )
        , ( "gesamtbedarf_mitGetrageneZusatzbedarf", euro ergebnis.gesamtbedarf )
        , ( "kindergeld", Encode.int kindergeld )
        , ( "volljaehrig", Encode.bool (kind.alter >= 18) )
        , ( "kindergeldAbzug", euro ergebnis.kindergeldAbzug )
        , ( "kindergeldAnrechnung", euro ergebnis.kindergeldAnrechnung )
        , ( "quoteVater", euro (ergebnis.quoteVater * 100) )
        , ( "quoteMutter", euro (ergebnis.quoteMutter * 100) )
        , ( "anteilQuoteVater", euro (ergebnis.quoteVater * ergebnis.gesamtbedarf) )
        , ( "anteilQuoteMutter", euro (ergebnis.quoteMutter * ergebnis.gesamtbedarf) )
        , ( "nachrangMasse"
          , case ergebnis.nachrangMasse of
                Just m ->
                    Encode.object
                        [ ( "masseVater", euro m.masseVater )
                        , ( "masseMutter", euro m.masseMutter )
                        , ( "vorrangVater", euro m.vorrangVater )
                        , ( "vorrangMutter", euro m.vorrangMutter )
                        ]

                Nothing ->
                    Encode.null
          )
        , ( "obergrenzeVater", euro ergebnis.obergrenzeVater )
        , ( "obergrenzeMutter", euro ergebnis.obergrenzeMutter )
        , ( "gedeckelt"
          , Encode.bool
                (ergebnis.quoteVater * ergebnis.gesamtbedarf > ergebnis.obergrenzeVater + 0.005
                    || ergebnis.quoteMutter * ergebnis.gesamtbedarf > ergebnis.obergrenzeMutter + 0.005
                )
          )
        , ( "unterhaltVater", euro ergebnis.unterhaltVater )
        , ( "unterhaltMutter", euro ergebnis.unterhaltMutter )
        , ( "fehlbetrag", euro ergebnis.fehlbetrag )
        , ( "kindergeldEmpfaenger", person kind.kindergeldEmpfaenger )
        , ( "betreuungsanteil", euro ergebnis.betreuungsanteil )
        , ( "baranteilVater", euro ergebnis.baranteilVater )
        , ( "baranteilMutter", euro ergebnis.baranteilMutter )
        , ( "haftungsbetragVater", euro ergebnis.haftungsbetragVater )
        , ( "haftungsbetragMutter", euro ergebnis.haftungsbetragMutter )
        , ( "haftungsbetragVaterVorBegrenzung", euro ergebnis.haftungsbetragVaterVorBegrenzung )
        , ( "haftungsbetragMutterVorBegrenzung", euro ergebnis.haftungsbetragMutterVorBegrenzung )
        , ( "anteilVaterGesamtbedarf", euro ergebnis.anteilVaterGesamtbedarf )
        , ( "anteilMutterGesamtbedarf", euro ergebnis.anteilMutterGesamtbedarf )
        , ( "haftungsbetragVaterSpiegel", euro (Maybe.withDefault 0 haftung.vaterSpiegel) )
        , ( "haftungsbetragMutterSpiegel", euro (Maybe.withDefault 0 haftung.mutterSpiegel) )
        , ( "vorschlagVater", gedeckelt haftung.vaterSpiegel haftung.vaterUebernommen )
        , ( "vorschlagMutter", gedeckelt haftung.mutterSpiegel haftung.mutterUebernommen )
        , ( "haftungsbetragVaterInput", Encode.string haftung.vaterInput )
        , ( "haftungsbetragMutterInput", Encode.string haftung.mutterInput )
        , ( "hftInput"
          , Encode.string
                (case haftung.quelle of
                    Just Vorschlag ->
                        "Vorschlag"

                    Just Individuell ->
                        "Individuell"

                    Nothing ->
                        ""
                )
          )
        , ( "differenzNachAnrechnung", euro ergebnis.differenzAnteil )
        , ( "auszugleichenderBetragNachAnrechnung", euro ergebnis.auszugleichenderBetrag )
        , ( "anspruchsberechtigtNachAnrechnung", person ergebnis.anspruchsberechtigt )
        , ( "nichtAnspruchsberechtigtNachAnrechnung", person ergebnis.nichtanspruchsberechtigt )
        , ( "kindergeldBetreuungsanteilAusgleich", euro ergebnis.betreuungsanteil )
        , ( "ausgleichsanspruchNachAnrechnung", euro ergebnis.ausgleichsanspruch )
        , ( "zahler", person ergebnis.zahler )
        , ( "empfaenger", person ergebnis.empfaenger )
        , ( "zahlbetrag", euro ergebnis.zahlbetrag )
        ]


-- ENCODE TO QR-Code Inhalt (JSON-Format)


encodeModeltoQRCode : Model -> String
encodeModeltoQRCode model =
    let
        -- Leere Zeilen werden nicht gespeichert: QR-Codes haben nur begrenzt Platz.
        -- Beim Import ergänzt Main wieder je eine leere Eingabezeile.
        ausgefuellt posten =
            List.filter (\item -> String.trim item.kosten /= "" || String.trim item.bezeichnung /= "") posten

        felder posten =
            Encode.list encodeStringFieldType (ausgefuellt posten)

        bedarfe posten =
            Encode.list encodeZusatzbedarf (ausgefuellt posten)

        encodeKind kind =
            Encode.object
                [ ( "alt", Encode.int kind.alter )
                , ( "alti", Encode.string kind.alterInput )
                , ( "mehr", bedarfe kind.mehrbedarf )
                , ( "sonder", bedarfe kind.sonderbedarf )
                , ( "erbrachteLeistungen", bedarfe kind.erbrachteLeistungen )
                , ( "eink", felder kind.einkuenfte )
                , ( "reg", Encode.string kind.regelbedarf )
                , ( "kemp", Encode.string (personToString kind.kindergeldEmpfaenger) )
                , ( "creg", Encode.bool kind.customRegelbedarf )
                , ( "priv", Encode.bool kind.privilegiert )
                ]

        encodeEltern elternteil =
            Encode.object
                [ ( "hp", Encode.string elternteil.haupttaetigkeit )
                , ( "we", felder elternteil.weitereEinkuenfte )
                , ( "abz", felder elternteil.abzugsposten )
                , ( "slb", encodeSelbstbehalt elternteil.selbstbehalt )
                , ( "avg", felder elternteil.einkommenZumDurchschnittsberechnung )
                ]

        qrData =
            Encode.object
                [ ( "mo", Encode.string model.monat )
                , ( "ja", Encode.string model.jahr )
                , ( "kis", Encode.list encodeKind model.kinder )
                , ( "vat", encodeEltern model.vater )
                , ( "mut", encodeEltern model.mutter )
                , ( "frei", Encode.string model.freitext )
                ]
    in
    Encode.encode 0 qrData


encodeStringFieldType : { kosten : String, bezeichnung : String } -> Encode.Value
encodeStringFieldType field =
    Encode.object
        [ ( "kos", Encode.string (formatEuroRounded (Maybe.withDefault 0 (formatInputToFloat field.kosten))) )
        , ( "bez", Encode.string field.bezeichnung )
        ]


encodeZusatzbedarf : ZusatzbedarfTyp -> Encode.Value
encodeZusatzbedarf field =
    Encode.object
        [ ( "kos", Encode.string (formatEuroRounded (Maybe.withDefault 0 (formatInputToFloat field.kosten))) )
        , ( "bez", Encode.string field.bezeichnung )
        , ( "bezahltVon", Encode.string (getStringBezahltVon field.bezahltVon) )
        ]


getStringBezahltVon : Maybe Person -> String
getStringBezahltVon maybePerson =
    case maybePerson of
        Nothing ->
            "Nicht angegeben"

        Just Vater ->
            "Vater"

        Just Mutter ->
            "Mutter"



-- Encoder for Selbstbehalt


encodeSelbstbehalt : Selbstbehalt -> Encode.Value
encodeSelbstbehalt selbstbehalt =
    case selbstbehalt of
        Angemessen betrag ->
            Encode.object
                [ ( "typ", Encode.string "Angemessen" )
                , ( "betrag", Encode.string (formatEuroRounded (Maybe.withDefault 0 (formatInputToFloat betrag))) )
                ]

        NotwendigErwerbstaetig betrag ->
            Encode.object
                [ ( "typ", Encode.string "NotwendigErwerbstaetig" )
                , ( "betrag", Encode.string (formatEuroRounded (Maybe.withDefault 0 (formatInputToFloat betrag))) )
                ]

        NotwendigNichtErwerbstaetig betrag ->
            Encode.object
                [ ( "typ", Encode.string "NotwendigNichtErwerbstaetig" )
                , ( "betrag", Encode.string (formatEuroRounded (Maybe.withDefault 0 (formatInputToFloat betrag))) )
                ]

        Benutzerdefiniert betrag ->
            Encode.object
                [ ( "typ", Encode.string "Benutzerdefiniert" )
                , ( "betrag", Encode.string (formatEuroRounded (Maybe.withDefault 0 (formatInputToFloat betrag))) )
                ]



-- Generate QR-Code with ELM QRCode Library


getQRCodeUrl : String -> Maybe String
getQRCodeUrl message =
    QRCode.fromString message
        |> Result.map
            (\qrCode ->
                QRCode.toImage qrCode
                    |> Image.toPngUrl
             -- QR code als base64 string kodieren
            )
        |> Result.toMaybe



-- Create image display for QR-Code


createQRCodeImage : String -> Html msg
createQRCodeImage message =
    case getQRCodeUrl message of
        Just base64Url ->
            Html.img
                [ Html.Attributes.src base64Url
                , Html.Attributes.width 200 -- fix width
                , Html.Attributes.height 200 -- fix height
                ]
                []

        Nothing ->
            Html.text "Die Eingaben sind für einen QR-Code zu groß. Bitte nutzen Sie „Als Datei speichern“."



-- Decode QR-Code Inhalt (JSON-Format)


decodeQRCodeData : Decode.Decoder { monat : String, jahr : String, kinder : List Kind, vater : Elternteil, mutter : Elternteil, freitext : String }
decodeQRCodeData =
    Decode.map6
        (\monat jahr kinder vater mutter freitext ->
            { monat = monat
            , jahr = jahr
            , kinder = kinder
            , vater = vater
            , mutter = mutter
            , freitext = freitext
            }
        )
        (Decode.field "mo" Decode.string)
        (Decode.field "ja" Decode.string)
        decodeKinder
        (Decode.field "vat" decodeElternteil)
        (Decode.field "mut" decodeElternteil)
        (Decode.field "frei" Decode.string)


decodeKinder : Decode.Decoder (List Kind)
decodeKinder =
    Decode.oneOf
        [ Decode.field "kis" (Decode.list decodeKind)
            |> Decode.andThen
                (\kinder ->
                    if List.isEmpty kinder then
                        Decode.fail "Keine Kinder in den Daten"

                    else
                        Decode.succeed (List.take maxKinder kinder)
                )

        -- Ältere Dateien und QR-Codes: genau ein Kind, zwei Angaben standen außerhalb
        , Decode.map3
            (\kind empfaenger customRegelbedarf ->
                [ { kind | kindergeldEmpfaenger = stringToPerson empfaenger, customRegelbedarf = customRegelbedarf } ]
            )
            (Decode.field "ki" decodeKind)
            (Decode.field "kemp" Decode.string)
            (Decode.field "togCustomReg" Decode.bool)
        ]


decodeKind : Decode.Decoder Kind
decodeKind =
    let
        optional feld decoder standard =
            Decode.oneOf [ Decode.field feld decoder, Decode.succeed standard ]
    in
    Decode.map4
        (\kind empfaenger customRegelbedarf privilegiert ->
            { kind
                | kindergeldEmpfaenger = stringToPerson empfaenger
                , customRegelbedarf = customRegelbedarf
                , privilegiert = privilegiert
            }
        )
        decodeKindAngaben
        (optional "kemp" Decode.string "Mutter")
        (optional "creg" Decode.bool False)
        (optional "priv" Decode.bool False)


decodeKindAngaben : Decode.Decoder Kind
decodeKindAngaben =
    Decode.map7
        (\alter alterInput mehrbedarf sonderbedarf erbrachteLeistungen einkuenfte regelbedarf ->
            { leeresKind
                | alter = alter
                , alterInput = alterInput
                , mehrbedarf = mehrbedarf
                , sonderbedarf = sonderbedarf
                , erbrachteLeistungen = erbrachteLeistungen
                , einkuenfte = einkuenfte
                , regelbedarf = regelbedarf
            }
        )
        (Decode.field "alt" Decode.int)
        (Decode.oneOf
            [ Decode.field "alti" Decode.string
            , Decode.field "alt" Decode.int |> Decode.map String.fromInt
            ]
        )
        (Decode.field "mehr" (Decode.list decodeZusatzbedarf))
        (Decode.field "sonder" (Decode.list decodeZusatzbedarf))
        (Decode.oneOf
            [ Decode.field "erbrachteLeistungen" (Decode.list decodeZusatzbedarf)
            , Decode.succeed []
            ]
        )
        (Decode.field "eink" (Decode.list decodeStringFieldType))
        (Decode.field "reg" Decode.string)


decodeElternteil : Decode.Decoder Elternteil
decodeElternteil =
    Decode.map6 Elternteil
        (Decode.field "hp" Decode.string)
        (Decode.field "we" (Decode.list decodeStringFieldType))
        (Decode.field "abz" (Decode.list decodeStringFieldType))
        (Decode.field "slb" decodeSelbstbehalt)
        (Decode.succeed False)
        (Decode.oneOf
            [ Decode.field "avg" (Decode.list decodeStringFieldType)
            , Decode.succeed [ { kosten = "", bezeichnung = "" } ]
            ]
        )


decodeStringFieldType : Decode.Decoder StringFieldType
decodeStringFieldType =
    Decode.map2 StringFieldType
        (Decode.field "kos" Decode.string)
        (Decode.field "bez" Decode.string)


decodeZusatzbedarf : Decode.Decoder ZusatzbedarfTyp
decodeZusatzbedarf =
    Decode.map3 ZusatzbedarfTyp
        (Decode.field "kos" Decode.string)
        (Decode.field "bez" Decode.string)
        (Decode.field "bezahltVon" (Decode.string |> Decode.andThen (Decode.succeed << stringToMaybePerson)))


decodeSelbstbehalt : Decode.Decoder Selbstbehalt
decodeSelbstbehalt =
    Decode.oneOf
        [ Decode.field "typ" Decode.string
            |> Decode.andThen
                (\typeString ->
                    case typeString of
                        "Angemessen" ->
                            Decode.map Angemessen (Decode.field "betrag" Decode.string)

                        "NotwendigErwerbstaetig" ->
                            Decode.map NotwendigErwerbstaetig (Decode.field "betrag" Decode.string)

                        "NotwendigNichtErwerbstaetig" ->
                            Decode.map NotwendigNichtErwerbstaetig (Decode.field "betrag" Decode.string)

                        "Benutzerdefiniert" ->
                            Decode.map Benutzerdefiniert (Decode.field "betrag" Decode.string)

                        _ ->
                            Decode.fail ("Unknown Selbstbehalt typ: " ++ typeString)
                )
        ]
