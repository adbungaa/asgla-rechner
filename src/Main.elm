port module Main exposing (..)

import Browser
import Calculation exposing (calculateAusgleichsanspruch)
import Constants exposing (getRegelbedarf)
import Elternteil exposing (addAbzugsVorlage, addPosten, calculateDurchschnittseinkommen, calculateGesamtEinkommen, removePosten, toggleSelbstbehaltOption, updatePauschaleInAbzuege, updatePosten, updateSelbstbehalt)
import File
import File.Select as Select
import Html exposing (a, div, i, section, text)
import Html.Attributes exposing (class, style, value)
import ImportExport exposing (decodeQRCodeData, encodeErgebnis, encodeModeltoQRCode, getQRCodeUrl)
import Json.Decode as Decode
import Json.Encode as Encode
import Kind exposing (addBedarf, removeAt, removeBedarf, updateBedarf)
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
        , Kind
        , Model
        , MonthYear
        , Msg(..)
        , Person(..)
        , Selbstbehalt(..)
        , StringFieldType
        , Tab(..)
        , ZusatzbedarfTyp
        )
import Utils.Format exposing (formatEuroRounded, formatInputToFloat, stringToPerson)
import Utils.Validation exposing (areInputsValid, inputAgeOrBirthdayToAge)
import View.Components exposing (cameraScanner, importFileSection, showErgebnis, ueberUnsSection)
import View.Layout exposing (viewFooter, viewForm, viewHeader)


init : () -> ( Model, Cmd msg )
init _ =
    ( { monat = "Januar" -- FALLBACK
      , jahr = "2026" -- FALLBACK
      , kind =
            { alter = 0
            , alterInput = ""
            , mehrbedarf = [ { kosten = "", bezeichnung = "", bezahltVon = Nothing } ]
            , sonderbedarf = [ { kosten = "", bezeichnung = "", bezahltVon = Nothing } ]
            , einkuenfte = [ { kosten = "", bezeichnung = "" } ]
            , regelbedarf = ""
            , erbrachteLeistungen = [ { kosten = "", bezeichnung = "", bezahltVon = Nothing } ]
            }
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
      , kindergeldEmpfaenger = Mutter
      , freitext = ""
      , error = Nothing
      , showErgebnis = False
      , qrResult = Nothing
      , qrIsProcessing = False
      , showCameraScanner = False
      , activeTab = Left
      , showUeberUns = False
      , modalExportOpen = False
      , customRegelbedarf = False
      , durchschnittseinkommen = False
      , vorschlagHft = False
      , haftungsbetragQuelle = Nothing
      , haftungsbetragVaterInput = ""
      , haftungsbetragMutterInput = ""
      , haftungsbetragVaterUebernommen = Nothing
      , haftungsbetragMutterUebernommen = Nothing
      , haftungsbetragVaterSpiegel = Nothing
      , haftungsbetragMutterSpiegel = Nothing
      }
    , getMonthandYear ()
      -- Auto-update current month and year to model
    )


resetHaftungswerte : Model -> Model
resetHaftungswerte model =
    { model
        | haftungsbetragQuelle = Nothing
        , haftungsbetragVaterInput = ""
        , haftungsbetragMutterInput = ""
        , haftungsbetragVaterUebernommen = Nothing
        , haftungsbetragMutterUebernommen = Nothing
        , haftungsbetragVaterSpiegel = Nothing
        , haftungsbetragMutterSpiegel = Nothing
        , vorschlagHft = False
    }


