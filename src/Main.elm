port module Main exposing (..)

import Browser
import Calculation exposing (calculateAusgleichsanspruch)
import Elternteil exposing (addAbzugsVorlage, addPosten, calculateDurchschnittseinkommen, removePosten, toggleSelbstbehaltOption, updatePauschaleInAbzuege, updatePosten, updateSelbstbehalt)
import File
import File.Select as Select
import Html exposing (a, div, i, section, text)
import Html.Attributes exposing (class, style, value)
import ImportExport exposing (decodeQRCodeData, encodeErgebnis, encodeModeltoQRCode, getQRCodeUrl)
import Json.Decode as Decode
import Json.Encode as Encode
import Kind exposing (addBedarf, keineHaftungswahl, leeresKind, maxKinder, removeAt, removeBedarf, updateAt, updateBedarf, updateKind)
import Task
import Types
    exposing
        ( AktionBedarf(..)
        , AktionCameraScanner(..)
        , AktionExport(..)
        , AktionImportFile(..)
        , AktionPosten(..)
        , AktionToggleViewComponent(..)
        , AktionUpdate(..)
        , AktionUpdateElternDaten(..)
        , AktionUpdateKind(..)
        , Elternteil
        , FileType(..)
        , HaftungsbetragQuelle(..)
        , Haftungswahl
        , Kind
        , KindErgebnis
        , Model
        , MonthYear
        , Msg(..)
        , Person(..)
        , Selbstbehalt(..)
        , StringFieldType
        , Tab(..)
        , ZusatzbedarfTyp
        )
import Utils.Format exposing (formatEuroRounded)
import Utils.Validation exposing (areInputsValid, inputAgeOrBirthdayToAge)
import View.Components exposing (cameraScanner, importFileSection, showErgebnis, ueberUnsSection)
import View.Layout exposing (viewFooter, viewForm, viewHeader)


init : () -> ( Model, Cmd msg )
init _ =
    ( { monat = "Januar" -- FALLBACK
      , jahr = "2026" -- FALLBACK
      , kinder = [ leeresKind ]
      , aktivesKind = 0
      , vater =
            { haupttaetigkeit = ""
            , weitereEinkuenfte = [ { kosten = "", bezeichnung = " " } ]

            -- " " fix that "" is being ignored as empty input by browser
            , abzugsposten = [ { kosten = "", bezeichnung = "" } ]
            , selbstbehalt = Angemessen "1750"
            , showSelbstbehaltOptions = False
            , einkommenZumDurchschnittsberechnung = [ { kosten = "", bezeichnung = "" } ]
            }
      , mutter =
            { haupttaetigkeit = ""
            , weitereEinkuenfte = [ { kosten = "", bezeichnung = " " } ]
            , abzugsposten = [ { kosten = "", bezeichnung = "" } ]
            , selbstbehalt = Angemessen "1750"
            , showSelbstbehaltOptions = False
            , einkommenZumDurchschnittsberechnung = [ { kosten = "", bezeichnung = "" } ]
            }
      , freitext = ""
      , error = Nothing
      , showErgebnis = False
      , qrResult = Nothing
      , qrIsProcessing = False
      , showCameraScanner = False
      , activeTab = Left
      , showUeberUns = False
      , modalExportOpen = False
      , durchschnittseinkommen = False
      }
    , getMonthandYear ()
      -- Auto-update current month and year to model
    )


resetHaftungswerte : Model -> Model
resetHaftungswerte model =
    { model | kinder = List.map (\kind -> { kind | haftung = keineHaftungswahl }) model.kinder }


