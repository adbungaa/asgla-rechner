# Abweichungen und Auffälligkeiten

[Übersicht](README.md)

Befunde zum Stand `9c6d5a0`. „Erledigt“ in der Kommentarspalte heißt: im Code geändert. Diese Liste ist für das Team gedacht und sollte geklärt sein, bevor Unterlagen an das Gericht gehen. Die Punkte stammen aus dem Lesen des Codes. Eine zweite, unabhängige Prüfung hat A1, A2, A5, A7 und das Beispiel zu A3 mit dem Kompilat `public/asgla.js` nachgerechnet. In der Oberfläche und im PDF wurde nichts davon angesehen.

## A. Vermutlich Programmfehler

| Nr. | Befund | Folge | Stelle | Kommentar |
|---|---|---|---|---|
| A1 | Eine Zahl mit genau einem Punkt wird als Dezimalzahl gelesen. | „2.500“ zählt als 2,50 €. | `Format.formatInputToFloat` | **Erledigt.** Das sollte so nicht sein. Wir sollten die Eingabe von Punkten in Zahlenfeldern verbieten und nur Kommas als Dezimalzeichen zulassen. |
| A2 | Die Einkommensgruppen haben Lücken (bis 2.100, ab 2.101). Das Tabelleneinkommen wird nicht gerundet. | 2.100,50 € findet keine Gruppe. Der Rechner meldet, das Einkommen sei zu hoch. | `Constants.matchIncome` | **Erledigt**, aus `design/rechenweg` übernommen. Ich meine, dass ist im Branch für den Rechenweg gefixt. |
| A3 | Fehlt für das Einkommen eines Elternteils ein Tabellenwert (über der Tabelle oder negativ; die Cent-Lücke aus A2 ist behoben), setzt der Knopf „Vorschlag übernehmen“ 0 € ein. Das Formular für eigene Beträge nimmt dagegen Regelbedarf minus halbes Kindergeld. | Beispiel: 12.000 € und 2.500 €, Kind 8, eigener Regelbedarf 1.500 €. Vorher zahlt der Vater 463 €, nach dem Übernehmen die Mutter 177 €. | `viewHHinweisAnteilEltern` | Genauer Prüfen |
| A4 | Wer am Ersten eines Monats geboren ist, vollendet das Lebensjahr schon im Vormonat. Der Rechner zählt erst ab dem Geburtsmonat. | Altersstufe einen Monat zu spät | `Validation.calculateAge` | **Keine Änderung.** Die neue Altersstufe beginnt mit dem Monat des Geburtstags. |
| A5 | Die Prüfung verlangt Einkommen im Feld „Haupttätigkeit“ bei mindestens einem Elternteil. | Wer nur weitere Einkünfte hat, etwa Arbeitslosengeld, kann nicht rechnen. | `Validation.areInputsValid` | Genauer Prüfen |
| A6 | Ein Geburtsdatum in der Zukunft oder vor mehr als 120 Jahren besteht die Prüfung. | Es gilt der letzte gültige Zwischenwert beim Tippen: Bei „15.03.2030“ rechnet der Rechner mit 15 Jahren. Beim Einfügen am Stück bleibt das alte Alter. | `Main.recalculateKindAlter` | **Erledigt**, auch für das Alter als Zahl. Das ist ein Problem der Eingabeprüfung. Wir sollten die Eingabe von Geburtsdaten in der Zukunft verbieten und in die Vergangenheit auf 30 Jahre begrenzen. |
| A7 | Änderungen an Mehrbedarf, Sonderbedarf und erbrachten Leistungen blenden das Ergebnis nicht aus. | Das Ergebnis ändert sich ohne erneute Prüfung, Vorschläge beruhen noch auf alten Werten, ungültige Eingaben zählen als 0. | `Main.elm`, `ChangeBedarf` | **Erledigt.** Bei Änderungen an den Eingaben sollte das Ergebnis ausgeblendet werden, bis die Prüfung erneut durchgeführt wurde. |
| A8 | Das PDF prüft beim Hinweis zum ungedeckten Bedarf nur den Selbstbehalt des Vaters, der Bildschirm beide. | PDF und Bildschirm können Verschiedenes empfehlen. | `public/app.js`, `drawUngedeckterBedarf` | Genauer Prüfen. Wir sollten die Prüfung auf beiden Seiten gleich machen. |
| A9 | Die Obergrenze für Volljährige hat keine Untergrenze von 0. | Eigener Regelbedarf 100 €, Einkommen 12.000 €, Kind 19: „Vater zahlt −159 €“. | `Calculation.elm`, `obergrenze` | **Erledigt.** Die Obergrenze sollte mindestens 0 € betragen. |

## B. Abweichungen von Leitlinien oder Skript

Hier ist juristisch zu entscheiden, ob der Code oder der Text gilt.

