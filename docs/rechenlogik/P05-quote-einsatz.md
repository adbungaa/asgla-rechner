# P5 Rang, Quote und Einsatzbetrag

[Übersicht](README.md) · zurück: [P4](P04-bedarf.md) · weiter: [P6](P06-mangelfall.md)

Der Einsatzbetrag ist das, was ein Elternteil für ein Kind aufbringen müsste, bevor ein Mangelfall geprüft wird.

## Rang

```mermaid
flowchart TD
  A(["Kind"]) --> B{"Unter 18?"}
  B -- "ja" --> V(["R5.1 vorrangig"])
  B -- "nein" --> C{"18 bis 20 und privilegiert?"}
  C -- "ja" --> V
  C -- "nein" --> N(["R5.2 nachrangig (neu)"])
```

## Quote

Zuerst werden die vorrangigen Kinder gerechnet, einschließlich [P6](P06-mangelfall.md). Erst dann steht die Quote der nachrangigen fest.

```mermaid
flowchart TD
  A(["Kind und Elternteil"]) --> B{"Rang?"}
  B -- "vorrangig" --> C(["R5.3 Haftungsanteil aus P3"])
  B -- "nachrangig" --> D{"R5.4 Notwendiger Selbstbehalt gewählt?"}
  D -- "ja" --> E["Einkommen minus angemessenen Selbstbehalt"]
  D -- "nein" --> F["Verteilbarer Betrag aus P3"]
  E --> G["R5.5 minus Beträge der vorrangigen Kinder"]
  F --> G
  G --> H(["R5.6 Quote: eigener Rest durch beide Reste"])
```

## Einsatzbetrag

```mermaid
flowchart TD
  A(["Kind und Elternteil"]) --> B{"Volljährig?"}
  B -- "nein" --> C{"R5.7 Betrag von Hand übernommen?"}
  C -- "ja" --> D(["Übernommener Betrag"])
  C -- "nein" --> E(["R5.8 Quote mal Bedarf"])
  B -- "ja" --> F["Quote mal Bedarf"]
  F --> G{"Eigenes Einkommen in der Tabelle?"}
  G -- "ja" --> H["R5.9 Obergrenze: Zahlbetrag aus eigenem Einkommen"]
  G -- "nein" --> I["R5.10 Obergrenze: Regelbedarf minus Kindergeld"]
  H --> J["R5.11 plus Quote mal Zusatzbedarf"]
  I --> J
  J --> K(["R5.12 Kleinerer Wert zählt"])
```

| Nr. | Regel | Fundstelle | Code |
|---|---|---|---|
| R5.1 | Minderjährige und privilegiert Volljährige haben den ersten Rang. Privilegiert heißt: unverheiratet, im Haushalt eines Elternteils, in allgemeiner Schulausbildung. Der Rechner prüft nur Alter und Häkchen. | § 1609, § 1603 Abs. 2 Satz 2 BGB; LL Anhang 1 | `Calculation.istNachrangig` |
| R5.2 | Alle anderen Volljährigen sind nachrangig. | § 1609 BGB | `Calculation.istNachrangig` |
| R5.3 | Quote = Haftungsanteil aus R3.3 | § 1606 Abs. 3 Satz 1 BGB | `quoten` |
| R5.4 | Gegenüber nachrangigen Kindern gilt der angemessene Selbstbehalt. Ein eigener Betrag bleibt, wie er ist. (neu) | LL 13.3, 21.3.1; eigener Betrag: offen | `Calculation.masseNachrang` |
| R5.5 | Rest = max(0, Betrag aus R5.4 − Haftungsbeträge der vorrangigen Kinder nach P6) (neu) | OLG Jena 1 UF 122/03; für das Wechselmodell offen | `vorrangSumme` |
| R5.6 | Quote = eigener Rest ÷ Summe beider Reste, bei Summe 0 beide 0 (neu) | § 1606 Abs. 3 Satz 1 BGB | `quoten` |
| R5.7 | Nur bei Minderjährigen kann ein Betrag aus [P10](P10-hinweise.md) die Rechnung ersetzen. | BGH XII ZB 565/15 Rn. 24 | `einsatz` |
| R5.8 | Einsatz = Quote × Bedarf | § 1606 Abs. 3 Satz 1 BGB | `einsatz` |
| R5.9 | Zahlbetrag der vierten Altersstufe allein aus dem eigenen bereinigten Einkommen, das Einkommen auf volle Euro aufgerundet. (neu) | LL 13.3, Anhang 2; BGH XII ZR 34/03 | `obergrenze`, `Constants.getHoechstbetrag` |
| R5.10 | Ohne Tabellenwert: Regelbedarf des Kindes minus ganzes Kindergeld. Eine Untergrenze von 0 fehlt (siehe [A9](abweichungen.md)). (neu) | offen | `obergrenze` |
| R5.11 | Mehr- und Sonderbedarf kommen nach Quote zur Obergrenze hinzu. (neu) | offen | `obergrenze` |
| R5.12 | Einsatz = min(Quote × Bedarf, Obergrenze) (neu) | LL 13.3 | `einsatz` |