update : Msg -> Model -> ( Model, Cmd Msg )
update msg model =
    case msg of
        UpdateHaftungsbetragInput index person inputValue ->
            ( mitHaftung index
                (\h ->
                    case person of
                        Vater ->
                            { h | vaterInput = inputValue }

                        Mutter ->
                            { h | mutterInput = inputValue }
                )
                model
            , Cmd.none
            )

        ApplyHaftungsbetraege index vater mutter ->
            ( mitHaftung index
                (\h -> { h | vaterUebernommen = vater, mutterUebernommen = mutter, quelle = Just Individuell })
                model
            , Cmd.none
            )

        ApplyHaftungsbetrag index person wert ->
            ( mitHaftung index
                (\h ->
                    case person of
                        Vater ->
                            { h | vaterUebernommen = Just wert, quelle = Just Vorschlag }

                        Mutter ->
                            { h | mutterUebernommen = Just wert, quelle = Just Vorschlag }
                )
                model
            , Cmd.none
            )

        ToggleVorschlagHft index ->
            ( mitHaftung index (\h -> { h | formularOffen = not h.formularOffen }) model, Cmd.none )

        AddKind ->
            if List.length model.kinder < maxKinder then
                let
                    -- Das Kindergeld geht meist für alle Kinder an denselben Elternteil
                    empfaenger =
                        List.reverse model.kinder
                            |> List.head
                            |> Maybe.map .kindergeldEmpfaenger
                            |> Maybe.withDefault Mutter
                in
                ( { model
                    | kinder = model.kinder ++ [ { leeresKind | kindergeldEmpfaenger = empfaenger } ]
                    , aktivesKind = List.length model.kinder
                    , showErgebnis = False
                    , error = Nothing
                  }
                , Cmd.none
                )

            else
                ( model, Cmd.none )

        RemoveKind index ->
            if List.length model.kinder > 1 then
                ( { model
                    | kinder = removeAt index model.kinder
                    , aktivesKind = max 0 (index - 1)
                    , showErgebnis = False
                    , error = Nothing
                  }
                , Cmd.none
                )

            else
                ( model, Cmd.none )

        SelectKind index ->
            ( { model | aktivesKind = index }, Cmd.none )
        Update a ->
            case a of
                UpdateMonat val ->
                    ( { model | showErgebnis = False, monat = val, kinder = List.map (recalculateKindAlter val model.jahr) model.kinder }, Cmd.none )

                UpdateJahr val ->
                    let
                        updatedSelbstbehaltVater =
                            updateSelbstbehalt model.vater.selbstbehalt val

                        updatedVater =
                            updateElternDaten model.vater model.vater.haupttaetigkeit model.vater.weitereEinkuenfte model.vater.abzugsposten updatedSelbstbehaltVater

                        updatedSelbstbehaltMutter =
                            updateSelbstbehalt model.mutter.selbstbehalt val

                        updatedMutter =
                            updateElternDaten model.mutter model.mutter.haupttaetigkeit model.mutter.weitereEinkuenfte model.mutter.abzugsposten updatedSelbstbehaltMutter

                        showTabelle =
                            False
                    in
                    ( { model | jahr = val, vater = updatedVater, mutter = updatedMutter, kinder = List.map (recalculateKindAlter model.monat val) model.kinder, showErgebnis = showTabelle }, Cmd.none )

                UpdateFreitext val ->
                    ( { model | showErgebnis = False, freitext = val }, Cmd.none )

                GetMonthYear val ->
                    let
                        neuesJahr =
                            if List.member val.year [ "2023", "2024", "2025", "2026" ] then
                                val.year

                            else
                                "2026"

                        neuerMonat =
                            if
                                List.member val.month
                                    [ "Januar"
                                    , "Februar"
                                    , "März"
                                    , "April"
                                    , "Mai"
                                    , "Juni"
                                    , "Juli"
                                    , "August"
                                    , "September"
                                    , "Oktober"
                                    , "November"
                                    , "Dezember"
                                    ]
                            then
                                val.month

                            else
                                model.monat

                        vater =
                            model.vater

                        mutter =
                            model.mutter
                    in
                    ( { model
                        | monat = neuerMonat
                        , jahr = neuesJahr
                        , vater = { vater | selbstbehalt = updateSelbstbehalt vater.selbstbehalt neuesJahr }
                        , mutter = { mutter | selbstbehalt = updateSelbstbehalt mutter.selbstbehalt neuesJahr }
                        , kinder = List.map (recalculateKindAlter neuerMonat neuesJahr) model.kinder
                      }
                    , Cmd.none
                    )

        UpdateKindDaten index a ->
            let
                -- Änderung am Kind, die das angezeigte Ergebnis ungültig macht
                neu aendern =
                    ( updateKind index aendern { model | showErgebnis = False }, Cmd.none )
            in
            case a of
                UpdateAlter alterInput ->
                    neu (\kind -> recalculateKindAlter model.monat model.jahr { kind | alterInput = alterInput })

                AddEinkuenfte ->
                    neu
                        (\kind ->
                            if List.length kind.einkuenfte < 5 then
                                { kind | einkuenfte = kind.einkuenfte ++ [ leererPosten ] }

                            else
                                kind
                        )

                RemoveEinkuenfte posten ->
                    neu (\kind -> { kind | einkuenfte = removeAt posten kind.einkuenfte })

                UpdateEinkuenfte posten field ->
                    neu (\kind -> { kind | einkuenfte = updateAt posten (always field) kind.einkuenfte })

                ChangeBedarf action ->
                    ( updateKind index
                        (case action of
                            AddBedarf typ ->
                                addBedarf typ

                            RemoveBedarf typ posten ->
                                removeBedarf typ posten

                            UpdateBedarf typ posten field ->
                                updateBedarf typ posten field
                        )
                        model
                    , Cmd.none
                    )

                UpdateRegelbedarf val ->
                    neu (\kind -> { kind | regelbedarf = val })

                UpdateKindergeldEmpfaenger person ->
                    neu (\kind -> { kind | kindergeldEmpfaenger = person })

                ToggleCustomRegelbedarf ->
                    neu (\kind -> { kind | customRegelbedarf = not kind.customRegelbedarf })

                TogglePrivilegiert ->
                    neu (\kind -> { kind | privilegiert = not kind.privilegiert })
        UpdateElternDaten person aktion ->
            case ( person, aktion ) of
                ( Vater, UpdateHaupttaetigkeit haupttaetigkeit ) ->
                    let
                        updatedVater =
                            updateElternDaten model.vater haupttaetigkeit model.vater.weitereEinkuenfte model.vater.abzugsposten model.vater.selbstbehalt
                    in
                    ( { model | showErgebnis = False, vater = updatedVater }, Cmd.none )

                ( Mutter, UpdateHaupttaetigkeit haupttaetigkeit ) ->
                    let
                        updatedMutter =
                            updateElternDaten model.mutter haupttaetigkeit model.mutter.weitereEinkuenfte model.mutter.abzugsposten model.mutter.selbstbehalt
                    in
                    ( { model | showErgebnis = False, mutter = updatedMutter }, Cmd.none )

                ( Vater, UpdateSelbstbehalt selb ) ->
                    let
                        updatedVater =
                            updateElternDaten model.vater model.vater.haupttaetigkeit model.vater.weitereEinkuenfte model.vater.abzugsposten (updateSelbstbehalt selb model.jahr)
                    in
                    ( { model | showErgebnis = False, vater = updatedVater }, Cmd.none )

                ( Mutter, UpdateSelbstbehalt selb ) ->
                    let
                        updatedMutter =
                            updateElternDaten model.mutter model.mutter.haupttaetigkeit model.mutter.weitereEinkuenfte model.mutter.abzugsposten (updateSelbstbehalt selb model.jahr)
                    in
                    ( { model | showErgebnis = False, mutter = updatedMutter }, Cmd.none )

                ( Vater, ApplyDurchschnittseinkommen ) ->
                    case calculateDurchschnittseinkommen model.vater.einkommenZumDurchschnittsberechnung of
                        Just durchschnitt ->
                            let
                                updatedVater =
                                    updateElternDaten model.vater (formatEuroRounded durchschnitt) model.vater.weitereEinkuenfte model.vater.abzugsposten model.vater.selbstbehalt
                            in
                            ( { model | showErgebnis = False, vater = updatedVater }, Cmd.none )

                        Nothing ->
                            ( model, Cmd.none )

                ( Mutter, ApplyDurchschnittseinkommen ) ->
                    case calculateDurchschnittseinkommen model.mutter.einkommenZumDurchschnittsberechnung of
                        Just durchschnitt ->
                            let
                                updatedMutter =
                                    updateElternDaten model.mutter (formatEuroRounded durchschnitt) model.mutter.weitereEinkuenfte model.mutter.abzugsposten model.mutter.selbstbehalt
                            in
                            ( { model | showErgebnis = False, mutter = updatedMutter }, Cmd.none )

                        Nothing ->
                            ( model, Cmd.none )

                ( Vater, ChangePosten a ) ->
                    case a of
                        AddPosten postenType ->
                            ( addPosten Vater postenType model, Cmd.none )

                        RemovePosten postenType index ->
                            ( removePosten Vater postenType index model, Cmd.none )

                        UpdatePosten postenType index field ->
                            ( updatePosten Vater postenType index field model, Cmd.none )

                        AddAbzugsVorlage bezeichnung kosten ->
                            ( addAbzugsVorlage Vater bezeichnung kosten model, Cmd.none )

                ( Mutter, ChangePosten a ) ->
                    case a of
                        AddPosten postenType ->
                            ( addPosten Mutter postenType model, Cmd.none )

                        UpdatePosten postenType index field ->
                            ( updatePosten Mutter postenType index field model, Cmd.none )

                        AddAbzugsVorlage bezeichnung kosten ->
                            ( addAbzugsVorlage Mutter bezeichnung kosten model, Cmd.none )

                        RemovePosten postenType index ->
                            ( removePosten Mutter postenType index model, Cmd.none )

        ImportFile a ->
            case a of
                OpenFile fileType ->
                    case fileType of
                        ImageFile ->
                            ( model, Select.file [ "image/*" ] (ImportFile << OnFileSelected ImageFile) )

                        JsonFile ->
                            ( model, Select.file [ "application/json" ] (ImportFile << OnFileSelected JsonFile) )

                OnFileSelected fileType file ->
                    case fileType of
                        ImageFile ->
                            ( model, Task.perform (ImportFile << OnFileRead) (File.toUrl file) )

                        JsonFile ->
                            ( model, Task.perform (ImportFile << QRDecoded) (File.toString file) )

                OnFileRead imageDataUrl ->
                    ( model, sendImageForQRDecode imageDataUrl )

                -- Decode and Update Model
                QRDecoded result ->
                    case Decode.decodeString decodeQRCodeData result of
                        Ok decodedData ->
                            ( { model
                                | qrResult = Just result
                                , qrIsProcessing = False
                                , error = Nothing
                                , monat = decodedData.monat
                                , jahr = decodedData.jahr
                                , kinder = List.map aktualisiereKind decodedData.kinder
                                , aktivesKind = 0
                                , vater = aktualisierePauschale decodedData.vater
                                , mutter = aktualisierePauschale decodedData.mutter
                                , freitext = decodedData.freitext
                                , showCameraScanner = False
                                , showErgebnis = False
                                , durchschnittseinkommen = False
                              }
                            , stopCameraScanner ()
                            )

                        Err err ->
                            ( { model
                                | error = Just ("Error decoding QR code: " ++ Debug.toString err)
                                , qrIsProcessing = False
                                , qrResult = Nothing
                              }
                            , Cmd.none
                            )

                QRError errorMsg ->
                    ( { model
                        | error = Just errorMsg
                        , qrIsProcessing = False
                        , qrResult = Nothing
                        , showCameraScanner = False
                      }
                    , Cmd.none
                    )

        CameraScanner a ->
            case a of
                OpenCameraContainer ->
                    ( { model | showCameraScanner = True, error = Nothing, qrIsProcessing = True }
                    , startCameraScanner ()
                    )

                StopCameraScanner ->
                    ( { model | showCameraScanner = False, qrIsProcessing = False }
                    , stopCameraScanner ()
                    )

                CameraScannerStarted isStarted ->
                    ( { model | showCameraScanner = isStarted, qrIsProcessing = False }
                    , Cmd.none
                    )

        ToggleView a ->
            case a of
                ViewErgebnis ->
                    let
                        neuesBerechnungsModel =
                            resetHaftungswerte model

                        ergebnis =
                            calculateAusgleichsanspruch neuesBerechnungsModel

                        -- Erstes Kind, für das die Tabelle keinen Regelbedarf kennt
                        ohneRegelbedarf =
                            ergebnis.kinder
                                |> List.indexedMap Tuple.pair
                                |> List.filter (\( _, kind ) -> kind.regelbedarf == Nothing)
                                |> List.head
                                |> Maybe.map Tuple.first
                    in
                    if not (areInputsValid neuesBerechnungsModel) then
                        ( { neuesBerechnungsModel
                            | error = Just "Bitte tragen Sie im Reiter „Vater“ oder „Mutter“ mindestens ein Einkommen ein und füllen Sie im Reiter „Kind“ für jedes Kind das Alter aus. Falls Felder rot markiert sind, korrigieren Sie bitte diese."
                            , showErgebnis = False
                          }
                        , Cmd.none
                        )

                    else
                        case ohneRegelbedarf of
                            Just index ->
                                ( { neuesBerechnungsModel
                                    | error = Just ("Das Einkommen ist höher als die Werte, die der Rechner kennt. Bitte öffnen Sie den Reiter „Kind“ und tragen Sie bei Kind " ++ String.fromInt (index + 1) ++ " unter „Stattdessen einen individuellen Regelbedarf festsetzen“ einen Betrag ein.")
                                    , aktivesKind = index
                                    , showErgebnis = False
                                  }
                                , Cmd.none
                                )

                            Nothing ->
                                ( { neuesBerechnungsModel
                                    | kinder = List.map2 merkeSpiegel neuesBerechnungsModel.kinder ergebnis.kinder
                                    , error = Nothing
                                    , showErgebnis = True
                                  }
                                , Cmd.none
                                )
                ToggleSelbstbehaltOptions person ->
                    case person of
                        Vater ->
                            let
                                updatedVater =
                                    toggleSelbstbehaltOption model.vater
                            in
                            ( { model | vater = updatedVater }, Cmd.none )

                        Mutter ->
                            let
                                updatedMutter =
                                    toggleSelbstbehaltOption model.mutter
                            in
                            ( { model | mutter = updatedMutter }, Cmd.none )

                ToggleUeberUns ->
                    ( { model | showUeberUns = not model.showUeberUns }, Cmd.none )

                ToggleSaveModal ->
                    { model | modalExportOpen = not model.modalExportOpen }
                        |> (\m -> ( m, Cmd.none ))

                Select tab ->
                    ( { model | activeTab = tab }, Cmd.none )

                ToggleDurchschnittseinkommen ->
                    let
                        neuesDurchschnitt =
                            not model.durchschnittseinkommen

                        leereWeitereEinkuenfte =
                            [ { kosten = "", bezeichnung = " " } ]

                        vater =
                            model.vater

                        mutter =
                            model.mutter
                    in
                    ( { model
                        | durchschnittseinkommen = neuesDurchschnitt
                        , showErgebnis = False
                        , vater =
                            if neuesDurchschnitt then
                                { vater
                                    | weitereEinkuenfte = leereWeitereEinkuenfte
                                    , abzugsposten = updatePauschaleInAbzuege vater.haupttaetigkeit leereWeitereEinkuenfte vater.abzugsposten
                                }

                            else
                                vater
                        , mutter =
                            if neuesDurchschnitt then
                                { mutter
                                    | weitereEinkuenfte = leereWeitereEinkuenfte
                                    , abzugsposten = updatePauschaleInAbzuege mutter.haupttaetigkeit leereWeitereEinkuenfte mutter.abzugsposten
                                }

                            else
                                mutter
                      }
                    , Cmd.none
                    )

        Export a ->
            case a of
                ExportPdf ->
                    ( model, generatePdf (encodeErgebnis model) )

                CopyJsonToClipboard ->
                    let
                        jsonString =
                            encodeModeltoQRCode model
                    in
                    ( model, copyToClipboard jsonString )

                DownloadJson ->
                    ( model, downloadFile { name = "Ausgleichsanspruch.json", content = encodeModeltoQRCode model, mimeType = "application/json" } )

                DownloadQrCode ->
                    -- base64-encoded PNG string
                    case getQRCodeUrl (encodeModeltoQRCode model) of
                        Just pngData ->
                            ( model
                            , downloadFile
                                { name = "Ausgleichsanspruch.png"
                                , content = pngData
                                , mimeType = "image/png"
                                }
                            )

                        Nothing ->
                            ( { model | error = Just "Die Eingaben sind für einen QR-Code zu groß. Bitte nutzen Sie „Als Datei speichern“." }, Cmd.none )
        OpenSkriptPdf ->
            ( model, openPdfBlob "Skript_ASGLA.pdf" )

        EditSelbstbehalt person ->
            let
                zielTab =
                    case person of
                        Vater ->
                            Left

                        Mutter ->
                            Middle

                elementId =
                    case person of
                        Vater ->
                            "selbstbehalt-vater"

                        Mutter ->
                            "selbstbehalt-mutter"

                vater =
                    model.vater

                mutter =
                    model.mutter

                aktualisierterVater =
                    if person == Vater then
                        { vater | showSelbstbehaltOptions = True }

                    else
                        vater

                aktualisierteMutter =
                    if person == Mutter then
                        { mutter | showSelbstbehaltOptions = True }

                    else
                        mutter
            in
            ( { model
                | activeTab = zielTab
                , vater = aktualisierterVater
                , mutter = aktualisierteMutter
              }
            , scrollToElement elementId
            )


