module Types exposing
    ( AktionBedarf(..)
    , AktionCameraScanner(..)
    , AktionExport(..)
    , AktionImportFile(..)
    , AktionPosten(..)
    , AktionToggleViewComponent(..)
    , AktionUpdate(..)
    , AktionUpdateElternDaten(..)
    , AktionUpdateKind(..)
    , BedarfsTyp(..)
    , Einkommensgruppe
    , Elternteil
    , Ergebnis
    , KindErgebnis
    , FileType(..)
    , HaftungsbetragQuelle(..)
    , Haftungswahl
    , Jahrgangstabelle
    , Kind
    , Model
    , MonthYear
    , Msg(..)
    , Person(..)
    , PostenType(..)
    , Selbstbehalt(..)
    , StringFieldType
    , Tab(..)
    , TabelleEintrag
    , ZusatzbedarfTyp
    )

import File exposing (File)


type alias Model =
    { monat : String
    , jahr : String
    , kinder : List Kind
    , aktivesKind : Int
    , vater : Elternteil
    , mutter : Elternteil
    , freitext : String
    , showErgebnis : Bool
    , error : Maybe String
    , qrResult : Maybe String
    , qrIsProcessing : Bool
    , showCameraScanner : Bool
    , activeTab : Tab
    , showUeberUns : Bool
    , modalExportOpen : Bool
    , durchschnittseinkommen : Bool
    }


type alias Elternteil =
    { haupttaetigkeit : String
    , weitereEinkuenfte : List StringFieldType
    , abzugsposten : List StringFieldType
    , selbstbehalt : Selbstbehalt
    , showSelbstbehaltOptions : Bool
    , einkommenZumDurchschnittsberechnung : List StringFieldType
    }


type alias Kind =
    { alter : Int
    , alterInput : String
    , mehrbedarf : List ZusatzbedarfTyp
    , sonderbedarf : List ZusatzbedarfTyp
    , erbrachteLeistungen : List ZusatzbedarfTyp
    , einkuenfte : List StringFieldType
    , regelbedarf : String
    , customRegelbedarf : Bool
    , kindergeldEmpfaenger : Person

    -- Nur bei 18 bis 20 Jahren von Bedeutung (§ 1603 Abs. 2 Satz 2 BGB)
    , privilegiert : Bool
    , haftung : Haftungswahl
    }


{-| Vorschlag oder manuelle (individuelle) Eingabe der Haftungsbeträge eines Kindes.
-}
type alias Haftungswahl =
    { quelle : Maybe HaftungsbetragQuelle
    , vaterInput : String
    , mutterInput : String
    , vaterUebernommen : Maybe Float
    , mutterUebernommen : Maybe Float
    , vaterSpiegel : Maybe Float
    , mutterSpiegel : Maybe Float
    , formularOffen : Bool
    }


type alias Ergebnis =
    { einkommenVater : Float
    , weitereEinkuenfteVater : Float
    , einkommenMutter : Float
    , weitereEinkuenfteMutter : Float
    , bereinigtesEinkommenVater : Float
    , bereinigtesEinkommenMutter : Float
    , gesamtEinkommen : Float
    , gesamtAbzugVater : Float
    , gesamtAbzugMutter : Float
    , haftungsanteilVater : Float
    , haftungsanteilMutter : Float
    , verteilbarerBetragVater : Float
    , verteilbarerBetragMutter : Float
    , verteilbarerBetragGesamt : Float
    , kinder : List KindErgebnis

    -- Saldo über alle Kinder
    , zahler : Person
    , empfaenger : Person
    , zahlbetrag : Float
    }


type alias KindErgebnis =
    { regelbedarf : Maybe Float
    , gesamtbedarf : Float
    , nachrangig : Bool
    , betreuungsanteil : Float
    , kindergeldAbzug : Float
    , kindergeldAnrechnung : Float
    , quoteVater : Float
    , quoteMutter : Float
    , nachrangMasse : Maybe { masseVater : Float, masseMutter : Float, vorrangVater : Float, vorrangMutter : Float }
    , obergrenzeVater : Float
    , obergrenzeMutter : Float
    , unterhaltVater : Float
    , unterhaltMutter : Float
    , fehlbetrag : Float
    , baranteilVater : Float
    , baranteilMutter : Float
    , haftungsbetragVaterVorBegrenzung : Float
    , haftungsbetragMutterVorBegrenzung : Float
    , haftungsbetragVater : Float
    , haftungsbetragMutter : Float
    , anteilVaterGesamtbedarf : Float
    , anteilMutterGesamtbedarf : Float
    , differenzAnteil : Float
    , auszugleichenderBetrag : Float
    , ausgleichsanspruch : Float
    , anspruchsberechtigt : Person
    , nichtanspruchsberechtigt : Person
    , zahler : Person
    , empfaenger : Person
    , zahlbetrag : Float
    }


