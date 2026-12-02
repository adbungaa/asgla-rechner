// PDF zum Ausgleichsanspruch: schwarz-weiße Fassung des Rechenwegs.
// Inhalt kommt aus src/Rechenweg.elm (über ImportExport.encodeErgebnis), dieselbe Quelle wie die Ansicht.
// Läuft im Browser (app.js) und in Node (Prüfskript); erwartet pdf-lib als globalThis.PDFLib.

const A4 = [595.28, 841.89];
const RAND = 50;
const BREITE = A4[0] - 2 * RAND;
const SPALTE = (BREITE - 12) / 2;
const OBEN = A4[1] - 46;
const UNTEN = 88; // darunter liegt die Fußzeile
const ABSTAND = 6; // zwischen Blöcken eines Schritts

const FUSS_HERKUNFT = "Diese Berechnung wurde mithilfe des ASGLA-Rechners (https://asgla-rechner.jtc.uni-halle.de) "
    + "vom LegalTech Lab JTC der Martin-Luther-Universität Halle-Wittenberg erstellt.";
const FUSS_DISCLAIMER = "Diese Berechnung ist eine unverbindliche erste Einschätzung auf Grundlage der eingegebenen Daten. "
    + "Sie ersetzt nicht die Prüfung des Einzelfalls, etwa durch eine Rechtsanwältin, einen Rechtsanwalt oder das Jugendamt.";

