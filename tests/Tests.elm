module Tests exposing (..)

import Calculation
import Constants
import Elternteil exposing (calculatePauschale)
import Expect exposing (equal)
import Json.Encode as Encode
import Kind exposing (calculateGesamtKindbedarf)
import Main
import Rechenweg
import Test exposing (..)
import Types exposing (AktionToggleViewComponent(..), Ergebnis, HaftungsbetragQuelle(..), Model, Msg(..), Person(..), Selbstbehalt(..), StringFieldType, Tab(..), ZusatzbedarfTyp)
import Utils.Format exposing (formatEuroRounded)



-- Module Tests
-- to run:
-- npm install -g elm-test
-- to check installation: elm-test --version
-- elm-test tests/Tests.elm


{-| Die Fall-Tests unten halten Eingaben in der früheren Modellform fest.
Diese Adapter ergänzen die inzwischen hinzugekommenen Felder mit neutralen
Default-Werten, damit die Fall-Eingaben unverändert bleiben können.
-}
type alias OldKind =
    { alter : Int
    , mehrbedarf : List ZusatzbedarfTyp
    , sonderbedarf : List ZusatzbedarfTyp
    , einkuenfte : List StringFieldType
    , regelbedarf : String
    }


type alias OldElternteil =
    { haupttaetigkeit : String
    , weitereEinkuenfte : List StringFieldType
    , abzugsposten : List StringFieldType
    , selbstbehalt : Selbstbehalt
    , showSelbstbehaltOptions : Bool
    }


type alias OldModel =
    { monat : String
    , jahr : String
    , kind : OldKind
    , vater : OldElternteil
    , mutter : OldElternteil
    , kindergeldEmpfaenger : Person
    , freitext : String
    , error : Maybe String
    , showErgebnis : Bool
    , showInfo : Bool
    , qrResult : Maybe String
    , qrIsProcessing : Bool
    , showCameraScanner : Bool
    , activeTab : Tab
    , showUeberUns : Bool
    , modalExportOpen : Bool
    , customRegelbedarf : Bool
    }


completeElternteil : OldElternteil -> { haupttaetigkeit : String, weitereEinkuenfte : List StringFieldType, abzugsposten : List StringFieldType, selbstbehalt : Selbstbehalt, showSelbstbehaltOptions : Bool, einkommenZumDurchschnittsberechnung : List StringFieldType }
completeElternteil alt =
    { haupttaetigkeit = alt.haupttaetigkeit
    , weitereEinkuenfte = alt.weitereEinkuenfte
    , abzugsposten = alt.abzugsposten
    , selbstbehalt = alt.selbstbehalt
    , showSelbstbehaltOptions = alt.showSelbstbehaltOptions
    , einkommenZumDurchschnittsberechnung = []
    }


