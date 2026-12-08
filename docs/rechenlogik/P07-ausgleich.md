# P7 Ausgleich zwischen den Eltern (minderjährige Kinder)

[Übersicht](README.md) · zurück: [P6](P06-mangelfall.md) · weiter: [P9](P09-saldo.md)

```mermaid
flowchart TD
  A(["Haftungsbeträge aus P6"]) --> B["R7.1 minus selbst getragene Kosten"]
  B --> C["R7.2 plus halbes Kindergeld beim Bezieher"]
  C --> D["R7.3 Unterschied halbieren"]
  D --> E{"R7.4 Wer hat den kleineren Betrag?"}
  E --> F{"R7.5 Bezieht diese Person das Kindergeld?"}
  F -- "nein" --> G["Hälfte plus 1/4 Kindergeld"]
  F -- "ja" --> H["Hälfte minus 1/4 Kindergeld"]
  G --> I{"R7.6 Ergebnis negativ?"}
  H --> I
  I -- "nein" --> J["Der andere Elternteil zahlt"]
  I -- "ja" --> K["Zahlrichtung dreht sich"]
  J --> L(["R7.7 Auf volle Euro aufrunden"])
  K --> L
```

| Nr. | Regel | Fundstelle | Code |
|---|---|---|---|
| R7.1 | Abgezogen werden die vom Elternteil bezahlten Posten aus Mehrbedarf, Sonderbedarf und erbrachten Leistungen, ohne Obergrenze. | BGH XII ZB 565/15 Rn. 44; § 362 BGB; siehe [B3](abweichungen.md) | `calculateBereitsGezahlterZusatzbedarf` |
| R7.2 | Wer das Kindergeld bezieht, bekommt die Hälfte hinzugerechnet. | BGH XII ZB 565/15 Rn. 47 ff. | `ausgleichFuerKind`, `nachAnrechnung` |
| R7.3 | Betrag = Unterschied der beiden Werte ÷ 2 | BGH XII ZB 565/15 | `auszugleichenderBetrag` |
| R7.4 | Anspruchsberechtigt ist, wer nach R7.2 weniger trägt. Bei Gleichstand rechnet der Rechner den Vater als anspruchsberechtigt. | Skript „Kindergeldverrechnung“ | `anspruchsberechtigt` |
| R7.5 | Das Viertel des Kindergelds (Betreuungsanteil) steht dem Elternteil zu, der es nicht bezieht. | BGH XII ZB 45/15 Rz. 31 ff. | `ausgleichsanspruch` |
| R7.6 | Ist das Ergebnis negativ, zahlt die anspruchsberechtigte Person. | rechnerische Folge | `zahler` |
| R7.7 | Erst auf Cent runden, dann den Betrag auf volle Euro aufrunden. | LL 24 | `zahlbetrag` |
