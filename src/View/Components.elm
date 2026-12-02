module View.Components exposing
    ( cameraScanner
    , importFileSection
    , moneyHelp
    , saveModal
    , showErgebnis
    , showTooltip
    , skriptLink
    , ueberUnsSection
    , viewCheckboxDurchschnittseinkommen
    , viewEntryActionButtons
    , viewMonth
    , viewYear
    )

import Html exposing (Html, a, button, details, div, h3, h4, header, i, input, label, li, option, p, section, select, span, strong, summary, text, textarea, ul)
import Html.Attributes exposing (attribute, checked, class, classList, disabled, for, href, id, placeholder, readonly, rows, selected, style, type_, value)
import Html.Events exposing (onClick, onInput)
import ImportExport exposing (createQRCodeImage, encodeModeltoQRCode)
import Types
    exposing
        ( AktionCameraScanner(..)
        , AktionExport(..)
        , AktionImportFile(..)
        , AktionToggleViewComponent(..)
        , AktionUpdate(..)
        , FileType(..)
        , HaftungsbetragQuelle(..)
        , Model
        , Msg(..)
        , Person(..)
        , Tab(..)
        )
import Rechenweg
import Utils.Format exposing (formatEuroRounded, formatInputToFloat, personToString)
import Utils.Validation exposing (validateMoney)
import View.Rechenweg exposing (personenText, viewMarken, viewSchritt)



-- Daten für Monat und Jahr Auswahl


monate : List String
monate =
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


jahre : List String
jahre =
    [ "2023", "2024", "2025", "2026" ]



-- Module View for reusable components


viewMonth : String -> Model -> Html Msg
viewMonth columnClass model =
    div [ class columnClass ]
        [ label [ class "label", for "monat" ]
            [ text "Monat"
            , span [ class "asgla-required", attribute "aria-hidden" "true" ] [ text " *" ]
            , span [ class "is-sr-only" ] [ text " (Pflichtfeld)" ]
            ]
        , div [ class "control" ]
            [ div [ class "select is-fullwidth" ]
                [ select
                    [ id "monat"
                    , onInput (Update << UpdateMonat)
                    , value model.monat
                    ]
                    (List.map (\m -> option [ value m, selected (m == model.monat) ] [ text m ]) monate)
                ]
            ]
        , p [ class "asgla-help" ]
            [ text "Der Monat, für den die Berechnung gelten soll." ]
        ]


viewYear : String -> Model -> Html Msg
viewYear columnClass model =
    div [ class columnClass ]
        [ label [ class "label", for "jahr" ]
            [ text "Jahr"
            , span [ class "asgla-required", attribute "aria-hidden" "true" ] [ text " *" ]
            , span [ class "is-sr-only" ] [ text " (Pflichtfeld)" ]
            ]
        , div [ class "control" ]
            [ div [ class "select is-fullwidth" ]
                [ select
                    [ id "jahr"
                    , onInput (Update << UpdateJahr)
                    , value model.jahr
                    ]
                    (List.map (\j -> option [ value j, selected (j == model.jahr) ] [ text j ]) jahre)
                ]
            ]
        , p [ class "asgla-help" ]
            [ text "Das Jahr, in dem die Berechnung gelten soll." ]
        ]


viewCheckboxDurchschnittseinkommen : Model -> Html Msg
viewCheckboxDurchschnittseinkommen model =
    div [ class "field asgla-checkbox-block" ]
        [ div [ class "control" ]
            [ label [ class "checkbox asgla-checkbox" ]
                [ input
                    [ type_ "checkbox"
                    , checked model.durchschnittseinkommen
                    , onClick (ToggleView ToggleDurchschnittseinkommen)
                    ]
                    []
                , span [ class "ml-2" ] [ text "Durchschnitt aus mehreren Monaten berechnen" ]
                ]
            , p [ class "asgla-help" ]
                [ text "Sie tragen dann bei den Einkünften mehrere Monate ein und der Rechner bildet den Durchschnitt." ]
            ]
        ]


