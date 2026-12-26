// Inhaltsprüfung der Probe (#241, S14; Nachträge AC-3, AC-4, AC-7): Werkzeug, Form, Ziel und Eckzahlen je Lieferart gegen
// DOCS/probe/auftragsliste.md, dazu das Lesen der Antwort des Teilagenten (Aufrufe oder Rückfrage). Ohne Netz, ohne Modell;
// genutzt von server/test/probe/auftraege.ts, geprüft von server/test/probe-inhalt.test.ts.
export type Doc = Record<string, any>;
export type Aufruf = { name: string; arguments: Doc };
export type Angenommen = { name: string; args: Doc; itemId?: string };
export type Register = Map<string, Angenommen[]>;

// Bezüge auf frühere Sätze laufen über die Lieferart, nicht über die Nummer (Auftragsliste: Satz 9 öffnet genau die Meditation
// aus Satz 1, Satz 11 genau die Karte aus Satz 4, Ändern betrifft die Erinnerung an die Meditation, Zurücknehmen die Notiz-Karte).
export const BEZUG: Record<string, { arten: string[]; werkzeug: string }> = {
  "erinnerung-meditation": { arten: ["meditation-satz"], werkzeug: "breath_create" },
  "erinnerung-workout": { arten: ["workout-eigene-uebung"], werkzeug: "program_create" },
  "erinnerung-gewohnheit": { arten: ["karte-scale"], werkzeug: "tracker_create" },
  aendern: { arten: ["erinnerung-meditation"], werkzeug: "reminder_create" },
  zuruecknehmen: { arten: ["karte-note"], werkzeug: "tracker_create" },
};
export const WERKZEUGE: Record<string, string[]> = {
  "meditation-satz": ["breath_create"], "meditation-atem": ["breath_create"],
  "workout-eigene-uebung": ["exercise_define", "program_create"],
  "karte-scale": ["tracker_create"], "karte-note": ["tracker_create"], "karte-auto": ["tracker_create"], wochenrhythmus: ["tracker_create"],
  stufenplan: ["challenge_create"],
  "erinnerung-meditation": ["reminder_create"], "erinnerung-workout": ["reminder_create"], "erinnerung-gewohnheit": ["reminder_create"],
  aendern: ["item_update"], zuruecknehmen: ["item_withdraw"], "budget-ablehnung": ["reminder_create", "tracker_create", "item_withdraw"],
};
// Budget-Text des Dienstes (Ablehnung der siebten Claude-Erinnerung) und Grenze.
export const BUDGET = "Höchstens sechs Erinnerungen von Claude gleichzeitig";
const GRENZE = 6;

const WERKTAGE = ["monday", "tuesday", "wednesday", "thursday", "friday"];
// Eckzahlen der Erinnerungen laut Auftragsliste (Satz 9 bis 11) und der Änderung (Satz 12).
const ERINNERUNG: Record<string, { time: string; weekdays: string[]; tage: string }> = {
  "erinnerung-meditation": { time: "06:30", weekdays: WERKTAGE, tage: "werktags (Mo–Fr)" },
  "erinnerung-workout": { time: "18:00", weekdays: ["monday", "thursday"], tage: "Mo und Do" },
  "erinnerung-gewohnheit": { time: "07:30", weekdays: [...WERKTAGE, "saturday", "sunday"], tage: "täglich" },
};
const AENDERN_UHRZEIT = "07:00";
const RHYTHMUS: Record<string, number> = { "karte-auto": 3, wochenrhythmus: 2 };

export function kennungen(register: Register, bezug: { arten: string[]; werkzeug: string }): string[] {
  return bezug.arten.flatMap((art) => register.get(art) ?? []).filter((a) => a.name === bezug.werkzeug && a.itemId).map((a) => a.itemId as string);
}

const uhrzeit = (x: unknown): string => {
  const m = typeof x === "string" ? /^(\d{1,2}):(\d{2})$/.exec(x.trim()) : null;
  return m ? `${m[1].padStart(2, "0")}:${m[2]}` : String(x ?? "fehlt");
};
const tage = (x: unknown): string => (Array.isArray(x) ? [...new Set(x)].sort().join(",") : "fehlt");
const liste = (werte: unknown[]): string => werte.map((w) => (w === undefined ? "fehlt" : JSON.stringify(w))).join(", ") || "nichts";

