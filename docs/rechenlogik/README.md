# Rechenlogik des ASGLA-Rechners

Diese Unterlagen zeigen, wie der Rechner den Ausgleichsanspruch im symmetrischen Wechselmodell berechnet. Sie bilden den Programmcode ab, auch dort, wo er von den Leitlinien abweicht. Solche Stellen stehen in [abweichungen.md](abweichungen.md).

| Angabe | Stand |
|---|---|
| Programmstand | Branch `feature/rechenlogik-erweiterung`: Commit `9c6d5a0` mit den Korrekturen zu A1, A2, A6, A7, A9 und B2 |
| Leitlinien | OLG Naumburg, Stand 01.01.2026 („LL“ mit Nummer) |
| Tabellenwerte 2026 | mit Anhang 1 und 2 der LL abgeglichen, keine Abweichung |
| Tabellenwerte 2023 bis 2025 | nicht abgeglichen |
| Regeln mit dem Vermerk „neu“ | Regeln zu mehreren und volljährigen Kindern, intern noch zu prüfen |

## Übersicht

Ein Kasten mit doppeltem Rand ist ein Teilprozess mit eigener Seite.

```mermaid
flowchart TD
  S(["Eingaben"]) --> P1[["P1 Eingaben prüfen"]]
  P1 --> P2[["P2 Bereinigtes Einkommen je Elternteil"]]
  P2 --> P3[["P3 Selbstbehalt und Haftungsanteile"]]
  P3 --> P4[["P4 Bedarf je Kind"]]
  P4 --> P5[["P5 Rang, Quote und Einsatzbetrag"]]
  P5 --> P6[["P6 Mangelfall je Elternteil"]]
  P6 --> E{"Kind volljährig?"}
  E -- "nein" --> P7[["P7 Ausgleich zwischen den Eltern"]]
  E -- "ja" --> P8[["P8 Zahlung an das Kind"]]
  P7 --> P9[["P9 Saldo und Ergebnis"]]
  P8 --> P9
  P9 --> P10[["P10 Hinweise und Anpassung von Hand"]]
  P10 -. "Betrag übernommen" .-> P5
```

## Teilprozesse

1. [P1 Eingaben prüfen](P01-eingaben.md)
2. [P2 Bereinigtes Einkommen](P02-einkommen.md)
3. [P3 Selbstbehalt und Haftungsanteile](P03-haftungsanteile.md)
4. [P4 Bedarf je Kind](P04-bedarf.md)
5. [P5 Rang, Quote und Einsatzbetrag](P05-quote-einsatz.md)
6. [P6 Mangelfall](P06-mangelfall.md)
7. [P7 Ausgleich bei Minderjährigen](P07-ausgleich.md)
8. [P8 Zahlung an volljährige Kinder](P08-volljaehrige.md)
9. [P9 Saldo und Ergebnis](P09-saldo.md)
10. [P10 Hinweise und Anpassung von Hand](P10-hinweise.md)

Dazu kommen die [Abweichungen und Auffälligkeiten](abweichungen.md) und die [offenen Fundstellen](fundstellen-offen.md).

## Lesehilfe

Jede Regel hat eine Nummer, zum Beispiel R5.3. Dieselbe Nummer steht im Diagramm und in der Tabelle darunter. Die Tabelle nennt Formel, Fundstelle und Programmstelle. „offen“ heißt, dass noch keine Fundstelle vorliegt. Entscheidungen, die nicht aus den LL stammen, sind aus dem Skript oder der Änderungsdokumentation übernommen und wurden beim Erstellen dieser Seiten nicht nachgeschlagen.