skriptLink : String -> String -> Html msg
skriptLink anker label =
    a [ href "#", attribute "data-skript" anker, class "skript-link", attribute "title" "Im Skript nachlesen" ] [ text label ]


moneyHelp : String -> Html msg
moneyHelp value =
    case validateMoney value of
        Just message ->
            p [ class "help is-danger" ] [ text message ]

        Nothing ->
            text ""


showTooltip : String -> Html msg
showTooltip tooltipText =
    span
        [ class "tooltip-container"
        , attribute "tabindex" "0"
        , attribute "aria-label" "Hilfe anzeigen"
        ]
        [ i [ class "fas fa-question-circle", attribute "aria-hidden" "true" ] []
        , span [ class "tooltip-text" ]
            [ text tooltipText ]
        ]


ueberUnsSection : Model -> Html Msg
ueberUnsSection model =
    div [ class "card asgla-ueberuns" ]
        [ header [ class "card-header asgla-ueberuns-header" ]
            [ button
                [ class "asgla-ueberuns-toggle"
                , type_ "button"
                , attribute "aria-expanded" (if model.showUeberUns then "true" else "false")
                , onClick (ToggleView ToggleUeberUns)
                ]
                [ span [ class "asgla-ueberuns-title" ] [ text "Über uns" ]
                , span [ class "asgla-ueberuns-icon" ]
                    [ i
                        [ class
                            ("fas "
                                ++ (if model.showUeberUns then
                                        "fa-angle-up"

                                    else
                                        "fa-angle-down"
                                   )
                            )
                        , attribute "aria-hidden" "true"
                        ]
                        []
                    ]
                ]
            ]
        , if model.showUeberUns then
            ueberUns

          else
            text ""
        ]


ueberUns : Html msg
ueberUns =
    div [ class "content", style "padding" "1rem" ]
        [ h3 [ class "title is-4" ] [ text "ASGLA-Rechner – Zur Berechnung des Kindesunterhalts in Sachsen-Anhalt" ]
        , p []
            [ text "Wir entwickeln einen Rechner, der die Berechnung von Unterhaltsansprüchen für Kinder im Wechselmodell transparent und nachvollziehbar macht und gleichzeitig den Berechnungsaufwand erheblich reduziert." ]
        , p []
            [ text "Jährlich werden in Deutschland zahlreiche Unterhaltsberechnungen für das Wechselmodell erstellt, und fast jede davon ist eine Herausforderung. Warum? Weil die Berechnung nach den üblichen Berechnungsgrundlagen der Gerichte so komplex ist, dass selbst erfahrene Jurist:innen regelmäßig zum Taschenrechner greifen müssen." ]
        , p []
            [ text "Der digitale Rechner soll Eltern eine erste Einschätzung ihrer finanziellen Situation ermöglichen und Richter:innen sowie Jugendämtern helfen, Berechnungen einheitlich durchzuführen." ]
        , p []
            [ text "Eingaben können über das Menü „Eingabe zwischenspeichern“ als QR-Code oder als Datei gespeichert und später wieder importiert werden." ]
        , h3 [ class "title is-4 mt-5" ] [ text "Hintergrund" ]
        , p []
            [ text "Das Projekt wurde von Steuerrechtler:in Viselle Wöhlert initiiert, die im Januar 2025 einen ersten Python-Prototyp entwickelte." ]
        , p []
            [ text "Seit März 2025 wird sie dabei professionell unterstützt: Adelia Arvinta, Entwickler:in, übernimmt die moderne Webentwicklung in Elm und implementiert nutzerfreundliche Funktionen. Luis Bartsch, Student der Rechtswissenschaften an der Uni Halle und ehemalige wissenschaftliche Hilfskraft des JTC Legal Tech Labs, begleitet die rechtlichen Fragen und die Zusammenarbeit mit Praxispartner:innen." ]
        , h3 [ class "title is-4 mt-5" ] [ text "Aktueller Stand" ]
        , p []
            [ text "Der Rechner wird in enger Zusammenarbeit mit Jugendämtern, Richter:innen, Eltern sowie Fachanwält:innen für Familienrecht getestet und optimiert." ]
        , p []
            [ text "Der Rechner steht allen Interessierten kostenlos zur Verfügung. Wir freuen uns über Ihr Feedback und laden Sie ein, das Tool zu testen und bei der Weiterentwicklung mitzuwirken." ]
        , h3 [ class "title is-4 mt-5" ] [ text "Kontakt " ]
        , p [] [ text "Kontakt: legaltech@jtc.uni-halle.de" ]
        , p [] [ text "Martin-Luther-Universität Halle-Wittenberg" ]
        , p [] [ text "Juristische und Wirtschaftswissenschaftliche Fakultät" ]
        , p [] [ text "Adresse: Große Steinstraße 79/80, 06108 Halle (Saale)" ]

        -- , p [] [ text "E-Mail:\u{00A0}legaltech@jtc.uni-halle.de" ]
        , h3 [ class "title is-4 mt-5" ] [ text "Team" ]
        , ul []
            [ li [] [ text "Viselle Wöhlert" ]
            , li [] [ text "Adelia Arvinta" ]
            , li [] [ text "Luis Bartsch" ]
            , li [] [ text "in Zusammenarbeit mit dem JTC Halle" ]
            ]
        , p [ class "has-text-danger mt-5" ]
            [ text "Hinweis: Der Rechner ersetzt keine rechtliche Beratung und erhebt keinen Anspruch auf Vollständigkeit oder Richtigkeit im Einzelfall." ]
        ]