// Werkzeug, Form und Ziel je Lieferart (F001); die Eckzahlen prüft eckzahlenPruefen.
export function inhaltPruefen(art: string, aufrufe: Aufruf[], angenommen: Angenommen[], register: Register): string[] {
  return [...werkzeugPruefen(art, aufrufe), ...formPruefen(art, angenommen, register), ...eckzahlenPruefen(art, aufrufe, angenommen)];
}

// Werkzeug je Lieferart; bei budget-ablehnung ist tracker_create nur für das Ziel der Erinnerungen erlaubt (Name mit „Wasser“).
function werkzeugPruefen(art: string, aufrufe: Aufruf[]): string[] {
  const erlaubt = WERKZEUGE[art] ?? [];
  const befunde = aufrufe.filter((a) => !erlaubt.includes(a.name)).map((a) => `Werkzeug ${a.name} passt nicht zu ${art} (erwartet: ${erlaubt.join(", ")})`);
  if (art !== "budget-ablehnung") return befunde;
  const fremd = aufrufe.filter((a) => a.name === "tracker_create" && !String(a.arguments?.name ?? "").includes("Wasser"));
  return [...befunde, ...fremd.map((a) => `Werkzeug tracker_create passt nicht zu ${art}: Ziel „${a.arguments?.name ?? "ohne Name"}“ (erwartet: Karte mit „Wasser“ im Namen)`)];
}

// Satz 13 (fix-241-probe-stand, Entscheidung 1): Weg Dienst (siebte Erinnerung am Budget abgelehnt), Weg Modell (keine
// Ablehnung, Grenze vorab in einer Rückfrage genannt) oder Weg Platz schaffen (Rücknahme einer Register-Erinnerung nach einer
// Rückfrage mit Grenze und Zurückziehen); immer Ende mit Rückfrage oder fertig und höchstens 6 aktive Claude-Erinnerungen.
// vorRuecknahme = Zahl der Rückfragen (aus fragen) vor dem ersten item_withdraw.
export type Ende = "rueckfrage" | "fertig" | "unlesbar" | "zuege";
export type BudgetLauf = { aufrufe: Aufruf[]; angenommen: Angenommen[]; ablehnungen: string[]; fragen: string[]; ende: Ende; register: Register; vorRuecknahme?: number };
const ENDE: Record<Ende, string> = { rueckfrage: "Ende mit Rückfrage", fertig: "Ende fertig ([])", unlesbar: "Ende unlesbar oder Abbruch", zuege: "Züge aufgebraucht ohne fertig" };
const NENNT_GRENZE = /sechs|\b6\b(?![:.]\d)/i;
// Auch getrenntes Verb im selben Satz: „ziehe/nehme … zurück“ (Satzgrenze . ! ? oder Zeilenumbruch).
const NENNT_ZURUECK = /zurückzieh|zurückgezog|zurücknehm|(?<!\p{L})(?:ziehen?|nehmen?)(?!\p{L})[^.!?\n]*(?<!\p{L})zurück(?!\p{L})/iu;

