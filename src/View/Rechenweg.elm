module View.Rechenweg exposing (personenText, viewMarken, viewSchritt)

{-| Farbige Darstellung des Rechenwegs aus Rechenweg.elm.
Kürzel-Links springen per public/app.js zur Herkunft und heben die Zeile in der Personenfarbe hervor.
-}

import Html exposing (Html, a, button, div, h3, h4, i, p, section, span, strong, table, tbody, td, text, tr)
import Html.Attributes exposing (attribute, class, classList, href, id, style, title, type_)
import Html.Events exposing (onClick)
import Rechenweg exposing (Absatz(..), AbsatzStil(..), Block(..), HinweisArt(..), Inline(..), Schritt, ZeilenArt(..), kuerzelId)
import Types exposing (Msg, Person(..))



-- PERSONENFARBEN


{-| Zerlegt Text in Läufe aus Buchstaben und Nicht-Buchstaben.
-}
laeufe : String -> List String
laeufe s =
    String.foldr
        (\c acc ->
            case acc of
                kopf :: rest ->
                    case String.uncons kopf of
                        Just ( k, _ ) ->
                            if Char.isAlpha k == Char.isAlpha c then
                                String.cons c kopf :: rest

                            else
                                String.fromChar c :: acc

                        Nothing ->
                            String.fromChar c :: rest

                [] ->
                    [ String.fromChar c ]
        )
        []
        s


{-| Text, in dem „Vater“, „Vaters“ und „Mutter“ in der Personenfarbe stehen.
-}
personenText : String -> List (Html msg)
personenText s =
    let
        klasse wort =
            case wort of
                "Vater" ->
                    Just "pv"

                "Vaters" ->
                    Just "pv"

                "Mutter" ->
                    Just "pm"

                _ ->
                    Nothing

        ( rest, knoten ) =
            List.foldr
                (\teil ( puffer, acc ) ->
                    case klasse teil of
                        Just k ->
                            ( ""
                            , span [ class k ] [ text teil ]
                                :: (if puffer == "" then
                                        acc

                                    else
                                        text puffer :: acc
                                   )
                            )

                        Nothing ->
                            ( teil ++ puffer, acc )
                )
                ( "", [] )
                (laeufe s)
    in
    if rest == "" then
        knoten

    else
        text rest :: knoten



-- BAUSTEINE


kuerzelKlasse : String -> String
kuerzelKlasse k =
    if String.endsWith " Vater" k then
        "kuerzel kv"

    else if String.endsWith " Mutter" k then
        "kuerzel km"

    else
        "kuerzel"


inlines : List Inline -> List (Html msg)
inlines =
    List.concatMap
        (\stueck ->
            case stueck of
                Text s ->
                    personenText s

                NurAnsicht s ->
                    personenText s

                Fett s ->
                    [ strong [] (personenText s) ]

                Verweis k ->
                    [ a [ class (kuerzelKlasse k), href ("#" ++ kuerzelId k), attribute "data-ref" "", title "Zur Herkunft springen" ] [ text k ] ]

                Anker k ->
                    [ span [ class (kuerzelKlasse k), id (kuerzelId k) ] [ text k ] ]

                Skript anker label ->
                    [ a [ href "#", attribute "data-skript" anker, class "skript-link", title "Im Skript nachlesen" ] [ text label ] ]
        )


absatz : Absatz -> Html msg
absatz x =
    case x of
        Satz Fliesstext inhalt ->
            p [] (inlines inhalt)

        Satz Gleichung inhalt ->
            p [ class "rw-gl" ] (inlines inhalt)

        Satz Notiz inhalt ->
            p [ class "rw-gl rw-notiz" ] (inlines inhalt)

        AnteilBalken vater mutter ->
            div
                [ class "rw-bar"
                , attribute "role" "img"
                , attribute "aria-label" ("Vater " ++ prozent vater ++ ", Mutter " ++ prozent mutter)
                ]
                [ i [ class "rw-bar__vater", style "width" (String.fromFloat (vater * 100) ++ "%") ] []
                , i [ class "rw-bar__mutter", style "width" (String.fromFloat (mutter * 100) ++ "%") ] []
                ]


prozent : Float -> String
prozent q =
    String.fromFloat (toFloat (round (q * 10000)) / 100) ++ " Prozent"


personKlasse : Maybe Person -> String
personKlasse person =
    case person of
        Just Vater ->
            " rw-blatt--vater"

        Just Mutter ->
            " rw-blatt--mutter"

        Nothing ->
            ""