completeModel : OldModel -> Model
completeModel alt =
    { monat = alt.monat
    , jahr = alt.jahr
    , kind =
        { alter = alt.kind.alter
        , alterInput = String.fromInt alt.kind.alter
        , mehrbedarf = alt.kind.mehrbedarf
        , sonderbedarf = alt.kind.sonderbedarf
        , erbrachteLeistungen = []
        , einkuenfte = alt.kind.einkuenfte
        , regelbedarf = alt.kind.regelbedarf
        }
    , vater = completeElternteil alt.vater
    , mutter = completeElternteil alt.mutter
    , kindergeldEmpfaenger = alt.kindergeldEmpfaenger
    , freitext = alt.freitext
    , showErgebnis = alt.showErgebnis
    , error = alt.error
    , qrResult = alt.qrResult
    , qrIsProcessing = alt.qrIsProcessing
    , showCameraScanner = alt.showCameraScanner
    , activeTab = alt.activeTab
    , showUeberUns = alt.showUeberUns
    , modalExportOpen = alt.modalExportOpen
    , customRegelbedarf = alt.customRegelbedarf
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


calculateAusgleichsanspruch : OldModel -> Ergebnis
calculateAusgleichsanspruch =
    Calculation.calculateAusgleichsanspruch << completeModel


calculateBereitsGezahlterZusatzbedarf : Person -> List ZusatzbedarfTyp -> List ZusatzbedarfTyp -> Float
calculateBereitsGezahlterZusatzbedarf person mehrbedarf sonderbedarf =
    Calculation.calculateBereitsGezahlterZusatzbedarf person mehrbedarf sonderbedarf []


{-| Erwartungswerte der Fall-Tests

Die zehn Fälle prüfen `calculateAusgleichsanspruch` Ende-zu-Ende, also den
Betrag, den Ansicht und PDF zeigen (vor dem Aufrunden auf volle Euro; negativ
heißt, die Zahlungsrichtung dreht sich). Wird die Berechnung bewusst geändert,
sind die betroffenen Werte fachlich zu prüfen, nicht stillschweigend anzupassen.

Historie: Am 29.11.2026 waren die Werte durch Ergebnisse einer Formel ersetzt
worden, die den Baranteil des Kindergelds doppelt verrechnet hat. Seit sie
entfernt ist, gelten für Fall 1 bis 9 wieder die ursprünglichen Beträge.
Fall 9 stand ursprünglich mit Minuszeichen da; von Hand nachgerechnet zahlt
der Vater (50,13 € Ausgleich + 63,75 € Betreuungsanteil), also positiv.

Fall 10 (beide nicht leistungsfähig) stand ursprünglich bei 63,75 € (nur
Betreuungsanteil). Jetzt 127,50 € (halbes Kindergeld): Der BGH hält dann auch
die hälftige Auskehrung des Baranteils für möglich („in Betracht kommen“),
das bleibt eine Einzelfallfrage.

Hinweis zu den Kindbedarf-Tests: Sie nutzen die aktuelle Signatur
`regelbedarf einkuenfte mehrbedarf sonderbedarf hälftigesKindergeld alter`.
Da Einkünfte Minderjähriger nur zur Hälfte angerechnet werden, ergeben sich
585,00 statt 550,00 und 437,50 statt 375,00; der Negativ-Test bekam 300 €
statt 150 € Einkünfte, damit die Deckelung auf 0 überhaupt greift.

Die Pauschale-Tests sind neu: Elterngeld zählt nicht zu den aktiven
Einkunftsarten (Nr. 2.5 der Leitlinien 2026), aktive Zusatzeinkünfte schon.
-}
suite : Test
suite =
    describe "Ausgleichsanspruch"
        [ test "Fall 1 Einfacher Test" <|
            \_ ->
                let
                    model =
                        { monat = "06"
                        , jahr = "2023"
                        , kind =
                            { alter = 10
                            , mehrbedarf = [ { kosten = "", bezeichnung = "", bezahltVon = Nothing } ]
                            , sonderbedarf = [ { kosten = "", bezeichnung = "", bezahltVon = Nothing } ]
                            , einkuenfte = [ { kosten = "", bezeichnung = "" } ]
                            , regelbedarf = ""
                            }
                        , vater =
                            { haupttaetigkeit = "5000"
                            , weitereEinkuenfte = [ { kosten = "300", bezeichnung = " " } ]
                            , abzugsposten = [ { kosten = " ", bezeichnung = "" } ]
                            , selbstbehalt = Angemessen "1650"
                            , showSelbstbehaltOptions = False
                            }
                        , mutter =
                            { haupttaetigkeit = "2500"
                            , weitereEinkuenfte = [ { kosten = "100", bezeichnung = " " } ]
                            , abzugsposten = [ { kosten = " ", bezeichnung = "" } ]
                            , selbstbehalt = Angemessen "1650"
                            , showSelbstbehaltOptions = False
                            }
                        , kindergeldEmpfaenger = Mutter
                        , freitext = ""
                        , error = Nothing
                        , showErgebnis = False
                        , showInfo = False
                        , qrResult = Nothing
                        , qrIsProcessing = False
                        , showCameraScanner = False
                        , activeTab = Left
                        , showUeberUns = False
                        , modalExportOpen = False
                        , customRegelbedarf = False
                        }

                    ergebnis =
                        calculateAusgleichsanspruch model

                    ausgleichsanspruch =
                        formatEuroRounded (Maybe.withDefault 0 ergebnis.ausgleichsanspruch)
                in
                Expect.equal ausgleichsanspruch "109,49"
        , test "Fall 2 Einfacher Test mit mehreren Eingaben" <|
            \_ ->
                let
                    model =
                        { monat = "01"
                        , jahr = "2023"
                        , kind =
                            { alter = 10
                            , mehrbedarf = [ { kosten = "80", bezeichnung = "Zahnspange", bezahltVon = Nothing } ]
                            , sonderbedarf = [ { kosten = "60", bezeichnung = "Hort", bezahltVon = Nothing } ]
                            , einkuenfte = [ { kosten = "", bezeichnung = "" } ]
                            , regelbedarf = ""
                            }
                        , vater =
                            { haupttaetigkeit = "5000"
                            , weitereEinkuenfte = [ { kosten = "300", bezeichnung = " " } ]
                            , abzugsposten = [ { kosten = "100", bezeichnung = "Abzugsposten 1" } ]
                            , selbstbehalt = Angemessen "1650"
                            , showSelbstbehaltOptions = False
                            }
                        , mutter =
                            { haupttaetigkeit = "2500"
                            , weitereEinkuenfte = [ { kosten = "100", bezeichnung = " " } ]
                            , abzugsposten = [ { kosten = "200", bezeichnung = "Abzugsposten 1" } ]
                            , selbstbehalt = Angemessen "1650"
                            , showSelbstbehaltOptions = False
                            }
                        , kindergeldEmpfaenger = Mutter
                        , freitext = ""
                        , error = Nothing
                        , showErgebnis = False
                        , showInfo = False
                        , qrResult = Nothing
                        , qrIsProcessing = False
                        , showCameraScanner = False
                        , activeTab = Left
                        , showUeberUns = False
                        , modalExportOpen = False
                        , customRegelbedarf = False
                        }

                    ergebnis =
                        calculateAusgleichsanspruch model

                    ausgleichsanspruch =
                        formatEuroRounded (Maybe.withDefault 0 ergebnis.ausgleichsanspruch)
                in
                Expect.equal ausgleichsanspruch "180,72"
        , test "Fall 3 Mehrere Abzugsposten" <|
            \_ ->
                let
                    model =
                        { monat = "06"
                        , jahr = "2023"
                        , kind =
                            { alter = 10
                            , mehrbedarf = [ { kosten = "80", bezeichnung = "Zahnspange", bezahltVon = Nothing } ]
                            , sonderbedarf = [ { kosten = "60", bezeichnung = "Hort", bezahltVon = Nothing } ]
                            , einkuenfte = [ { kosten = "", bezeichnung = "" } ]
                            , regelbedarf = ""
                            }
                        , vater =
                            { haupttaetigkeit = "5000"
                            , weitereEinkuenfte = [ { kosten = "300", bezeichnung = " " } ]
                            , abzugsposten =
                                [ { kosten = "100", bezeichnung = "Abzugsposten 1" }
                                , { kosten = "50", bezeichnung = "Abzugsposten 2" }
                                , { kosten = "30", bezeichnung = "Abzugsposten 3" }
                                , { kosten = "10", bezeichnung = "Abzugsposten 4" }
                                , { kosten = "5", bezeichnung = "Abzugsposten 5" }
                                ]
                            , selbstbehalt = Angemessen "1650"
                            , showSelbstbehaltOptions = False
                            }
                        , mutter =
                            { haupttaetigkeit = "2500"
                            , weitereEinkuenfte = [ { kosten = "100", bezeichnung = " " } ]
                            , abzugsposten =
                                [ { kosten = "100", bezeichnung = "Abzugsposten 1" }
                                , { kosten = "50", bezeichnung = "Abzugsposten 2" }
                                , { kosten = "10", bezeichnung = "Abzugsposten 3" }
                                , { kosten = "10", bezeichnung = "Abzugsposten 4" }
                                , { kosten = "10", bezeichnung = "Abzugsposten 5" }
                                ]
                            , selbstbehalt = Angemessen "1650"
                            , showSelbstbehaltOptions = False
                            }
                        , kindergeldEmpfaenger = Mutter
                        , freitext = ""
                        , error = Nothing
                        , showErgebnis = False
                        , showInfo = False
                        , qrResult = Nothing
                        , qrIsProcessing = False
                        , showCameraScanner = False
                        , activeTab = Left
                        , showUeberUns = False
                        , modalExportOpen = False
                        , customRegelbedarf = False
                        }

                    ergebnis =
                        calculateAusgleichsanspruch model

                    ausgleichsanspruch =
                        formatEuroRounded (Maybe.withDefault 0 ergebnis.ausgleichsanspruch)
                in
                Expect.equal ausgleichsanspruch "173,37"
        , test "Fall 4 Einfacher Test nur Vater hat Einkommen" <|
            \_ ->
                let
                    model =
                        { monat = "06"
                        , jahr = "2023"
                        , kind =
                            { alter = 10
                            , mehrbedarf = [ { kosten = "", bezeichnung = "", bezahltVon = Nothing } ]
                            , sonderbedarf = [ { kosten = "", bezeichnung = "", bezahltVon = Nothing } ]
                            , einkuenfte = [ { kosten = "", bezeichnung = "" } ]
                            , regelbedarf = ""
                            }
                        , vater =
                            { haupttaetigkeit = "5000"
                            , weitereEinkuenfte = [ { kosten = "300", bezeichnung = " " } ]
                            , abzugsposten = [ { kosten = " ", bezeichnung = "" } ]
                            , selbstbehalt = Angemessen "1650"
                            , showSelbstbehaltOptions = False
                            }
                        , mutter =
                            { haupttaetigkeit = ""
                            , weitereEinkuenfte = [ { kosten = "", bezeichnung = " " } ]
                            , abzugsposten = [ { kosten = " ", bezeichnung = "" } ]
                            , selbstbehalt = Angemessen "1650"
                            , showSelbstbehaltOptions = False
                            }
                        , kindergeldEmpfaenger = Mutter
                        , freitext = ""
                        , error = Nothing
                        , showErgebnis = False
                        , showInfo = False
                        , qrResult = Nothing
                        , qrIsProcessing = False
                        , showCameraScanner = False
                        , activeTab = Left
                        , showUeberUns = False
                        , modalExportOpen = False
                        , customRegelbedarf = False
                        }

                    ergebnis =
                        calculateAusgleichsanspruch model

                    ausgleichsanspruch =
                        formatEuroRounded (Maybe.withDefault 0 ergebnis.ausgleichsanspruch)
                in
                Expect.equal ausgleichsanspruch "214,50"
        , test "Fall 5 Komplexer Fall" <|
            \_ ->
                let
                    model =
                        { monat = "06"
                        , jahr = "2025"
                        , kind =
                            { alter = 15
                            , mehrbedarf = [ { kosten = "", bezeichnung = "", bezahltVon = Nothing } ]
                            , sonderbedarf = [ { kosten = "", bezeichnung = "", bezahltVon = Nothing } ]
                            , einkuenfte = [ { kosten = "", bezeichnung = "" } ]
                            , regelbedarf = ""
                            }
                        , vater =
                            { haupttaetigkeit = "4500"
                            , weitereEinkuenfte = [ { kosten = "200", bezeichnung = " " } ]
                            , abzugsposten = [ { kosten = "100", bezeichnung = "" } ]
                            , selbstbehalt = Benutzerdefiniert "1500"
                            , showSelbstbehaltOptions = False
                            }
                        , mutter =
                            { haupttaetigkeit = "5000"
                            , weitereEinkuenfte = [ { kosten = "300", bezeichnung = " " } ]
                            , abzugsposten = [ { kosten = "200", bezeichnung = "" } ]
                            , selbstbehalt = Angemessen "1750"
                            , showSelbstbehaltOptions = False
                            }
                        , kindergeldEmpfaenger = Mutter
                        , freitext = ""
                        , error = Nothing
                        , showErgebnis = False
                        , showInfo = False
                        , qrResult = Nothing
                        , qrIsProcessing = False
                        , showCameraScanner = False
                        , activeTab = Left
                        , showUeberUns = False
                        , modalExportOpen = False
                        , customRegelbedarf = False
                        }

                    ergebnis =
                        calculateAusgleichsanspruch model

                    ausgleichsanspruch =
                        formatEuroRounded (Maybe.withDefault 0 ergebnis.ausgleichsanspruch)
                in
                Expect.equal ausgleichsanspruch "149,20"
        , test "Fall 6 Einfacher Standardfall" <|
            \_ ->
                let
                    model =
                        { monat = "01"
                        , jahr = "2025"
                        , kind =
                            { alter = 5
                            , mehrbedarf = []
                            , sonderbedarf = []
                            , einkuenfte = []
                            , regelbedarf = ""
                            }
                        , vater =
                            { haupttaetigkeit = "3000"
                            , weitereEinkuenfte = []
                            , abzugsposten = []
                            , selbstbehalt = Angemessen "1750"
                            , showSelbstbehaltOptions = False
                            }
                        , mutter =
                            { haupttaetigkeit = "1800"
                            , weitereEinkuenfte = []
                            , abzugsposten = []
                            , selbstbehalt = Angemessen "1750"
                            , showSelbstbehaltOptions = False
                            }
                        , kindergeldEmpfaenger = Vater
                        , freitext = ""
                        , error = Nothing
                        , showErgebnis = False
                        , showInfo = False
                        , qrResult = Nothing
                        , qrIsProcessing = False
                        , showCameraScanner = False
                        , activeTab = Left
                        , showUeberUns = False
                        , modalExportOpen = False
                        , customRegelbedarf = False
                        }

                    ergebnis =
                        calculateAusgleichsanspruch model

                    ausgleichsanspruch =
                        formatEuroRounded (Maybe.withDefault 0 ergebnis.ausgleichsanspruch)
                in
                Expect.equal ausgleichsanspruch "389,42"
        , test "Fall 7 Beide Elternteile verdienen gleich viel" <|
            \_ ->
                let
                    model =
                        { monat = "02"
                        , jahr = "2025"
                        , kind =
                            { alter = 10
                            , mehrbedarf = []
                            , sonderbedarf = []
                            , einkuenfte = []
                            , regelbedarf = ""
                            }
                        , vater =
                            { haupttaetigkeit = "2800"
                            , weitereEinkuenfte = [ { kosten = "", bezeichnung = "" } ]
                            , abzugsposten = []
                            , selbstbehalt = Angemessen "1750"
                            , showSelbstbehaltOptions = False
                            }
                        , mutter =
                            { haupttaetigkeit = "2800"
                            , weitereEinkuenfte = [ { kosten = "", bezeichnung = "" } ]
                            , abzugsposten = []
                            , selbstbehalt = Angemessen "1750"
                            , showSelbstbehaltOptions = False
                            }
                        , kindergeldEmpfaenger = Mutter
                        , freitext = ""
                        , error = Nothing
                        , showErgebnis = False
                        , showInfo = False
                        , qrResult = Nothing
                        , qrIsProcessing = False
                        , showCameraScanner = False
                        , activeTab = Left
                        , showUeberUns = False
                        , modalExportOpen = False
                        , customRegelbedarf = False
                        }

                    ergebnis =
                        calculateAusgleichsanspruch model

                    ausgleichsanspruch =
                        formatEuroRounded (Maybe.withDefault 0 ergebnis.ausgleichsanspruch)
                in
                Expect.equal ausgleichsanspruch "127,50"
        , test "Fall 8 Hohe Mehrbedarfe" <|
            \_ ->
                let
                    model =
                        { monat = "03"
                        , jahr = "2025"
                        , kind =
                            { alter = 12
                            , mehrbedarf =
                                [ { kosten = "200", bezeichnung = "Nachhilfe", bezahltVon = Nothing }
                                , { kosten = "100", bezeichnung = "Sport", bezahltVon = Nothing }
                                ]
                            , sonderbedarf = []
                            , einkuenfte = []
                            , regelbedarf = ""
                            }
                        , vater =
                            { haupttaetigkeit = "4200"
                            , weitereEinkuenfte = []
                            , abzugsposten = [ { kosten = "150", bezeichnung = "" } ]
                            , selbstbehalt = Benutzerdefiniert "1600"
                            , showSelbstbehaltOptions = False
                            }
                        , mutter =
                            { haupttaetigkeit = "3000"
                            , weitereEinkuenfte = []
                            , abzugsposten = []
                            , selbstbehalt = Angemessen "1750"
                            , showSelbstbehaltOptions = False
                            }
                        , kindergeldEmpfaenger = Mutter
                        , freitext = ""
                        , error = Nothing
                        , showErgebnis = False
                        , showInfo = False
                        , qrResult = Nothing
                        , qrIsProcessing = False
                        , showCameraScanner = False
                        , activeTab = Left
                        , showUeberUns = False
                        , modalExportOpen = False
                        , customRegelbedarf = False
                        }

                    ergebnis =
                        calculateAusgleichsanspruch model

                    ausgleichsanspruch =
                        formatEuroRounded (Maybe.withDefault 0 ergebnis.ausgleichsanspruch)
                in
                Expect.equal ausgleichsanspruch "85,82"
        , test "Fall 9 Mutter mit mehreren Einkommen" <|
            \_ ->
                let
                    model =
                        { monat = "05"
                        , jahr = "2025"
                        , kind =
                            { alter = 7
                            , mehrbedarf = []
                            , sonderbedarf = []
                            , einkuenfte = []
                            , regelbedarf = ""
                            }
                        , vater =
                            { haupttaetigkeit = "2300"
                            , weitereEinkuenfte = []
                            , abzugsposten = []
                            , selbstbehalt = Angemessen "1750"
                            , showSelbstbehaltOptions = False
                            }
                        , mutter =
                            { haupttaetigkeit = "1800"
                            , weitereEinkuenfte =
                                [ { kosten = "120", bezeichnung = "" }
                                , { kosten = "80", bezeichnung = "" }
                                ]
                            , abzugsposten = []
                            , selbstbehalt = Benutzerdefiniert "1400"
                            , showSelbstbehaltOptions = False
                            }
                        , kindergeldEmpfaenger = Vater
                        , freitext = ""
                        , error = Nothing
                        , showErgebnis = False
                        , showInfo = False
                        , qrResult = Nothing
                        , qrIsProcessing = False
                        , showCameraScanner = False
                        , activeTab = Left
                        , showUeberUns = False
                        , modalExportOpen = False
                        , customRegelbedarf = False
                        }

                    ergebnis =
                        calculateAusgleichsanspruch model

                    ausgleichsanspruch =
                        formatEuroRounded (Maybe.withDefault 0 ergebnis.ausgleichsanspruch)
                in
                Expect.equal ausgleichsanspruch "113,88"
        , test "Fall 10 Beide Eltern mit sehr geringem Einkommen" <|
            \_ ->
                let
                    model =
                        { monat = "06"
                        , jahr = "2025"
                        , kind =
                            { alter = 4
                            , mehrbedarf = []
                            , sonderbedarf = []
                            , einkuenfte = []
                            , regelbedarf = ""
                            }
                        , vater =
                            { haupttaetigkeit = "1200"
                            , weitereEinkuenfte = []
                            , abzugsposten = []
                            , selbstbehalt = Angemessen "1750"
                            , showSelbstbehaltOptions = False
                            }
                        , mutter =
                            { haupttaetigkeit = "1000"
                            , weitereEinkuenfte = []
                            , abzugsposten = []
                            , selbstbehalt = Benutzerdefiniert "1400"
                            , showSelbstbehaltOptions = False
                            }
                        , kindergeldEmpfaenger = Mutter
                        , freitext = ""
                        , error = Nothing
                        , showErgebnis = False
                        , showInfo = False
                        , qrResult = Nothing
                        , qrIsProcessing = False
                        , showCameraScanner = False
                        , activeTab = Left
                        , showUeberUns = False
                        , modalExportOpen = False
                        , customRegelbedarf = False
                        }

                    ergebnis =
                        calculateAusgleichsanspruch model

                    ausgleichsanspruch =
                        formatEuroRounded (Maybe.withDefault 0 ergebnis.ausgleichsanspruch)
                in
                Expect.equal ausgleichsanspruch "127,50"
        , test "Kindbedarf zieht Einkünfte des Kindes ab" <|
            \_ ->
                let
                    kind =
                        { alter = 10
                        , mehrbedarf = [ { kosten = "80", bezeichnung = "Nachhilfe", bezahltVon = Nothing } ]
                        , sonderbedarf = [ { kosten = "40", bezeichnung = "Klassenfahrt", bezahltVon = Nothing } ]
                        , einkuenfte = [ { kosten = "70", bezeichnung = "Ausbildung" } ]
                        , regelbedarf = ""
                        }
                in
                Expect.equal (formatEuroRounded (calculateGesamtKindbedarf 500 kind.einkuenfte kind.mehrbedarf kind.sonderbedarf 0 kind.alter)) "585,00"
        , test "Kindbedarf zieht mehrere Einkünfte des Kindes ab" <|
            \_ ->
                let
                    kind =
                        { alter = 16
                        , mehrbedarf = []
                        , sonderbedarf = []
                        , einkuenfte =
                            [ { kosten = "75", bezeichnung = "Ausbildung" }
                            , { kosten = "50", bezeichnung = "Nebenjob" }
                            ]
                        , regelbedarf = ""
                        }
                in
                Expect.equal (formatEuroRounded (calculateGesamtKindbedarf 500 kind.einkuenfte kind.mehrbedarf kind.sonderbedarf 0 kind.alter)) "437,50"
        , test "Kindbedarf wird bei höheren Einkünften nicht negativ" <|
            \_ ->
                let
                    kind =
                        { alter = 8
                        , mehrbedarf = [ { kosten = "20", bezeichnung = "Sport", bezahltVon = Nothing } ]
                        , sonderbedarf = []
                        , einkuenfte = [ { kosten = "300", bezeichnung = "Einkünfte" } ]
                        , regelbedarf = ""
                        }
                in
                Expect.equal (formatEuroRounded (calculateGesamtKindbedarf 100 kind.einkuenfte kind.mehrbedarf kind.sonderbedarf 0 kind.alter)) "0,00"
        , test "Bereits gezahlter Zusatzbedarf summiert Mehrbedarf und Sonderbedarf für den Vater" <|
            \_ ->
                let
                    mehrbedarf =
                        [ { kosten = "25", bezeichnung = "Nachhilfe", bezahltVon = Just Vater }
                        , { kosten = "10", bezeichnung = "Sport", bezahltVon = Nothing }
                        ]

                    sonderbedarf =
                        [ { kosten = "80", bezeichnung = "Klassenfahrt", bezahltVon = Just Vater }
                        , { kosten = "50", bezeichnung = "Brille", bezahltVon = Just Mutter }
                        ]
                in
                Expect.equal (formatEuroRounded (calculateBereitsGezahlterZusatzbedarf Vater mehrbedarf sonderbedarf)) "105,00"
        , test "Bereits gezahlter Sonderbedarf wird nur der zahlenden Mutter gutgeschrieben" <|
            \_ ->
                let
                    mehrbedarf =
                        [ { kosten = "25", bezeichnung = "Nachhilfe", bezahltVon = Just Vater } ]

                    sonderbedarf =
                        [ { kosten = "50", bezeichnung = "Brille", bezahltVon = Just Mutter }
                        , { kosten = "30", bezeichnung = "Laptop", bezahltVon = Nothing }
                        ]
                in
                Expect.equal (formatEuroRounded (calculateBereitsGezahlterZusatzbedarf Mutter mehrbedarf sonderbedarf)) "50,00"
        ]


pauschaleSuite : Test
pauschaleSuite =
    describe "5-%-Pauschale"
        [ test "Elterngeld fließt nicht in die Pauschale ein" <|
            \_ ->
                calculatePauschale "2000"
                    [ { kosten = "1000", bezeichnung = "Elterngeld" } ]
                    |> Expect.within (Expect.Absolute 0.001) 100
        , test "Aktive Zusatzeinkünfte fließen in die Pauschale ein" <|
            \_ ->
                calculatePauschale "2000"
                    [ { kosten = "1000", bezeichnung = "Nebentätigkeit" } ]
                    |> Expect.within (Expect.Absolute 0.001) 150
        ]


{-| Rechenweg (Ansicht und PDF): Erwartungswerte aus dem freigegebenen Prototyp (prototyp/rechenweg).
-}
rechenwegModell : Float -> Float -> Int -> Model
rechenwegModell vater mutter alter =
    let
        basis =
            Tuple.first (Main.init ())

        eltern haupt =
            { haupttaetigkeit = String.fromFloat haupt
            , weitereEinkuenfte = []
            , abzugsposten = [ { bezeichnung = "Berufskosten (5 % Pauschale)", kosten = String.fromFloat (haupt * 0.05) } ]
            , selbstbehalt = Angemessen "1750"
            , showSelbstbehaltOptions = False
            , einkommenZumDurchschnittsberechnung = []
            }

        kind =
            basis.kind
    in
    { basis
        | monat = "Dezember"
        , jahr = "2026"
        , vater = eltern vater
        , mutter = eltern mutter
        , kind = { kind | alter = alter, alterInput = String.fromInt alter, mehrbedarf = [], sonderbedarf = [], erbrachteLeistungen = [], einkuenfte = [] }
    }
        |> Main.update (ToggleView ViewErgebnis)
        |> Tuple.first


rechenwegSuite : Test
rechenwegSuite =
    describe "Rechenweg"
        [ test "Standardfall: Vater zahlt der Mutter 21 €, vier Schritte" <|
            \_ ->
                Rechenweg.berechne (rechenwegModell 3600 2770 14)
                    |> Result.map (\rw -> ( rw.zahler, rw.zahlbetrag, List.length rw.schritte ))
                    |> Expect.equal (Ok ( Vater, 21, 4 ))
        , test "Obergrenze Residenzmodell übernommen: 147 € statt 241 €" <|
            \_ ->
                let
                    model =
                        rechenwegModell 4300 1950 10
                in
                Expect.equal
                    ( Result.map .zahlbetrag (Rechenweg.berechne model)
                    , Result.map .zahlbetrag (Rechenweg.berechne (Tuple.first (Main.update (ApplyHaftungsbetrag Vater 585.5 Vorschlag) model)))
                    )
                    ( Ok 241, Ok 147 )
        , test "Übernahme zurücknehmen stellt den berechneten Betrag wieder her" <|
            \_ ->
                rechenwegModell 4300 1950 10
                    |> Main.update (ApplyHaftungsbetrag Vater 585.5 Vorschlag)
                    |> Tuple.first
                    |> Main.update (ResetHaftungsbetrag Vater)
                    |> Tuple.first
                    |> (\m -> ( m.haftungsbetragQuelle, Result.map .zahlbetrag (Rechenweg.berechne m) ))
                    |> Expect.equal ( Nothing, Ok 241 )
        , test "PDF-Daten enthalten den Rechenweg mit Zahlbetrag" <|
            \_ ->
                Rechenweg.berechne (rechenwegModell 3600 2770 14)
                    |> Result.map (Rechenweg.encode >> Encode.encode 0 >> String.contains "\"zahlbetrag\":\"21\u{00A0}€\"")
                    |> Expect.equal (Ok True)
        , test "PDF-Daten ohne „Ihre Eingabe“ (sachliche Übersicht), Herkunftsart bleibt erhalten" <|
            \_ ->
                Rechenweg.berechne (rechenwegModell 3600 2770 14)
                    |> Result.map (Rechenweg.encode >> Encode.encode 0 >> (\json -> ( String.contains "Ihre Eingabe" json, String.contains "\"s\":\"Abzug\"" json )))
                    |> Expect.equal (Ok ( False, True ))
        , test "Einkommensgruppe: Centbeträge werden auf volle Euro aufgerundet" <|
            \_ ->
                [ 2499.99, 2500, 2500.0000001, 2500.5 ]
                    |> List.map (\einkommen -> Constants.getEinkommensgruppe "2026" einkommen 10 |> Maybe.map Tuple.first)
                    |> Expect.equal [ Just 2, Just 2, Just 2, Just 3 ]
        , test "Individuelle Festsetzung: unveränderter Elternteil bleibt unberührt" <|
            \_ ->
                let
                    model =
                        rechenwegModell 4300 1950 10

                    mutter =
                        (Calculation.calculateAusgleichsanspruch model).haftungsbetragMutter
                in
                Main.update (ApplyHaftungsbetraege 500 mutter Individuell) model
                    |> Tuple.first
                    |> (\m -> ( m.haftungsbetragVaterUebernommen, m.haftungsbetragMutterUebernommen ))
                    |> Expect.equal ( Just 500, Nothing )
        , test "Cent-Rundung: Saldo 21,00 € bleibt 21 € und wird nicht zu 22 €" <|
            \_ ->
                let
                    model =
                        rechenwegModell 3600 2850 10

                    ohneAbzuege elternteil =
                        { elternteil | abzugsposten = [] }
                in
                Rechenweg.berechne { model | vater = ohneAbzuege model.vater, mutter = ohneAbzuege model.mutter }
                    |> Result.map (\rw -> ( rw.zahler, rw.zahlbetrag ))
                    |> Expect.equal (Ok ( Mutter, 21 ))
        , test "Hinweis zum Baranteil nur, wenn beide nicht leistungsfähig sind" <|
            \_ ->
                [ rechenwegModell 1200 1000 4, rechenwegModell 3600 2770 14 ]
                    |> List.map (Rechenweg.berechne >> Result.map (Rechenweg.encode >> Encode.encode 0 >> String.contains "Barunterhalt entfallende Hälfte"))
                    |> Expect.equal [ Ok True, Ok False ]
        , describe "Status der Obergrenze (auf den Cent verglichen)"
            [ test "offen, wenn der Haftungsbetrag darüber liegt" <|
                \_ ->
                    Rechenweg.deckelStatusVon { uebernommen = Nothing, haftungsbetrag = 774.5, spiegel = 774.5, deckel = 585.5 }
                        |> Expect.equal (Just Rechenweg.Offen)
            , test "kein Hinweis bei Abweichung unter einem Cent" <|
                \_ ->
                    Rechenweg.deckelStatusVon { uebernommen = Nothing, haftungsbetrag = 585.504, spiegel = 585.504, deckel = 585.5 }
                        |> Expect.equal Nothing
            , test "übernommen, wenn der Betrag der Obergrenze entspricht" <|
                \_ ->
                    Rechenweg.deckelStatusVon { uebernommen = Just 585.5, haftungsbetrag = 585.5, spiegel = 774.5, deckel = 585.5 }
                        |> Expect.equal (Just Rechenweg.Uebernommen)
            , test "nicht nötig, wenn individuell darunter festgesetzt" <|
                \_ ->
                    Rechenweg.deckelStatusVon { uebernommen = Just 500, haftungsbetrag = 500, spiegel = 774.5, deckel = 585.5 }
                        |> Expect.equal (Just Rechenweg.Unter)
            , test "offen, wenn individuell darüber festgesetzt" <|
                \_ ->
                    Rechenweg.deckelStatusVon { uebernommen = Just 700, haftungsbetrag = 700, spiegel = 774.5, deckel = 585.5 }
                        |> Expect.equal (Just Rechenweg.Offen)
            ]
        ]
