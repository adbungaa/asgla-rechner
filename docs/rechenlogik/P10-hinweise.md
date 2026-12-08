# P10 Hinweise und Anpassung von Hand

[Übersicht](README.md) · zurück: [P9](P09-saldo.md)

Hinweise ändern das Ergebnis nicht. Erst wenn jemand einen Betrag übernimmt oder den Selbstbehalt umstellt, wird neu gerechnet.

## Höchstbetrag bei Minderjährigen

```mermaid
flowchart TD
  A(["Ergebnis"]) --> B{"R10.1 Haftungsbetrag über Zahlbetrag aus eigenem Einkommen?"}
  B -- "nein" --> N(["Kein Vorschlag"])
  B -- "ja" --> C["Begrenzung vorschlagen"]
  C --> D{"R10.2 Entscheidung"}
  D -- "Vorschlag übernehmen" --> T{"Tabellenwert vorhanden?"}
  T -- "ja" --> E["Zahlbetrag als Einsatz"]
  T -- "nein" --> Q["0 € als Einsatz (Fehler A3)"]
  Q --> G
  D -- "eigene Beträge" --> F["R10.3 Eingaben als Einsatz"]
  D -- "nichts tun" --> N
  E --> G(["Neu rechnen ab P5"])
  F --> G
```

## Weitere Hinweise

```mermaid
flowchart TD
  A(["Ergebnis"]) --> B{"R10.4 Betrag im Mangelfall gekürzt?"}
  B -- "ja" --> C["Kürzung erklären"]
  A --> D{"R10.5 Alle Bedarfe über beiden verteilbaren Beträgen?"}
  D -- "ja" --> E{"Mindestens ein Elternteil mit angemessenem Selbstbehalt?"}
  E -- "ja" --> F["Notwendigen Selbstbehalt zur Prüfung anbieten"]
  E -- "nein" --> G["Nur Hinweis auf Unterdeckung"]
  A --> H{"R10.6 Durchschnittsmodus und Alterssprung im Jahr?"}
  H -- "ja" --> I["Auf Stufensprung hinweisen"]
```

| Nr. | Regel | Fundstelle | Code |
|---|---|---|---|
| R10.1 | Verglichen wird der zuerst berechnete Haftungsbetrag mit dem Zahlbetrag, den dieser Elternteil allein nach seinem Einkommen schuldete. Fehlt ein Tabellenwert, dient Regelbedarf minus halbes Kindergeld als Vergleich. Der Knopf „Vorschlag übernehmen“ setzt in diesem Fall dennoch 0 € ([A3](abweichungen.md)). | BGH XII ZB 565/15 Rn. 24; OLG Karlsruhe 5 UF 49/23; LL Anhang 2 | `View/Components.kindHinweise` |
| R10.2 | Die Begrenzung gilt nur, wenn die ausfüllende Person sie übernimmt. Sie läuft erneut durch P6. | offen (Reichweite im Wechselmodell) | `Main.ApplyHaftungsbetrag` |
| R10.3 | Bleibt ein Feld leer, gilt der Vorschlag. Gibt es keinen, ändert sich für diesen Elternteil nichts. Bei einer unlesbaren Eingabe ist „Werte übernehmen“ gesperrt. Eingegebene Beträge werden nicht begrenzt. Das Formular erreicht man nur über einen angezeigten Vorschlag. | Festlegung des Rechners | `viewVorschlagHaftungsanteil` |
| R10.4 | Der Hinweis am Bildschirm nennt den ursprünglichen und den gekürzten Betrag, das PDF nur den ursprünglichen. | LL 23.3 | `viewBegrenzungHinweis` |
| R10.5 | Ungedeckt = Summe aller Bedarfe minus beide verteilbaren Beträge aus P3. Der Rechner stellt den Selbstbehalt nie selbst um. Das PDF prüft nur den Vater ([A8](abweichungen.md)). | LL 21.2; BGH XII ZB 565/15 Rn. 41 f. | `View/Components.elm` |
| R10.6 | Gilt, wenn ein Kind am 31.12. des Jahres 6, 12 oder 18 Jahre alt ist. Ist das Alter als Zahl eingetragen, wird diese Zahl geprüft. | § 1612a Abs. 3 BGB | `View/Layout.hasStufensprungAlterAmJahresende` |
