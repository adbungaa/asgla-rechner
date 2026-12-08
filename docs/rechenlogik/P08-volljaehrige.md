# P8 Zahlung an volljährige Kinder

[Übersicht](README.md) · zurück: [P6](P06-mangelfall.md) · weiter: [P9](P09-saldo.md)

Alle Regeln dieser Seite sind neu.

```mermaid
flowchart TD
  A(["Haftungsbeträge aus P6"]) --> B["R8.1 Je Elternteil auf volle Euro aufrunden"]
  B --> C["R8.2 Jeder zahlt direkt an das Kind"]
  C --> D{"R8.3 Bedarf gedeckt?"}
  D -- "nein" --> E["Fehlbetrag anzeigen"]
  D -- "ja" --> F
  E --> F["R8.4 Getragene Kosten nur anzeigen"]
  F --> G(["Kein Ausgleich zwischen den Eltern"])
```

| Nr. | Regel | Fundstelle | Code |
|---|---|---|---|
| R8.1 | Betrag je Elternteil, erst auf Cent gerundet, dann auf volle Euro aufgerundet | LL 24; § 1612a Abs. 2 Satz 2 BGB entsprechend | `unterhaltVater`, `unterhaltMutter` |
| R8.2 | Jeder Elternteil schuldet seinen eigenen Teil. Es gibt keinen Betreuungsanteil und keine Verrechnung des Kindergelds. | § 1606 Abs. 3 Satz 1, § 1612b Abs. 1 Satz 1 Nr. 2 BGB; BGH XII ZB 45/15, XII ZB 565/15, IVb ZR 69/84 | `kindErgebnis` |
| R8.3 | Fehlbetrag = max(0, Bedarf − beide Zahlungen). Er wird nicht auf den anderen Elternteil umgelegt. | höchstrichterlich offen | `fehlbetrag` |
| R8.4 | Bereits direkt getragene Kosten mindern die Zahlung nicht. | § 1612 Abs. 1 und 2 BGB, umstritten | `kindErgebnis` |