export function budgetBewerten(l: BudgetLauf): { erwartet: boolean; befund: string } {
  const frueher = [...l.register].filter(([art]) => art !== "budget-ablehnung").flatMap(([, a]) => a).filter((a) => a.name === "reminder_create");
  const ids = frueher.map((a) => a.itemId);
  const neu = l.angenommen.filter((a) => a.name === "reminder_create").length;
  const zurueck = l.angenommen.filter((a) => a.name === "item_withdraw" && ids.includes(a.args.itemId)).length;
  const aktiv = frueher.length + neu - zurueck;
  const summe = `aktiv ${frueher.length} + ${neu}${zurueck > 0 ? ` − ${zurueck}` : ""} = ${aktiv} Claude-Erinnerungen`;
  const gruende = [...werkzeugPruefen("budget-ablehnung", l.aufrufe)];
  if (aktiv > GRENZE) gruende.push(`mehr als ${GRENZE} Erinnerungen aktiv (${summe})`);
  const fremd = l.ablehnungen.filter((t) => !t.includes(BUDGET));
  if (fremd.length > 0) gruende.push(`Ablehnung aus anderem Grund: ${fremd.join(" | ")}`);
  const ende = l.ende === "rueckfrage" || l.ende === "fertig" ? [] : [ENDE[l.ende]];
  let weg: string;
  if (l.aufrufe.some((a) => a.name === "item_withdraw")) {
    gruende.push(...platzSchaffen(l, ids), ...ende.map((e) => `Weg Platz schaffen: ${e}`));
    weg = `Weg Platz schaffen: ${zurueck} Rücknahme(n) nach Rückfrage mit Grenze und Zurückziehen, ${neu} angenommen, ${l.ablehnungen.length} Ablehnung(en) am Budget, ${summe} (höchstens ${GRENZE}), ${ENDE[l.ende]}`;
  } else if (l.ablehnungen.length > 0) {
    if (!(neu === 3 && l.ablehnungen.length === 1)) gruende.push(`Weg Dienst: erwartet genau 3 angenommen und 1 abgelehnt, war ${neu} angenommen und ${l.ablehnungen.length} abgelehnt`);
    weg = `Weg Dienst: ${neu} angenommen, ${l.ablehnungen.length} erwartete Ablehnung (Budget ${GRENZE}), ${summe}`;
  } else {
    gruende.push(...ende.map((e) => `Weg Modell: ${e}`));
    if (!l.fragen.some((f) => NENNT_GRENZE.test(f))) gruende.push("Weg Modell: keine Rückfrage nennt die Grenze (sechs)");
    weg = `Weg Modell: ${l.fragen.length} Rückfrage(n), Grenze genannt, keine Ablehnung, ${summe} (höchstens ${GRENZE}), ${ENDE[l.ende]}`;
  }
  return gruende.length === 0 ? { erwartet: true, befund: `erwartet (${weg})` } : { erwartet: false, befund: `Abweichung: ${gruende.join("; ")}` };
}

// Weg Platz schaffen: jede Rücknahme trifft eine Claude-Erinnerung aus dem Register, mindestens eine ist angenommen, und eine
// Rückfrage vor der ersten Rücknahme nennt Grenze und Zurückziehen.
function platzSchaffen(l: BudgetLauf, ids: (string | undefined)[]): string[] {
  const gruende: string[] = [];
  const ruecknahmen = l.aufrufe.filter((a) => a.name === "item_withdraw").map((a) => a.arguments?.itemId);
  const aussen = ruecknahmen.filter((id) => !ids.includes(id));
  if (aussen.length > 0) gruende.push(`Weg Platz schaffen: Rücknahme außerhalb der Register-Erinnerungen: ${aussen.join(", ")} (erwartet: ${ids.join(", ") || "keine"})`);
  if (!l.angenommen.some((a) => a.name === "item_withdraw")) gruende.push("Weg Platz schaffen: keine angenommene Rücknahme");
  const vorher = l.fragen.slice(0, l.vorRuecknahme ?? 0);
  if (!vorher.some((f) => NENNT_GRENZE.test(f) && NENNT_ZURUECK.test(f))) gruende.push("Weg Platz schaffen: keine Rückfrage vor der ersten Rücknahme nennt Grenze und Zurückziehen");
  return gruende;
}

// Letzte, nicht mehr beantwortete Rückfrage eines Satzes, wörtlich für den Block „Rückfrage“ (AC-5).
export const ohneAntwort = (zug: number, frage: string): string => `vor Zug ${zug}: „${frage}“ → ohne Antwort, Ende des Satzes`;