-- File Upload, QR-Code Scan und Textarea für JSON-String


importFileSection : Model -> Html Msg
importFileSection model =
    div [ class "asgla-import" ]
        [ div [ class "asgla-import-top" ]
            [ button
                [ class "button asgla-link-button"
                , type_ "button"
                , onClick OpenSkriptPdf
                ]
                [ span [ class "icon" ] [ i [ class "fas fa-book-open", attribute "aria-hidden" "true" ] [] ]
                , span [] [ text "Skript/Anleitung", span [ class "is-sr-only" ] [ text " (öffnet Seitenleiste)" ] ]
                ]
            , details [ class "asgla-import-details" ]
                [ summary [ class "asgla-import-summary" ]
                    [ span [ class "icon" ] [ i [ class "fas fa-file-import", attribute "aria-hidden" "true" ] [] ]
                    , span [] [ text "Gespeicherte Berechnung importieren" ]
                    ]
                ]
            ]
        , div [ class "asgla-import-collapse" ]
            [ div [ class "asgla-import-body" ]
                    [ p [ class "asgla-import-intro" ]
                        [ text "Haben Sie eine Berechnung früher gespeichert (als Datei, QR-Code oder Text)? Dann können Sie sie hier wieder laden, ohne alles neu einzutippen." ]
                    , div [ class "asgla-import-buttons" ]
                        [ button
                            [ class "button is-primary"
                            , type_ "button"
                            , onClick (ImportFile (OpenFile JsonFile))
                            ]
                            [ span [ class "icon" ] [ i [ class "fas fa-file-upload", attribute "aria-hidden" "true" ] [] ]
                            , span [] [ text "Gespeicherte Datei öffnen" ]
                            ]
                        , button
                            [ class "button is-primary"
                            , classList [ ( "is-loading", model.qrIsProcessing ) ]
                            , type_ "button"
                            , onClick (ImportFile (OpenFile ImageFile))
                            , disabled model.qrIsProcessing
                            ]
                            [ span [ class "icon" ] [ i [ class "fas fa-qrcode", attribute "aria-hidden" "true" ] [] ]
                            , span [] [ text "Foto/Bild vom QR-Code öffnen" ]
                            ]
                        , button
                            [ class "button is-primary"
                            , classList [ ( "is-loading", model.qrIsProcessing ) ]
                            , type_ "button"
                            , onClick (CameraScanner OpenCameraContainer)
                            , disabled model.qrIsProcessing
                            ]
                            [ span [ class "icon" ] [ i [ class "fas fa-camera", attribute "aria-hidden" "true" ] [] ]
                            , span [] [ text "QR-Code mit Kamera lesen" ]
                            ]
                        ]
                    , p [ class "asgla-help" ]
                        [ text "Die Datei oder den QR-Code erhalten Sie über „Eingabe zwischenspeichern“." ]
                    , label [ class "label", for "json-import" ] [ text "Gespeicherten Text hier einfügen (JSON-Format)" ]
                    , textarea
                        [ id "json-import"
                        , class "textarea"
                        , placeholder "Gespeicherten Text hier einfügen (JSON-Format)"
                        , rows 3
                        , onInput (\input -> ImportFile (QRDecoded input))
                        ]
                        []
                    ]
            ]
        , case model.qrResult of
            Just _ ->
                div [ class "notification is-success asgla-msg" ]
                    [ h4 [ class "title is-5" ] [ text "Datenimport erfolgreich!" ] ]

            Nothing ->
                text ""
        ]


