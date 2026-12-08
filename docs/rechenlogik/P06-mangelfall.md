# P6 Mangelfall je Elternteil

[Übersicht](README.md) · zurück: [P5](P05-quote-einsatz.md) · weiter: [P7](P07-ausgleich.md) oder [P8](P08-volljaehrige.md)

Der Ablauf gilt für Vater und Mutter getrennt und über alle Kinder zusammen.

```mermaid
flowchart TD
  A(["Einsatzbeträge aller Kinder"]) --> B["R6.1 Vorrangige addieren"]
  B --> C{"R6.2 Reicht der verteilbare Betrag?"}
  C -- "ja" --> D["Volle Einsatzbeträge"]
  C -- "nein" --> E["R6.3 Alle im selben Verhältnis kürzen"]
  D --> F["R6.4 Rest für Nachrangige"]
  E --> F
  F --> G{"Reicht der Rest?"}
  G -- "ja" --> H(["Volle Einsatzbeträge"])
  G -- "nein" --> I(["R6.5 Im selben Verhältnis kürzen"])
```

| Nr. | Regel | Fundstelle | Code |
|---|---|---|---|
| R6.1 | Summe der Einsatzbeträge der vorrangigen Kinder | LL 23.1 | `Calculation.verteileMangelfall` |
| R6.2 | Gekürzt wird erst, wenn die Summe den verteilbaren Betrag um mehr als einen halben Cent übersteigt. | LL 23.1 | `kuerzen` |
| R6.3 | Haftungsbetrag = Einsatz × verteilbarer Betrag ÷ Summe der Einsätze | LL 23.3 | `kuerzen` |
| R6.4 | Rest = max(0, Betrag aus R5.4 − kleinerer Wert aus verteilbarem Betrag und Summe der Vorrangigen) (neu) | § 1609 BGB | `verteileMangelfall`, `rest` |
| R6.5 | Haftungsbetrag = Einsatz × Rest ÷ Summe der nachrangigen Einsätze (neu) | LL 23.3 | `kuerzen` |

Die Einsatzbeträge sind die Beträge aus P5 und nicht der Mindestunterhalt. Dazu siehe [B1](abweichungen.md). Eine Herabstufung in der Tabelle findet nicht statt.