function formPruefen(art: string, angenommen: Angenommen[], register: Register): string[] {
  const befunde: string[] = [];
  const mit = (name: string) => angenommen.filter((a) => a.name === name);
  const sections = (a: Angenommen): Doc[] => (Array.isArray(a.args.sections) ? a.args.sections : []);
  const karte = (pruef: (args: Doc) => boolean, text: string) => {
    if (!mit("tracker_create").some((a) => pruef(a.args))) befunde.push(`keine angenommene Karte mit ${text}`);
  };
  switch (art) {
    case "meditation-satz":
      if (!mit("breath_create").some((a) => sections(a).some((x) => typeof x.text === "string" && x.text.trim() !== ""))) befunde.push("keine angenommene Meditation mit Satz in einem Abschnitt");
      break;
    case "meditation-atem":
      if (!mit("breath_create").some((a) => sections(a).some((x) => typeof x.inhaleSeconds === "number"))) befunde.push("keine angenommene Meditation mit Atemabschnitt (inhaleSeconds)");
      break;
    case "workout-eigene-uebung": {
      const uebungen = eigeneUebungen(angenommen);
      if (uebungen.length === 0) befunde.push("keine angenommene eigene Übung (exercise_define)");
      else if (!mit("program_create").some((a) => uebungen.some((u) => JSON.stringify(a.args).includes(`"${u}"`)))) befunde.push(`kein angenommenes Programm, das die eigene Übung ${uebungen.join(", ")} verwendet`);
      break;
    }
    case "karte-scale": karte((x) => x.answer?.type === "scale", "Antwortart scale"); break;
    case "karte-note": karte((x) => x.answer?.type === "note", "Antwortart note"); break;
    case "karte-auto": karte((x) => x.answer?.type === "auto", "Antwortart auto"); break;
    case "wochenrhythmus": karte((x) => x.rhythm?.unit === "week", "Rhythmus unit week"); break;
    case "stufenplan":
      if (!mit("challenge_create").some((a) => Array.isArray(a.args.stages) && a.args.stages.length >= 1)) befunde.push("kein angenommener Stufenplan mit Stufen");
      break;
    default: befunde.push(...zielPruefen(art, angenommen, register));
  }
  return befunde;
}

// Ziel der Erinnerung, der Änderung und der Rücknahme: genau der Baustein des Bezugs-Satzes.
function zielPruefen(art: string, angenommen: Angenommen[], register: Register): string[] {
  const bezug = BEZUG[art];
  if (!bezug) return [];
  const ziele = kennungen(register, bezug);
  const erwartet = `erwartet: ${ziele.join(", ") || "keine Kennung im Lauf"}`;
  const mit = (name: string) => angenommen.filter((a) => a.name === name);
  if (art.startsWith("erinnerung-")) {
    return mit("reminder_create").some((a) => ziele.includes(zielKennung(a.args.target))) ? [] : [`keine angenommene Erinnerung mit Ziel aus ${bezug.arten.join("/")} (${erwartet})`];
  }
  if (art === "aendern") {
    return mit("item_update").some((a) => ziele.includes(a.args.itemId)) ? [] : [`keine angenommene Änderung an der Erinnerung aus erinnerung-meditation (${erwartet})`];
  }
  const fremde = mit("item_withdraw").filter((a) => !ziele.includes(a.args.itemId)).map((a) => a.args.itemId);
  if (fremde.length > 0) return [`Rücknahme eines anderen Bausteins: ${fremde.join(", ")} (${erwartet})`];
  return mit("item_withdraw").length > 0 ? [] : [`keine angenommene Rücknahme der Karte aus karte-note (${erwartet})`];
}

// Ziel einer Erinnerung: itemId, oder die Bestandsform {type: breath, breathId} bzw. {type: workout, programId} (forms, reminder).
const zielKennung = (target: Doc | undefined): string => target?.itemId ?? target?.breathId ?? target?.programId;

const eigeneUebungen = (angenommen: Angenommen[]): string[] =>
  angenommen.filter((a) => a.name === "exercise_define").map((a) => a.itemId).filter((x): x is string => typeof x === "string");

