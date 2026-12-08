# P9 Saldo und Ergebnis

[Übersicht](README.md) · zurück: [P7](P07-ausgleich.md), [P8](P08-volljaehrige.md) · weiter: [P10](P10-hinweise.md)

```mermaid
flowchart TD
  A(["Ergebnisse aller Kinder"]) --> B["R9.1 Beträge der Minderjährigen verrechnen"]
  B --> C{"R9.2 Saldo"}
  C -- "Vater schuldet mehr" --> D["Vater zahlt an Mutter"]
  C -- "Mutter schuldet mehr" --> E["Mutter zahlt an Vater"]
  C -- "null" --> F["Betrag 0 €, Richtung vom ersten Kind"]
  D --> G(["R9.3 Zahlungen an Volljährige getrennt ausweisen"])
  E --> G
  F --> G
```

| Nr. | Regel | Fundstelle | Code |
|---|---|---|---|
| R9.1 | Die je Kind aufgerundeten Beträge werden addiert, gegenläufige heben sich auf. (neu) | offen | `saldo` |
| R9.2 | Der Saldo bestimmt, wer zahlt. Sind alle Kinder volljährig, ist er null. Bei Saldo null übernimmt der Rechner die Zahlerrolle des ersten Kindes der Liste; Karte und PDF können dann „zahlt 0,00 €“ ausweisen. | rechnerische Folge | `zahler`, `zahlbetrag` |
| R9.3 | Ergebniskarte und PDF zeigen für volljährige Kinder je Elternteil die Zahlung. (neu) | § 1606 Abs. 3 Satz 1 BGB | `View/Components.elm`, `ImportExport.elm`, `public/app.js` |