leererPosten : StringFieldType
leererPosten =
    { kosten = "", bezeichnung = "" }


leererZusatzbedarf : ZusatzbedarfTyp
leererZusatzbedarf =
    { kosten = "", bezeichnung = "", bezahltVon = Nothing }


mitMindestensEinemPosten : List StringFieldType -> List StringFieldType
mitMindestensEinemPosten posten =
    if List.isEmpty posten then
        [ leererPosten ]

    else
        posten


mitMindestensEinemZusatzbedarf : List ZusatzbedarfTyp -> List ZusatzbedarfTyp
mitMindestensEinemZusatzbedarf posten =
    if List.isEmpty posten then
        [ leererZusatzbedarf ]

    else
        posten


{-| Importierte Daten enthalten ggf. leere Listen. Damit die Formulare weiterhin
Eingabezeilen und einen Hinzufügen-Button zeigen, wird mindestens eine leere Zeile ergänzt.
-}
aktualisiereKind : Kind -> Kind
aktualisiereKind kind =
    { kind
        | mehrbedarf = mitMindestensEinemZusatzbedarf kind.mehrbedarf
        , sonderbedarf = mitMindestensEinemZusatzbedarf kind.sonderbedarf
        , erbrachteLeistungen = mitMindestensEinemZusatzbedarf kind.erbrachteLeistungen
        , einkuenfte = mitMindestensEinemPosten kind.einkuenfte
    }


