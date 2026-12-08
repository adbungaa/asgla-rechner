module MehrereKinderTests exposing (suite)

import Calculation exposing (calculateAusgleichsanspruch, verteileMangelfall)
import Expect
import ImportExport exposing (decodeQRCodeData, encodeModeltoQRCode, getQRCodeUrl)
import Json.Decode as Decode
import Kind exposing (leeresKind)
import Test exposing (Test, describe, test)
import Types exposing (Elternteil, Kind, Model, Person(..), Selbstbehalt(..), Tab(..))
import Utils.Format exposing (formatEuroRounded)


elternteil : String -> Elternteil
elternteil einkommen =
    { haupttaetigkeit = einkommen
    , weitereEinkuenfte = []
    , abzugsposten = []
    , selbstbehalt = Angemessen "1750"
    , showSelbstbehaltOptions = False
    , einkommenZumDurchschnittsberechnung = []
    }


modell : String -> String -> List Kind -> Model
modell vater mutter kinder =
    { monat = "Januar"
    , jahr = "2026"
    , kinder = kinder
    , aktivesKind = 0
    , vater = elternteil vater
    , mutter = elternteil mutter
    , freitext = ""
    , showErgebnis = False
    , error = Nothing
    , qrResult = Nothing
    , qrIsProcessing = False
    , showCameraScanner = False
    , activeTab = Left
    , showUeberUns = False
    , modalExportOpen = False
    , durchschnittseinkommen = False
    }


kindMitAlter : Int -> Kind
kindMitAlter alter =
    { leeresKind | alter = alter, alterInput = String.fromInt alter }


bezahlt : Person -> String -> Kind -> Kind
bezahlt person betrag kind =
    { kind | erbrachteLeistungen = [ { kosten = betrag, bezeichnung = "Kleidung", bezahltVon = Just person } ] }


vorzeichenbehaftet : { a | zahler : Person, zahlbetrag : Float } -> Float
vorzeichenbehaftet ergebnis =
    if ergebnis.zahler == Vater then
        ergebnis.zahlbetrag

    else
        -ergebnis.zahlbetrag


cent : List Float -> List String
cent =
    List.map formatEuroRounded


haftungVater : Model -> List Float
haftungVater model =
    List.map .haftungsbetragVater (calculateAusgleichsanspruch model).kinder