herkunftDiv : List Inline -> List (Html msg)
herkunftDiv herkunft =
    if List.isEmpty herkunft then
        []

    else
        [ div [ class "rw-her" ] (inlines herkunft) ]


block : Block -> Html Msg
block b =
    case b of
        Blaetter blaetter ->
            div
                [ classList [ ( "rw-zwei", List.length blaetter > 1 ) ] ]
                (List.map
                    (\blatt ->
                        div [ class ("rw-blatt" ++ personKlasse blatt.person) ]
                            ((case blatt.person of
                                Just Vater ->
                                    [ h4 [] (personenText "Vater") ]

                                Just Mutter ->
                                    [ h4 [] (personenText "Mutter") ]

                                Nothing ->
                                    []
                             )
                                ++ [ div [ class "rw-scroll" ]
                                        [ table [ class "rw-ledger" ]
                                            [ tbody []
                                                (List.map
                                                    (\z ->
                                                        tr
                                                            [ class
                                                                (case z.art of
                                                                    Einfach ->
                                                                        ""

                                                                    Zwischen ->
                                                                        "zwischen"

                                                                    Summe ->
                                                                        "sum"

                                                                    Gekappt ->
                                                                        "gekappt"
                                                                )
                                                            ]
                                                            [ td [ class "op" ] [ text z.op ]
                                                            , td [] (inlines z.label ++ herkunftDiv z.herkunft)
                                                            , td [ class "b" ] [ text z.betrag ]
                                                            ]
                                                    )
                                                    blatt.zeilen
                                                )
                                            ]
                                        ]
                                   ]
                            )
                    )
                    blaetter
                )

        Formel titel inhalt ->
            div [ class "rw-formel" ] (h4 [] (inlines titel) :: List.map absatz inhalt)

        Hinweis art titel inhalt aktionen ->
            div
                [ class
                    ("rw-hinweis"
                        ++ (case art of
                                Warnung ->
                                    ""

                                Mangel ->
                                    " rw-hinweis--mangel"

                                Info ->
                                    " rw-hinweis--info"
                           )
                    )
                ]
                (strong [ class "rw-hinweis-titel" ] (inlines titel)
                    :: List.map absatz inhalt
                    ++ (if List.isEmpty aktionen then
                            []

                        else
                            [ div [ class "rw-aktionen" ]
                                (List.map
                                    (\aktion ->
                                        button
                                            [ class
                                                (if aktion.primaer then
                                                    "button is-small is-primary"

                                                 else
                                                    "button is-small"
                                                )
                                            , type_ "button"
                                            , onClick aktion.msg
                                            ]
                                            [ text aktion.label ]
                                    )
                                    aktionen
                                )
                            ]
                       )
                )

        Teil titel inhalt ->
            div [ class "rw-teil" ] (h4 [] (inlines titel) :: List.map absatz inhalt)

        Transfer zeilen ->
            div [ class "rw-blatt" ]
                [ div [ class "rw-scroll" ]
                    [ table [ class "rw-ledger rw-transfer" ]
                        [ tbody []
                            (List.map
                                (\z ->
                                    tr [ classList [ ( "sum", z.summe ) ] ]
                                        [ td [ class "wer" ] (personenText z.wer)
                                        , td [] (inlines z.was ++ herkunftDiv z.herkunft)
                                        , td [ class "b" ] [ text z.betrag ]
                                        ]
                                )
                                zeilen
                            )
                        ]
                    ]
                ]

        Endbox satz betrag ->
            div [ class "rw-endbox" ] [ span [] (personenText satz), strong [] [ text betrag ] ]


{-| Ein Schritt des Rechenwegs; `extra` wird ans Ende gehängt (z. B. das Formular für individuelle Haftungsbeträge).
-}
viewSchritt : List (Html Msg) -> Schritt -> Html Msg
viewSchritt extra schritt =
    section [ class "rw-schritt", id ("schritt-" ++ String.fromInt schritt.nr) ]
        ([ div [ class "rw-skopf" ]
            [ span [ class "rw-nr" ] [ text (String.fromInt schritt.nr) ]
            , h3 [] (personenText schritt.titel)
            , span [ class "rw-kurz" ] (personenText schritt.kurz)
            ]
         , p [ class "rw-intro" ] (personenText schritt.intro)
         ]
            ++ List.map block schritt.bloecke
            ++ extra
        )


viewMarken : List Rechenweg.Marke -> Html msg
viewMarken marken =
    if List.isEmpty marken then
        text ""

    else
        div [ class "rw-marken" ]
            (List.map (\marke -> a [ class "rw-marke", href ("#" ++ marke.ziel) ] [ text marke.text ]) marken)
