# P1 Eingaben prüfen

[Übersicht](README.md) · weiter: [P2](P02-einkommen.md)

```mermaid
flowchart TD
  A(["Eingaben"]) --> B["R1.1 Jahr und Monat festlegen"]
  B --> M{"R1.9 Import aus Datei oder QR-Code?"}
  M -- "ja" --> N["Gespeicherte Werte übernehmen"]
  N --> I
  M -- "nein" --> C{"R1.2 Alter als Zahl?"}
  C -- "ja" --> E["Alter übernehmen"]
  C -- "Geburtsdatum" --> D["R1.3 Alter zum Berechnungsmonat"]
  D --> F
  E --> F["R1.4 Beträge als Zahl lesen"]
  F --> G{"R1.5 Durchschnitt übernommen?"}
  G -- "ja" --> H["Mittelwert als Haupteinkommen"]
  G -- "nein" --> I
  H --> I(["Klick auf Berechnen"])
  I --> J["R1.6 Anpassungen von Hand löschen"]
  J --> R["Rechnung P2 bis P9 läuft im Hintergrund"]
  R --> K{"R1.7 Eingaben gültig?"}
  K -- "nein" --> X(["Abbruch: Fehlermeldung"])
  K -- "ja" --> L{"R1.8 Regelbedarf für jedes Kind?"}
  L -- "nein" --> Y(["Abbruch: Regelbedarf selbst eintragen"])
  L -- "ja" --> Z(["Ergebnis anzeigen"])
```

| Nr. | Regel | Fundstelle | Code |
|---|---|---|---|
| R1.1 | Voreingestellt sind der laufende Monat und das laufende Jahr, wenn es zwischen 2023 und 2026 liegt, sonst 2026. | Festlegung des Rechners | `Main.elm`, `GetMonthYear` |
| R1.2 | Alter von 0 bis 120 Jahren oder Geburtsdatum im Format TT.MM.JJJJ (ab 1900). Ein bis sechs Kinder. | Festlegung des Rechners | `Utils/Validation.elm`, `Kind.maxKinder` |
| R1.3 | Alter = Berechnungsjahr minus Geburtsjahr. Liegt der Geburtsmonat nach dem Berechnungsmonat, ein Jahr weniger. Im Geburtstagsmonat gilt schon das neue Alter. Das Alter wird bei jedem Tastendruck neu gelesen; ergibt die fertige Eingabe kein zulässiges Alter, bleibt der letzte gültige Zwischenwert (siehe [A6](abweichungen.md)). | § 1612a Abs. 3 BGB; LL Anhang 1 | `Validation.calculateAge` |
| R1.4 | Steht genau ein Punkt oder Komma in der Zahl, ist es das Dezimalzeichen. Kommen beide vor, ist das hintere das Dezimalzeichen und das andere wird entfernt. Dasselbe Zeichen mehrfach ohne das andere (1.000.000) ist ungültig. Gerundet wird auf Cent. | Festlegung des Rechners, siehe [A1](abweichungen.md) | `Format.formatInputToFloat` |
| R1.5 | Wahlweise Mittelwert aus bis zu zwölf Monatswerten. Leere Felder zählen nicht mit. Beim Einschalten dieses Modus werden die weiteren Einkünfte beider Eltern gelöscht und kommen beim Ausschalten nicht zurück. Die Monatsauswahl ist ausgeblendet, der eingestellte Monat bestimmt aber weiter das Alter. | LL 1.2 (Umlage auf ein Jahr) | `Elternteil.calculateDurchschnittseinkommen` |
| R1.6 | Jede neue Berechnung verwirft von Hand gesetzte Haftungsbeträge. | Festlegung des Rechners | `Main.resetHaftungswerte` |
| R1.7 | Gültig, wenn die Haupteinkommen zusammen über 0 liegen, alle ausgefüllten Betragsfelder und beide Selbstbehalte Zahlen sind, jedes Alter ein zulässiges Format hat und ein angekreuzter eigener Regelbedarf ausgefüllt ist. Negative Beträge gelten als gültig und werden verrechnet. | Festlegung des Rechners | `Validation.areInputsValid` |
| R1.8 | Kennt die Tabelle für ein Kind keinen Wert, bricht die Berechnung ab und verlangt einen eigenen Regelbedarf. | LL Anhang 1: über 11.200 € nach den Umständen des Einzelfalls (Tabelle 2023 im Rechner: bis 11.000 €) | `Main.elm`, `ViewErgebnis` |
| R1.9 | Beim Import werden gespeichertes Alter, Selbstbehaltsbeträge, Monat und Jahr ungeprüft übernommen. Die 5-%-Pauschale wird neu berechnet, der Durchschnittsmodus ist aus, von Hand gesetzte Haftungsbeträge fehlen, höchstens sechs Kinder. | Festlegung des Rechners | `ImportExport.elm`, `Main.elm`, `QRDecoded` |