-- Camera Scanner Modal Container


cameraScanner : Model -> Html Msg
cameraScanner model =
    if model.showCameraScanner then
        div [ class "modal is-active" ]
            [ div [ class "modal-background", onClick (CameraScanner StopCameraScanner) ] []
            , div [ class "modal-content" ]
                [ div [ class "box has-background-dark" ]
                    [ div [ class "has-text-centered mb-4" ]
                        [ p [ class "has-text-white" ]
                            [ text "QR-Code im Rahmen positionieren – automatischer Scan ..." ]
                        , p [ class "has-text-white" ]
                            [ text "Hinweis: Sollte der QR-Code Scan mit der Kamera nicht funktionieren, beachten Sie die Hilfestellung im Skript." ]
                        ]
                    , div
                        [ id "qr-camera-reader"
                        , class "has-background-black"
                        , style "width" "100%"
                        , style "max-width" "450px"
                        , style "min-height" "260px"
                        , style "margin" "0 auto"
                        ]
                        []
                    , div [ class "has-text-centered mt-4" ]
                        [ p [ class "has-text-warning has-text-weight-bold" ]
                            [ text
                                (if model.qrIsProcessing then
                                    "Kamera wird gestartet..."

                                 else
                                    "Kamera bereit"
                                )
                            ]
                        ]
                    ]
                ]
            , button
                [ class "modal-close is-large"
                , attribute "aria-label" "close"
                , onClick (CameraScanner StopCameraScanner)
                ]
                []
            ]

    else
        text ""



-- Eingabe Zwischenspeicher Modal


saveModal : Model -> Html Msg
saveModal model =
    div [ class "modal is-active" ]
        [ div [ class "modal-background", onClick (ToggleView ToggleSaveModal) ] []
        , div [ class "modal-card" ]
            [ header [ class "modal-card-head" ]
                [ p [ class "modal-card-title" ] [ text "Eingabe zwischenspeichern" ]
                , button [ class "delete", type_ "button", onClick (ToggleView ToggleSaveModal) ] []
                ]
            , section [ class "modal-card-body" ]
                [ p [ class "mb-4" ]
                    [ text "Speichern Sie Ihre Eingaben, um später weiterzuarbeiten. Sie können sie danach über „Gespeicherte Berechnung importieren“ wieder laden." ]
                , div [ class "field" ]
                    [ p [] [ text "QR Code:" ]
                    , showQRCode model
                    , button [ class "button is-small mr-2", type_ "button", onClick (Export DownloadQrCode) ] [ text "QR-Code als Bild speichern" ]
                    ]
                , div [ class "field", style "margin-top" "1rem" ]
                    [ details []
                        [ summary [ style "cursor" "pointer" ] [ text "Gespeicherten Text anzeigen (zum Kopieren)" ]
                        , textarea [ class "textarea is-family-monospace mt-2", readonly True, value (encodeModeltoQRCode model) ] []
                        , button [ class "button is-small mt-2", type_ "button", onClick (Export CopyJsonToClipboard) ] [ text "Text kopieren" ]
                        ]
                    ]
                , div [ class "field", style "margin-top" "1rem" ]
                    [ button [ class "button is-small", type_ "button", onClick (Export DownloadJson) ] [ text "Als Datei speichern" ]
                    ]
                ]
            ]
        ]


