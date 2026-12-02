// Prototyp: Rechenlogik 1:1 nach src/Calculation.elm, src/Kind.elm, src/Main.elm (ViewErgebnis)
// und der Ergebnis-Ansicht in src/View/Components.elm (Kindergeld-Verrechnung mit 1/4).
// shortcut: Rechenweg-Prototyp ohne Elm-Anbindung, bei Umsetzung durch die Elm-Funktionen ersetzen.
(function (root) {
  var T = root.ASGLA_TABELLEN || (typeof require !== "undefined" ? require("./tabellen.js") : null);

  var summe = function (liste) { return (liste || []).reduce(function (s, p) { return s + (Number(p[1]) || 0); }, 0); };

  function altersgruppe(alter) {
    return alter <= 5 ? "0-5" : alter <= 11 ? "6-11" : alter <= 17 ? "12-17" : "18+";
  }

  // wie Constants.matchIncome: Grenzen sind ganze Euro, inklusive
  function tabellenZeile(tab, jahr, einkommen, alter) {
    var t = tab[jahr] && tab[jahr][altersgruppe(alter)];
    if (!t) return null;
    for (var i = 0; i < t.length; i++) {
      if (einkommen >= t[i][0] && einkommen <= t[i][1]) return { von: t[i][0], bis: t[i][1], betrag: t[i][2], stufe: i + 1 };
    }
    return null;
  }

  function selbstbehalt(jahr, sb) {
    if (sb.typ === "Eigener") return { betrag: Number(sb.betrag) || 0, text: "eigener Betrag" };
    var texte = { "Angemessen": "angemessener Selbstbehalt", "Notwendig": "notwendiger Selbstbehalt (erwerbstätig)", "Notwendig (nicht erwerbstätig)": "notwendiger Selbstbehalt (nicht erwerbstätig)" };
    return { betrag: (T.selbstbehalt[jahr] || {})[sb.typ] || 0, text: texte[sb.typ] };
  }

  function elternteil(jahr, p) {
    var e = Number(p.haupt) || 0;
    var weitere = summe(p.weitere);
    var abz = summe(p.abzuege);
    var bereinigt = e + weitere - abz;
    var sb = selbstbehalt(jahr, p.sb);
    var verteilbar = sb.betrag >= bereinigt ? 0 : bereinigt - sb.betrag;
    return { haupt: e, weitere: weitere, einkommen: e + weitere, abzug: abz, bereinigt: bereinigt, sb: sb, verteilbarRoh: bereinigt - sb.betrag, verteilbar: verteilbar };
  }

  function bezahltVon(kind, wer) {
    var posten = [];
    [["Mehrbedarf", kind.mehr], ["Sonderbedarf", kind.sonder], ["Erbrachte Leistung", kind.leistungen]].forEach(function (g) {
      (g[1] || []).forEach(function (p) { if (p[2] === wer && Number(p[1])) posten.push({ art: g[0], bez: p[0], betrag: Number(p[1]) }); });
    });
    return posten;
  }

  // Hauptberechnung; ohneUebernahme = Stand direkt nach "Berechnen" (Spiegelwerte in Main.elm)
  function berechne(inp, ohneUebernahme) {
    var jahr = inp.jahr, alter = Number(inp.alter);
    var kg = T.kindergeld[jahr] || 0;
    var V = elternteil(jahr, inp.V), M = elternteil(jahr, inp.M);
    var vges = V.verteilbar + M.verteilbar;
    var qV = vges === 0 ? 0 : V.verteilbar / vges;
    var qM = vges === 0 ? 0 : M.verteilbar / vges;

    var r = { jahr: jahr, alter: alter, kg: kg, V: V, M: M, vges: vges, kgEmpf: inp.kgEmpf };
    V.q = qV; M.q = qM;

    // Einkommensgruppe (Calculation.gesamtEinkommen)
    r.gesamtEinkommenFall = qV === 0 && qM === 0 ? "keiner" : qV === 0 ? "nurM" : qM === 0 ? "nurV" : "beide";
    r.gesamtEinkommen = { keiner: 0, nurM: M.bereinigt, nurV: V.bereinigt, beide: V.bereinigt + M.bereinigt }[r.gesamtEinkommenFall];

    var individuell = inp.regelbedarfIndividuell != null && inp.regelbedarfIndividuell !== "";
    if (!individuell && !tabellenZeile(T.dt, jahr, V.bereinigt + M.bereinigt, alter)) {
      // Vorprüfung in Main.elm nutzt immer die Summe beider bereinigten Einkommen
      r.fehler = "Das Einkommen ist höher als die Werte, die der Rechner kennt. Bitte einen individuellen Regelbedarf eintragen.";
      return r;
    }
    r.zeile = individuell ? null : tabellenZeile(T.dt, jahr, r.gesamtEinkommen, alter);
    r.regelbedarf = individuell ? Number(inp.regelbedarfIndividuell) : r.zeile && r.zeile.betrag;
    r.regelbedarfIndividuell = individuell;
    if (r.regelbedarf == null) { r.fehler = "Kein Regelbedarf gefunden."; return r; }

    var kind = inp.kind;
    r.mehr = summe(kind.mehr); r.sonder = summe(kind.sonder);
    r.kindEink = summe(kind.einkuenfte);
    r.kindEinkAnr = alter < 18 ? r.kindEink / 2 : r.kindEink;
    r.zwischensumme = Math.max(0, r.regelbedarf + r.mehr + r.sonder - r.kindEinkAnr);
    r.bedarfRoh = r.regelbedarf + r.mehr + r.sonder - r.kindEinkAnr - kg / 2;
    r.bedarf = Math.max(0, r.bedarfRoh);

    var ueb = ohneUebernahme ? {} : (inp.uebernommen || {});
    [["V", V], ["M", M]].forEach(function (x) {
      var p = x[1], wer = x[0];
      p.hBerechnet = p.q * r.bedarf;
      p.uebernommen = ueb[wer] != null ? Number(ueb[wer]) : null;
      p.hVor = p.uebernommen != null ? p.uebernommen : p.hBerechnet;
      p.h = Math.min(p.verteilbar, p.hVor);
      p.begrenzt = p.hVor > p.h;
      p.bezahlt = bezahltVon(kind, wer);
      p.bezahltSumme = p.bezahlt.reduce(function (s, b) { return s + b.betrag; }, 0);
      p.kgZurechnung = inp.kgEmpf === wer ? kg / 2 : 0;
      p.offen = p.h - p.bezahltSumme + p.kgZurechnung;
    });
    r.uebernahmeQuelle = ohneUebernahme ? null : (inp.uebernommen || {}).quelle || null;
    r.ungedeckt = r.bedarf - vges > 0 ? r.bedarf - vges : 0;

    // Ausgleich (View: differenzNachAnrechnung, auszugleichenderBetragNachAnrechnung)
    r.differenz = Math.abs(V.offen - M.offen);
    r.haelfte = r.differenz / 2;
    r.berechtigt = V.offen > M.offen ? "M" : "V";
    r.verpflichtet = r.berechtigt === "V" ? "M" : "V";
    r.kgViertel = kg / 4;
    r.kgNichtEmpf = inp.kgEmpf === "V" ? "M" : "V";
    var plus = r.berechtigt !== inp.kgEmpf;
    r.ausgleich = plus ? r.haelfte + r.kgViertel : r.haelfte - r.kgViertel;
    r.zahler = r.ausgleich < 0 ? r.berechtigt : r.verpflichtet;
    r.empfaenger = r.zahler === "V" ? "M" : "V";
    r.zahlbetrag = Math.ceil(Math.abs(r.ausgleich));

    // Obergrenze Residenzmodell (Zahlungsdeckel) – Vergleich mit dem Stand vor jeder Übernahme
    var basis = ohneUebernahme ? null : berechne(inp, true);
    [["V", V], ["M", M]].forEach(function (x) {
      var p = x[1], wer = x[0];
      var z = tabellenZeile(T.deckel, jahr, p.bereinigt, alter);
      var fallback = r.regelbedarf - (alter < 18 ? kg / 2 : kg);
      p.deckel = z ? z.betrag : fallback;
      p.deckelZeile = tabellenZeile(T.dt, jahr, p.bereinigt, alter);
      p.spiegel = basis ? basis[wer].h : p.h;
      p.deckelHinweis = p.spiegel > p.deckel;
    });
    return r;
  }

  var pausch = function (b) { return ["Berufskosten (5 % Pauschale)", Math.round(b * 0.05 * 100) / 100]; };
  var ang = { typ: "Angemessen" };
  var P = function (haupt, extra) {
    var p = { haupt: haupt, weitere: [], abzuege: [pausch(haupt)], sb: ang };
    for (var k in extra) p[k] = extra[k];
    return p;
  };
  var K = function (extra) {
    var k = { einkuenfte: [], mehr: [], sonder: [], leistungen: [] };
    for (var x in extra) k[x] = extra[x];
    return k;
  };

  var FAELLE = [
    { id: "standard", titel: "Standardfall", zeigt: "Vater verdient mehr, Mutter erhält das Kindergeld, keine Zusatzkosten.",
      inp: { jahr: "2026", alter: 14, kgEmpf: "M", V: P(3600), M: P(2770), kind: K() } },
    { id: "kindergeld-beim-zahler", titel: "Kindergeld beim Zahler", zeigt: "Wie der Standardfall, aber der Vater bekommt das Kindergeld – sein Kindergeld-Viertel kommt zur Zahlung dazu.",
      inp: { jahr: "2026", alter: 14, kgEmpf: "V", V: P(3600), M: P(2770), kind: K() } },
    { id: "richtung-dreht", titel: "Richtung dreht sich", zeigt: "Der Vater müsste ausgleichen, aber das Kindergeld-Viertel der Mutter ist größer – deshalb zahlt am Ende die Mutter.",
      inp: { jahr: "2026", alter: 4, kgEmpf: "M", V: P(3300), M: P(2700), kind: K() } },
    { id: "gleiches-einkommen", titel: "Gleiches Einkommen", zeigt: "Beide verdienen gleich viel: Ausgeglichen wird nur das Kindergeld.",
      inp: { jahr: "2026", alter: 8, kgEmpf: "M", V: P(3000), M: P(3000), kind: K() } },
    { id: "zusatzkosten", titel: "Zusatzkosten, schon bezahlt", zeigt: "Mehr- und Sonderbedarf, erbrachte Leistungen, weitere Einkünfte und mehrere Abzüge.",
      inp: { jahr: "2026", alter: 10, kgEmpf: "M",
        V: P(3900, { weitere: [["Nebentätigkeit", 300]], abzuege: [["Berufskosten (5 % Pauschale)", 210], ["Altersvorsorge", 120], ["Kredit Hausrat", 90]] }),
        M: P(2700, { weitere: [["Mieteinnahmen", 150]] }),
        kind: K({ mehr: [["Kita-Beitrag", 180, "M"], ["Nachhilfe", 60, "V"]], sonder: [["Klassenfahrt", 240, "V"]], leistungen: [["Winterkleidung", 80, "M"]] }) } },
    { id: "kind-einkommen", titel: "Kind mit Minijob (16 J.)", zeigt: "Eigenes Einkommen eines minderjährigen Kindes wird nur zur Hälfte abgezogen.",
      inp: { jahr: "2026", alter: 16, kgEmpf: "M", V: P(4200), M: P(3000), kind: K({ einkuenfte: [["Minijob", 300]] }) } },
    { id: "volljaehrig", titel: "Volljähriges Kind (19 J.)", zeigt: "Ausbildungsvergütung wird voll abgezogen, Tabellenwerte der Altersstufe ab 18.",
      inp: { jahr: "2026", alter: 19, kgEmpf: "M", V: P(4600), M: P(3200), kind: K({ einkuenfte: [["Ausbildungsvergütung (nach 10 % Abzug)", 720]] }) } },
    { id: "ein-elternteil-null", titel: "Mutter unter Selbstbehalt (0 %)", zeigt: "Ein Elternteil hat nichts über dem Selbstbehalt: Regelbedarf nur nach dem Einkommen des anderen.",
      inp: { jahr: "2026", alter: 7, kgEmpf: "M", V: P(3600), M: P(1700), kind: K() } },
    { id: "mangelfall", titel: "Mangelfall: Bedarf zu hoch", zeigt: "Beide verdienen wenig: Der Bedarf ist höher als das verteilbare Geld, beide Haftungsbeträge werden begrenzt.",
      inp: { jahr: "2026", alter: 13, kgEmpf: "M", V: P(2150), M: P(2000), kind: K({ mehr: [["Fahrtkosten zur Schule", 60, null]] }) } },
    { id: "mangelfall-notwendig", titel: "Mangelfall, notwendiger Selbstbehalt", zeigt: "Gleiche Einkommen wie im Mangelfall, aber mit notwendigem Selbstbehalt – die Begrenzung entfällt.",
      inp: { jahr: "2026", alter: 13, kgEmpf: "M", V: P(2150, { sb: { typ: "Notwendig" } }), M: P(2000, { sb: { typ: "Notwendig" } }), kind: K({ mehr: [["Fahrtkosten zur Schule", 60, null]] }) } },
    { id: "beide-null", titel: "Beide unter Selbstbehalt", zeigt: "Niemand hat Geld über dem Selbstbehalt: Mindestbedarf, nur Kindergeld und Bezahltes werden ausgeglichen.",
      inp: { jahr: "2026", alter: 9, kgEmpf: "V", V: P(1800), M: P(1500), kind: K({ sonder: [["Brille", 120, "M"]] }) } },
    { id: "deckel-hinweis", titel: "Obergrenze Residenzmodell: Hinweis", zeigt: "Der Vater verdient deutlich mehr: Sein Haftungsbetrag liegt über dem, was er im Residenzmodell zahlen würde.",
      inp: { jahr: "2026", alter: 10, kgEmpf: "M", V: P(4300), M: P(1950), kind: K() } },
    { id: "deckel-uebernommen", titel: "Obergrenze Residenzmodell: übernommen", zeigt: "Wie vorher, aber die vorgeschlagene Begrenzung für den Vater wurde übernommen.",
      inp: { jahr: "2026", alter: 10, kgEmpf: "M", V: P(4300), M: P(1950), kind: K(), uebernommen: { V: "deckel", quelle: "Vorschlag" } } },
    { id: "individuell", titel: "Haftungsbeträge individuell festgesetzt", zeigt: "Sonderfall: Beide Haftungsbeträge wurden von Hand festgesetzt.",
      inp: { jahr: "2026", alter: 10, kgEmpf: "M", V: P(4300), M: P(1950), kind: K(), uebernommen: { V: 500, M: 100, quelle: "Individuell" } } },
    { id: "ueber-tabelle", titel: "Einkommen über der Tabelle", zeigt: "Zusammen über 11.200 €: Der Regelbedarf wurde individuell festgesetzt.",
      inp: { jahr: "2026", alter: 12, kgEmpf: "M", V: P(8200), M: P(4500), kind: K(), regelbedarfIndividuell: 1450 } },
    { id: "mehr-bezahlt", titel: "Mehr bezahlt als geschuldet", zeigt: "Die Mutter hat eine teure Zahnbehandlung bezahlt, die über ihrem eigenen Anteil liegt.",
      inp: { jahr: "2026", alter: 11, kgEmpf: "V", V: P(4000), M: P(2600), kind: K({ sonder: [["Zahnbehandlung", 650, "M"]] }) } }
  ];

  // "deckel" als Platzhalter: übernimmt den Vorschlag (Zahlungsdeckel), wie der Button in der App
  function vorbereiten(inp) {
    var kopie = JSON.parse(JSON.stringify(inp));
    var u = kopie.uebernommen;
    if (u && (u.V === "deckel" || u.M === "deckel")) {
      var r = berechne(Object.assign({}, kopie, { uebernommen: null }), true);
      if (u.V === "deckel") u.V = r.V.deckel;
      if (u.M === "deckel") u.M = r.M.deckel;
    }
    return kopie;
  }

  var api = { berechne: berechne, FAELLE: FAELLE, vorbereiten: vorbereiten, tabellenZeile: tabellenZeile, T: T };
  if (typeof module !== "undefined") module.exports = api; else root.ASGLA = api;
})(typeof window !== "undefined" ? window : globalThis);