suite : Test
suite =
    describe "Mehrere Kinder"
        [ test "Obergrenze Volljähriger ist nie negativ" <|
            \_ ->
                let
                    basis =
                        kindMitAlter 19

                    kind =
                        { basis | customRegelbedarf = True, regelbedarf = "100" }
                in
                (calculateAusgleichsanspruch (modell "12000" "2500" [ kind ])).kinder
                    |> List.map .unterhaltVater
                    |> Expect.equal [ 0 ]
        , describe "Mangelfallverteilung"
            [ test "gleichrangige Kinder werden mit demselben Faktor gekürzt" <|
                \_ ->
                    verteileMangelfall { vorrang = 1000, nachrang = 1000 }
                        [ ( False, 521.5 ), ( False, 426.5 ), ( False, 354.5 ) ]
                        |> cent
                        |> Expect.equal [ "400,38", "327,45", "272,17" ]
            , test "reicht das Geld, wird nichts gekürzt" <|
                \_ ->
                    verteileMangelfall { vorrang = 1000, nachrang = 1000 } [ ( False, 400 ), ( False, 600 ) ]
                        |> Expect.equal [ 400, 600 ]
            , test "nachrangige Kinder erhalten nur den Rest" <|
                \_ ->
                    verteileMangelfall { vorrang = 1000, nachrang = 1000 } [ ( True, 600 ), ( False, 600 ) ]
                        |> cent
                        |> Expect.equal [ "400,00", "600,00" ]
            , test "ohne Rest gehen nachrangige Kinder leer aus" <|
                \_ ->
                    verteileMangelfall { vorrang = 1000, nachrang = 700 } [ ( False, 1200 ), ( True, 300 ) ]
                        |> cent
                        |> Expect.equal [ "1000,00", "0,00" ]
            ]
        , describe "Gesamtrechnung"
            [ test "zwei gleiche Kinder ohne Mangelfall verdoppeln den Saldo" <|
                \_ ->
                    let
                        saldo kinder =
                            (calculateAusgleichsanspruch (modell "4000" "2500" kinder)).zahlbetrag

                        einzeln =
                            saldo [ kindMitAlter 8 ]
                    in
                    saldo [ kindMitAlter 8, kindMitAlter 8 ]
                        |> Expect.all
                            [ Expect.equal (2 * einzeln)
                            , \_ -> einzeln |> Expect.greaterThan 0
                            ]
            , test "gegenläufige Beträge werden saldiert" <|
                \_ ->
                    let
                        ergebnis =
                            calculateAusgleichsanspruch
                                (modell "3000" "3000" [ bezahlt Vater "400" (kindMitAlter 8), bezahlt Mutter "400" (kindMitAlter 8) ])
                    in
                    case ergebnis.kinder of
                        [ erstes, zweites ] ->
                            Expect.all
                                [ \_ -> Expect.notEqual erstes.zahler zweites.zahler
                                , \_ ->
                                    vorzeichenbehaftet ergebnis
                                        |> Expect.equal (vorzeichenbehaftet erstes + vorzeichenbehaftet zweites)
                                ]
                                ()

                        _ ->
                            Expect.fail "zwei Kinder erwartet"
            , test "im Mangelfall zahlt ein Elternteil für alle Kinder zusammen nur den verteilbaren Betrag" <|
                \_ ->
                    haftungVater (modell "2350" "2350" [ kindMitAlter 4, kindMitAlter 8, kindMitAlter 14 ])
                        |> List.sum
                        |> formatEuroRounded
                        |> Expect.equal "600,00"
            , test "bei notwendigem Selbstbehalt gilt für nicht privilegierte Volljährige der angemessene" <|
                \_ ->
                    let
                        basis =
                            modell "2000" "2000" [ kindMitAlter 19 ]

                        vater =
                            basis.vater

                        mitNotwendigem kind =
                            { basis | kinder = [ kind ], vater = { vater | selbstbehalt = NotwendigErwerbstaetig "1450" } }

                        volljaehrig =
                            kindMitAlter 19
                    in
                    ( haftungVater (mitNotwendigem volljaehrig) |> List.sum
                    , haftungVater (mitNotwendigem { volljaehrig | privilegiert = True }) |> List.sum
                    )
                        |> (\( nachrangig, privilegiert ) ->
                                Expect.all
                                    [ \_ -> formatEuroRounded nachrangig |> Expect.equal "250,00"
                                    , \_ -> privilegiert |> Expect.greaterThan nachrangig
                                    ]
                                    ()
                           )
            ]
        , test "bei Volljährigen deckt das volle Kindergeld den Bedarf und wird nicht zwischen den Eltern verrechnet" <|
            \_ ->
                (calculateAusgleichsanspruch (modell "2600" "2300" [ kindMitAlter 8, kindMitAlter 14, kindMitAlter 19 ])).kinder
                    |> List.drop 2
                    |> List.map (\k -> ( formatEuroRounded k.kindergeldAbzug, k.haftungsbetragVater + k.haftungsbetragMutter, k.zahlbetrag ))
                    |> Expect.equal [ ( "259,00", 0, 0 ) ]
        , describe "Volljährige"
            [ test "ihr Unterhalt geht ans Kind, mit Obergrenze, und nicht in den Elternsaldo" <|
                \_ ->
                    let
                        ergebnis =
                            calculateAusgleichsanspruch (modell "4000" "2500" [ kindMitAlter 8, kindMitAlter 14, kindMitAlter 19 ])
                    in
                    ( ergebnis.zahlbetrag
                    , ergebnis.kinder |> List.drop 2 |> List.map (\k -> ( k.unterhaltVater, k.unterhaltMutter, k.fehlbetrag ))
                    )
                        |> Expect.equal ( 210, [ ( 635, 243, 92 ) ] )
            , test "vor der Quote werden die Beträge der vorrangigen Kinder abgezogen" <|
                \_ ->
                    let
                        basis =
                            modell "4000" "2500" [ kindMitAlter 8, kindMitAlter 19 ]

                        vater =
                            basis.vater
                    in
                    (calculateAusgleichsanspruch { basis | vater = { vater | selbstbehalt = NotwendigErwerbstaetig "1450" } }).kinder
                        |> List.drop 1
                        |> List.map (\k -> formatEuroRounded (k.quoteVater * 100))
                        |> Expect.equal [ "74,10" ]
            , test "nur volljährige Kinder ergeben keinen Ausgleich zwischen den Eltern" <|
                \_ ->
                    (calculateAusgleichsanspruch (modell "4000" "2500" [ kindMitAlter 19, kindMitAlter 22 ])).zahlbetrag
                        |> Expect.equal 0
            ]
        , describe "Speichern und Laden"
            [ test "eine alte Datei mit einem Kind wird weiter gelesen" <|
                \_ ->
                    """{"mo":"Mai","ja":"2025","ki":{"alt":7,"mehr":[],"sonder":[],"eink":[],"reg":"800"},"vat":{"hp":"3000","we":[],"abz":[],"slb":{"typ":"Angemessen","betrag":"1750"}},"mut":{"hp":"2000","we":[],"abz":[],"slb":{"typ":"Angemessen","betrag":"1750"}},"kemp":"Vater","frei":"","togCustomReg":true}"""
                        |> Decode.decodeString decodeQRCodeData
                        |> Result.map (.kinder >> List.map (\k -> ( k.alter, k.kindergeldEmpfaenger, k.customRegelbedarf )))
                        |> Expect.equal (Ok [ ( 7, Vater, True ) ])
            , test "drei Kinder überstehen Speichern und Laden" <|
                \_ ->
                    let
                        volljaehrig =
                            kindMitAlter 18

                        angaben =
                            List.map (\k -> ( k.alter, k.kindergeldEmpfaenger, ( k.privilegiert, k.customRegelbedarf ) ))

                        kinder =
                            [ kindMitAlter 3
                            , { volljaehrig | privilegiert = True, kindergeldEmpfaenger = Vater }
                            , bezahlt Mutter "50" { volljaehrig | alter = 9, customRegelbedarf = True, regelbedarf = "900" }
                            ]
                    in
                    encodeModeltoQRCode (modell "3000" "2000" kinder)
                        |> Decode.decodeString decodeQRCodeData
                        |> Result.map (.kinder >> angaben)
                        |> Expect.equal (Ok (angaben kinder))
            , test "sechs Kinder mit Zusatzkosten passen in einen QR-Code" <|
                \_ ->
                    List.repeat 6 (bezahlt Mutter "50" (kindMitAlter 9))
                        |> modell "3000" "2000"
                        |> encodeModeltoQRCode
                        |> getQRCodeUrl
                        |> Expect.notEqual Nothing
            ]
        ]