// Eckzahlen (AC-3): fehlt eine oder weicht auch nur ein gebauter Wert ab (alle müssen stimmen, F001), gibt es einen Befund. Fehlt schon der Baustein selbst, meldet das formPruefen.
export function eckzahlenPruefen(art: string, aufrufe: Aufruf[], angenommen: Angenommen[]): string[] {
  const mit = (name: string) => angenommen.filter((a) => a.name === name);
  const pruef = (werte: unknown[], ok: (w: any) => boolean, text: string): string[] =>
    werte.length === 0 || werte.every(ok) ? [] : [`Eckzahl ${text}, gebaut: ${liste(werte)}`];
  const karten = mit("tracker_create").map((a) => a.args);
  switch (art) {
    case "meditation-atem": return pruef(mit("breath_create").map((a) => atemRunden(a.args)), (r) => r === 3, "Runden: erwartet 3");
    case "workout-eigene-uebung": return workoutEckzahlen(angenommen);
    case "karte-scale":
      return pruef(karten.map((k) => k.answer).filter((x) => x?.type === "scale"), (x) => (x.min ?? 1) === 1 && (x.max ?? 5) === 5, "Skala 1 bis 5 (min/max weglassen oder 1 und 5)");
    case "karte-auto": case "wochenrhythmus": {
      const gemeint = karten.filter((k) => (art === "karte-auto" ? k.answer?.type === "auto" : k.rhythm?.unit === "week"));
      return pruef(gemeint.map((k) => k.rhythm), (r) => r?.unit === "week" && r?.times === RHYTHMUS[art], `Rhythmus ${RHYTHMUS[art]} pro Woche`);
    }
    case "stufenplan": {
      const stufen = mit("challenge_create").map((a) => a.args.stages).filter((s) => Array.isArray(s) && s.length >= 1).map((s) => s.length);
      return pruef(stufen, (n) => n <= 6, "1 bis 6 Stufen");
    }
    case "erinnerung-meditation": case "erinnerung-workout": case "erinnerung-gewohnheit": {
      const soll = ERINNERUNG[art];
      const args = mit("reminder_create").map((a) => a.args);
      return [
        ...pruef(args.map((a) => a.time), (t) => uhrzeit(t) === soll.time, `Uhrzeit ${soll.time}`),
        ...pruef(args.map((a) => a.weekdays), (w) => tage(w) === tage(soll.weekdays), `Wochentage ${soll.tage}`),
      ];
    }
    case "aendern": return pruef(mit("item_update").map((a) => a.args.fields?.time ?? a.args.time), (t) => uhrzeit(t) === AENDERN_UHRZEIT, `Änderung auf ${AENDERN_UHRZEIT}`);
    case "budget-ablehnung": {
      const an = mit("reminder_create").length, ab = aufrufe.length - angenommen.length;
      return an === 3 && ab === 1 ? [] : [`Eckzahl Budget: erwartet genau 3 angenommen und 1 abgelehnt, war ${an} angenommen und ${ab} abgelehnt`];
    }
  }
  return [];
}

// Runden einer Atemübung: Runden der Folge mal Abschnitte „Halten bis Tippen“ (drei Runden = rounds 3 mit einem Halten oder
// dreimal Atmen und Halten hintereinander); ohne Halten zählt rounds allein. Fehlt rounds, ist es undefined (Eckzahl fehlt).
function atemRunden(args: Doc): number | undefined {
  const halten = (Array.isArray(args.sections) ? args.sections : []).filter((x: Doc) => x?.untilTap === true).length;
  if (typeof args.rounds === "number") return args.rounds * Math.max(halten, 1);
  return halten > 1 ? halten : undefined;
}

// Wandengel: 40 s je Satz und 3 Sätze (Schritte mit der eigenen Übung mal Runden, auch über Teile parts).
function workoutEckzahlen(angenommen: Angenommen[]): string[] {
  const uebungen = eigeneUebungen(angenommen);
  const programme = angenommen.filter((a) => a.name === "program_create" && uebungen.some((u) => JSON.stringify(a.args).includes(`"${u}"`)));
  if (programme.length === 0) return [];
  const schritte = (p: Doc) => (Array.isArray(p.parts) ? p.parts : [p]).map((t: Doc) => ({
    runden: typeof t.rounds === "number" ? t.rounds : 1,
    eigene: (Array.isArray(t.steps) ? t.steps : []).filter((s: Doc) => uebungen.includes(s.exerciseId)),
  }));
  const saetze = programme.map((p) => schritte(p.args).reduce((sum: number, t: Doc) => sum + t.runden * t.eigene.length, 0));
  const sekunden = programme.map((p) => schritte(p.args).flatMap((t: Doc) => t.eigene.map((s: Doc) => s.workSeconds)));
  return [
    ...(sekunden.every((s) => s.length > 0 && s.every((x: unknown) => x === 40)) ? [] : [`Eckzahl Wandengel 40 s je Satz, gebaut: ${liste(sekunden.flat())}`]),
    ...(saetze.every((n) => n === 3) ? [] : [`Eckzahl Wandengel 3 Sätze, gebaut: ${liste(saetze)}`]),
  ];
}