type alias MonthYear =
    { month : String
    , year : String
    }


type alias Einkommensgruppe =
    { einkommenVon : Int
    , einkommenBis : Int
    , regelbedarf : Float
    }


type alias TabelleEintrag =
    { altersgruppe : String
    , einkommensgruppen : List Einkommensgruppe
    }


type alias Jahrgangstabelle =
    { jahr : String
    , eintraege : List TabelleEintrag
    }


type Person
    = Vater
    | Mutter


type HaftungsbetragQuelle
    = Vorschlag
    | Individuell


type Selbstbehalt
    = Angemessen String
    | NotwendigErwerbstaetig String
    | NotwendigNichtErwerbstaetig String
    | Benutzerdefiniert String


type alias ZusatzbedarfTyp =
    { kosten : String
    , bezeichnung : String
    , bezahltVon : Maybe Person
    }


type alias StringFieldType =
    { kosten : String
    , bezeichnung : String
    }


type AktionUpdateElternDaten
    = UpdateHaupttaetigkeit String
    | ChangePosten AktionPosten
    | UpdateSelbstbehalt Selbstbehalt
    | ApplyDurchschnittseinkommen


type AktionPosten
    = AddPosten PostenType
    | RemovePosten PostenType Int
    | UpdatePosten PostenType Int StringFieldType
    | AddAbzugsVorlage String String


type PostenType
    = Abzugsposten
    | WeitereEinkuenfte
    | EinkommenzumDurchschnittsberechnung


type AktionUpdateKind
    = UpdateAlter String
    | AddEinkuenfte
    | RemoveEinkuenfte Int
    | UpdateEinkuenfte Int StringFieldType
    | ChangeBedarf AktionBedarf
    | UpdateRegelbedarf String
    | UpdateKindergeldEmpfaenger Person
    | ToggleCustomRegelbedarf
    | TogglePrivilegiert


type AktionBedarf
    = AddBedarf BedarfsTyp
    | RemoveBedarf BedarfsTyp Int
    | UpdateBedarf BedarfsTyp Int ZusatzbedarfTyp


type BedarfsTyp
    = Mehrbedarf
    | Sonderbedarf
    | ErbrachteLeistungen


type FileType
    = ImageFile
    | JsonFile


type Tab
    = Left
    | Middle
    | Right


type AktionImportFile
    = OpenFile FileType
    | OnFileSelected FileType File
    | OnFileRead String
    | QRDecoded String
    | QRError String


type AktionCameraScanner
    = OpenCameraContainer
    | StopCameraScanner
    | CameraScannerStarted Bool


type AktionExport
    = ExportPdf
    | CopyJsonToClipboard
    | DownloadJson
    | DownloadQrCode


type AktionToggleViewComponent
    = ViewErgebnis
    | ToggleSelbstbehaltOptions Person
    | ToggleUeberUns
    | ToggleSaveModal
    | Select Tab
    | ToggleDurchschnittseinkommen


type AktionUpdate
    = UpdateMonat String
    | UpdateJahr String
    | UpdateFreitext String
    | GetMonthYear MonthYear


type Msg
    = Update AktionUpdate
    | UpdateKindDaten Int AktionUpdateKind
    | UpdateElternDaten Person AktionUpdateElternDaten
    | ImportFile AktionImportFile
    | CameraScanner AktionCameraScanner
    | ToggleView AktionToggleViewComponent
    | Export AktionExport
    | OpenSkriptPdf
    | EditSelbstbehalt Person
    | UpdateHaftungsbetragInput Int Person String
    | ApplyHaftungsbetraege Int (Maybe Float) (Maybe Float)
    | ApplyHaftungsbetrag Int Person Float
    | ToggleVorschlagHft Int
    | AddKind
    | RemoveKind Int
    | SelectKind Int