| Nr. | Vorgabe | Was der Rechner tut | Kommentar |
|---|---|---|---|
| B1 | LL 23.2: Einsatzbeträge im Mangelfall sind die Zahlbeträge der ersten Einkommensgruppe. | Er nimmt die berechneten Anteile einschließlich Mehr- und Sonderbedarf. |
| B2 | LL 10.2: Berufsbedingte Aufwendungen werden vom Einkommen aus unselbstständiger Arbeit abgezogen. | Die 5-%-Pauschale rechnet auch selbstständige Tätigkeit und fiktives Einkommen ein. | **Erledigt.** Berufsbedingte Aufwendungen sind grundsätzlich einkommensmindernd zu berücksichtigen. Bei Einkünften aus nichtselbstständiger Tätigkeit kann nach den maßgeblichen Unterhaltsleitlinien unter bestimmten Voraussetzungen eine Pauschale von 5 % des Nettoeinkommens angesetzt werden. Bei fiktivem Erwerbseinkommen kann eine entsprechende fiktive Pauschale berücksichtigt werden. Bei selbstständiger Tätigkeit scheidet ein pauschaler zusätzlicher Abzug regelmäßig aus, soweit die Aufwendungen bereits als Betriebsausgaben im Gewinn enthalten sind; weitere Aufwendungen sind konkret darzulegen. |
| B3 | Skript „Haftungsanteile“: Was der geringer verdienende Elternteil über seinen Anteil hinaus leistet, entlastet den anderen nicht. | Bei Minderjährigen werden getragene Kosten ohne Grenze abgezogen. | **Code bleibt**, der Satz im Skript ist anzupassen. Leistet der geringer verdienende Elternteil über seinen rechnerischen Haftungsanteil hinaus Natural- oder Barunterhalt, sind diese Mehrleistungen bei der Saldierung grundsätzlich zu berücksichtigen und können den Ausgleichsanspruch des anderen Elternteils mindern. Sie verändern jedoch nicht ohne Weiteres die zunächst nach den Einkommen zu bestimmenden Haftungsquoten. | 
| B4 | Skript „Regelbedarf“: Allein das Einkommen des anderen zählt, wenn ein Anteil unter Ansatz des notwendigen Selbstbehalts 0 % ist. | Maßstab ist der gewählte Selbstbehalt, voreingestellt der angemessene. |
| B5 | LL 13.3, 21.2: Gegenüber privilegiert Volljährigen gilt der notwendige Selbstbehalt. | Die Wahl bleibt der ausfüllenden Person überlassen, für alle vorrangigen Kinder gemeinsam. | Frage: Soll der Selbstbehalt für alle Kinder gleich sein, oder kann er für jedes Kind unterschiedlich gewählt werden? |
| B6 | LL 13.1.2: Volljährige mit eigenem Hausstand haben in der Regel 990 € Bedarf. | Keine Unterscheidung. Nur ein eigener Regelbedarf bildet das ab. |
| B7 | LL 11.2: Bei mehr oder weniger als zwei Berechtigten in der Regel Höher- oder Herabstufung. | Keine automatische Einstufung. |
| B8 | LL 10.2.3: Ausbildungsvergütung um 10 %, höchstens 100 €, kürzen. | Keine Kürzung. Der gekürzte Betrag muss eingetragen werden. |
| B9 | Höchstbetrag-Vorschlag bei Minderjährigen | Mehr- und Sonderbedarf stecken im verglichenen Haftungsbetrag, aber nicht im Höchstbetrag. Bei Volljährigen wird er hinzugerechnet. |
| B10 | LL 13.3: Obergrenze nach dem eigenen Einkommen | Das Einkommen des Kindes mindert die Obergrenze nicht, nur den Vergleichswert „Quote mal Bedarf“. |

## C. Im Skript nachzuziehen

| Nr. | Stelle in `public/skript.md` | Befund |
|---|---|---|
| C1 | Kopf | Stand 15.08.2026, die Änderungen zu volljährigen Kindern sind nur teilweise beschrieben. |
| C2 | „Gesamtbedarf des Kindes“ | Der erste Satz zum halben Kindergeld ist nicht auf Minderjährige beschränkt. |
| C3 | „Abzugsposten“ und „Kindergarten- und Hortkosten“ | Kinderbetreuungskosten sind einmal abzugsfähig, einmal im Wechselmodell grundsätzlich nicht. |
| C4 | „Regelbedarf“ | Die Altersklassen zum RBEG (0–6, 7–12, 15–18) lassen Lücken. |
| C5 | „Weitere Einkünfte“ | „Spesen und Auflösungen“ muss „Auslösungen“ heißen. |
| C6 | FAQ zum fiktiven Einkommen | „BFH“ vor XII ZB 565/15 muss „BGH“ heißen. |
