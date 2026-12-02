module ImportExport exposing (createQRCodeImage, decodeQRCodeData, encodeErgebnis, encodeModeltoQRCode, getQRCodeUrl)

import Html exposing (Html)
import Html.Attributes
import Image
import Json.Decode as Decode
import Json.Encode as Encode
import QRCode
import Rechenweg
import Types exposing (Elternteil, Kind, Model, Person(..), Selbstbehalt(..), StringFieldType, ZusatzbedarfTyp)
import Utils.Format exposing (formatEuroRounded, formatInputToFloat, personToString, stringToMaybePerson)



-- Module Logic for Import & Export Functions
-- Daten für den PDF-Export: Rechenweg (gleiche Quelle wie die Ansicht), Rahmendaten und QR-Code


encodeErgebnis : Model -> Encode.Value
encodeErgebnis model =
    Encode.object
        [ ( "jahr", Encode.string model.jahr )
        , ( "monat", Encode.string model.monat )

        -- Durchschnitt mehrerer Monate: das PDF nennt dann keinen einzelnen Monat in der Überschrift (Issue #16)
        , ( "durchschnitt", Encode.bool model.durchschnittseinkommen )
        , ( "rechenweg"
          , case Rechenweg.berechne model of
                Ok rw ->
                    Rechenweg.encode rw

                Err _ ->
                    Encode.null
          )
        , ( "qrCodeBase64"
          , case getQRCodeUrl (encodeModeltoQRCode model) of
                Just base64 ->
                    Encode.string base64

                Nothing ->
                    Encode.null
          )
        , ( "freitext", Encode.string model.freitext )
        ]



-- ENCODE TO QR-Code Inhalt (JSON-Format)


encodeModeltoQRCode : Model -> String
encodeModeltoQRCode model =
    let
        qrData =
            Encode.object
                [ ( "mo", Encode.string model.monat )
                , ( "ja", Encode.string model.jahr )
                , ( "ki"
                  , Encode.object
                        [ ( "alt", Encode.int model.kind.alter )
                        , ( "alti", Encode.string model.kind.alterInput )
                        , ( "mehr", Encode.list encodeZusatzbedarf model.kind.mehrbedarf )
                        , ( "sonder", Encode.list encodeZusatzbedarf model.kind.sonderbedarf )
                        , ( "erbrachteLeistungen", Encode.list encodeZusatzbedarf model.kind.erbrachteLeistungen )
                        , ( "eink", Encode.list encodeStringFieldType model.kind.einkuenfte )
                        , ( "reg", Encode.string model.kind.regelbedarf )
                        ]
                  )
                , ( "vat"
                  , Encode.object
                        [ ( "hp", Encode.string model.vater.haupttaetigkeit )
                        , ( "we", Encode.list encodeStringFieldType model.vater.weitereEinkuenfte )
                        , ( "abz", Encode.list encodeStringFieldType model.vater.abzugsposten )
                        , ( "slb", encodeSelbstbehalt model.vater.selbstbehalt )
                        , ( "avg", Encode.list encodeStringFieldType model.vater.einkommenZumDurchschnittsberechnung )
                        ]
                  )
                , ( "mut"
                  , Encode.object
                        [ ( "hp", Encode.string model.mutter.haupttaetigkeit )
                        , ( "we", Encode.list encodeStringFieldType model.mutter.weitereEinkuenfte )
                        , ( "abz", Encode.list encodeStringFieldType model.mutter.abzugsposten )
                        , ( "slb", encodeSelbstbehalt model.mutter.selbstbehalt )
                        , ( "avg", Encode.list encodeStringFieldType model.mutter.einkommenZumDurchschnittsberechnung )
                        ]
                  )
                , ( "kemp", Encode.string (personToString model.kindergeldEmpfaenger) )
                , ( "frei", Encode.string model.freitext )
                , ( "togCustomReg", Encode.bool model.customRegelbedarf )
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
            Html.text "Fehler bei der QR-Code-Erzeugung."



-- Decode QR-Code Inhalt (JSON-Format)


decodeQRCodeData : Decode.Decoder { monat : String, jahr : String, kind : Kind, vater : Elternteil, mutter : Elternteil, kindergeldEmpfaenger : String, freitext : String, customRegelbedarf : Bool }
decodeQRCodeData =
    Decode.map8
        (\monat jahr kind vater mutter kindergeldEmpfaenger freitext customRegelbedarf ->
            { monat = monat
            , jahr = jahr
            , kind = kind
            , vater = vater
            , mutter = mutter
            , kindergeldEmpfaenger = kindergeldEmpfaenger
            , freitext = freitext
            , customRegelbedarf = customRegelbedarf
            }
        )
        (Decode.field "mo" Decode.string)
        (Decode.field "ja" Decode.string)
        (Decode.field "ki" decodeKind)
        (Decode.field "vat" decodeElternteil)
        (Decode.field "mut" decodeElternteil)
        (Decode.field "kemp" Decode.string)
        (Decode.field "frei" Decode.string)
        (Decode.field "togCustomReg" Decode.bool)


decodeKind : Decode.Decoder Kind
decodeKind =
    Decode.map7 Kind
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