showQRCode : Model -> Html Msg
showQRCode model =
    div [ class "mt-4" ]
        [ createQRCodeImage (encodeModeltoQRCode model) ]



-- Ergebnis: Zahlungskarte und Rechenweg in vier Schritten (Inhalt aus Rechenweg.elm, gleiche Quelle wie das PDF)


showErgebnis : Model -> Html Msg
showErgebnis model =
    case Rechenweg.berechne model of
        Err fehler ->
            div [ class "notification is-danger is-light mt-5" ] [ text fehler ]

        Ok rw ->
            let
                betrag =
                    Rechenweg.eur0 rw.zahlbetrag

                detailsOffen =
                    not (List.isEmpty rw.marken) || model.haftungsbetragQuelle /= Nothing

                individuellesFormular schritt =
                    if schritt.nr == 3 && model.vorschlagHft then
                        [ div [ class "hhinweis-form" ] [ viewVorschlagHaftungsanteil model rw.vorschlagVater rw.vorschlagMutter ] ]

                    else
                        []

                prozent q =
                    formatEuroRounded (q * 100) ++ "\u{00A0}%"
            in
            div
                [ class "mt-5", style "margin" "1rem" ]
                [ div [ class "ergebnis-karte" ]
                    [ Html.h2 [ class "title is-4 ergebnis-titel" ] [ text "Wer zahlt an wen?" ]
                    , div [ class "ergebnis-flow" ]
                        [ viewErgebnisPerson "Zahlt" rw.zahler
                        , div [ class "ergebnis-mitte" ]
                            [ div [ class "chevron-wave", attribute "aria-hidden" "true" ]
                                [ i [ class "fas fa-chevron-right" ] []
                                , i [ class "fas fa-chevron-right" ] []
                                , i [ class "fas fa-chevron-right" ] []
                                ]
                            , p [ class "ergebnis-betrag" ] [ text betrag ]
                            , p [ class "ergebnis-betrag-label" ] [ text "Ausgleichszahlung pro Monat" ]
                            ]
                        , viewErgebnisPerson "Erhält" rw.empfaenger
                        ]
                    , p [ class "ergebnis-satz" ] (personenText rw.satz)
                    , p [ class "ergebnis-disclaimer" ] [ text "Der Rechner liefert eine Einschätzung und ersetzt keine rechtliche Beratung." ]
                    , viewMarken rw.marken
                    , div [ class "split-sektion" ]
                        [ div [ class "split-legende" ]
                            [ span []
                                [ strong [] (personenText "Haftungsanteil Vater: ")
                                , text (prozent rw.anteilVater)
                                , zusatzKachel
                                ]
                            , span []
                                [ strong [] (personenText "Haftungsanteil Mutter: ")
                                , text (prozent rw.anteilMutter)
                                , zusatzKachel
                                ]
                            ]
                        , div
                            [ class "split-bar"
                            , attribute "role" "img"
                            , attribute "aria-label"
                                ("Haftungsanteil Vater "
                                    ++ formatEuroRounded (rw.anteilVater * 100)
                                    ++ " Prozent, Mutter "
                                    ++ formatEuroRounded (rw.anteilMutter * 100)
                                    ++ " Prozent"
                                )
                            ]
                            [ div [ class "split-bar__vater", style "width" (String.fromFloat (rw.anteilVater * 100) ++ "%") ] []
                            , div [ class "split-bar__mutter", style "width" (String.fromFloat (rw.anteilMutter * 100) ++ "%") ] []
                            ]
                        , div [ class "split-meta" ]
                            [ span []
                                [ i [ class "fas fa-child mr-1", attribute "aria-hidden" "true" ] []
                                , text "Gesamtbedarf des Kindes: "
                                , strong [] [ text (formatEuroRounded rw.bedarf ++ "\u{00A0}€") ]
                                ]
                            , span [] [ text "Aufteilung nach bereinigtem Einkommen" ]
                            ]
                        ]
                    , div [ class "ergebnis-aktion" ]
                        [ button
                            [ class "button is-primary"
                            , type_ "button"
                            , onClick (Export ExportPdf)
                            ]
                            [ span [ class "icon" ] [ i [ class "fas fa-download", attribute "aria-hidden" "true" ] [] ]
                            , span [] [ text "PDF exportieren" ]
                            ]
                        ]
                    ]
                , details
                    (class "ergebnis-details"
                        :: (if detailsOffen then
                                [ attribute "open" "" ]

                            else
                                []
                           )
                    )
                    [ summary [ class "button is-primary is-outlined ergebnis-details-summary" ]
                        [ span [ class "icon" ] [ i [ class "fas fa-list-ol", attribute "aria-hidden" "true" ] [] ]
                        , span [] [ text "Rechenweg im Detail" ]
                        , span [ class "icon ergebnis-chevron" ]
                            [ i [ class "fas fa-chevron-down", attribute "aria-hidden" "true" ] [] ]
                        ]
                    , div [ class "ergebnis-details-inhalt rechenweg" ]
                        (Html.h2 [ class "title is-4 mb-2" ] [ text "Rechenweg" ]
                            :: p [ class "rw-legende" ]
                                [ text "Kürzel wie "
                                , span [ class "kuerzel" ] [ text "1b" ]
                                , text " zeigen, wo eine Zahl entsteht. Ein Klick auf ein Kürzel mit Pfeil springt dorthin."
                                ]
                            :: List.map (\schritt -> viewSchritt (individuellesFormular schritt) schritt) rw.schritte
                            ++ [ viewGlossar ]
                        )
                    ]
                , div [ class "title is-5 mt-5" ]
                    [ text "Erläuterungen und Anmerkungen:"
                    , p
                        [ class "is-size-6 mt-3"
                        , style "font-weight" "normal"
                        , style "white-space" "pre-wrap"
                        ]
                        [ text model.freitext ]
                    ]
                ]