{-| Hält importierte Daten konsistent zur aktuellen Pauschalen-Berechnung.
-}
aktualisierePauschale : Elternteil -> Elternteil
aktualisierePauschale person =
    let
        abzugsposten =
            mitMindestensEinemPosten person.abzugsposten

        weitereEinkuenfte =
            if List.isEmpty person.weitereEinkuenfte then
                [ { kosten = "", bezeichnung = " " } ]

            else
                person.weitereEinkuenfte
    in
    { person
        | weitereEinkuenfte = weitereEinkuenfte
        , abzugsposten = updatePauschaleInAbzuege person.haupttaetigkeit weitereEinkuenfte abzugsposten
        , einkommenZumDurchschnittsberechnung = mitMindestensEinemPosten person.einkommenZumDurchschnittsberechnung
    }


updateElternDaten : Elternteil -> String -> List StringFieldType -> List StringFieldType -> Selbstbehalt -> Elternteil
updateElternDaten model haupttaetigkeit weitereEinkuenfte abzugsposten selbstbehalt =
    { model
        | haupttaetigkeit = haupttaetigkeit
        , weitereEinkuenfte = weitereEinkuenfte
        , abzugsposten = updatePauschaleInAbzuege haupttaetigkeit weitereEinkuenfte abzugsposten
        , selbstbehalt = selbstbehalt
    }


