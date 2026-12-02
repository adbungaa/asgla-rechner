# Vorschau: neuer Rechenweg und neues PDF

Diese Seite zeigt den überarbeiteten Rechenweg des ASGLA-Rechners an 18 Beispielfällen. Für jeden Fall gibt es das PDF, wie es die App beim Klick auf „PDF exportieren“ erzeugt, und für die meisten Fälle ein Bildschirmfoto der Ergebnisansicht in der App.

Alle Beispiele beziehen sich auf Dezember 2026 und verwenden ausgedachte Werte. Das Datum „Stand“ im PDF ist auf den 2. Dezember 2026 festgelegt.

## Was sich ändert

- Der Rechenweg ist in vier Schritte gegliedert. Jeder Schritt beginnt mit der Frage, die er beantwortet:
  1. Wie viel kann jeder Elternteil für das Kind aufbringen?
  2. Was braucht das Kind im Monat?
  3. Wie viel muss jeder tragen, und was hat er schon bezahlt?
  4. Wer zahlt wem wie viel?
- Jede Zahl hat eine Herkunft: Eingabe, Düsseldorfer Tabelle (mit Altersstufe und Einkommensgruppe) oder ein früherer Rechenschritt. Kürzel wie „1b Vater“ zeigen, wo eine Zahl entsteht und wo sie wieder verwendet wird. In der App springt ein Klick auf das Kürzel zur Herkunft.
- Begrenzungen erscheinen genau dort, wo sie die Zahl verändern: verteilbarer Betrag, Obergrenze Residenzmodell, Mangelfall und Anteil von 0 %.
- In der App sind „Vater“ und „Mutter“ farbig hervorgehoben (Kontrast mindestens 4,5 : 1). Das PDF ist schwarz-weiß und sachlich gehalten, ohne Formulierungen wie „Ihre Eingabe“.
- Das PDF bricht Tabellen und Hinweise zeilenweise über Seitengrenzen um. So entstehen keine großen Lücken mehr.
- Die Fußzeile jeder PDF-Seite enthält den Hinweis, dass die Berechnung keine Rechtsberatung ist.
- Bei einer Durchschnittsberechnung nennt das PDF keinen einzelnen Monat mehr in der Überschrift (Issue #16).

## Beispielfälle

| Fall | Was er zeigt | Ergebnis | PDF | Ansicht in der App |
| --- | --- | --- | --- | --- |
| Standardfall | Vater verdient mehr, Mutter erhält das Kindergeld, keine Zusatzkosten | Vater zahlt 21 € | [PDF](pdf/standard.pdf) | [Bild](bilder/standard.png) |
| Durchschnittsberechnung | Wie der Standardfall, Einkommen als Durchschnitt mehrerer Monate | Vater zahlt 21 € | [PDF](pdf/durchschnitt.pdf) | – (siehe unten) |
| Kindergeld beim Zahler | Der Vater bekommt das Kindergeld, sein Kindergeld-Viertel kommt zur Zahlung dazu | Vater zahlt 280 € | [PDF](pdf/kindergeld-beim-zahler.pdf) | [Bild](bilder/kindergeld-beim-zahler.png) |
| Richtung dreht sich | Das Kindergeld-Viertel ist größer als der Ausgleich, deshalb zahlt am Ende die Mutter | Mutter zahlt 46 € | [PDF](pdf/richtung-dreht.pdf) | [Bild](bilder/richtung-dreht.png) |
| Gleiches Einkommen | Beide verdienen gleich viel, ausgeglichen wird nur das Kindergeld | Mutter zahlt 130 € | [PDF](pdf/gleiches-einkommen.pdf) | [Bild](bilder/gleiches-einkommen.png) |
| Zusatzkosten, schon bezahlt | Mehr- und Sonderbedarf, erbrachte Leistungen, weitere Einkünfte, mehrere Abzüge | Vater zahlt 88 € | [PDF](pdf/zusatzkosten.pdf) | [Bild](bilder/zusatzkosten.png) |
| Kind mit Minijob (16 Jahre) | Eigenes Einkommen eines minderjährigen Kindes zählt zur Hälfte | Vater zahlt 20 € | [PDF](pdf/kind-einkommen.pdf) | [Bild](bilder/kind-einkommen.png) |
| Volljähriges Kind (19 Jahre) | Ausbildungsvergütung zählt voll, Tabellenwerte ab 18 Jahren | Mutter zahlt 56 € | [PDF](pdf/volljaehrig.pdf) | [Bild](bilder/volljaehrig.png) |
| Mutter unter Selbstbehalt | Anteil der Mutter 0 %, Regelbedarf nur nach dem Einkommen des Vaters | Vater zahlt 141 € | [PDF](pdf/ein-elternteil-null.pdf) | [Bild](bilder/ein-elternteil-null.png) |
| Mangelfall | Bedarf höher als das verteilbare Geld, beide Haftungsbeträge werden begrenzt | Mutter zahlt 59 € | [PDF](pdf/mangelfall.pdf) | [Bild](bilder/mangelfall.png) |
| Mangelfall, notwendiger Selbstbehalt | Gleiche Einkommen, notwendiger Selbstbehalt, die Begrenzung entfällt | Mutter zahlt 78 € | [PDF](pdf/mangelfall-notwendig.pdf) | [Bild](bilder/mangelfall-notwendig.png) |
| Beide unter Selbstbehalt | Mindestbedarf, ausgeglichen werden nur Kindergeld und bereits Bezahltes | Vater zahlt 190 € | [PDF](pdf/beide-null.pdf) | [Bild](bilder/beide-null.png) |
| Obergrenze Residenzmodell: Hinweis | Der Haftungsbetrag des Vaters liegt über dem, was er im Residenzmodell zahlen würde | Vater zahlt 241 € | [PDF](pdf/deckel-hinweis.pdf) | [Bild](bilder/deckel-hinweis.png) |
| Obergrenze Residenzmodell: übernommen | Wie vorher, die vorgeschlagene Begrenzung wurde übernommen | Vater zahlt 147 € | [PDF](pdf/deckel-uebernommen.pdf) | [Bild](bilder/deckel-uebernommen.png) |
| Haftungsbeträge individuell festgesetzt | Sonderfall: beide Haftungsbeträge von Hand festgesetzt (500 € und 100 €) | Vater zahlt 71 € | [PDF](pdf/individuell.pdf) | – |
| Formular „individuell festsetzen“ | Ansicht mit geöffnetem Formular für individuelle Haftungsbeträge | Vater zahlt 147 € | – | [Bild](bilder/individuell-formular.png) |
| Einkommen über der Tabelle | Zusammen über 11.200 €, Regelbedarf individuell festgesetzt | Vater zahlt 142 € | [PDF](pdf/ueber-tabelle.pdf) | [Bild](bilder/ueber-tabelle.png) |
| Mehr bezahlt als geschuldet | Die Mutter hat eine Zahnbehandlung bezahlt, die über ihrem Anteil liegt | Vater zahlt 805 € | [PDF](pdf/mehr-bezahlt.pdf) | [Bild](bilder/mehr-bezahlt.png) |
| Viele Posten, lange Texte | Fünf weitere Einkünfte, fünf Abzüge, lange Bezeichnungen und Anmerkungen; zeigt den Seitenumbruch | Vater zahlt 284 € | [PDF](pdf/lang-viele-posten.pdf) | [Bild](bilder/lang-viele-posten.png) |

Für die Durchschnittsberechnung gibt es kein eigenes Bild. Die Bildschirmfotos entstanden über den JSON-Import der App, und der speichert die Einstellung „Durchschnitt aus mehreren Monaten“ bisher nicht mit (Issue #28). Die App-Ansicht entspricht hier dem Standardfall, nur die Einkommenszeile heißt „Durchschnittliches Einkommen aus Haupttätigkeit“.

Im Fall „Viele Posten, lange Texte“ fehlt die QR-Code-Seite. Bei so vielen Angaben passt der Datensatz nicht mehr in einen QR-Code. Das war auch vor der Überarbeitung so.
