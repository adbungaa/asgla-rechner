# Änderungen an der Rechenlogik

Branch `feature/rechenlogik-erweiterung`, abgezweigt von `main` (`6b04ed0`). Stand: 8. Dezember 2026.

Der Rechner kann jetzt bis zu sechs Kinder berechnen, mit Mangelfall und Rangfolge. Volljährige Kinder werden anders behandelt als bisher: Ihr Unterhalt geht an das Kind und nicht mehr in den Ausgleich zwischen den Eltern.

Offene und unsichere Punkte stehen gesammelt unter [Offen und unsicher](#offen-und-unsicher). Die rechtlichen Angaben stammen überwiegend aus Antworten einer juristischen KI. Keine der genannten Entscheidungen wurde nachgeschlagen. Vor einer Veröffentlichung sollte das jemand mit juristischem Hintergrund prüfen.

## Commits

| Commit | Inhalt |
|---|---|
| `b46a282` | Ausgleich nur noch in `Calculation.elm` rechnen (#24) |
| `4416a53` | Mehrere Kinder mit Mangelfallberechnung (#10) |
| `2dd3056` | Skript und README zu mehreren Kindern |
| `9b18375` | Kindergeld bei Volljährigen voll auf den Bedarf anrechnen |
| danach | Unterhalt Volljähriger getrennt vom Elternausgleich; dieses Dokument |

## Änderungen an der Logik

### Nur noch eine Stelle rechnet (#24)

Der Ausgleich wurde an drei Stellen berechnet: in `Calculation.elm`, in der Ergebnisansicht und beim PDF-Export. `Calculation.elm` verrechnete dabei den Baranteil des Kindergelds doppelt. Ansicht und PDF rechneten richtig.

Jetzt rechnet nur noch `Calculation.elm`, Ansicht und PDF zeigen dessen Werte an. Die Erwartungswerte in `tests/Tests.elm` waren an den falschen Wert angepasst und stehen wieder auf den ursprünglichen Zahlen.

### Mehrere Kinder (#10)

`Model.kinder` ist jetzt eine Liste. Kindergeldempfänger, individueller Regelbedarf, das Merkmal „privilegiert volljährig“ und die übernommenen Haftungsbeträge gelten je Kind.

Rang und Mangelfall (`istNachrangig`, `verteileMangelfall`):

1. Minderjährige und privilegiert Volljährige (18 bis 20 Jahre mit gesetztem Häkchen) werden zuerst bedient.
2. Alle anderen Volljährigen erhalten nur den Rest.
3. Reicht das Geld innerhalb eines Rangs nicht, wird jeder Betrag mit demselben Faktor gekürzt: Verteilungsmasse geteilt durch die Summe der Einsatzbeträge, mal dem Einsatzbetrag. Das geschieht für jeden Elternteil getrennt.

Gegenüber nicht privilegierten Volljährigen gilt der angemessene Selbstbehalt, auch wenn für die anderen Kinder der notwendige eingestellt ist (`masseNachrang`). Das ändert das Ergebnis auch bei nur einem Kind.

Die Ausgleichsbeträge werden je Kind auf volle Euro aufgerundet und dann verrechnet. Gegenläufige Beträge heben sich auf.

Weitere Änderungen im Verhalten:

- Bleibt beim individuellen Festsetzen ein Feld ohne Vorschlag leer, ändert sich für diesen Elternteil nichts. Vorher hätte ein schon gekürzter Betrag ein zweites Mal gekürzt werden können.
- Die Prüfung, ob die Tabelle einen Regelbedarf kennt, nutzt dasselbe Einkommen wie die Rechnung und nennt das betroffene Kind.
- Alte Speicherdateien und QR-Codes mit einem Kind werden weiter gelesen. Das neue Format nutzt den Schlüssel `kis`. Passen die Daten nicht in einen QR-Code, erscheint eine Meldung.

### Kindergeld bei Volljährigen

| | Minderjährige | Volljährige |
|---|---|---|
| Abzug vom Bedarf | halbes Kindergeld | volles Kindergeld |
| Zurechnung beim Empfänger | halbes Kindergeld | keine |
| Betreuungsanteil (ein Viertel) | ja | nein |

Vorher zog der Rechner auch bei Volljährigen nur das halbe Kindergeld ab und verrechnete den Rest zwischen den Eltern. Konnte kein Elternteil zahlen, ergab sich trotzdem ein Ausgleich von 130 € (§ 1612b Abs. 1 Satz 1 Nr. 2 BGB steht dem entgegen).

### Unterhalt Volljähriger getrennt vom Elternausgleich

Der Elternausgleich enthält nur noch minderjährige Kinder. Für jedes volljährige Kind weist der Rechner aus, was Vater und Mutter ihm jeweils zahlen. Sind alle Kinder volljährig, gibt es keine Ausgleichszahlung.

Reihenfolge in `calculateAusgleichsanspruch`:

1. Bereinigte Einkommen, verteilbare Beträge und Haftungsanteile der Eltern (unverändert).
2. Bedarf je Kind aus dem zusammengerechneten Einkommen.
3. Beträge der vorrangigen Kinder nach Mangelfall (`vorrangSumme`).
4. Für nicht privilegiert Volljährige eine eigene Quote (`quoten`): verfügbares Einkommen nach angemessenem Selbstbehalt, abzüglich der vollen Haftungsbeträge der vorrangigen Kinder. Das Verhältnis der Reste ist die Quote.
5. Für alle Volljährigen eine Obergrenze (`obergrenze`): der Zahlbetrag, der sich allein aus dem eigenen Einkommen nach der vierten Altersstufe ergäbe. Mehr- und Sonderbedarf kommen nach Quote hinzu. Für die Tabellensuche wird das Einkommen auf volle Euro aufgerundet.
6. Mangelfall über alle Kinder.
7. Minderjährige: Ausgleich wie bisher (`ausgleichFuerKind`). Volljährige: Teilbetrag je Elternteil, auf volle Euro aufgerundet, dazu der ungedeckte Rest (`fehlbetrag`).

Die Quote aus Schritt 4 weicht nur dann vom normalen Haftungsanteil ab, wenn ein Elternteil den notwendigen Selbstbehalt hat oder Beträge für vorrangige Kinder begrenzt oder von Hand gesetzt sind.

Außerdem:

- Bereits direkt getragene Kosten werden bei Volljährigen angezeigt, aber nicht abgezogen.
- Haftungsanteile lassen sich bei Volljährigen nicht mehr von Hand festsetzen, weil die Obergrenze automatisch gilt.
- `KindErgebnis` hat neue Felder: `quoteVater`, `quoteMutter`, `nachrangMasse`, `obergrenzeVater`, `obergrenzeMutter`, `unterhaltVater`, `unterhaltMutter`, `fehlbetrag`, `kindergeldAbzug`, `kindergeldAnrechnung`.

### Oberfläche, PDF und Texte

Im Reiter „Kind“ lassen sich Kinder anlegen, wechseln und entfernen. Die Ergebniskarte zeigt den Saldo der Minderjährigen und darunter die Zahlungen an volljährige Kinder. Im PDF beginnt jedes Kind auf einer neuen Seite, am Ende steht eine Übersicht. `public/skript.md` ist ergänzt, `public/asgla.js` neu gebaut.

## Rechenbeispiele

Bereinigtes Einkommen 4.000 € (Vater) und 2.500 € (Mutter), Kinder mit 8, 14 und 19 Jahren, Jahr 2026, 19-Jähriger nicht privilegiert, Kindergeld bezieht die Mutter:

| Zahlung | Betrag |
|---|---|
| Vater an Mutter für das 8-jährige Kind | 84 € |
| Vater an Mutter für das 14-jährige Kind | 126 € |
| Ausgleich zwischen den Eltern | 210 € |
| Vater an das 19-jährige Kind | 635 € |
| Mutter an das 19-jährige Kind | 243 € |
| ungedeckter Bedarf des 19-jährigen Kindes (Bedarf 970 €) | 92 € |

Bei 2.600 € und 2.300 € reicht das Geld nicht einmal für die beiden Minderjährigen. Das 19-jährige Kind erhält von den Eltern nichts, der Ausgleich beträgt 110 € von der Mutter an den Vater.

## Rechtliche Grundlagen

Die Spalte „Stand“ gibt wieder, wie die juristische KI die Sicherheit selbst eingeschätzt hat.

| Regel im Rechner | Grundlage laut KI | Stand |
|---|---|---|
| Rangfolge | § 1609 BGB | Gesetz |
| Volles Kindergeld bei Volljährigen | § 1612b Abs. 1 Satz 1 Nr. 2 BGB; BGH XII ZR 34/03, XII ZR 54/06 | gesichert |
| Kein Betreuungsanteil bei Volljährigen | BGH XII ZB 45/15, XII ZB 565/15 | gesichert |
| Teilschuld, kein Elternausgleich | § 1606 Abs. 3 Satz 1 BGB; BGH IVb ZR 69/84; OLG Braunschweig 2 UF 73/08 | gesichert |
| Vorwegabzug der vorrangigen Kinder | OLG Jena 1 UF 122/03 | gesichert |
| Abzug des vollen Haftungsbetrags im Wechselmodell | abgeleitet aus BGH XII ZB 565/15 | Einschätzung der KI |
| Angemessener Selbstbehalt gegenüber nicht privilegiert Volljährigen | unterhaltsrechtliche Leitlinien | gesichert |
| Obergrenze bei Volljährigen | BGH XII ZR 34/03, XII ZR 126/06 | ständige Rechtsprechung |
| Aufrunden bei Volljährigen | § 1612a Abs. 2 Satz 2 BGB entsprechend | nur Kommentarliteratur |
| Getragene Kosten nicht abziehen | § 1612 Abs. 1 und 2 BGB | Einschätzung der KI |

Die Kürzungsformel im Mangelfall stammt aus der fachlichen Vorgabe zu Beginn der Arbeit.

### Fehler in den Antworten der KI

- Die erste Antwort stützte die Obergrenze auf BGH XII ZB 201/16. Die Entscheidung betrifft den Elternunterhalt. Die KI hat das in der dritten Antwort selbst zurückgenommen.
- Die dritte Antwort nennt BGH XII ZB 563/24 als Beleg für den Vorwegabzug. Nach ihrem eigenen Literaturverzeichnis geht es dort um Elternunterhalt. Die Entscheidung ist oben deshalb nicht aufgeführt.
- Ihr Rundungsbeispiel nennt 728 € für den Vater, obwohl sie seinen Anteil selbst auf 635 € begrenzt.

## Offen und unsicher

### Rechtsfragen, die das Ergebnis ändern können

| Nr. | Frage | Was der Rechner jetzt tut | Sicherheit |
|---|---|---|---|
| 1 | Gehören Mehr- und Sonderbedarf im Mangelfall in die Kürzung? Laut KI werden sie erst aus einem Rest bedient, und es wird auf den Mindestunterhalt herabgestuft. | Sie gehen in die Einsatzbeträge ein, keine Herabstufung. Das entspricht der ursprünglichen Vorgabe. | Einschätzung der KI; für wechselbedingte Mehrkosten ungeklärt |
| 2 | Muss der andere Elternteil auffüllen, wenn die Obergrenze eine Lücke lässt? Im Beispiel würde die Mutter dann bis zu 281,49 € statt 242,50 € zahlen. | Kein Umlegen, die Lücke wird mit Hinweis angezeigt. | höchstrichterlich offen; die KI hält das Auffüllen für besser vertretbar |
| 3 | Welcher Betrag wird für die vorrangigen Kinder vorweg abgezogen? | Der volle Haftungsbetrag. | keine BGH-Entscheidung zum Wechselmodell |
| 4 | Wie wird gekürzt, wenn privilegiert Volljährige und Minderjährige zusammentreffen? | Gemeinsame Kürzung, erst danach Trennung vom Elternausgleich. | umstritten: OLG Celle 17 UF 11/08 und OLG Braunschweig 2 UF 73/08 gegen OLG Jena 1 UF 139/05, OLG Stuttgart 11 UF 331/11, OLG Saarbrücken 6 UF 105/05 |
| 5 | Mindern direkt getragene Kosten den Anteil gegenüber dem Volljährigen? | Nur Anzeige und Hinweis auf die mögliche Verrechnung mit Zustimmung des Kindes. | für Wohnen und Verpflegung umstritten (anders etwa OLG Celle 15 UF 48/03) |
| 6 | Werden getragene Kosten vor oder nach der Mangelfallkürzung abgezogen (Minderjährige)? | Danach. | Einschätzung der KI, keine Rechtsprechung |
| 7 | Gilt die Obergrenze auch im Wechselmodell bei Minderjährigen ausnahmslos? | Sie bleibt dort ein Vorschlag zum Übernehmen. | Reichweite ungeklärt |

Zu einem volljährigen Kind, das tatsächlich zwischen beiden Haushalten wechselt, hat die KI keine BGH-Entscheidung gefunden.

### Eigene Festlegungen ohne Grundlage in den Antworten

- Mehr- und Sonderbedarf werden nach Quote zur Obergrenze addiert.
- Haftungsanteile Volljähriger sind nicht mehr von Hand änderbar.
- Das Einkommen wird für die Obergrenzentabelle auf volle Euro aufgerundet.

### Nicht abgebildet

- Wann bei privilegiert Volljährigen der notwendige statt des angemessenen Selbstbehalts gilt (laut KI erst, wenn sonst der Mindestunterhalt nicht gedeckt ist). Der Rechner prüft das nicht, der Selbstbehalt wird von Hand gewählt. Auch Schulbesuch und Wohnsituation prüft er nicht.
- Unterhaltsbestimmung nach § 1612 Abs. 2 BGB, Freistellungsabreden zwischen den Eltern und ein Wahlrecht des Kindes. Der Rechner weist darauf auch nicht hin.
- Übergang von Ansprüchen auf das Jobcenter (§ 33 SGB II).
- Weitere Unterhaltsberechtigte außerhalb der erfassten Kinder.

### Technisch offen

- `design/rechenweg` ändert dieselben Dateien stark. Beim Zusammenführen sind große Konflikte zu erwarten, und der neue Rechenweg dort kennt nur ein Kind. Seine übrigen Korrekturen aus `d840e95` fehlen auf diesem Branch.
- `public/Skript_ASGLA.pdf` ist nicht aktualisiert.
- Issue #17 dürfte erledigt sein, wurde aber nicht gezielt geprüft. #18, #19 und #28 sind nicht bearbeitet.

## Prüfstand

32 Tests laufen durch, die neuen stehen in `tests/MehrereKinderTests.elm`. In Edge angesehen wurden Ergebniskarte und PDF, auch mit volljährigem Kind.

Nicht von Hand geprüft sind das individuelle Festsetzen von Haftungsanteilen, der Import über die Oberfläche, der ausführliche Rechenweg Volljähriger am Bildschirm, ein privilegiertes Kind im Browser und die Darstellung auf dem Handy.