export async function erstellePdf(data, { logoBytes = null, heute = new Date() } = {}) {
    const { PDFDocument, StandardFonts, rgb } = globalThis.PDFLib;
    const doc = await PDFDocument.create();
    doc.setTitle("Berechnung Ausgleichsanspruch im Wechselmodell");
    doc.setCreator("ASGLA-Rechner");
    doc.setLanguage("de-DE");

    const normal = await doc.embedFont(StandardFonts.Helvetica);
    const fett = await doc.embedFont(StandardFonts.HelveticaBold);
    const F = {
        schwarz: rgb(0, 0, 0),
        text: rgb(0.13, 0.13, 0.13),
        grau: rgb(0.36, 0.36, 0.36),
        linie: rgb(0.72, 0.72, 0.72),
        flaeche: rgb(0.945, 0.945, 0.945),
        hell: rgb(0.972, 0.972, 0.972),
        weiss: rgb(1, 1, 1),
    };

    // Standardschrift kennt nur WinAnsi: Pfeile und Rechenzeichen ersetzen, Unbekanntes als "?"
    const zeichensatz = new Set(normal.getCharacterSet());
    const sauber = (s) => String(s ?? "")
        .replace(/\t/g, " ")
        .replace(/ → /g, " an ")
        .replace(/→/g, "»")
        .replace(/−/g, "–")
        .replace(/[ -​ ]/g, " ")
        .replace(/[^\n]/gu, (c) => (zeichensatz.has(c.codePointAt(0)) ? c : "?"));

    let page;
    let y;
    const neueSeite = () => {
        page = doc.addPage(A4);
        y = OBEN;
    };
    const frisch = () => y >= OBEN;
    // Neue Seite, wenn h nicht mehr passt (aber nie eine leere Seite nach der anderen)
    const sicher = (h) => {
        if (h > y - UNTEN && !frisch()) neueSeite();
    };

    // ---- Text setzen: Stücke {t: "text"|"fett"|"kuerzel", s} -> Zeilen -----------------------
    const stil = (size, font = normal) => ({ size, font, lh: size * 1.26 });

    function setze(stuecke, breite, { size, font }) {
        const kSize = size * 0.78;
        const teile = [];
        for (const st of stuecke) {
            if (st.t === "kuerzel") {
                const s = sauber(st.s);
                teile.push({ s, font: fett, size: kSize, w: fett.widthOfTextAtSize(s, kSize) + 5, kuerzel: true });
                continue;
            }
            const f = st.t === "fett" ? fett : font;
            for (const teil of sauber(st.s).split(/( +)/)) {
                if (!teil) continue;
                if (teil.trim() === "") teile.push({ leer: true, s: " ", font: f, size, w: f.widthOfTextAtSize(" ", size) });
                else teile.push({ s: teil, font: f, size, w: f.widthOfTextAtSize(teil, size) });
            }
        }
        const zeilen = [];
        let zeile = [];
        let x = 0;
        const umbruch = () => {
            while (zeile.length && zeile[zeile.length - 1].leer) zeile.pop();
            zeilen.push(zeile);
            zeile = [];
            x = 0;
        };
        const anfuegen = (t) => {
            const vor = t.kuerzel && zeile.length ? 3 : 0;
            if (zeile.length && x + vor + t.w > breite) {
                umbruch();
                if (t.leer) return;
            }
            if (t.leer && !zeile.length) return;
            const v = t.kuerzel && zeile.length ? 3 : 0;
            zeile.push({ ...t, x: x + v });
            x += v + t.w;
        };
        for (const t of teile) {
            if (!t.kuerzel && !t.leer && t.w > breite) {
                // überlanges Wort zeichenweise teilen
                let stueck = "";
                for (const c of t.s) {
                    if (stueck && t.font.widthOfTextAtSize(stueck + c, t.size) > breite) {
                        anfuegen({ ...t, s: stueck, w: t.font.widthOfTextAtSize(stueck, t.size) });
                        umbruch();
                        stueck = "";
                    }
                    stueck += c;
                }
                if (stueck) anfuegen({ ...t, s: stueck, w: t.font.widthOfTextAtSize(stueck, t.size) });
                continue;
            }
            anfuegen(t);
        }
        if (zeile.length || !zeilen.length) umbruch();
        return zeilen;
    }

    function zeichne(zeilen, x0, yTop, { size, lh }, farbe = F.text) {
        zeilen.forEach((zeile, i) => {
            const basis = yTop - size * 0.92 - i * lh;
            for (const t of zeile) {
                if (t.kuerzel) {
                    page.drawRectangle({ x: x0 + t.x, y: basis - 1.7, width: t.w, height: t.size + 2.8, borderColor: F.linie, borderWidth: 0.6 });
                    page.drawText(t.s, { x: x0 + t.x + 2.5, y: basis, size: t.size, font: t.font, color: F.text });
                } else {
                    page.drawText(t.s, { x: x0 + t.x, y: basis, size: t.size, font: t.font, color: farbe });
                }
            }
        });
        return zeilen.length * lh;
    }

    const text = (s, t = "text") => [{ t, s }];

    // ---- Blöcke aus Streifen ---------------------------------------------------------------------
    // Ein Block ist eine Folge unteilbarer Streifen {h, draw(x, yTop, erster)}. Zwischen zwei Streifen
    // darf die Seite umbrechen; rahmen(x, yTop, h, anfang) zeichnet Fläche/Rand des jeweiligen Teilstücks.

    function zeilenStreifen(zeilen, st, farbe, xOff = 0, abstandVorher = 0) {
        return zeilen.map((zeile, i) => {
            const vor = i === 0 ? abstandVorher : 0;
            return { h: st.lh + vor, draw: (x, yTop) => zeichne([zeile], x + xOff, yTop - vor, st, farbe) };
        });
    }

    const ABSATZ = { text: stil(9), gleichung: stil(9), notiz: stil(8) };

    function absatzStreifen(liste, breite, xOff, abstandVorher) {
        return liste.flatMap((a, i) => {
            const st = ABSATZ[a.stil] || ABSATZ.text;
            return zeilenStreifen(setze(a.inhalt, breite, st), st, a.stil === "notiz" ? F.grau : F.text, xOff, i === 0 ? abstandVorher : 2);
        });
    }

    function ledger(zeilen, breite, { titel = "", werSpalte = false } = {}) {
        const pad = 6;
        const innen = breite - 2 * pad;
        const zahl = stil(9);
        const her = stil(7.5);
        const betragW = Math.max(50, ...zeilen.map((z) => fett.widthOfTextAtSize(sauber(z.betrag), zahl.size))) + 6;
        const ersteW = werSpalte
            ? Math.max(0, ...zeilen.map((z) => fett.widthOfTextAtSize(sauber(z.wer), zahl.size))) + 8
            : 11;
        const textW = innen - ersteW - betragW;
        const titelH = titel ? 15 : 0;

        const streifen = zeilen.map((z, i) => {
            const summe = z.art === "summe" || z.summe === true;
            const label = setze(z.label || z.was, textW, summe ? stil(9, fett) : zahl);
            const herkunft = (z.herkunft || []).length ? setze(z.herkunft, textW, her) : [];
            const zeilenH = 3 + label.length * zahl.lh + (herkunft.length ? 0.5 + herkunft.length * her.lh : 0) + 2.5;
            const kopf = i === 0 ? titelH : 0;
            return {
                h: kopf + zeilenH,
                draw(x, yTop, erster) {
                    const links = x + pad;
                    const rechts = x + breite - pad;
                    let yy = yTop;
                    if (kopf) {
                        page.drawText(sauber(titel), { x: links, y: yy - 10.5, size: 10.5, font: fett, color: F.schwarz });
                        yy -= kopf;
                    }
                    if (summe) page.drawLine({ start: { x: links, y: yy }, end: { x: rechts, y: yy }, thickness: 1, color: F.schwarz });
                    else if (z.art === "zwischen") page.drawLine({ start: { x: links, y: yy }, end: { x: rechts, y: yy }, thickness: 0.6, color: F.schwarz });
                    else if (i > 0 && !erster) page.drawLine({ start: { x: links, y: yy }, end: { x: rechts, y: yy }, thickness: 0.4, color: F.linie, dashArray: [2, 2] });
                    const top = yy - 3;
                    const basis = top - zahl.size * 0.92;
                    const erste = sauber(werSpalte ? z.wer : z.op);
                    if (erste) page.drawText(erste, { x: links + (werSpalte ? 0 : 1.5), y: basis, size: zahl.size, font: fett, color: werSpalte ? F.text : F.grau });
                    const lh = zeichne(label, links + ersteW, top, zahl);
                    if (herkunft.length) zeichne(herkunft, links + ersteW, top - lh - 0.5, her, F.grau);
                    const betrag = sauber(z.betrag);
                    const bf = summe || z.art === "gekappt" ? fett : normal;
                    page.drawText(betrag, { x: rechts - bf.widthOfTextAtSize(betrag, zahl.size), y: basis, size: zahl.size, font: bf, color: F.schwarz });
                },
            };
        });
        return {
            breite,
            streifen,
            padOben: pad,
            padUnten: pad - 2,
            rahmen(x, yTop, h, anfang) {
                page.drawRectangle({ x, y: yTop - h, width: breite, height: h, borderColor: F.linie, borderWidth: 0.6 });
                if (anfang) page.drawRectangle({ x, y: yTop - 1.8, width: breite, height: 1.8, color: F.grau });
            },
        };
    }

    function kasten(titel, inhalt, { fuellung, balken = null }) {
        const pad = 7;
        const innenX = pad + (balken ? 3 : 0);
        const breite = BREITE - innenX - pad;
        return {
            breite: BREITE,
            streifen: [
                ...zeilenStreifen(setze(titel, breite, stil(9.5, fett)), stil(9.5, fett), F.schwarz, innenX),
                ...absatzStreifen(inhalt, breite, innenX, 2),
            ],
            padOben: pad,
            padUnten: pad - 1,
            rahmen(x, yTop, h) {
                page.drawRectangle({ x, y: yTop - h, width: BREITE, height: h, color: fuellung });
                if (balken) page.drawRectangle({ x, y: yTop - h, width: 3, height: h, color: balken });
            },
        };
    }

    function block(b) {
        switch (b.typ) {
            case "blaetter":
                return b.blaetter.length > 1
                    ? { spalten: b.blaetter.map((bl) => ledger(bl.zeilen, SPALTE, { titel: bl.titel })) }
                    : ledger(b.blaetter[0].zeilen, BREITE, { titel: b.blaetter[0].titel });
            case "formel":
                return kasten(b.titel, b.absaetze, { fuellung: F.flaeche });
            case "hinweis":
                return kasten(b.titel, b.absaetze, { fuellung: F.hell, balken: { mangel: F.schwarz, warnung: F.grau, info: F.linie }[b.art] || F.grau });
            case "teil":
                return {
                    streifen: [
                        ...zeilenStreifen(setze(b.titel, BREITE, stil(10, fett)), stil(10, fett), F.schwarz),
                        ...absatzStreifen(b.absaetze, BREITE, 0, 1),
                    ],
                    mitNaechstem: b.absaetze.length === 0,
                };
            case "transfer":
                return ledger(b.zeilen, BREITE, { werSpalte: true });
            case "endbox": {
                const betragSize = 15;
                const betragW = fett.widthOfTextAtSize(sauber(b.betrag), betragSize);
                const st = stil(10.5, fett);
                const zeilen = setze(text(b.text, "fett"), BREITE - 20 - betragW - 12, st);
                const h = Math.max(32, 18 + zeilen.length * st.lh);
                return {
                    bleibtBeiVorigem: true,
                    streifen: [{
                        h,
                        draw(x, yTop) {
                            page.drawRectangle({ x, y: yTop - h, width: BREITE, height: h, color: F.flaeche, borderColor: F.schwarz, borderWidth: 1.2 });
                            zeichne(zeilen, x + 10, yTop - (h - zeilen.length * st.lh) / 2, st, F.schwarz);
                            page.drawText(sauber(b.betrag), { x: x + BREITE - 10 - betragW, y: yTop - h / 2 - betragSize * 0.35, size: betragSize, font: fett, color: F.schwarz });
                        },
                    }],
                };
            }
            default:
                return { streifen: [] };
        }
    }

    const summeH = (liste) => liste.reduce((s, st) => s + st.h, 0);
    const pads = (b) => (b.padOben || 0) + (b.padUnten || 0);
    // Höhe, die mindestens zusammen auf eine Seite muss (Anfang des Blocks, max. 2 Streifen)
    const mindestH = (b) => (b.spalten
        ? Math.max(...b.spalten.map(mindestH))
        : pads(b) + summeH(b.streifen.slice(0, 2)));
    const gesamtH = (b) => (b.spalten ? Math.max(...b.spalten.map(gesamtH)) : pads(b) + summeH(b.streifen));

    // Wie viele Streifen ab i passen in die Höhe h? Hält mind. 2 zusammen und lässt keinen einzelnen übrig.
    function passend(b, i, h) {
        const rest = b.streifen.length - i;
        let n = 0;
        let summe = 0;
        while (n < rest && summe + b.streifen[i + n].h <= h - pads(b)) {
            summe += b.streifen[i + n].h;
            n++;
        }
        if (n < rest && rest - n === 1 && n >= 3) n--;
        return n;
    }

    function teilstueck(b, x, i, n) {
        const h = pads(b) + summeH(b.streifen.slice(i, i + n));
        if (b.rahmen) b.rahmen(x, y, h, i === 0);
        let yy = y - (b.padOben || 0);
        for (let k = i; k < i + n; k++) {
            b.streifen[k].draw(x, yy, k === i);
            yy -= b.streifen[k].h;
        }
        return h;
    }

    // nachlauf: Höhe eines Folgeblocks, der nicht allein stehen soll (Abschlusskasten);
    // passt er nicht mehr hinter das letzte Teilstück, wandern dessen letzte zwei Zeilen mit auf die nächste Seite.
    function platziere(b, nachlauf = 0) {
        const spalten = b.spalten || [b];
        const xs = b.spalten ? [RAND, RAND + SPALTE + 12] : [RAND];
        const pos = spalten.map(() => 0);
        while (spalten.some((s, k) => pos[k] < s.streifen.length)) {
            const n = spalten.map((s, k) => passend(s, pos[k], y - UNTEN));
            if (nachlauf && !b.spalten && pos[0] + n[0] === b.streifen.length
                && pads(b) + summeH(b.streifen.slice(pos[0], pos[0] + n[0])) + nachlauf > y - UNTEN) {
                n[0] = Math.max(0, n[0] - 2);
            }
            const zuWenig = spalten.some((s, k) => n[k] < Math.min(2, s.streifen.length - pos[k]));
            if (zuWenig && !frisch()) {
                neueSeite();
                continue;
            }
            // passt selbst auf einer leeren Seite nicht: mindestens einen Streifen erzwingen
            spalten.forEach((s, k) => {
                if (n[k] === 0 && pos[k] < s.streifen.length) n[k] = 1;
            });
            const h = Math.max(...spalten.map((s, k) => (n[k] ? teilstueck(s, xs[k], pos[k], n[k]) : 0)));
            spalten.forEach((s, k) => {
                pos[k] += n[k];
            });
            y -= h;
            if (spalten.some((s, k) => pos[k] < s.streifen.length)) neueSeite();
        }
    }

    // ---- Schritt ------------------------------------------------------------------------------
    function schritt(s, erster) {
        const titelX = RAND + 24;
        const titelSt = stil(12, fett);
        const kurz = sauber(s.kurz);
        const kurzSt = stil(8.5, fett);
        const kurzW = fett.widthOfTextAtSize(kurz, kurzSt.size);
        const titelEinzeilig = fett.widthOfTextAtSize(sauber(s.titel), titelSt.size) + 14 + kurzW <= BREITE - 24;
        const titel = setze(text(s.titel, "fett"), titelEinzeilig ? BREITE - 24 - kurzW - 14 : BREITE - 24, titelSt);
        const intro = setze(text(s.intro), BREITE - 24, stil(8.8));
        const kopfH = titel.length * titelSt.lh + (titelEinzeilig ? 0 : kurzSt.lh) + 3 + intro.length * stil(8.8).lh;
        const bloecke = s.bloecke.map(block);

        const vorlauf = erster ? 0 : 12;
        sicher(vorlauf + kopfH + (bloecke[0] ? ABSTAND + mindestH(bloecke[0]) : 0));
        if (!erster && !frisch()) {
            y -= 5;
            page.drawLine({ start: { x: RAND, y }, end: { x: RAND + BREITE, y }, thickness: 0.5, color: F.linie });
            y -= 7;
        }
        // Nummer im Kreis, Titel, Kurzfassung rechts (oder darunter, wenn der Titel zu lang ist)
        page.drawCircle({ x: RAND + 9, y: y - 8, size: 9, color: F.schwarz });
        const nr = String(s.nr);
        page.drawText(nr, { x: RAND + 9 - fett.widthOfTextAtSize(nr, 10) / 2, y: y - 11.5, size: 10, font: fett, color: F.weiss });
        zeichne(titel, titelX, y, titelSt, F.schwarz);
        if (titelEinzeilig) {
            page.drawText(kurz, { x: RAND + BREITE - kurzW, y: y - 10.5, size: kurzSt.size, font: fett, color: F.grau });
        } else {
            page.drawText(kurz, { x: titelX, y: y - titel.length * titelSt.lh - 8.5, size: kurzSt.size, font: fett, color: F.grau });
        }
        y -= titel.length * titelSt.lh + (titelEinzeilig ? 0 : kurzSt.lh) + 3;
        y -= zeichne(intro, titelX, y, stil(8.8), F.grau);

        bloecke.forEach((b, i) => {
            y -= ABSTAND;
            // Überschrift ohne eigenen Text (z. B. „Zusammenfassung“) bleibt beim folgenden Block
            if (b.mitNaechstem && bloecke[i + 1]) sicher(gesamtH(b) + ABSTAND + mindestH(bloecke[i + 1]));
            const folgt = bloecke[i + 1];
            platziere(b, folgt && folgt.bleibtBeiVorigem ? ABSTAND + gesamtH(folgt) : 0);
        });
    }

    // ---- Seite 1: Kopf und Ergebnis -------------------------------------------------------------
    neueSeite();
    let logoH = 0;
    if (logoBytes) {
        try {
            const logo = await doc.embedPng(logoBytes);
            const w = 92;
            logoH = (logo.height / logo.width) * w;
            page.drawImage(logo, { x: RAND + BREITE - w, y: OBEN - logoH + 6, width: w, height: logoH });
        } catch (fehler) {
            console.warn("Logo konnte nicht eingebettet werden:", fehler);
        }
    }
    page.drawText("Berechnung Ausgleichsanspruch im Wechselmodell", { x: RAND, y: y - 14, size: 15, font: fett, color: F.schwarz });
    y -= 34;
    const zeitraum = data.durchschnitt
        ? `Durchschnitt aus mehreren Monaten · Jahr ${data.jahr || ""}`
        : `${data.monat || ""} ${data.jahr || ""}`;
    page.drawText(sauber(zeitraum.trim()), { x: RAND, y, size: 11, font: fett, color: F.schwarz });
    const stand = `Stand: ${heute.toLocaleDateString("de-DE", { year: "numeric", month: "long", day: "numeric" })}`;
    page.drawText(sauber(stand), { x: RAND, y: y - 14, size: 9, font: normal, color: F.grau });
    y = Math.min(y - 22, OBEN - logoH - 4);
    page.drawLine({ start: { x: RAND, y }, end: { x: RAND + BREITE, y }, thickness: 1, color: F.schwarz });
    y -= 12;

    const rw = data.rechenweg;
    if (!rw) {
        y -= zeichne(setze(text("Für diese Eingaben konnte kein Rechenweg erstellt werden."), BREITE, stil(10)), RAND, y, stil(10));
    } else {
        // Ergebnis-Kasten
        const betragSize = 20;
        const betragW = fett.widthOfTextAtSize(sauber(rw.zahlbetrag), betragSize);
        const satz = setze(text(rw.satz, "fett"), BREITE - 28 - betragW - 16, stil(11.5, fett));
        const h = Math.max(42, 24 + satz.length * stil(11.5).lh);
        page.drawRectangle({ x: RAND, y: y - h, width: BREITE, height: h, color: F.flaeche, borderColor: F.schwarz, borderWidth: 1.2 });
        page.drawText("ERGEBNIS", { x: RAND + 12, y: y - 15, size: 7.5, font: fett, color: F.grau });
        zeichne(satz, RAND + 12, y - 20, stil(11.5, fett), F.schwarz);
        page.drawText(sauber(rw.zahlbetrag), { x: RAND + BREITE - 14 - betragW, y: y - h / 2 - 2, size: betragSize, font: fett, color: F.schwarz });
        page.drawText("pro Monat", { x: RAND + BREITE - 14 - normal.widthOfTextAtSize("pro Monat", 8), y: y - h / 2 - 13, size: 8, font: normal, color: F.grau });
        y -= h + 10;
        y -= zeichne(setze(text("Kürzel wie „1b Vater“ zeigen, wo eine Zahl entsteht und wo sie später wieder verwendet wird."), BREITE, stil(8)), RAND, y, stil(8), F.grau);
        y -= 8;

        rw.schritte.forEach((s, i) => schritt(s, i === 0));
    }

    // ---- Erläuterungen (Freitext) --------------------------------------------------------------
    const freitext = String(data.freitext || "").trim();
    if (freitext) {
        const st = stil(9.5);
        const zeilen = freitext.split(/\r?\n/).flatMap((absatz) => setze(text(absatz), BREITE, st));
        y -= 16;
        sicher(18 + st.lh * Math.min(3, zeilen.length));
        page.drawText("Erläuterungen und Anmerkungen", { x: RAND, y: y - 11, size: 11, font: fett, color: F.schwarz });
        y -= 18;
        for (const zeile of zeilen) {
            if (y - st.lh < UNTEN) neueSeite();
            y -= zeichne([zeile], RAND, y, st);
        }
    }

    // ---- QR-Code zum Wiederherstellen der Eingaben ---------------------------------------------
    if (data.qrCodeBase64) {
        neueSeite();
        const qr = await doc.embedPng(data.qrCodeBase64);
        const groesse = 360;
        const qrX = (A4[0] - groesse) / 2;
        const qrY = (A4[1] - groesse) / 2;
        page.drawImage(qr, { x: qrX, y: qrY, width: groesse, height: groesse });
        const titel = "QR-Code zum Importieren der Daten";
        page.drawText(titel, { x: (A4[0] - fett.widthOfTextAtSize(titel, 16)) / 2, y: qrY + groesse + 36, size: 16, font: fett, color: F.schwarz });
        const hinweis = "Scannen zum Importieren";
        page.drawText(hinweis, { x: (A4[0] - normal.widthOfTextAtSize(hinweis, 12)) / 2, y: qrY - 26, size: 12, font: normal, color: F.schwarz });
    }

    // ---- Fußzeile auf jeder Seite: Herkunft, Seitenzahl, Hinweis „keine Rechtsberatung“ ---------
    const seiten = doc.getPages();
    const fuss = stil(7.5);
    seiten.forEach((seite, i) => {
        page = seite;
        const seitenText = `Seite ${i + 1} von ${seiten.length}`;
        const seitenW = normal.widthOfTextAtSize(seitenText, fuss.size);
        page.drawLine({ start: { x: RAND, y: 72 }, end: { x: RAND + BREITE, y: 72 }, thickness: 0.5, color: F.linie });
        let fy = 68;
        fy -= zeichne(setze(text(FUSS_HERKUNFT), BREITE - seitenW - 16, fuss), RAND, fy, fuss, F.grau);
        page.drawText(seitenText, { x: RAND + BREITE - seitenW, y: 68 - fuss.size * 0.92, size: fuss.size, font: normal, color: F.grau });
        fy -= 2;
        zeichne(setze([{ t: "fett", s: "Keine Rechtsberatung: " }, { t: "text", s: FUSS_DISCLAIMER }], BREITE, fuss), RAND, fy, fuss, F.grau);
    });

    return doc.save();
}
