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

import Calculation exposing (calculateAusgleichsanspruch)
import Constants exposing (getHoechstbetrag, getKindergeld)
import Html exposing (Html, a, br, button, details, div, h3, h4, header, hr, i, input, label, li, option, p, section, select, span, strong, summary, table, tbody, td, text, textarea, th, thead, tr, ul)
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
        , Ergebnis
        , FileType(..)
        , HaftungsbetragQuelle(..)
        , Kind
        , KindErgebnis
        , Model
        , Msg(..)
        , Person(..)
        , Selbstbehalt(..)
        , Tab(..)
        )
import Utils.Format exposing (formatEuroRounded, formatInputToFloat, personToString, renderSelbstbehaltBetrag)
import Utils.Validation exposing (validateMoney)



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



-- Ergebnis tabellarisch Zwischenschritte und Endergebnis


showErgebnis :
    Model
    -> Html Msg -- TABELLE
showErgebnis model =
    let
        ergebnis =
            calculateAusgleichsanspruch
                model

        renderPersonSection : String -> Person -> Html msg
        renderPersonSection title person =
            let
                modelPerson =
                    case person of
                        Vater ->
                            model.vater

                        Mutter ->
                            model.mutter

                weitereEinkuenfte =
                    case person of
                        Vater ->
                            ergebnis.weitereEinkuenfteVater

                        Mutter ->
                            ergebnis.weitereEinkuenfteMutter

                einkommen =
                    case person of
                        Vater ->
                            ergebnis.einkommenVater

                        Mutter ->
                            ergebnis.einkommenMutter

                gesamtAbzug =
                    case person of
                        Vater ->
                            ergebnis.gesamtAbzugVater

                        Mutter ->
                            ergebnis.gesamtAbzugMutter

                bereinigtesEinkommen =
                    case person of
                        Vater ->
                            ergebnis.bereinigtesEinkommenVater

                        Mutter ->
                            ergebnis.bereinigtesEinkommenMutter

                verteilbarerBetrag =
                    case person of
                        Vater ->
                            ergebnis.verteilbarerBetragVater

                        Mutter ->
                            ergebnis.verteilbarerBetragMutter

                textPerson =
                    case person of
                        Vater ->
                            "den Vater"

                        Mutter ->
                            "die Mutter"

                selbstbehaltText =
                    case modelPerson.selbstbehalt of
                        Angemessen _ ->
                            "angemessener Selbstbehalt"

                        NotwendigErwerbstaetig _ ->
                            "notwendiger Selbstbehalt (erwerbstätig)"

                        NotwendigNichtErwerbstaetig _ ->
                            "notwendiger Selbstbehalt (nicht erwerbstätig)"

                        Benutzerdefiniert _ ->
                            "benutzerdefinierter Selbstbehalt"

                selbstbehaltTextMitArtikel =
                    case modelPerson.selbstbehalt of
                        Angemessen _ ->
                            "angemessene Selbstbehalt"

                        NotwendigErwerbstaetig _ ->
                            "notwendige Selbstbehalt (erwerbstätig)"

                        NotwendigNichtErwerbstaetig _ ->
                            "notwendige Selbstbehalt (nicht erwerbstätig)"

                        Benutzerdefiniert _ ->
                            "benutzerdefinierte Selbstbehalt"
            in
            div []
                [ h3 [ class "title is-5" ] [ text title ]
                , table [ class "table is-striped is-bordered is-hoverable", style "width" "100%" ]
                    [ thead []
                        [ tabellenKopf "Bezeichnung" "Betrag"
                        ]
                    , tbody []
                        ([ row "Einkommen" (formatEuroRounded einkommen ++ "\u{00A0}€")
                         , row "\u{00A0}\u{00A0}Einkünfte aus Haupttätigkeit" (formatEuroRounded (Maybe.withDefault 0 (formatInputToFloat modelPerson.haupttaetigkeit)) ++ "\u{00A0}€")
                         , row "\u{00A0}\u{00A0}Weitere Einkünfte Gesamt" (formatEuroRounded weitereEinkuenfte ++ "\u{00A0}€")
                         ]
                            ++ (modelPerson.weitereEinkuenfte
                                    |> List.filter (\item -> not (String.isEmpty item.kosten) && item.kosten /= "0,00")
                                    |> List.map
                                        (\item ->
                                            row
                                                ("\u{00A0}\u{00A0}\u{00A0}\u{00A0}" ++ item.bezeichnung)
                                                (formatEuroRounded (Maybe.withDefault 0.0 (formatInputToFloat item.kosten)) ++ "\u{00A0}€")
                                        )
                               )
                            ++ (row "Abzug Gesamt" (formatEuroRounded gesamtAbzug ++ "\u{00A0}€")
                                    :: (modelPerson.abzugsposten
                                            |> List.filter (\item -> not (String.isEmpty item.kosten) && item.kosten /= "0,00")
                                            |> List.map
                                                (\item ->
                                                    row
                                                        ("\u{00A0}\u{00A0}Abzug " ++ item.bezeichnung)
                                                        (formatEuroRounded (Maybe.withDefault 0.0 (formatInputToFloat item.kosten)) ++ "\u{00A0}€")
                                                )
                                       )
                               )
                            ++ [ row "Bereinigtes Einkommen" (formatEuroRounded bereinigtesEinkommen ++ "\u{00A0}€")
                               , row ("Selbstbehalt (" ++ selbstbehaltText ++ ")") (formatEuroRounded (Maybe.withDefault 0.0 (formatInputToFloat (renderSelbstbehaltBetrag modelPerson.selbstbehalt))) ++ "\u{00A0}€")
                               , row "= verteilbarer Betrag " (formatEuroRounded verteilbarerBetrag ++ "\u{00A0}€")
                               ]
                        )
                    ]
                , p [ class "mt-4" ] [ text ("Für " ++ textPerson ++ " wurde der "), skriptLink "sockelbetrag" selbstbehaltTextMitArtikel, text " berücksichtigt." ]
                ]

        kinder =
            List.map2 Tuple.pair model.kinder ergebnis.kinder

        mehrere =
            List.length kinder > 1

        gesamtbedarf =
            List.sum (List.map .gesamtbedarf ergebnis.kinder)

        ungedeckt =
            gesamtbedarf - ergebnis.verteilbarerBetragGesamt

        nummeriert =
            List.indexedMap Tuple.pair kinder

        minderjaehrige =
            List.filter (\( _, ( kind, _ ) ) -> kind.alter < 18) nummeriert

        volljaehrige =
            List.filter (\( _, ( kind, _ ) ) -> kind.alter >= 18) nummeriert

        hinweisNoetig =
            ungedeckt
                > 0
                || List.any (\( kind, kindErgebnis ) -> hatHinweis (kindHinweise model ergebnis kind kindErgebnis) kind kindErgebnis) kinder

        detailsOffen =
            hinweisNoetig || List.any (\kind -> kind.haftung.quelle /= Nothing) model.kinder

        selbstbehaltIstAngemessen selbstbehalt =
            case selbstbehalt of
                Angemessen _ ->
                    True

                _ ->
                    False

        elternMitAngemessenemSelbstbehalt =
            List.filterMap identity
                [ if selbstbehaltIstAngemessen model.vater.selbstbehalt then
                    Just Vater

                  else
                    Nothing
                , if selbstbehaltIstAngemessen model.mutter.selbstbehalt then
                    Just Mutter

                  else
                    Nothing
                ]

        selbstbehaltAktion person =
            let
                genitiv =
                    case person of
                        Vater ->
                            "des Vaters"

                        Mutter ->
                            "der Mutter"
            in
            button
                [ class "button is-small ergebnis-hinweis-aktion"
                , type_ "button"
                , onClick (EditSelbstbehalt person)
                ]
                [ span [ class "icon is-small" ] [ i [ class "fas fa-arrow-up", attribute "aria-hidden" "true" ] [] ]
                , span [] [ text ("Selbstbehalt " ++ genitiv ++ " ändern") ]
                ]

        bedarfDerKinder =
            if mehrere then
                "Bedarf der Kinder"

            else
                "Bedarf des Kindes"

        viewUngedeckterBedarf =
            if ungedeckt > 0 then
                div []
                    [ p [ style "color" "#ff0000", class "has-text-centered" ] [ text ("Ungedeckter Kindsbedarf: " ++ euro ungedeckt) ]
                    , div [ class "notification mt-4 ergebnis-hinweis--deficit" ]
                        [ p []
                            [ text ("Hinweis: Der " ++ bedarfDerKinder ++ " ist höher als der verteilbare Betrag.")
                            , if List.isEmpty elternMitAngemessenemSelbstbehalt then
                                text (" Da der " ++ bedarfDerKinder ++ " nicht durch die Eltern gedeckt werden kann, sollte geprüft werden, ob weitere finanzielle Unterstützungsmöglichkeiten in Anspruch genommen werden können, z. B. durch die Inanspruchnahme sozialrechtlicher Leistungen.")

                              else
                                span []
                                    [ text " Es sollte gegebenenfalls in Erwägung gezogen werden, statt des angemessenen "
                                    , skriptLink "sockelbetrag" "Selbstbehalts"
                                    , text " den notwendigen Selbstbehalt anzusetzen."
                                    ]
                            ]
                        , if List.isEmpty elternMitAngemessenemSelbstbehalt then
                            text ""

                          else
                            div [ class "ergebnis-hinweis-aktionen" ]
                                (List.map selbstbehaltAktion elternMitAngemessenemSelbstbehalt)
                        ]
                    ]

            else
                text ""
    in
    div
        [ class "mt-5", style "margin" "1rem" ]
        [ div [ class "ergebnis-karte" ]
            [ Html.h2 [ class "title is-4 ergebnis-titel" ] [ text "Wer zahlt an wen?" ]
            , if List.isEmpty minderjaehrige then
                p [ class "ergebnis-satz" ] [ text "Zwischen den Eltern gibt es keinen Ausgleich. Jeder Elternteil zahlt seinen Anteil direkt an das volljährige Kind." ]

              else
                div []
                    [ div [ class "ergebnis-flow" ]
                [ viewErgebnisPerson "Zahlt" ergebnis.zahler
                , div [ class "ergebnis-mitte" ]
                    [ div [ class "chevron-wave", attribute "aria-hidden" "true" ]
                        [ i [ class "fas fa-chevron-right" ] []
                        , i [ class "fas fa-chevron-right" ] []
                        , i [ class "fas fa-chevron-right" ] []
                        ]
                    , p [ class "ergebnis-betrag" ] [ text (euro ergebnis.zahlbetrag) ]
                    , p [ class "ergebnis-betrag-label" ] [ text "Ausgleichszahlung pro Monat" ]
                    ]
                , viewErgebnisPerson "Erhält" ergebnis.empfaenger
                ]
            , p [ class "ergebnis-satz" ]
                [ text
                    (if List.length minderjaehrige > 1 && ergebnis.zahlbetrag == 0 then
                        "Die Beträge für die Kinder gleichen sich aus. Es ist keine Ausgleichszahlung zu leisten."

                     else
                        nominativMitArtikel ergebnis.zahler ++ " zahlt " ++ dativMitArtikel ergebnis.empfaenger ++ " " ++ euro ergebnis.zahlbetrag ++ " pro Monat."
                    )
                ]
                    ]
            , if List.length minderjaehrige > 1 then
                viewSaldoTabelle minderjaehrige ergebnis

              else
                text ""
            , viewAnKinder volljaehrige
            , p [ class "ergebnis-disclaimer" ] [ text "Der Rechner liefert eine Einschätzung und ersetzt keine rechtliche Beratung." ]
            , if hinweisNoetig then
                div [ class "notification is-warning is-light ergebnis-hinweis" ]
                    [ p [] [ text "Hinweis: Das Ergebnis oben beruht auf den berechneten Kostenanteilen. Im Rechenweg können Sie prüfen, ob für einen Elternteil eine ", skriptLink "haftungsanteile" "Begrenzung", text " des Anteils in Betracht kommt, und sie bei Bedarf übernehmen." ]
                    ]

              else
                text ""
            , div [ class "split-sektion" ]
                [ div [ class "split-legende" ]
                    [ span []
                        [ strong [] [ text "Haftungsanteil Vater: " ]
                        , text (prozent ergebnis.haftungsanteilVater)
                        , zusatzKachel
                        ]
                    , span []
                        [ strong [] [ text "Haftungsanteil Mutter: " ]
                        , text (prozent ergebnis.haftungsanteilMutter)
                        , zusatzKachel
                        ]
                    ]
                , div
                    [ class "split-bar"
                    , attribute "role" "img"
                    , attribute "aria-label"
                        ("Haftungsanteil Vater "
                            ++ formatEuroRounded (ergebnis.haftungsanteilVater * 100)
                            ++ " Prozent, Mutter "
                            ++ formatEuroRounded (ergebnis.haftungsanteilMutter * 100)
                            ++ " Prozent"
                        )
                    ]
                    [ div [ class "split-bar__vater", style "width" (String.fromFloat (ergebnis.haftungsanteilVater * 100) ++ "%") ] []
                    , div [ class "split-bar__mutter", style "width" (String.fromFloat (ergebnis.haftungsanteilMutter * 100) ++ "%") ] []
                    ]
                , div [ class "split-meta" ]
                    [ span []
                        [ i [ class "fas fa-child mr-1", attribute "aria-hidden" "true" ] []
                        , text
                            (if mehrere then
                                "Gesamtbedarf aller Kinder: "

                             else
                                "Gesamtbedarf des Kindes: "
                            )
                        , strong [] [ text (euro gesamtbedarf) ]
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
            , div [ class "ergebnis-details-inhalt" ]
                ([ Html.h2 [ class "title is-4 mb-4" ] [ text "Rechenweg" ]
                 , div [ class "schritt-abschnitt" ]
                    [ viewSchrittKopf "1" "Einkommen & Haftungsanteile der Eltern"
                    , div [ class "columns is-variable is-3" ]
                        [ div [ class "column" ] [ renderPersonSection "Vater" Vater ]
                        , div [ class "column" ] [ renderPersonSection "Mutter" Mutter ]
                        ]
                    , div [ class "schritt-fazit" ]
                        [ viewFazitZeile "Relevantes Gesamteinkommen für den Regelbedarf" (euro ergebnis.gesamtEinkommen)
                        , viewFazitZeile "Verteilbarer Betrag Gesamt" (euro ergebnis.verteilbarerBetragGesamt)
                        , viewFazitZeile "Haftungsanteil Vater / Mutter" (prozent ergebnis.haftungsanteilVater ++ " / " ++ prozent ergebnis.haftungsanteilMutter)
                        ]
                    , if ergebnis.haftungsanteilVater == 0 && ergebnis.haftungsanteilMutter == 0 then
                        p [ class "mt-4 has-text-danger" ] [ text "Da der Haftungsanteil beider Eltern bei 0 Prozent liegt, wird für den ", skriptLink "regelbedarf-grundbedarf" "Regelbedarf", text " des Kindes der Mindestbedarf der Düsseldorfer Tabelle angesetzt." ]

                      else if ergebnis.haftungsanteilVater == 0 then
                        p [ class "mt-4 has-text-danger" ] [ text "Da der Haftungsanteil des Vaters bei 0 Prozent liegt, berechnet sich der ", skriptLink "regelbedarf-grundbedarf" "Regelbedarf", text " des Kindes allein aufgrund des Einkommens der Mutter." ]

                      else if ergebnis.haftungsanteilMutter == 0 then
                        p [ class "mt-4 has-text-danger" ] [ text "Da der Haftungsanteil der Mutter bei 0 Prozent liegt, berechnet sich der ", skriptLink "regelbedarf-grundbedarf" "Regelbedarf", text " des Kindes allein aufgrund des Einkommens des Vaters." ]

                      else
                        text ""
                    ]
                 ]
                    ++ List.indexedMap (viewKindRechenweg model ergebnis) kinder
                    ++ [ viewUngedeckterBedarf
                       , if List.length minderjaehrige > 1 then
                            div [ class "schritt-abschnitt" ]
                                [ viewSchrittKopf "5" "Verrechnung der minderjährigen Kinder"
                                , p [ class "asgla-help asgla-help-top" ]
                                    [ text "Jeder Betrag ist je Kind auf volle Euro aufgerundet. Gegenläufige Beträge werden miteinander verrechnet." ]
                                , viewSaldoTabelle minderjaehrige ergebnis
                                , viewGesamtergebnis ("Daher insgesamt von " ++ personToString ergebnis.zahler ++ " an " ++ personToString ergebnis.empfaenger ++ " zu leistende Ausgleichszahlung") ergebnis.zahlbetrag
                                ]

                         else
                            text ""
                       , viewGlossar
                       ]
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
        , div []
            (if List.any .customRegelbedarf model.kinder then
                [ div [ class "is-5 mt-5" ]
                    [ text "** Individueller Regelbedarf wurde verwendet." ]
                ]

             else
                []
            )
        ]


euro : Float -> String
euro betrag =
    formatEuroRounded betrag ++ "\u{00A0}€"


prozent : Float -> String
prozent anteil =
    formatEuroRounded (anteil * 100) ++ "\u{00A0}%"


tabellenKopf : String -> String -> Html msg
tabellenKopf label1 label2 =
    tr []
        [ th [ class "has-text-left has-text-centered" ] [ text label1 ]
        , th [ class "has-text-right has-text-centered" ] [ text label2 ]
        ]


row : String -> String -> Html msg
row bezeichnung wert =
    tr []
        [ td [ class "has-text-left", style "padding" "0.5rem", style "vertical-align" "top" ] [ text bezeichnung ]
        , td [ class "has-text-right", style "padding" "0.5rem" ] [ text wert ]
        ]


rowWithNodeLines : List (Html msg) -> String -> Html msg
rowWithNodeLines lines wert =
    tr []
        [ td [ class "has-text-left", style "padding" "0.5rem", style "vertical-align" "top" ]
            (List.intersperse (br [] []) lines)
        , td [ class "has-text-right", style "padding" "0.5rem" ] [ text wert ]
        ]


row3 : String -> String -> String -> Html msg
row3 bezeichnung vaterWert mutterWert =
    tr []
        [ td [ class "has-text-left", style "padding" "0.5rem", style "vertical-align" "top" ] [ text bezeichnung ]
        , td [ class "has-text-right", style "padding" "0.5rem", attribute "data-label" "Vater" ] [ text vaterWert ]
        , td [ class "has-text-right", style "padding" "0.5rem", attribute "data-label" "Mutter" ] [ text mutterWert ]
        ]


viewSchrittKopf : String -> String -> Html msg
viewSchrittKopf nummer titel =
    div [ class "schritt-kopf" ]
        [ span [ class "schritt-nr" ] [ text nummer ]
        , h3 [ class "title is-5 mb-0" ] [ text titel ]
        ]


viewFazitZeile : String -> String -> Html msg
viewFazitZeile bezeichnung wert =
    div [ class "schritt-fazit-zeile" ]
        [ i [ class "fas fa-arrow-right schritt-fazit-icon", attribute "aria-hidden" "true" ] []
        , span [] [ text bezeichnung ]
        , span [ class "schritt-fazit-wert" ] [ text wert ]
        ]


viewGesamtergebnis : String -> Float -> Html msg
viewGesamtergebnis bezeichnung betrag =
    div [ class "gesamtergebnis-box" ]
        [ span [ class "gesamtergebnis-box__label" ] [ text bezeichnung ]
        , span [ class "gesamtergebnis-box__betrag" ] [ text (euro betrag) ]
        ]


viewSaldoTabelle : List ( Int, ( Kind, KindErgebnis ) ) -> Ergebnis -> Html msg
viewSaldoTabelle minderjaehrige ergebnis =
    let
        kindZeile ( index, ( kind, kindErgebnis ) ) =
            row
                ("Kind "
                    ++ String.fromInt (index + 1)
                    ++ " ("
                    ++ String.fromInt kind.alter
                    ++ " Jahre): "
                    ++ personToString kindErgebnis.zahler
                    ++ " an "
                    ++ personToString kindErgebnis.empfaenger
                )
                (euro kindErgebnis.zahlbetrag)
    in
    table [ class "table is-striped is-bordered is-fullwidth" ]
        [ tbody []
            (List.map kindZeile minderjaehrige
                ++ [ row ("Saldo: " ++ personToString ergebnis.zahler ++ " an " ++ personToString ergebnis.empfaenger) (euro ergebnis.zahlbetrag) ]
            )
        ]


{-| Werte, die Begrenzungs-Hinweise und Vorschlag eines Kindes steuern.
-}
type alias KindHinweise =
    { hoechstbetragVater : Float
    , hoechstbetragMutter : Float
    , deckelVater : Bool
    , deckelMutter : Bool
    , begrenztVater : Bool
    , begrenztMutter : Bool
    }


kindHinweise : Model -> Ergebnis -> Kind -> KindErgebnis -> KindHinweise
kindHinweise model ergebnis kind kindErgebnis =
    let
        fallback =
            Maybe.withDefault 0 kindErgebnis.regelbedarf
                - (if kind.alter < 18 then
                    toFloat (getKindergeld model.jahr) / 2

                   else
                    toFloat (getKindergeld model.jahr)
                  )

        hoechstbetrag einkommen =
            Maybe.withDefault fallback (getHoechstbetrag model.jahr einkommen kind.alter)

        vater =
            hoechstbetrag ergebnis.bereinigtesEinkommenVater

        mutter =
            hoechstbetrag ergebnis.bereinigtesEinkommenMutter
    in
    { hoechstbetragVater = vater
    , hoechstbetragMutter = mutter

    -- Bei Volljährigen gilt die Obergrenze schon in der Rechnung, es gibt nichts zu übernehmen.
    , deckelVater = kind.alter < 18 && Maybe.withDefault 0 kind.haftung.vaterSpiegel > vater
    , deckelMutter = kind.alter < 18 && Maybe.withDefault 0 kind.haftung.mutterSpiegel > mutter
    , begrenztVater = kindErgebnis.haftungsbetragVaterVorBegrenzung > kindErgebnis.haftungsbetragVater + 0.005
    , begrenztMutter = kindErgebnis.haftungsbetragMutterVorBegrenzung > kindErgebnis.haftungsbetragMutter + 0.005
    }


hatHinweis : KindHinweise -> Kind -> KindErgebnis -> Bool
hatHinweis hinweise kind _ =
    hinweise.begrenztVater
        || hinweise.begrenztMutter
        || (hinweise.deckelVater && kind.haftung.vaterUebernommen == Nothing)
        || (hinweise.deckelMutter && kind.haftung.mutterUebernommen == Nothing)


{-| Rechenschritte 2 bis 4 für ein Kind.
-}
viewKindRechenweg : Model -> Ergebnis -> Int -> ( Kind, KindErgebnis ) -> Html Msg
viewKindRechenweg model ergebnis nr ( kind, kindErgebnis ) =
    let
        mehrere =
            List.length model.kinder > 1

        kindergeld =
            toFloat (getKindergeld model.jahr)

        hinweise =
            kindHinweise model ergebnis kind kindErgebnis

        summe posten =
            List.sum (List.map (\item -> formatInputToFloat item.kosten |> Maybe.withDefault 0) posten)

        kindEinkuenfteSum =
            summe kind.einkuenfte

        anzurechnendeKindEinkuenfte =
            if kind.alter < 18 then
                kindEinkuenfteSum / 2

            else
                kindEinkuenfteSum

        kindEinkuenftePositionen =
            kind.einkuenfte
                |> List.filter (\item -> (formatInputToFloat item.kosten |> Maybe.withDefault 0) /= 0)

        ausgefuellt posten =
            List.filter (\item -> not (String.isEmpty item.kosten) && item.kosten /= "0,00") posten

        zusatzbedarfGesamt =
            summe kind.mehrbedarf + summe kind.sonderbedarf

        zwischensummeVorKindergeld =
            max 0
                (Maybe.withDefault 0 kindErgebnis.regelbedarf
                    + zusatzbedarfGesamt
                    - anzurechnendeKindEinkuenfte
                )

        bezeichnungOder item =
            if String.isEmpty (String.trim item.bezeichnung) then
                "Ohne Bezeichnung"

            else
                item.bezeichnung

        kindEinkuenfteZeilen =
            span []
                [ text
                    ("Abzug "
                        ++ (if kind.alter < 18 then
                                "hälftiger"

                            else
                                "vollständiger"
                           )
                        ++ " "
                    )
                , skriptLink "eigenes-einkommen-des-kindes" "Einkünfte des Kindes"
                , text (" iHv. " ++ euro kindEinkuenfteSum)
                ]
                :: List.map
                    (\item ->
                        text
                            ("\u{00A0}\u{00A0}"
                                ++ bezeichnungOder item
                                ++ " ("
                                ++ euro (formatInputToFloat item.kosten |> Maybe.withDefault 0)
                                ++ ")"
                            )
                    )
                    kindEinkuenftePositionen

        bedarfZeilen titel posten =
            if List.isEmpty (ausgefuellt posten) then
                []

            else
                row titel ""
                    :: List.map
                        (\item ->
                            row
                                ("\u{00A0}\u{00A0}"
                                    ++ item.bezeichnung
                                    ++ "\u{00A0}\u{00A0} ("
                                    ++ (item.bezahltVon |> Maybe.map (\bezahler -> "bezahlt von " ++ personToString bezahler) |> Maybe.withDefault "noch nicht bezahlt")
                                    ++ ")"
                                )
                                (euro (formatInputToFloat item.kosten |> Maybe.withDefault 0))
                        )
                        (ausgefuellt posten)

        uebernommenerWertText wert =
            wert
                |> Maybe.map euro
                |> Maybe.withDefault "–"

        hatUebernommenenHaftungsbetrag =
            kind.haftung.vaterUebernommen /= Nothing || kind.haftung.mutterUebernommen /= Nothing

        kuerzungsfaktor haftungsbetrag einsatz =
            if einsatz <= 0 then
                "–"

            else
                prozent (haftungsbetrag / einsatz)

        elternHinweis person begrenzt deckel einkommen vorBegrenzung haftungsbetrag verteilbarerBetrag =
            if begrenzt || deckel then
                [ div []
                    [ if begrenzt then
                        viewBegrenzungHinweis person mehrere kindErgebnis.nachrangig vorBegrenzung haftungsbetrag verteilbarerBetrag

                      else
                        text ""
                    , if deckel then
                        viewHHinweisAnteilEltern model nr kind person einkommen

                      else
                        text ""
                    ]
                ]

            else
                []

        alleHinweise =
            elternHinweis Vater hinweise.begrenztVater hinweise.deckelVater ergebnis.bereinigtesEinkommenVater kindErgebnis.haftungsbetragVaterVorBegrenzung kindErgebnis.haftungsbetragVater ergebnis.verteilbarerBetragVater
                ++ elternHinweis Mutter hinweise.begrenztMutter hinweise.deckelMutter ergebnis.bereinigtesEinkommenMutter kindErgebnis.haftungsbetragMutterVorBegrenzung kindErgebnis.haftungsbetragMutter ergebnis.verteilbarerBetragMutter

        vorschlag deckel hoechstbetrag haftungsbetrag =
            if deckel then
                hoechstbetrag

            else
                haftungsbetrag

        nichtKindergeldEmpfänger =
            case kind.kindergeldEmpfaenger of
                Vater ->
                    Mutter

                Mutter ->
                    Vater

        rechenzeichen =
            if kindErgebnis.anspruchsberechtigt == nichtKindergeldEmpfänger then
                "+"

            else
                "-"
    in
    div []
        [ if mehrere then
            Html.h3 [ class "title is-4 mt-5" ] [ text ("Kind " ++ String.fromInt (nr + 1)) ]

          else
            text ""
        , div [ class "schritt-abschnitt" ]
            [ viewSchrittKopf "2" ("Bedarf des Kindes (Alter: " ++ String.fromInt kind.alter ++ " Jahre)")
            , table [ class "table is-striped is-bordered is-hoverable is-fullwidth" ]
                [ thead [] [ tabellenKopf "Bezeichnung" "Betrag" ]
                , tbody []
                    ([ row
                        ("Regelbedarf"
                            ++ (if kind.customRegelbedarf then
                                    "**"

                                else
                                    ""
                               )
                        )
                        (euro (Maybe.withDefault 0 kindErgebnis.regelbedarf))
                     , row "Zusätzliche Kosten des Kindes" (euro zusatzbedarfGesamt)
                     ]
                        ++ bedarfZeilen "Mehrbedarf" kind.mehrbedarf
                        ++ bedarfZeilen "Sonderbedarf" kind.sonderbedarf
                        ++ (if not (List.isEmpty kindEinkuenftePositionen) then
                                [ rowWithNodeLines kindEinkuenfteZeilen (euro anzurechnendeKindEinkuenfte) ]

                            else
                                []
                           )
                        ++ [ row "Zwischensumme vor Abzug des Kindergeldes" (euro zwischensummeVorKindergeld)
                           , row
                                (if kind.alter < 18 then
                                    "Abzug hälftiges Kindergeld"

                                 else
                                    "Abzug volles Kindergeld (volljährig)"
                                )
                                (euro kindErgebnis.kindergeldAbzug)
                           , row "Gesamtbedarf" (euro kindErgebnis.gesamtbedarf)
                           ]
                    )
                ]
            ]
        , if kind.alter >= 18 then
            viewVolljaehrigSchritt model ergebnis mehrere kind kindErgebnis

          else
            div []
                [ div [ class "schritt-abschnitt" ]
            [ viewSchrittKopf "3" "Kostenanteile & Ausgleich vor Kindergeldverrechnung"
            , p [ class "asgla-help asgla-help-top" ]
                [ text
                    ("Der Haftungsbetrag ergibt sich aus dem Haftungsanteil am Gesamtbedarf und wird auf den verteilbaren Betrag begrenzt. Bei übernommenen Beträgen gilt der übernommene Wert."
                        ++ (if mehrere then
                                " Der verteilbare Betrag eines Elternteils steht für alle Kinder zusammen zur Verfügung. Reicht er nicht, werden gleichrangige Kinder im selben Verhältnis gekürzt (Mangelfall)."

                            else
                                ""
                           )
                    )
                ]
            , table [ class "table is-striped is-bordered is-hoverable is-fullwidth asgla-herleitung" ]
                [ thead []
                    [ tr []
                        [ th [ class "has-text-left" ] [ text "Bezeichnung" ]
                        , th [ class "has-text-right" ] [ text "Vater" ]
                        , th [ class "has-text-right" ] [ text "Mutter" ]
                        ]
                    ]
                , tbody []
                    ([ tr []
                        [ td [ class "has-text-left", style "padding" "0.5rem" ] [ text "Gesamtbedarf des Kindes (siehe Schritt 2)" ]
                        , td [ attribute "colspan" "2", class "has-text-centered", style "padding" "0.5rem", attribute "data-label" "Betrag" ] [ text (euro kindErgebnis.gesamtbedarf) ]
                        ]
                     , row3 "Haftungsanteil (siehe Schritt 1)" (prozent ergebnis.haftungsanteilVater) (prozent ergebnis.haftungsanteilMutter)
                     , row3 "Haftungsbetrag vor Begrenzung (Haftungsanteil × Gesamtbedarf)" (euro (ergebnis.haftungsanteilVater * kindErgebnis.gesamtbedarf)) (euro (ergebnis.haftungsanteilMutter * kindErgebnis.gesamtbedarf))
                     ]
                        ++ (if hatUebernommenenHaftungsbetrag then
                                [ row3 "Übernommener Haftungsbetrag" (uebernommenerWertText kind.haftung.vaterUebernommen) (uebernommenerWertText kind.haftung.mutterUebernommen) ]

                            else
                                []
                           )
                        ++ [ row3 "Verteilbarer Betrag (siehe Schritt 1)" (euro ergebnis.verteilbarerBetragVater) (euro ergebnis.verteilbarerBetragMutter) ]
                        ++ (if mehrere && (hinweise.begrenztVater || hinweise.begrenztMutter) then
                                [ row3 "Anteil, der nach der Kürzung bleibt"
                                    (kuerzungsfaktor kindErgebnis.haftungsbetragVater kindErgebnis.haftungsbetragVaterVorBegrenzung)
                                    (kuerzungsfaktor kindErgebnis.haftungsbetragMutter kindErgebnis.haftungsbetragMutterVorBegrenzung)
                                ]

                            else
                                []
                           )
                        ++ [ row3 "Haftungsbetrag nach Begrenzung" (euro kindErgebnis.haftungsbetragVater) (euro kindErgebnis.haftungsbetragMutter) ]
                    )
                ]
            , if List.isEmpty alleHinweise then
                text ""

              else
                div [ class "asgla-hinweis-grid" ] alleHinweise
            , if kind.haftung.formularOffen then
                div [ class "hhinweis-form" ]
                    [ viewVorschlagHaftungsanteil nr
                        kind
                        hinweise
                        (vorschlag hinweise.deckelVater hinweise.hoechstbetragVater kindErgebnis.haftungsbetragVater)
                        (vorschlag hinweise.deckelMutter hinweise.hoechstbetragMutter kindErgebnis.haftungsbetragMutter)
                    ]

              else
                text ""
            , viewZusatzbedarfLeistungen kind kindErgebnis
            , div [ class "schritt-fazit" ]
                [ viewFazitZeile "Differenz" (euro kindErgebnis.differenzAnteil)
                , viewFazitZeile ("Auszugleichender Betrag (1/2) von " ++ personToString kindErgebnis.nichtanspruchsberechtigt ++ " zu leisten an " ++ personToString kindErgebnis.anspruchsberechtigt) (euro kindErgebnis.auszugleichenderBetrag)
                ]
            ]
        , div [ class "schritt-abschnitt" ]
            [ viewSchrittKopf "4" "Kindergeldverrechnung"
            , table [ class "table is-striped is-bordered is-hoverable is-fullwidth" ]
                [ thead [] [ tabellenKopf "Bezeichnung" "Betrag" ]
                , tbody []
                    [ row "Kindergeld" (euro kindergeld)
                    , row "Kindergeldempfänger" (personToString kind.kindergeldEmpfaenger)
                    , row "Betreuungsanteil Mutter" (euro kindErgebnis.betreuungsanteil)
                    , row "Baranteil Mutter" (euro kindErgebnis.baranteilMutter)
                    , row "Betreuungsanteil Vater" (euro kindErgebnis.betreuungsanteil)
                    , row "Baranteil Vater" (euro kindErgebnis.baranteilVater)
                    ]
                ]
            , p [ class "mt-4" ] [ text "Durch den Abzug des hälftigen Kindergeldes vom Bedarf wurde der Baranteil bereits abgegolten. Verbleibend ist allein die Verrechnung des ", skriptLink "kindergeldverrechnung" "Betreuungsanteils", text (" in Höhe von " ++ euro kindErgebnis.betreuungsanteil ++ " von " ++ personToString kind.kindergeldEmpfaenger ++ " an " ++ personToString nichtKindergeldEmpfänger ++ ": ") ]
            , table [ class "table is-striped is-bordered is-hoverable is-fullwidth mt-4" ]
                [ thead [] [ tabellenKopf "Zwischenschritt" "Betrag" ]
                , tbody []
                    [ row "Auszugleichender Betrag (1/2)" (euro kindErgebnis.auszugleichenderBetrag)
                    , row ("Betreuungsanteil Kindergeld von " ++ personToString kind.kindergeldEmpfaenger ++ " an " ++ personToString nichtKindergeldEmpfänger) (rechenzeichen ++ " " ++ euro kindErgebnis.betreuungsanteil)
                    , row "Rechnung Ausgleichsanspruch" (euro kindErgebnis.auszugleichenderBetrag ++ " " ++ rechenzeichen ++ " " ++ euro kindErgebnis.betreuungsanteil ++ " = " ++ euro kindErgebnis.ausgleichsanspruch)
                    ]
                ]
            , p [ class "mt-4 has-text-grey" ] [ text "Der Ausgleichsanspruch ist auf volle Euro aufzurunden." ]
            , viewGesamtergebnis
                ((if mehrere then
                    "Für Kind " ++ String.fromInt (nr + 1) ++ " von "

                  else
                    "Daher insgesamt von "
                 )
                    ++ personToString kindErgebnis.zahler
                    ++ " an "
                    ++ personToString kindErgebnis.empfaenger
                    ++ " zu leistende Ausgleichszahlung"
                )
                kindErgebnis.zahlbetrag
            ]
                ]
        ]


{-| Ergebniskarte: Was jeder Elternteil den volljährigen Kindern schuldet.
-}
viewAnKinder : List ( Int, ( Kind, KindErgebnis ) ) -> Html msg
viewAnKinder volljaehrige =
    let
        zeilen ( index, ( kind, kindErgebnis ) ) =
            let
                name =
                    "Kind " ++ String.fromInt (index + 1) ++ " (" ++ String.fromInt kind.alter ++ " Jahre): "
            in
            [ row (name ++ "Vater an das Kind") (euro kindErgebnis.unterhaltVater)
            , row (name ++ "Mutter an das Kind") (euro kindErgebnis.unterhaltMutter)
            ]
                ++ (if kindErgebnis.fehlbetrag > 0 then
                        [ row (name ++ "nicht gedeckter Bedarf") (euro kindErgebnis.fehlbetrag) ]

                    else
                        []
                   )
    in
    if List.isEmpty volljaehrige then
        text ""

    else
        table [ class "table is-striped is-bordered is-fullwidth asgla-an-kinder" ]
            [ tbody [] (List.concatMap zeilen volljaehrige) ]


{-| Rechenschritt 3 für ein volljähriges Kind: Teilschuld jedes Elternteils statt Ausgleich.
-}
viewVolljaehrigSchritt : Model -> Ergebnis -> Bool -> Kind -> KindErgebnis -> Html Msg
viewVolljaehrigSchritt model ergebnis mehrere kind k =
    let
        gedeckelt quote obergrenze =
            quote * k.gesamtbedarf > obergrenze + 0.005

        vorwegabzug =
            case k.nachrangMasse of
                Just m ->
                    [ row3 "Verfügbar nach angemessenem Selbstbehalt" (euro m.masseVater) (euro m.masseMutter)
                    , row3 "Abzug der Haftungsbeträge vorrangiger Kinder" (euro m.vorrangVater) (euro m.vorrangMutter)
                    , row3 "Bleibt für volljährige Kinder" (euro (max 0 (m.masseVater - m.vorrangVater))) (euro (max 0 (m.masseMutter - m.vorrangMutter)))
                    ]

                Nothing ->
                    []

        begrenzung person vorBegrenzung haftungsbetrag verteilbar =
            if vorBegrenzung > haftungsbetrag + 0.005 then
                [ viewBegrenzungHinweis person mehrere k.nachrangig vorBegrenzung haftungsbetrag verteilbar ]

            else
                []

        getragen person =
            Calculation.calculateBereitsGezahlterZusatzbedarf person kind.mehrbedarf kind.sonderbedarf kind.erbrachteLeistungen

        absatz inhalt =
            p [ class "mt-3" ] [ text inhalt ]
    in
    div [ class "schritt-abschnitt" ]
        ([ viewSchrittKopf "3" "Unterhalt an das volljährige Kind"
         , p [ class "asgla-help asgla-help-top" ]
            [ text "Jeder Elternteil schuldet dem Kind seinen eigenen Anteil (§ 1606 Abs. 3 Satz 1 BGB). Zwischen den Eltern wird nichts verrechnet." ]
         , table [ class "table is-striped is-bordered is-hoverable is-fullwidth asgla-herleitung" ]
            [ thead []
                [ tr []
                    [ th [ class "has-text-left" ] [ text "Bezeichnung" ]
                    , th [ class "has-text-right" ] [ text "Vater" ]
                    , th [ class "has-text-right" ] [ text "Mutter" ]
                    ]
                ]
            , tbody []
                (vorwegabzug
                    ++ [ row3 "Haftungsanteil" (prozent k.quoteVater) (prozent k.quoteMutter)
                       , row3 ("Anteil am Gesamtbedarf von " ++ euro k.gesamtbedarf) (euro (k.quoteVater * k.gesamtbedarf)) (euro (k.quoteMutter * k.gesamtbedarf))
                       , row3 "Obergrenze (allein nach eigenem Einkommen)" (euro k.obergrenzeVater) (euro k.obergrenzeMutter)
                       , row3 "Haftungsbetrag" (euro k.haftungsbetragVater) (euro k.haftungsbetragMutter)
                       , row3 "Zu zahlen an das Kind (auf volle Euro aufgerundet)" (euro k.unterhaltVater) (euro k.unterhaltMutter)
                       ]
                )
            ]
         ]
            ++ begrenzung Vater k.haftungsbetragVaterVorBegrenzung k.haftungsbetragVater ergebnis.verteilbarerBetragVater
            ++ begrenzung Mutter k.haftungsbetragMutterVorBegrenzung k.haftungsbetragMutter ergebnis.verteilbarerBetragMutter
            ++ (if k.fehlbetrag > 0 then
                    [ absatz ("Vom Bedarf bleiben " ++ euro k.fehlbetrag ++ " ungedeckt.") ]

                else
                    []
               )
            ++ (if k.fehlbetrag > 0 && (gedeckelt k.quoteVater k.obergrenzeVater || gedeckelt k.quoteMutter k.obergrenzeMutter) then
                    [ absatz "Ob der andere Elternteil den durch die Obergrenze entstehenden Fehlbetrag auffüllen muss, ist nicht höchstrichterlich geklärt. Der Rechner legt ihn nicht um." ]

                else
                    []
               )
            ++ (if getragen Vater > 0 || getragen Mutter > 0 then
                    [ absatz ("Bereits direkt getragen: Vater " ++ euro (getragen Vater) ++ ", Mutter " ++ euro (getragen Mutter) ++ ". Das ist nicht abgezogen. Mit Zustimmung des Kindes kann jeder Elternteil es auf seinen eigenen Anteil verrechnen.") ]

                else
                    []
               )
            ++ [ absatz ("Das volle Kindergeld ist beim Bedarf abgezogen (§ 1612b Abs. 1 Nr. 2 BGB). " ++ personToString kind.kindergeldEmpfaenger ++ " bezieht es und muss es dem Kind zukommen lassen.") ]
        )


viewGlossar : Html Msg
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
            , Html.dt [] [ text "Mangelfall" ]
            , Html.dd [] [ text "Das Geld eines Elternteils reicht nicht für alle Kinder. Gleichrangige Kinder werden dann im selben Verhältnis gekürzt." ]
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


nominativMitArtikel : Person -> String
nominativMitArtikel person =
    case person of
        Vater ->
            "Der Vater"

        Mutter ->
            "Die Mutter"


dativMitArtikel : Person -> String
dativMitArtikel person =
    case person of
        Vater ->
            "dem Vater"

        Mutter ->
            "der Mutter"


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


viewBegrenzungHinweis : Person -> Bool -> Bool -> Float -> Float -> Float -> Html msg
viewBegrenzungHinweis person mehrere nachrangig urspruenglicherBetrag begrenzterBetrag verteilbarerBetrag =
    let
        genitiv =
            case person of
                Vater ->
                    "des Vaters"

                Mutter ->
                    "der Mutter"

        berechnet =
            "Der ursprünglich berechnete Haftungsbetrag " ++ genitiv ++ " von " ++ euro urspruenglicherBetrag

        gekuerzt =
            " Der Haftungsbetrag wurde auf " ++ euro begrenzterBetrag ++ " begrenzt."
    in
    div [ class "notification is-warning is-light" ]
        [ text
            (if nachrangig then
                berechnet ++ " kann nicht vollständig angesetzt werden. Dieses volljährige Kind ist nachrangig: Es erhält nur, was nach den vorrangigen Kindern und dem angemessenen Selbstbehalt bleibt." ++ gekuerzt

             else if mehrere then
                berechnet ++ " lässt sich nicht voll aufbringen, weil die Beträge für alle Kinder zusammen den verteilbaren Betrag von " ++ euro verteilbarerBetrag ++ " übersteigen (Mangelfall)." ++ gekuerzt

             else
                berechnet ++ " übersteigt den verteilbaren Betrag von " ++ euro verteilbarerBetrag ++ "." ++ gekuerzt
            )
        ]


viewHHinweisAnteilEltern : Model -> Int -> Kind -> Person -> Float -> Html Msg
viewHHinweisAnteilEltern model nr kind elterenteil einkommen =
    let
        elternText =
            case elterenteil of
                Vater ->
                    "Vater"

                Mutter ->
                    "Mutter"

        hoechstbetrag =
            getHoechstbetrag model.jahr einkommen kind.alter

        ( spiegelWert, uebernommenerWert ) =
            case elterenteil of
                Vater ->
                    ( Maybe.withDefault 0 kind.haftung.vaterSpiegel, kind.haftung.vaterUebernommen )

                Mutter ->
                    ( Maybe.withDefault 0 kind.haftung.mutterSpiegel, kind.haftung.mutterUebernommen )

        vorschlagWert =
            Maybe.withDefault 0 hoechstbetrag

        statusText =
            case uebernommenerWert of
                Just wert ->
                    if wert == vorschlagWert then
                        " (als Haftungsbetrag übernommen)"

                    else
                        " (individuell festgesetzt)"

                Nothing ->
                    " (noch nicht angewendet)"
    in
    div [ class "hhinweis" ]
        [ div [ class "hhinweis-text" ]
            [ div
                [ class "notification is-info hhinweis-callout"
                , style "background-color" "#ddddeb"
                ]
                [ div [ class "hhinweis-callout-inhalt" ]
                    [ span [ class "hhinweis-callout-icon", attribute "aria-hidden" "true" ]
                        [ i [ class "fas fa-circle-info" ] [] ]
                    , div []
                        [ text ("Der Haftungsbetrag von " ++ elternText ++ " (" ++ euro spiegelWert ++ ") ist höher als der Zahlungsbetrag, der im ")
                        , skriptLink "haftungsanteile" "Residenzmodell"
                        , text " (Kind lebt überwiegend bei einem Elternteil) zu leisten wäre. Eine Begrenzung des Haftungsanteils auf diesen Zahlungsbetrag kommt daher in Betracht. (Haftungsanteil = der Teil der Kosten des Kindes, den ein Elternteil nach seinem Einkommen trägt)"
                        , p [ class "mt-2" ] [ text ("Möglicher Anteil von " ++ elternText ++ " bei Begrenzung: " ++ euro vorschlagWert ++ statusText) ]
                        ]
                    ]
                ]
            ]
        , div [ class "hhinweis-aktionen" ]
            [ p [ class "hhinweis-aktionen-titel" ] [ text "Aktion für Begrenzung auswählen" ]
            , button [ class "button is-primary", type_ "button", onClick (ApplyHaftungsbetrag nr elterenteil vorschlagWert) ] [ text "Vorgeschlagenen Haftungsanteil übernehmen" ]
            , button
                [ class "button"
                , type_ "button"
                , onClick (ToggleVorschlagHft nr)
                ]
                [ text
                    (if kind.haftung.formularOffen then
                        "Individuelle Haftungsanteile ausblenden"

                     else
                        "Stattdessen Haftungsanteile für Eltern individuell festsetzen"
                    )
                ]
            ]
        ]


viewZusatzbedarfLeistungen : Kind -> KindErgebnis -> Html Msg
viewZusatzbedarfLeistungen kind ergebnis =
    let
        zusatzbedarfItems =
            List.map (\item -> ( "Mehrbedarf", item )) kind.mehrbedarf
                ++ List.map (\item -> ( "Sonderbedarf", item )) kind.sonderbedarf
                ++ List.map (\item -> ( "Erbrachte Leistung", item )) kind.erbrachteLeistungen

        isFilledZusatzbedarf ( _, item ) =
            not (String.isEmpty (String.trim item.kosten))
                && (formatInputToFloat item.kosten |> Maybe.withDefault 0)
                /= 0

        paidBy person =
            zusatzbedarfItems
                |> List.filter (\( _, item ) -> item.bezahltVon == Just person)
                |> List.filter isFilledZusatzbedarf

        paidByVater =
            sumItems (paidBy Vater)

        paidByMutter =
            sumItems (paidBy Mutter)

        anrechnung person =
            if kind.kindergeldEmpfaenger == person then
                ergebnis.kindergeldAnrechnung

            else
                0

        sumItems items =
            items
                |> List.map (\( _, item ) -> formatInputToFloat item.kosten |> Maybe.withDefault 0)
                |> List.sum

        renderItem ( typ, item ) =
            li []
                [ strong [] [ text (typ ++ ": ") ]
                , text
                    ((if String.isEmpty (String.trim item.bezeichnung) then
                        "Ohne Bezeichnung"

                      else
                        item.bezeichnung
                     )
                        ++ " - "
                        ++ euro (formatInputToFloat item.kosten |> Maybe.withDefault 0)
                    )
                ]

        renderItems items =
            if List.isEmpty items then
                text "Keine"

            else
                ul [] (List.map renderItem items)

        rechnung haftungsbetrag bezahlt person ergebnisWert =
            formatEuroRounded haftungsbetrag ++ " - " ++ formatEuroRounded bezahlt ++ " + " ++ formatEuroRounded (anrechnung person) ++ " = " ++ euro ergebnisWert
    in
    div [ class "mt-4" ]
        [ h4 [ class "title is-6" ] [ text "Bereits getragene Zusatzbedarfe und erbrachte Leistungen" ]
        , table [ class "table is-striped is-bordered is-hoverable is-fullwidth" ]
            [ thead []
                [ tr []
                    [ th [ class "has-text-left" ] [ text "Vater" ]
                    , th [ class "has-text-left" ] [ text "Mutter" ]
                    ]
                ]
            , tbody []
                [ tr []
                    [ td [] [ renderItems (paidBy Vater) ]
                    , td [] [ renderItems (paidBy Mutter) ]
                    ]
                , tr []
                    [ td []
                        [ strong [] [ text ("Summe: " ++ euro paidByVater) ]
                        ]
                    , td []
                        [ strong [] [ text ("Summe: " ++ euro paidByMutter) ]
                        ]
                    ]
                , tr []
                    [ td [] [ text "Anrechnung hälftiges Kindergeld beim Kindergeldempfänger: " ]
                    , td [] [ text "Anrechnung hälftiges Kindergeld beim Kindergeldempfänger: " ]
                    ]
                , tr []
                    [ td [] [ text (rechnung ergebnis.haftungsbetragVater paidByVater Vater ergebnis.anteilVaterGesamtbedarf) ]
                    , td [] [ text (rechnung ergebnis.haftungsbetragMutter paidByMutter Mutter ergebnis.anteilMutterGesamtbedarf) ]
                    ]
                , tr []
                    [ td [] [ text ("Haftungsbetrag nach Anrechnung Vater: " ++ euro ergebnis.anteilVaterGesamtbedarf) ]
                    , td [] [ text ("Haftungsbetrag nach Anrechnung Mutter: " ++ euro ergebnis.anteilMutterGesamtbedarf) ]
                    ]
                ]
            ]
        ]


viewVorschlagHaftungsanteil : Int -> Kind -> KindHinweise -> Float -> Float -> Html Msg
viewVorschlagHaftungsanteil nr kind hinweise vorschlagVater vorschlagMutter =
    let
        haftung =
            kind.haftung

        -- Ein leeres Feld übernimmt den Deckelungs-Vorschlag. Gibt es keinen, bleibt der Elternteil
        -- unverändert: Ein schon gekürzter Betrag darf nicht ein zweites Mal gekürzt werden.
        wert eingabe deckel hoechstbetrag bisher =
            case formatInputToFloat eingabe of
                Just betrag ->
                    Just betrag

                Nothing ->
                    if deckel then
                        Just hoechstbetrag

                    else
                        bisher

        feld person eingabe vorschlag =
            div [ class "field" ]
                [ label [ class "label" ] [ text (personToString person ++ " (€)") ]
                , input
                    [ class "input"
                    , type_ "text"
                    , attribute "aria-label" ("Haftungsbetrag " ++ personToString person ++ " in Euro")
                    , placeholder (formatEuroRounded vorschlag)
                    , value eingabe
                    , onInput (UpdateHaftungsbetragInput nr person)
                    ]
                    []
                , case validateMoney eingabe of
                    Just fehler ->
                        p [ class "help is-danger" ] [ text fehler ]

                    Nothing ->
                        text ""
                ]
    in
    div [ class "hhinweis-form-inner" ]
        [ p [ class "hhinweis-form-titel" ] [ text "Individuelle Haftungsanteile festsetzen" ]
        , div [ class "hhinweis-form-felder" ]
            [ feld Vater haftung.vaterInput vorschlagVater
            , feld Mutter haftung.mutterInput vorschlagMutter
            ]
        , button
            [ class "button is-primary hhinweis-form-button"
            , type_ "button"

            -- Eine unlesbare Eingabe zählte sonst wie ein leeres Feld
            , disabled (validateMoney haftung.vaterInput /= Nothing || validateMoney haftung.mutterInput /= Nothing)
            , onClick
                (ApplyHaftungsbetraege nr
                    (wert haftung.vaterInput hinweise.deckelVater hinweise.hoechstbetragVater haftung.vaterUebernommen)
                    (wert haftung.mutterInput hinweise.deckelMutter hinweise.hoechstbetragMutter haftung.mutterUebernommen)
                )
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