recalculateKindAlter : String -> String -> Kind -> Kind
recalculateKindAlter monat jahr kind =
    { kind
        | alter =
            inputAgeOrBirthdayToAge monat jahr kind.alterInput
                |> Maybe.withDefault kind.alter
    }


{-| Merkt sich die zuerst berechneten Haftungsbeträge für den Begrenzungs-Vorschlag.
-}
merkeSpiegel : Kind -> KindErgebnis -> Kind
merkeSpiegel kind ergebnis =
    let
        haftung =
            kind.haftung
    in
    { kind
        | haftung =
            { haftung
                | vaterSpiegel = Just ergebnis.haftungsbetragVater
                , mutterSpiegel = Just ergebnis.haftungsbetragMutter
            }
    }


mitHaftung : Int -> (Haftungswahl -> Haftungswahl) -> Model -> Model
mitHaftung index aendern =
    updateKind index (\kind -> { kind | haftung = aendern kind.haftung })


monthYearDecoder : Decode.Decoder MonthYear
monthYearDecoder =
    Decode.map2 MonthYear
        (Decode.field "month" Decode.string)
        (Decode.field "year" Decode.string)


view : Model -> Browser.Document Msg
view model =
    { title = "ASGLA-Rechner"
    , body =
        [ section [ class "section asgla-page" ]
            [ div [ class "container asgla-container" ]
                [ div [ class "box asgla-shell" ]
                    [ viewHeader
                    , ueberUnsSection model
                    , importFileSection model
                    , viewForm model
                    , if model.showErgebnis then
                        div [ class "box asgla-result" ] [ showErgebnis model ]

                      else
                        text ""
                    ]
                ]
            ]
        , cameraScanner model
        , viewFooter
        ]
    }