update : Msg -> Model -> ( Model, Cmd Msg )
update msg model =
    case msg of
        UpdateHaftungsbetragInput person inputValue ->
            case person of
                Vater ->
                    ( { model | haftungsbetragVaterInput = inputValue }, Cmd.none )

                Mutter ->
                    ( { model | haftungsbetragMutterInput = inputValue }, Cmd.none )

        ApplyHaftungsbetraege vater mutter quelle ->
            let
                aktuell =
                    calculateAusgleichsanspruch model

                -- Wer den aktuellen Betrag behält, gilt nicht als neu festgesetzt (eine frühere Übernahme bleibt)
                uebernehmen neu jetzt bisher =
                    if round (neu * 100) == round (jetzt * 100) then
                        bisher

                    else
                        Just neu

                neuesModel =
                    { model
                        | haftungsbetragVaterUebernommen = uebernehmen vater aktuell.haftungsbetragVater model.haftungsbetragVaterUebernommen
                        , haftungsbetragMutterUebernommen = uebernehmen mutter aktuell.haftungsbetragMutter model.haftungsbetragMutterUebernommen
                    }
            in
            ( if neuesModel == model then
                model

              else
                { neuesModel | haftungsbetragQuelle = Just quelle }
            , Cmd.none
            )

        ApplyHaftungsbetrag person wert quelle ->
            case person of
                Vater ->
                    ( { model
                        | haftungsbetragVaterUebernommen = Just wert
                        , haftungsbetragQuelle = Just quelle
                      }
                    , Cmd.none
                    )

                Mutter ->
                    ( { model
                        | haftungsbetragMutterUebernommen = Just wert
                        , haftungsbetragQuelle = Just quelle
                      }
                    , Cmd.none
                    )

        ResetHaftungsbetrag person ->
            let
                ohne =
                    case person of
                        Vater ->
                            { model | haftungsbetragVaterUebernommen = Nothing }

                        Mutter ->
                            { model | haftungsbetragMutterUebernommen = Nothing }
            in
            ( if ohne.haftungsbetragVaterUebernommen == Nothing && ohne.haftungsbetragMutterUebernommen == Nothing then
                { ohne | haftungsbetragQuelle = Nothing }

              else
                ohne
            , Cmd.none
            )

        Update a ->
            case a of
                UpdateMonat val ->
                    ( { model | showErgebnis = False, monat = val, kind = recalculateKindAlter val model.jahr model.kind }, Cmd.none )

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
                    ( { model | jahr = val, vater = updatedVater, mutter = updatedMutter, kind = recalculateKindAlter model.monat val model.kind, showErgebnis = showTabelle }, Cmd.none )

                UpdateFreitext val ->
                    ( { model | showErgebnis = False, freitext = val }, Cmd.none )

                UpdateKindergeldEmpfaenger person ->
                    ( { model | showErgebnis = False, kindergeldEmpfaenger = person }, Cmd.none )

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
                        , kind = recalculateKindAlter neuerMonat neuesJahr model.kind
                      }
                    , Cmd.none
                    )

        UpdateKindDaten a ->
            let
                modelKind =
                    model.kind
            in
            case a of
                UpdateAlter alterInput ->
                    let
                        alter =
                            inputAgeOrBirthdayToAge model.monat model.jahr alterInput
                                |> Maybe.withDefault model.kind.alter

                        updatedKind =
                            updateKindDaten alter alterInput model.kind.mehrbedarf model.kind.sonderbedarf model.kind.regelbedarf model.kind
                    in
                    ( { model | showErgebnis = False, kind = updatedKind }, Cmd.none )

                AddEinkuenfte ->
                    if List.length model.kind.einkuenfte < 5 then
                        let
                            newList =
                                [ { kosten = "", bezeichnung = "" } ]

                            updatedKind =
                                { modelKind | einkuenfte = model.kind.einkuenfte ++ newList }
                        in
                        ( { model | showErgebnis = False, kind = updatedKind, error = Nothing }, Cmd.none )

                    else
                        ( { model | showErgebnis = False, error = Just "Zu viele Posten (Max. 5)" }, Cmd.none )

                RemoveEinkuenfte index ->
                    let
                        newList =
                            removeAt index model.kind.einkuenfte

                        updatedKind =
                            { modelKind | einkuenfte = newList }
                    in
                    ( { model | showErgebnis = False, kind = updatedKind, error = Nothing }, Cmd.none )

                UpdateEinkuenfte index field ->
                    let
                        updatedEinkuenfte =
                            List.indexedMap
                                (\i item ->
                                    if i == index then
                                        { item
                                            | kosten = field.kosten
                                            , bezeichnung = field.bezeichnung
                                        }

                                    else
                                        item
                                )
                                model.kind.einkuenfte

                        updatedKind =
                            { modelKind | einkuenfte = updatedEinkuenfte }
                    in
                    ( { model | showErgebnis = False, kind = updatedKind }, Cmd.none )

                ChangeBedarf action ->
                    case action of
                        AddBedarf typ ->
                            ( addBedarf typ model, Cmd.none )

                        RemoveBedarf typ index ->
                            ( removeBedarf typ index model, Cmd.none )

                        UpdateBedarf typ index field ->
                            ( updateBedarf typ index field model, Cmd.none )

                UpdateRegelbedarf val ->
                    let
                        updatedKind =
                            updateKindDaten model.kind.alter model.kind.alterInput model.kind.mehrbedarf model.kind.sonderbedarf val model.kind
                    in
                    ( { model | showErgebnis = False, kind = updatedKind }, Cmd.none )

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
                                , kind = aktualisiereKind decodedData.kind
                                , vater = aktualisierePauschale decodedData.vater
                                , mutter = aktualisierePauschale decodedData.mutter
                                , kindergeldEmpfaenger = stringToPerson decodedData.kindergeldEmpfaenger
                                , freitext = decodedData.freitext
                                , showCameraScanner = False
                                , showErgebnis = False
                                , customRegelbedarf = decodedData.customRegelbedarf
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
                    in
                    if not (areInputsValid neuesBerechnungsModel) then
                        ( { neuesBerechnungsModel
                            | error = Just "Bitte tragen Sie im Reiter „Vater“ oder „Mutter“ mindestens ein Einkommen ein und füllen Sie im Reiter „Kind“ das Alter aus. Falls Felder rot markiert sind, korrigieren Sie bitte diese."
                            , showErgebnis = False
                          }
                        , Cmd.none
                        )

                    else if neuesBerechnungsModel.customRegelbedarf then
                        let
                            ergebnisVorAenderung =
                                calculateAusgleichsanspruch neuesBerechnungsModel
                        in
                        ( { neuesBerechnungsModel
                            | haftungsbetragVaterSpiegel = Just ergebnisVorAenderung.haftungsbetragVater
                            , haftungsbetragMutterSpiegel = Just ergebnisVorAenderung.haftungsbetragMutter
                            , error = Nothing
                            , showErgebnis = True
                          }
                        , Cmd.none
                        )

                    else
                        let
                            regelbedarf =
                                getRegelbedarf neuesBerechnungsModel.jahr (calculateGesamtEinkommen neuesBerechnungsModel) neuesBerechnungsModel.kind.alter
                        in
                        case regelbedarf of
                            Nothing ->
                                ( { neuesBerechnungsModel | error = Just "Das Einkommen ist höher als die Werte, die der Rechner kennt. Bitte öffnen Sie den Reiter „Kind“ und tragen Sie dort unter „Stattdessen einen individuellen Regelbedarf festsetzen“ einen Betrag ein.", showErgebnis = False }, Cmd.none )

                            Just _ ->
                                let
                                    ergebnisVorAenderung =
                                        calculateAusgleichsanspruch neuesBerechnungsModel
                                in
                                ( { neuesBerechnungsModel
                                    | haftungsbetragVaterSpiegel = Just ergebnisVorAenderung.haftungsbetragVater
                                    , haftungsbetragMutterSpiegel = Just ergebnisVorAenderung.haftungsbetragMutter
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

                ToggleCustomRegelbedarf ->
                    ( { model | customRegelbedarf = not model.customRegelbedarf, showErgebnis = False }, Cmd.none )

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

                ToggleVorschlagHft ->
                    ( { model | vorschlagHft = not model.vorschlagHft }, Cmd.none )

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
                    let
                        pngData =
                            getQRCodeUrl (encodeModeltoQRCode model)

                        -- base64-encoded PNG string
                    in
                    ( model
                    , downloadFile
                        { name = "Ausgleichsanspruch.png"
                        , content = Maybe.withDefault "" pngData
                        , mimeType = "image/png"
                        }
                    )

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


updateKindDaten : Int -> String -> List ZusatzbedarfTyp -> List ZusatzbedarfTyp -> String -> Kind -> Kind
updateKindDaten alter alterInput mehrbedarf sonderbedarf regelbedarf kind =
    { kind
        | alter = alter
        , alterInput = alterInput
        , mehrbedarf = mehrbedarf
        , sonderbedarf = sonderbedarf
        , regelbedarf = regelbedarf
    }


recalculateKindAlter : String -> String -> Kind -> Kind
recalculateKindAlter monat jahr kind =
    { kind
        | alter =
            inputAgeOrBirthdayToAge monat jahr kind.alterInput
                |> Maybe.withDefault kind.alter
    }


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
