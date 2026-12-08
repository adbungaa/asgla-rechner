# P2 Bereinigtes Einkommen je Elternteil

[Übersicht](README.md) · zurück: [P1](P01-eingaben.md) · weiter: [P3](P03-haftungsanteile.md)

Der Ablauf gilt für Vater und Mutter getrennt.

```mermaid
flowchart TD
  A(["Elternteil"]) --> B["R2.1 Nettoeinkommen Haupttätigkeit"]
  B --> C["R2.2 plus weitere Einkünfte"]
  C --> D{"R2.3 5-%-Pauschale gewählt?"}
  D -- "ja" --> E["5 % der Erwerbseinkünfte abziehen"]
  D -- "nein" --> F{"R2.4 Fahrtkosten eingetragen?"}
  E --> F
  F -- "ja" --> G["Fahrtkosten abziehen"]
  F -- "nein" --> H["R2.5 minus übrige Abzüge"]
  G --> H
  H --> I(["R2.6 Bereinigtes Einkommen"])
```

| Nr. | Regel | Fundstelle | Code |
|---|---|---|---|
| R2.1 | Eingetragen wird das monatliche Netto. | LL 10.1 | `Elternteil.calculateEinkommen` |
| R2.2 | Bis zu fünf Posten, jeder zählt voll. Welche Beträge hineingehören, entscheidet die Person, die den Rechner ausfüllt (Tabelle unten). Im Durchschnittsmodus gibt es keine weiteren Einkünfte (R1.5). | LL 1 bis 9 | `Elternteil.calculateWeitereEinkuenfte` |
| R2.3 | 5 % aus Haupttätigkeit, Nebentätigkeit, Überstundenvergütungen, selbstständiger Tätigkeit und fiktivem Einkommen. Elterngeld, Sozialleistungen und Steuererstattungen zählen nicht mit. Der Betrag in der Zeile „Berufskosten (5 % Pauschale)“ passt sich an, wenn sich Einkünfte ändern, und überschreibt dabei eine Änderung von Hand. Ohne Erwerbseinkünfte wird er geleert. | LL 10.2.1, siehe [B2](abweichungen.md) | `Elternteil.updatePauschaleInAbzuege` |
| R2.4 | Fahrtkosten mit 0,42 € je Kilometer, auf langen Strecken 0,28 €. Den Betrag rechnet die ausfüllende Person selbst aus. Pauschale und Fahrtkosten schließen sich aus: Die zweite Vorlage ist gesperrt. Stehen trotzdem beide drin, warnt der Rechner und zieht beide ab. | LL 10.2.1, 10.2.2 | `View/Eltern.elm` |
| R2.5 | Bis zu fünf Abzugsposten einschließlich Pauschale und Fahrtkosten. | LL 10.1 bis 10.6 | `Elternteil.sumAbzugsposten` |
| R2.6 | Einkünfte minus Abzüge. Das Ergebnis kann negativ sein. | LL 10 | `Calculation.calculateAusgleichsanspruch` |

## Was als Einkommen zählt

Diese Fälle prüft der Rechner nicht selbst. Sie sind beim Eintragen zu beachten.

| Einkunft | Behandlung | Fundstelle |
|---|---|---|
| Weihnachts- und Urlaubsgeld | auf ein Jahr umlegen | LL 1.2 |
| Abfindung | auf einen angemessenen Zeitraum verteilen | LL 1.2 |
| Überstunden | voll, soweit berufstypisch und üblich; stets, soweit für den Mindestunterhalt nötig | LL 1.3 |
| Spesen, Auslösungen | in der Regel Einkommen, bei Pauschalen etwa 1/3 | LL 1.4 |
| Selbstständige Tätigkeit | in der Regel Gewinn der letzten drei Jahre | LL 1.5 |
| Miete, Kapital | Überschuss über die notwendigen Ausgaben | LL 1.6 |
| Steuererstattung | im Jahr der Zahlung, je Monat 1/12 | LL 1.7 |
| Arbeitslosengeld, Krankengeld | Einkommen | LL 2.1 |
| Wohngeld | soweit es keine erhöhten Wohnkosten deckt | LL 2.3 |
| BAföG | Einkommen, außer Vorausleistungen | LL 2.4 |
| Elterngeld | nur über dem Sockelbetrag, Ausnahme § 11 BEEG | LL 2.5 |
| Unterhaltsvorschuss, Sozialhilfe des Berechtigten | kein Einkommen | LL 2.10, 2.11 |
| Wohnvorteil im Eigenheim | wie Einkommen | LL 5 |
| Fiktives Einkommen | möglich bei Erwerbsobliegenheit | LL 9 |