viewGlossar : Html msg
viewGlossar =
    details [ class "ergebnis-glossar" ]
        [ summary [] [ text "Begriffe kurz erklärt" ]
        , Html.dl []
            [ Html.dt [] [ text "Ausgleichszahlung" ]
            , Html.dd [] [ text "Betrag, den ein Elternteil dem anderen monatlich zahlt, damit die Kosten des Kindes fair verteilt sind." ]
            , Html.dt [] [ text "Bedarf des Kindes" ]
            , Html.dd [] [ text "Die monatlichen Kosten des Kindes." ]
            , Html.dt [] [ skriptLink "sockelbetrag" "Selbstbehalt" ]
            , Html.dd [] [ text "Betrag, der einem Elternteil für den eigenen Lebensunterhalt bleibt." ]
            , Html.dt [] [ skriptLink "bereinigtes-einkommen" "Bereinigtes Einkommen" ]
            , Html.dd [] [ text "Einkommen nach Abzügen." ]
            , Html.dt [] [ skriptLink "haftungsanteile" "Haftungsanteil" ]
            , Html.dd [] [ text "Anteil an den Kosten des Kindes, den ein Elternteil nach seinem Einkommen trägt." ]
            , Html.dt [] [ skriptLink "kindergeldverrechnung" "Betreuungsanteil / Baranteil" ]
            , Html.dd [] [ text "Betreuungsanteil: der Anteil, den ein Elternteil durch Zeit mit dem Kind leistet. Baranteil: der Anteil, den er mit Geld leistet." ]
            , Html.dt [] [ skriptLink "kindergeldverrechnung" "Kindergeldverrechnung" ]
            , Html.dd [] [ text "Das Kindergeld wird zwischen den Eltern angerechnet, weil es nur an eine Person gezahlt wird." ]
            , Html.dt [] [ skriptLink "haftungsanteile" "Begrenzung" ]
            , Html.dd [] [ text "Der Anteil wird auf einen Höchstbetrag beschränkt." ]
            ]
        ]



