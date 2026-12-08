# P4 Bedarf je Kind

[Übersicht](README.md) · zurück: [P3](P03-haftungsanteile.md) · weiter: [P5](P05-quote-einsatz.md)

```mermaid
flowchart TD
  A(["Kind"]) --> B{"R4.1 Eigener Regelbedarf?"}
  B -- "ja" --> C["Eingabe verwenden"]
  B -- "nein" --> D["R4.2 Tabellenwert nach Alter und Einkommen"]
  C --> E["R4.3 plus Mehr- und Sonderbedarf"]
  D --> E
  E --> F{"Kind volljährig?"}
  F -- "nein" --> G["R4.4 minus halbes Kindeseinkommen<br/>R4.5 minus halbes Kindergeld"]
  F -- "ja" --> H["R4.4 minus ganzes Kindeseinkommen<br/>R4.5 minus ganzes Kindergeld (neu)"]
  G --> I(["R4.6 Bedarf, mindestens 0"])
  H --> I
```

| Nr. | Regel | Fundstelle | Code |
|---|---|---|---|
| R4.1 | Ein eigener Regelbedarf ersetzt den Tabellenwert, etwa über 11.200 € (2023: 11.000 €) oder bei anderer Einstufung. | LL Anhang 1, 11.2 | `kind.customRegelbedarf` |
| R4.2 | Altersstufen 0–5, 6–11, 12–17 und ab 18. Einkommensgruppe nach P3; zur Einordnung wird das Einkommen auf volle Euro aufgerundet. | LL 11, 13.1.1, Anhang 1 | `Constants.getRegelbedarf` |
| R4.3 | Alle eingetragenen Posten für Mehr- und Sonderbedarf werden addiert. | § 1610 Abs. 2 BGB; LL 12.4 | `Kind.calculateGesamtKindbedarf` |
| R4.4 | Minderjährige: die Hälfte des Einkommens. Volljährige: das ganze. | LL 12.2, 13.2 | `Kind.calculateGesamtKindbedarf` |
| R4.5 | Kindergeld 2023 und 2024: 250 €, 2025: 255 €, 2026: 259 €. | § 1612b Abs. 1 BGB; LL 14 | `Calculation.kindergeldAbzug` |
| R4.6 | max(0, Regelbedarf + Zusatzbedarf − Einkommen − Kindergeldanteil) | § 1610 BGB | `Kind.calculateGesamtKindbedarf` |
