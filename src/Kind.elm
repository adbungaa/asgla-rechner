module Kind exposing (..)

import Types exposing (BedarfsTyp(..), Haftungswahl, Kind, Model, Person(..), StringFieldType, ZusatzbedarfTyp)
import Utils.Format exposing (formatInputToFloat)



-- Module Logic Kind
-- Kindbedarf berechnen


calculateGesamtKindbedarf : Float -> List StringFieldType -> List ZusatzbedarfTyp -> List ZusatzbedarfTyp -> Float -> Int -> Float
calculateGesamtKindbedarf regelbedarf einkuenfte mehrbedarf sonderbedarf haelftigesKindergeld alter =
    let
        zusatzbedarfGes =
            List.sum (List.map (\item -> formatInputToFloat item.kosten |> Maybe.withDefault 0) mehrbedarf) + List.sum (List.map (\item -> formatInputToFloat item.kosten |> Maybe.withDefault 0) sonderbedarf)

        einkuenfteGes =
            if alter < 18 then
                List.sum (List.map (\item -> formatInputToFloat item.kosten |> Maybe.withDefault 0) einkuenfte) / 2

            else
                List.sum (List.map (\item -> formatInputToFloat item.kosten |> Maybe.withDefault 0) einkuenfte)
    in
    max 0 (regelbedarf + zusatzbedarfGes - einkuenfteGes - haelftigesKindergeld)



-- Hilfsfunktionen zur Verwaltung von Zusatzbedarf (Mehr- und Sonderbedarf)


addBedarf : BedarfsTyp -> Kind -> Kind
addBedarf bedarfsTyp =
    mitBedarfsliste bedarfsTyp
        (\liste ->
            if List.length liste < 5 then
                liste ++ [ { bezeichnung = "", kosten = "", bezahltVon = Nothing } ]

            else
                liste
        )


removeBedarf : BedarfsTyp -> Int -> Kind -> Kind
removeBedarf bedarfsTyp index =
    mitBedarfsliste bedarfsTyp (removeAt index)


updateBedarf : BedarfsTyp -> Int -> ZusatzbedarfTyp -> Kind -> Kind
updateBedarf bedarfsTyp index field =
    mitBedarfsliste bedarfsTyp (updateAt index (always field))


mitBedarfsliste : BedarfsTyp -> (List ZusatzbedarfTyp -> List ZusatzbedarfTyp) -> Kind -> Kind
mitBedarfsliste bedarfsTyp aendern kind =
    case bedarfsTyp of
        Mehrbedarf ->
            { kind | mehrbedarf = aendern kind.mehrbedarf }

        Sonderbedarf ->
            { kind | sonderbedarf = aendern kind.sonderbedarf }

        ErbrachteLeistungen ->
            { kind | erbrachteLeistungen = aendern kind.erbrachteLeistungen }



-- Verwaltung mehrerer Kinder


maxKinder : Int
maxKinder =
    6


keineHaftungswahl : Haftungswahl
keineHaftungswahl =
    { quelle = Nothing
    , vaterInput = ""
    , mutterInput = ""
    , vaterUebernommen = Nothing
    , mutterUebernommen = Nothing
    , vaterSpiegel = Nothing
    , mutterSpiegel = Nothing
    , formularOffen = False
    }


leeresKind : Kind
leeresKind =
    { alter = 0
    , alterInput = ""
    , mehrbedarf = [ { kosten = "", bezeichnung = "", bezahltVon = Nothing } ]
    , sonderbedarf = [ { kosten = "", bezeichnung = "", bezahltVon = Nothing } ]
    , erbrachteLeistungen = [ { kosten = "", bezeichnung = "", bezahltVon = Nothing } ]
    , einkuenfte = [ { kosten = "", bezeichnung = "" } ]
    , regelbedarf = ""
    , customRegelbedarf = False
    , kindergeldEmpfaenger = Mutter
    , privilegiert = False
    , haftung = keineHaftungswahl
    }


updateKind : Int -> (Kind -> Kind) -> Model -> Model
updateKind index aendern model =
    { model | kinder = updateAt index aendern model.kinder }


updateAt : Int -> (a -> a) -> List a -> List a
updateAt index aendern =
    List.indexedMap
        (\i item ->
            if i == index then
                aendern item

            else
                item
        )


removeAt : Int -> List a -> List a
removeAt index list =
    List.indexedMap Tuple.pair list
        |> List.filter (\( i, _ ) -> i /= index)
        |> List.map Tuple.second