viewErgebnisPerson : String -> Person -> Html msg
viewErgebnisPerson rolle person =
    let
        klasse =
            case person of
                Vater ->
                    "vater"

                Mutter ->
                    "mutter"
    in
    div [ class ("ergebnis-person ergebnis-person--" ++ klasse) ]
        [ p [ class "ergebnis-person-rolle" ] [ text rolle ]
        , span [ class "ergebnis-person-icon" ] [ i [ class "fas fa-user", attribute "aria-hidden" "true" ] [] ]
        , p [ class "ergebnis-person-name" ] [ text (personToString person) ]
        ]


zusatzKachel : Html msg
zusatzKachel =
    span [ style "display" "block", style "font-size" "0.8em", style "font-weight" "400" ]
        [ text "Anteil an den Kosten des Kindes" ]


viewErgebnisKachel : String -> List (Html msg) -> String -> Html msg
viewErgebnisKachel icon labelInhalt wert =
    div [ class "ergebnis-kachel" ]
        [ span [ class "ergebnis-kachel-icon" ] [ i [ class ("fas " ++ icon), attribute "aria-hidden" "true" ] [] ]
        , div []
            [ p [ class "ergebnis-kachel-label" ] labelInhalt
            , p [ class "ergebnis-kachel-wert" ] [ text wert ]
            ]
        ]


viewVorschlagHaftungsanteil : Model -> Float -> Float -> Html Msg
viewVorschlagHaftungsanteil model vorschlagVater vorschlagMutter =
    let
        vaterWert =
            formatInputToFloat model.haftungsbetragVaterInput
                |> Maybe.withDefault vorschlagVater

        mutterWert =
            formatInputToFloat model.haftungsbetragMutterInput
                |> Maybe.withDefault vorschlagMutter
    in
    div [ class "hhinweis-form-inner" ]
        [ p [ class "hhinweis-form-titel" ] [ text "Individuelle Haftungsanteile festsetzen" ]
        , div [ class "hhinweis-form-felder" ]
            [ div [ class "field" ]
                [ label [ class "label" ] [ text "Vater (€)" ]
                , input
                    [ class "input"
                    , type_ "text"
                    , attribute "aria-label" "Haftungsbetrag Vater in Euro"
                    , placeholder (formatEuroRounded vorschlagVater)
                    , value model.haftungsbetragVaterInput
                    , onInput (UpdateHaftungsbetragInput Vater)
                    ]
                    []
                ]
            , div [ class "field" ]
                [ label [ class "label" ] [ text "Mutter (€)" ]
                , input
                    [ class "input"
                    , type_ "text"
                    , attribute "aria-label" "Haftungsbetrag Mutter in Euro"
                    , placeholder (formatEuroRounded vorschlagMutter)
                    , value model.haftungsbetragMutterInput
                    , onInput (UpdateHaftungsbetragInput Mutter)
                    ]
                    []
                ]
            ]
        , button
            [ class "button is-primary hhinweis-form-button"
            , type_ "button"
            , onClick (ApplyHaftungsbetraege vaterWert mutterWert Individuell)
            ]
            [ text "Werte übernehmen" ]
        , p [ class "asgla-help" ] [ text "Bitte nutzen Sie diese Funktion nur, wenn bei Ihnen ein Sonderfall vorliegt." ]
        ]


viewEntryActionButtons : { isRemovable : Bool, isAtLimit : Bool, onRemove : msg, onAdd : msg } -> List (Html msg)
viewEntryActionButtons { isRemovable, isAtLimit, onRemove, onAdd } =
    [ div [ class "control entry-actions" ]
        [ if isRemovable then
            button
                [ class "button is-light entry-action entry-remove"
                , onClick onRemove
                , type_ "button"
                , attribute "aria-label" "Zeile entfernen"
                ]
                [ text "-" ]

          else
            text ""
        , button
            [ class "button is-primary entry-action entry-add"
            , type_ "button"
            , disabled isAtLimit
            , onClick onAdd
            , attribute "aria-label" "Zeile hinzufügen"
            ]
            [ text "+" ]
        ]
    ]
