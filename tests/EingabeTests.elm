module EingabeTests exposing (suite)

import Constants exposing (getRegelbedarf)
import Elternteil exposing (calculatePauschale)
import Expect
import Test exposing (Test, describe, test)
import Utils.Format exposing (formatInputToFloat)
import Utils.Validation exposing (validateAgeOrBirthday)


suite : Test
suite =
    describe "Eingaben"
        [ test "Punkt in Beträgen ist ungültig" <|
            \_ ->
                List.map formatInputToFloat [ "2.500", "1.000,50", "2500,50", "2500" ]
                    |> Expect.equal [ Nothing, Nothing, Just 2500.5, Just 2500 ]
        , test "Cent-Beträge zwischen zwei Einkommensgruppen finden die höhere" <|
            \_ ->
                getRegelbedarf "2026" 2100.5 8
                    |> Expect.equal (Just 586)
        , test "Geburtsdatum nicht in der Zukunft und höchstens 30 Jahre zurück" <|
            \_ ->
                [ "01.02.2026", "01.01.1995", "31", "01.01.2026", "01.01.1996", "30" ]
                    |> List.map (\eingabe -> validateAgeOrBirthday "Januar" "2026" eingabe == Nothing)
                    |> Expect.equal [ False, False, False, True, True, True ]
        , test "Keine 5-%-Pauschale aus selbstständiger Tätigkeit" <|
            \_ ->
                calculatePauschale "1000"
                    [ { bezeichnung = "Selbstständige Tätigkeit", kosten = "500" }
                    , { bezeichnung = "Fiktives Einkommen", kosten = "200" }
                    ]
                    |> Expect.within (Expect.Absolute 0.001) 60
        ]
