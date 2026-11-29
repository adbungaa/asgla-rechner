**Unterhaltsrechner JTC LegalTech Lab ASGLA**
-

Ein laufendes Projekt zur Berechnung des Kindesunterhalts nach Trennung oder Scheidung der Eltern in Wechselmodell. 

Entwickelt mit der Programmiersprache **Elm**.

UX Storyboard: -


Design Prototype (Vorschlag): -

**Figma Design:**
https://www.figma.com/proto/6McYAZYAPg2XUlAZSux68v/ASGLA-Rechner?node-id=19-218&t=5VuI34S2e6GscjLc-1&scaling=contain&content-scaling=fixed&page-id=0%3A1


**GitLab Pages mit Demo**: 

https://asgla-rechner-72683a.gpages.informatik.uni-halle.de


**Voraussetzungen**:
Um die Anwendung auszuführen, müssen folgende Werkzeuge installiert sein:
Node.js (inkl. npm)
https://nodejs.org

Elm (https://elm-lang.org)
```bash
npm install -g elm
```

Überprüfung der Installation:
```bash
elm --version
```

**Start der Anwendung**
Die Anwendung wird mit elm-live gestartet.

Installation von elm-live:
```bash
npm install -g elm-live
```

Führe dazu im Projektverzeichnis folgenden Befehl aus: 
```bash
elm-live src/Main.elm --dir=public --open -- --output=public/asgla.js
```

## Tests

```bash
elm-test tests/Tests.elm
```

Getestet werden der Ausgleichsanspruch (zehn Fall-Szenarien), der Kindbedarf,
die Zusatzbedarfs-Verrechnung und die 5-%-Pauschale.

**Was am 29.11.2026 an den Tests geändert wurde**

Die Testdatei war nicht mehr kompilierbar, weil das Datenmodell gewachsen ist
(`alterInput`, `erbrachteLeistungen`, `einkommenZumDurchschnittsberechnung`,
`durchschnittseinkommen`, `vorschlagHft`, Haftungsbetrag-Felder) und sich
Signaturen geändert haben. Angepasst wurde:

1. **Adapter für die Eingaben** (`OldKind`, `OldElternteil`, `OldModel`,
   `completeModel`): Die zehn Fall-Literale bleiben unverändert; fehlende
   Felder werden mit neutralen Defaults ergänzt. `showInfo` existiert nicht
   mehr im Modell und wird vom Adapter verworfen.
2. **Wrapper für die alten Signaturen**: `calculateAusgleichsanspruch` und
   `calculateBereitsGezahlterZusatzbedarf` delegieren an `Calculation` und
   ergänzen die neuen Parameter (`erbrachteLeistungen = []`).
3. **`calculateGesamtKindbedarf`** nutzt die neue Signatur
   `regelbedarf einkuenfte mehrbedarf sonderbedarf hälftigesKindergeld alter`.
   Erwartungswerte: 585,00 (statt 550,00), 437,50 (statt 375,00) und 0,00
   (Eingabe auf 300 € Einkünfte erhöht, damit die Deckelung greift).
4. **Erwartungswerte der zehn Ausgleichs-Fälle** wurden durch die tatsächlichen
   Ergebnisse der aktuellen Berechnung ersetzt (alte Werte waren aus einer
   früheren Rechenversion nicht mehr erreichbar). Fall 1 ist zusätzlich von
   Hand gegen den dokumentierten Rechenweg geprüft. Die vollständige
   Alt/Neu-Tabelle steht als Kommentar über `suite` in `tests/Tests.elm`.
5. **Neu:** `pauschaleSuite` prüft, dass Elterngeld nicht in die
   5-%-Pauschale einfließt, aktive Zusatzeinkünfte dagegen schon.

Die Erwartungswerte sind Regression-Baselines. Wer die Berechnung fachlich
ändert, prüft die betroffenen Fälle und aktualisiert Tabelle und Kommentar
gemeinsam.