-- SUBSCRIPTIONS


main : Program () Model Msg
main =
    Browser.document
        { init = init
        , view = view
        , update = update
        , subscriptions = subscriptions
        }



-- Subscriptions to listen for incoming port messages


subscriptions : Model -> Sub Msg
subscriptions _ =
    Sub.batch
        [ qrDecoded (ImportFile << QRDecoded)
        , qrError (ImportFile << QRError)
        , cameraScannerStarted (CameraScanner << CameraScannerStarted)
        , receiveMonthandYear
            (\value ->
                case Decode.decodeValue monthYearDecoder value of
                    Ok result ->
                        Update (GetMonthYear result)

                    Err _ ->
                        Update (GetMonthYear { month = "", year = "" })
            )
        ]



-- Outgoing Ports


port getMonthandYear : () -> Cmd msg


port generatePdf : Encode.Value -> Cmd msg


port startCameraScanner : () -> Cmd msg


port stopCameraScanner : () -> Cmd msg

port sendImageForQRDecode : String -> Cmd msg

port scrollToElement : String -> Cmd msg


port downloadFile : { name : String, content : String, mimeType : String } -> Cmd msg


port copyToClipboard : String -> Cmd msg


port openPdfBlob : String -> Cmd msg



-- Incoming Ports


port receiveMonthandYear : (Decode.Value -> msg) -> Sub msg


port qrDecoded :
    (String -> msg)
    -> Sub msg -- QR Code Results


port qrError : (String -> msg) -> Sub msg


port cameraScannerStarted :
    (Bool -> msg)
    -> Sub msg -- Camera Status