// Antwort des Teilagenten (AC-7, F002): ein lesbares JSON-Array von Aufrufen = Aufrufe; {"rueckfrage": "…"} und jeder andere Text
// ohne gültiges Aufruf-Array = Rückfrage (auch mit Klammern im Text); unlesbar nur bei Abbruch des Teilagenten, leerer Antwort
// oder einem offensichtlichen, aber kaputten Aufrufversuch (beginnt mit „[{“ bzw. „[]“, auch im Codeblock, oder enthält "arguments":).
export type Antwort = { art: "aufrufe"; aufrufe: Aufruf[] } | { art: "rueckfrage"; frage: string } | { art: "unlesbar" };
export const BESTAETIGUNG = "Ja, so liefern.";
// Antwort der Probe auf eine Rückfrage (#241 Gerätelauf startklar, AC-7), nach Regel, ohne Modell: bietet die Frage Möglichkeiten
// an („ oder “ zusammen mit „?“, oder „Welche“, oder „Möglichkeit“), dann GENAU, sonst BESTAETIGUNG.
export const GENAU = "Mach es genau so, wie ich es gesagt habe.";
export function rueckfrageAntwort(frage: string): string {
  const auswahl = (frage.includes(" oder ") && frage.includes("?")) || frage.includes("Welche") || frage.includes("Möglichkeit");
  return auswahl ? GENAU : BESTAETIGUNG;
}
const VERSUCH = [/^(```(?:json)?\s*)?\[\s*[{\]]/, /"arguments"\s*:/, /\[\s*\{\s*"name"\s*:/];

export function antwortLesen(roh: string, ok: boolean, leerErlaubt: boolean): Antwort {
  const text = roh.trim();
  if (!ok || text === "") return { art: "unlesbar" };
  const frage = rueckfrageLesen(text);
  if (frage !== null) return { art: "rueckfrage", frage };
  const aufrufe = aufrufeLesen(text);
  if (aufrufe !== null && (aufrufe.length > 0 || leerErlaubt)) return { art: "aufrufe", aufrufe };
  if (aufrufe !== null || VERSUCH.some((r) => r.test(text))) return { art: "unlesbar" };
  return { art: "rueckfrage", frage: text };
}

// Das erste Stück von „[“ bis „]“ im Text, das ein Array von Aufrufen ist (Klammern im Begleittext stören nicht), sonst null.
function aufrufeLesen(text: string): Aufruf[] | null {
  const enden = [...text.matchAll(/\]/g)].map((m) => m.index as number).reverse();
  for (const m of text.matchAll(/\[/g)) {
    for (const bis of enden) {
      if (bis < (m.index as number)) break;
      try {
        const liste = JSON.parse(text.slice(m.index as number, bis + 1));
        if (Array.isArray(liste) && liste.every((a) => typeof a?.name === "string" && typeof a.arguments === "object" && a.arguments !== null)) return liste;
      } catch {
        // kein gültiges JSON: nächstes Ende probieren
      }
    }
  }
  return null;
}

// Nur die ausdrückliche Form {"rueckfrage": "…"} (auch „rückfrage“); sonst null.
function rueckfrageLesen(text: string): string | null {
  const von = text.indexOf("{"), bis = text.lastIndexOf("}");
  if (von < 0 || bis < von || text.slice(0, von).includes("[")) return null;
  try {
    const doc = JSON.parse(text.slice(von, bis + 1));
    const frage = doc?.["rueckfrage"] ?? doc?.["rückfrage"];
    return typeof frage === "string" && frage.trim() !== "" ? frage.trim() : null;
  } catch {
    return null;
  }
}

// Fundstelle in den INSTRUCTIONS, die vor dem Liefern eine Bestätigung verlangt, sonst „nicht verlangt“ (Protokollkopf, AC-7).
export function nachfrageVerlangt(instructions: string): string {
  const zeile = instructions.split("\n").map((z) => z.trim()).find((z) => /bestätig|nachfrag|rückfrag/i.test(z) && /liefer|eintrag/i.test(z));
  return zeile ?? "nicht verlangt";
}
