# P3 Selbstbehalt und Haftungsanteile

[Übersicht](README.md) · zurück: [P2](P02-einkommen.md) · weiter: [P4](P04-bedarf.md)

```mermaid
flowchart TD
  A(["Bereinigte Einkommen"]) --> B{"R3.1 Selbstbehalt je Elternteil"}
  B -- "angemessen (Vorgabe)" --> C["1.750 €"]
  B -- "notwendig, erwerbstätig" --> D["1.450 €"]
  B -- "notwendig, nicht erwerbstätig" --> E["1.200 €"]
  B -- "eigener Betrag" --> F["Eingabe"]
  C --> G["R3.2 Verteilbar: Einkommen minus Selbstbehalt, mindestens 0"]
  D --> G
  E --> G
  F --> G
  G --> H{"R3.3 Verteilbar zusammen über 0?"}
  H -- "nein" --> I["Beide Anteile 0 %"]
  H -- "ja" --> J["Anteil: eigener Betrag durch Summe"]
  I --> K["R3.4 Tabelleneinkommen: 0 €"]
  J --> L{"R3.5 Ein Anteil 0 %?"}
  L -- "ja" --> M["Nur Einkommen des anderen"]
  L -- "nein" --> N["R3.6 Beide Einkommen zusammen"]
```

| Nr. | Regel | Fundstelle | Code |
|---|---|---|---|
| R3.1 | Beträge für 2024 bis 2026 wie oben, für 2023: 1.650 €, 1.370 €, 1.120 €. Die Auswahl trifft die ausfüllende Person. Ein eigener Betrag bleibt auch bei einem Jahreswechsel stehen. | LL 21.2, 21.3.1, 21.5; BGH XII ZB 565/15 Rn. 41 f. | `Constants.selbstbehalte`, `Elternteil.updateSelbstbehalt` |
| R3.2 | verteilbar = max(0, bereinigtes Einkommen − Selbstbehalt) | LL 13.3; BGH XII ZB 565/15 | `Calculation.calculateVerteilbarerBetrag` |
| R3.3 | Anteil = verteilbar eines Elternteils ÷ Summe beider | § 1606 Abs. 3 Satz 1 BGB; LL 13.3 | `Calculation.calculateAnteil` |
| R3.4 | Kann keiner zahlen, gilt die unterste Einkommensgruppe. | offen | `gesamtEinkommen` |
| R3.5 | Hat ein Elternteil 0 %, bestimmt allein das Einkommen des anderen die Einkommensgruppe. Maßstab ist der gewählte Selbstbehalt. | OLG Karlsruhe 5 UF 49/23 Rz. 30, siehe [B4](abweichungen.md) | `gesamtEinkommen` |
| R3.6 | Sonst zählt die Summe beider bereinigten Einkommen. | LL 13.1.1 (Volljährige); Skript „Regelbedarf“ | `gesamtEinkommen` |
