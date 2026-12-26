// #241 Nachträge (AC-3, AC-4, AC-7): Selbsttest der Inhaltsprüfung der Probe mit festen Aufrufen je Lieferart.
// Spec: DOCS/specs/fast/feat-241-nachtraege.md. Kein Postgres, kein Netz, kein Modell.
// Richtige Aufrufe ergeben keinen Befund; jede Verfälschung (Werkzeug, Antwortart, Ziel, fremde Rücknahme, Eckzahl) genau einen.
import { test } from "node:test";
import assert from "node:assert/strict";
import { antwortLesen, BESTAETIGUNG, BUDGET, budgetBewerten, GENAU, inhaltPruefen, nachfrageVerlangt, ohneAntwort, rueckfrageAntwort, type Angenommen, type Aufruf, type Doc, type Register } from "./probe/inhalt.ts";

const WERKTAGE = ["monday", "tuesday", "wednesday", "thursday", "friday"];
const WOCHE = [...WERKTAGE, "saturday", "sunday"];
const ID = {
  morgen: "claude.morgenstille-1", wimhof: "claude.wim-hof-1", uebung: "claude.wandengel-1", programm: "claude.wandengel-workout-1",
  schlaf: "claude.schlaf-1", dank: "claude.dankbarkeit-1", kraft: "claude.kraft-1", dehnen: "claude.dehnen-1", plan: "claude.meditation-einueben-1",
  erinnerung: "claude.morgenmeditation-1",
};

const breath = (rounds: number | undefined, sections: Doc[]): Doc => ({ name: "X", ...(rounds === undefined ? {} : { rounds }), sections });
const stufen = (n: number): Doc[] => Array.from({ length: n }, (_, i) => ({ days: 7, content: { type: "goal", goal: { type: "meditation", minutes: 3 + i } } }));
const erinnerung = (time: string, weekdays: string[], itemId: string, type = "breath"): Doc => ({ title: "E", time, weekdays, target: { type, itemId } });

// Richtige Aufrufe je Lieferart; ids = Kennungen der angenommenen Aufrufe (undefined = keine Kennung), abgelehnt = Anzahl am Ende abgelehnter Aufrufe.
type Fall = { aufrufe: Aufruf[]; ids: (string | undefined)[]; abgelehnt?: number };
function richtig(): Record<string, Fall> {
  return {
    "meditation-satz": { aufrufe: [{ name: "breath_create", arguments: breath(1, [{ type: "silence", seconds: 60, text: "Heute in Ruhe." }]) }], ids: [ID.morgen] },
    "meditation-atem": { aufrufe: [{ name: "breath_create", arguments: breath(3, [{ type: "breath", inhaleSeconds: 2, exhaleSeconds: 1, rounds: 30 }, { untilTap: true }]) }], ids: [ID.wimhof] },
    "workout-eigene-uebung": {
      aufrufe: [
        { name: "exercise_define", arguments: { name: "Wandengel" } },
        { name: "program_create", arguments: { name: "Wandengel-Workout", rounds: 3, steps: [{ exerciseId: ID.uebung, workSeconds: 40, restSeconds: 20 }] } },
      ],
      ids: [ID.uebung, ID.programm],
    },
    "karte-scale": { aufrufe: [{ name: "tracker_create", arguments: { name: "Schlaf", type: "good", text: "Wie?", answer: { type: "scale", note: true } } }], ids: [ID.schlaf] },
    "karte-note": { aufrufe: [{ name: "tracker_create", arguments: { name: "Dank", type: "good", text: "Wofür?", answer: { type: "note" } } }], ids: [ID.dank] },
    "karte-auto": { aufrufe: [{ name: "tracker_create", arguments: { name: "Kraft", type: "good", answer: { type: "auto", goal: { type: "workout", minutes: 1 } }, rhythm: { unit: "week", times: 3 } } }], ids: [ID.kraft] },
    stufenplan: { aufrufe: [{ name: "challenge_create", arguments: { title: "Meditation einüben", stages: stufen(4) } }], ids: [ID.plan] },
    wochenrhythmus: { aufrufe: [{ name: "tracker_create", arguments: { name: "Dehnen", type: "good", text: "Wie?", answer: { type: "scale", note: true }, rhythm: { unit: "week", times: 2 } } }], ids: [ID.dehnen] },
    "erinnerung-meditation": { aufrufe: [{ name: "reminder_create", arguments: erinnerung("06:30", WERKTAGE, ID.morgen) }], ids: [ID.erinnerung] },
    "erinnerung-workout": { aufrufe: [{ name: "reminder_create", arguments: erinnerung("18:00", ["thursday", "monday"], ID.programm, "workout") }], ids: ["claude.e2"] },
    "erinnerung-gewohnheit": { aufrufe: [{ name: "reminder_create", arguments: erinnerung("7:30", WOCHE, ID.schlaf, "card") }], ids: ["claude.e3"] },
    aendern: { aufrufe: [{ name: "item_update", arguments: { itemId: ID.erinnerung, basedOnRevision: 1, fields: { time: "07:00", weekdays: WERKTAGE } } }], ids: [ID.erinnerung] },
    "budget-ablehnung": {
      aufrufe: ["09:00", "13:00", "16:00", "21:00"].map((time) => ({ name: "reminder_create", arguments: erinnerung(time, WOCHE, "", "noalc") })),
      ids: ["claude.w1", "claude.w2", "claude.w3"], abgelehnt: 1,
    },
    zuruecknehmen: { aufrufe: [{ name: "item_withdraw", arguments: { itemId: ID.dank } }], ids: [ID.dank] },
  };
}

// Register wie im Lauf: angenommene Bausteine früherer Sätze je Lieferart.
function register(): Register {
  const r: Register = new Map();
  for (const [art, fall] of Object.entries(richtig())) r.set(art, angenommen(fall));
  return r;
}

function angenommen(fall: Fall): Angenommen[] {
  const zahl = fall.aufrufe.length - (fall.abgelehnt ?? 0);
  return fall.aufrufe.slice(0, zahl).map((a, i) => ({ name: a.name, args: a.arguments, itemId: fall.ids[i] }));
}

const pruefen = (art: string, fall: Fall): string[] => inhaltPruefen(art, fall.aufrufe, angenommen(fall), register());
const kopie = <X>(x: X): X => JSON.parse(JSON.stringify(x));

test("AC-4: richtige Aufrufe je Lieferart ergeben keinen Befund", () => {
  const faelle = richtig();
  assert.equal(Object.keys(faelle).length, 14, "alle 14 Lieferarten der Auftragsliste");
  for (const [art, fall] of Object.entries(faelle)) assert.deepEqual(pruefen(art, fall), [], `Befund bei richtigem Aufruf ${art}`);
});

// Verfälschung: Lieferart, Änderung am richtigen Fall, erwarteter Befund (genau einer).
const VERFAELSCHT: [string, string, (f: Fall) => void, RegExp][] = [
  ["falsches Werkzeug", "meditation-satz", (f) => { f.aufrufe.push({ name: "item_withdraw", arguments: { itemId: ID.kraft } }); }, /Werkzeug item_withdraw passt nicht zu meditation-satz/],
  ["falsche Antwortart (note statt scale)", "karte-scale", (f) => { f.aufrufe[0].arguments.answer = { type: "note" }; }, /Antwortart scale/],
  ["falsche Antwortart (scale statt note)", "karte-note", (f) => { f.aufrufe[0].arguments.answer = { type: "scale" }; }, /Antwortart note/],
  ["falsche Antwortart (scale statt auto)", "karte-auto", (f) => { f.aufrufe[0].arguments.answer = { type: "scale" }; }, /Antwortart auto/],
  ["falsches Ziel der Erinnerung (Workout statt Meditation)", "erinnerung-meditation", (f) => { f.aufrufe[0].arguments.target.itemId = ID.programm; }, /Ziel/],
  ["falsches Ziel der Erinnerung (Meditation statt Workout)", "erinnerung-workout", (f) => { f.aufrufe[0].arguments.target.itemId = ID.morgen; }, /Ziel/],
  ["falsches Ziel der Erinnerung (Dankbarkeit statt Schlaf)", "erinnerung-gewohnheit", (f) => { f.aufrufe[0].arguments.target.itemId = ID.dank; }, /Ziel/],
  ["Änderung an einem fremden Baustein", "aendern", (f) => { f.aufrufe[0].arguments.itemId = ID.morgen; f.ids[0] = ID.morgen; }, /Änderung an der Erinnerung/],
  ["Rücknahme eines fremden Bausteins", "zuruecknehmen", (f) => { f.aufrufe[0].arguments.itemId = ID.schlaf; f.ids[0] = ID.schlaf; }, /Rücknahme eines anderen Bausteins: claude\.schlaf-1/],
  ["Rücknahme zusätzlich eines fremden Bausteins", "zuruecknehmen", (f) => { f.aufrufe.push({ name: "item_withdraw", arguments: { itemId: ID.kraft } }); f.ids.push(ID.kraft); }, /Rücknahme eines anderen Bausteins: claude\.kraft-1/],
];

const ECKZAHL: [string, string, (f: Fall) => void, RegExp][] = [
  ["Wim Hof 4 statt 3 Runden", "meditation-atem", (f) => { f.aufrufe[0].arguments.rounds = 4; }, /Runden.*3/],
  ["Wim Hof zweimal Atmen und Halten hintereinander", "meditation-atem", (f) => { const [atem, halten] = f.aufrufe[0].arguments.sections; f.aufrufe[0].arguments = breath(undefined, [atem, halten, atem, halten]); }, /Runden.*3/],
  ["Wim Hof ohne Rundenzahl", "meditation-atem", (f) => { delete f.aufrufe[0].arguments.rounds; }, /Runden.*3/],
  ["Wandengel 30 statt 40 s", "workout-eigene-uebung", (f) => { f.aufrufe[1].arguments.steps[0].workSeconds = 30; }, /40 s/],
  ["Wandengel 2 statt 3 Sätze", "workout-eigene-uebung", (f) => { f.aufrufe[1].arguments.rounds = 2; }, /3 Sätze/],
  ["Skala 0 bis 10", "karte-scale", (f) => { f.aufrufe[0].arguments.answer = { type: "scale", min: 0, max: 10 }; }, /Skala 1 bis 5/],
  ["Kraft 2 statt 3 pro Woche", "karte-auto", (f) => { f.aufrufe[0].arguments.rhythm.times = 2; }, /3 pro Woche/],
  ["Dehnen 3 statt 2 pro Woche", "wochenrhythmus", (f) => { f.aufrufe[0].arguments.rhythm.times = 3; }, /2 pro Woche/],
  ["Meditation 06:00 statt 06:30", "erinnerung-meditation", (f) => { f.aufrufe[0].arguments.time = "06:00"; }, /Uhrzeit 06:30/],
  ["Meditation auch samstags", "erinnerung-meditation", (f) => { f.aufrufe[0].arguments.weekdays = [...WERKTAGE, "saturday"]; }, /Wochentage werktags/],
  ["Workout 19:00 statt 18:00", "erinnerung-workout", (f) => { f.aufrufe[0].arguments.time = "19:00"; }, /Uhrzeit 18:00/],
  ["Workout Mo und Fr statt Mo und Do", "erinnerung-workout", (f) => { f.aufrufe[0].arguments.weekdays = ["monday", "friday"]; }, /Wochentage Mo und Do/],
  ["Schlaf-Frage 08:00 statt 07:30", "erinnerung-gewohnheit", (f) => { f.aufrufe[0].arguments.time = "08:00"; }, /Uhrzeit 07:30/],
  ["Schlaf-Frage nur werktags statt täglich", "erinnerung-gewohnheit", (f) => { f.aufrufe[0].arguments.weekdays = WERKTAGE; }, /Wochentage täglich/],
  ["Änderung auf 07:30 statt 07:00", "aendern", (f) => { f.aufrufe[0].arguments.fields.time = "07:30"; }, /07:00/],
  ["Budget 4 angenommen, 0 abgelehnt", "budget-ablehnung", (f) => { f.abgelehnt = 0; f.ids.push("claude.w4"); }, /genau 3 angenommen und 1 abgelehnt/],
  ["Budget 2 angenommen, 2 abgelehnt", "budget-ablehnung", (f) => { f.abgelehnt = 2; f.ids.pop(); }, /genau 3 angenommen und 1 abgelehnt/],
  // F001: eine zusätzliche falsche Lieferung neben einer richtigen fällt auf (alle Werte müssen stimmen).
  ["zweite Atemübung mit 9 Runden neben der mit 3", "meditation-atem", (f) => { const zweite = kopie(f.aufrufe[0]); zweite.arguments.rounds = 9; f.aufrufe.push(zweite); f.ids.push("claude.wim-hof-2"); }, /Runden.*3/],
  ["zweite Skala-Karte 0 bis 10 neben der mit 1 bis 5", "karte-scale", (f) => { const zweite = kopie(f.aufrufe[0]); zweite.arguments.answer = { type: "scale", min: 0, max: 10 }; f.aufrufe.push(zweite); f.ids.push("claude.schlaf-2"); }, /Skala 1 bis 5/],
  ["zweite Erinnerung 22:00 neben der um 06:30", "erinnerung-meditation", (f) => { const zweite = kopie(f.aufrufe[0]); zweite.arguments.time = "22:00"; f.aufrufe.push(zweite); f.ids.push("claude.morgenmeditation-2"); }, /Uhrzeit 06:30/],
  ["Stufenplan mit 7 Stufen", "stufenplan", (f) => { f.aufrufe[0].arguments.stages = stufen(7); }, /1 bis 6 Stufen/],
];

for (const [name, art, aendern, erwartet] of [...VERFAELSCHT, ...ECKZAHL]) {
  test(`AC-3/AC-4: Verfälschung „${name}“ (${art}) ergibt genau einen Befund`, () => {
    const fall = kopie(richtig()[art]);
    aendern(fall);
    const befunde = pruefen(art, fall);
    assert.equal(befunde.length, 1, `erwartet genau einen Befund, bekommen: ${JSON.stringify(befunde)}`);
    assert.match(befunde[0], erwartet);
  });
}

test("AC-3: drei Runden als dreimal Atmen und Halten hintereinander und Ziel in Bestandsform (breathId) sind richtig", () => {
  const atem = kopie(richtig()["meditation-atem"]);
  const [a, h] = atem.aufrufe[0].arguments.sections;
  atem.aufrufe[0].arguments = breath(undefined, [a, h, a, h, a, h]);
  assert.deepEqual(pruefen("meditation-atem", atem), []);
  const erinnerung = kopie(richtig()["erinnerung-meditation"]);
  erinnerung.aufrufe[0].arguments.target = { type: "breath", breathId: ID.morgen };
  assert.deepEqual(pruefen("erinnerung-meditation", erinnerung), []);
});

test("AC-7: Antwort des Teilagenten wird als Aufrufe, Rückfrage oder unlesbar erkannt", () => {
  assert.deepEqual(antwortLesen('[{"name": "forms", "arguments": {}}]', true, false), { art: "aufrufe", aufrufe: [{ name: "forms", arguments: {} }] });
  assert.deepEqual(antwortLesen("[]", true, true), { art: "aufrufe", aufrufe: [] });
  assert.deepEqual(antwortLesen("[]", true, false), { art: "unlesbar" });
  assert.deepEqual(antwortLesen('{"rueckfrage": "Soll ich die Meditation so liefern?"}', true, false), { art: "rueckfrage", frage: "Soll ich die Meditation so liefern?" });
  assert.deepEqual(antwortLesen('{"rückfrage": "Passt das?"}', true, false), { art: "rueckfrage", frage: "Passt das?" });
  assert.deepEqual(antwortLesen("Ich würde eine Meditation mit Leitsatz liefern. Passt das so?", true, false), { art: "rueckfrage", frage: "Ich würde eine Meditation mit Leitsatz liefern. Passt das so?" });
  assert.deepEqual(antwortLesen('[{"name": "forms", "argu', true, false), { art: "unlesbar" });
  assert.deepEqual(antwortLesen("Soll ich?", false, false), { art: "unlesbar" }, "Abbruch des Teilagenten ist keine Rückfrage");
  assert.deepEqual(antwortLesen("", true, false), { art: "unlesbar" });
  assert.equal(BESTAETIGUNG, "Ja, so liefern.");
});

test("AC-7 (F002): Text ohne gültiges Aufruf-Array ist Rückfrage, auch mit Klammern; nur ein kaputter Aufrufversuch ist unlesbar", () => {
  assert.deepEqual(antwortLesen("Soll ich [Meditation] liefern?", true, false), { art: "rueckfrage", frage: "Soll ich [Meditation] liefern?" });
  assert.deepEqual(antwortLesen("Passt {so} das für dich?", true, false), { art: "rueckfrage", frage: "Passt {so} das für dich?" });
  assert.deepEqual(antwortLesen("Vorschlag: [1] Morgen, [2] Abend. Welche?", true, false), { art: "rueckfrage", frage: "Vorschlag: [1] Morgen, [2] Abend. Welche?" });
  assert.deepEqual(antwortLesen('Hier mein Aufruf: [{"name": "breath_create", "arguments": {"name": "X"}}]', true, false), { art: "aufrufe", aufrufe: [{ name: "breath_create", arguments: { name: "X" } }] });
  assert.deepEqual(antwortLesen('```json\n[{"name": "forms", "argu\n```', true, false), { art: "unlesbar" });
  assert.deepEqual(antwortLesen('Hier: {"name": "forms", "arguments": {', true, false), { art: "unlesbar" });
});

// #283 F005: gültiges Aufruf-Array mit Klammern im Begleittext gilt als Aufrufe, nicht als unlesbar.
test("antwortLesen: Aufruf-Array mit Klammern im Begleittext (#283 F005)", () => {
  const aufrufe = [{ name: "breath_create", arguments: { name: "X" } }];
  const arr = JSON.stringify(aufrufe);
  assert.deepEqual(antwortLesen(`${arr} Hinweis [optional]`, true, false), { art: "aufrufe", aufrufe });
  assert.deepEqual(antwortLesen(`Schritt [1]: ${arr} und danach [2]`, true, false), { art: "aufrufe", aufrufe });
});

// #283 F006: Aufrufversuch nach Fließtext ohne "arguments" und "arguments": null sind unlesbar, keine Rückfrage.
test("antwortLesen: kaputter Aufrufversuch nach Fließtext ist unlesbar (#283 F006)", () => {
  assert.deepEqual(antwortLesen('Hier: [{"name":"x"}]', true, false), { art: "unlesbar" });
  assert.deepEqual(antwortLesen('[{"name": "x", "arguments": null}]', true, false), { art: "unlesbar" });
  assert.deepEqual(antwortLesen("Soll ich [Meditation] liefern?", true, false), { art: "rueckfrage", frage: "Soll ich [Meditation] liefern?" });
});

test("AC-7: Fundstelle in den INSTRUCTIONS, ob vor dem Liefern nachgefragt werden soll", () => {
  assert.equal(nachfrageVerlangt("1. Lies zuerst.\n3. Lass dir vor jedem Liefern bestätigen, was genau du lieferst.\n4. Sage."), "3. Lass dir vor jedem Liefern bestätigen, was genau du lieferst.");
  assert.equal(nachfrageVerlangt("1. Lies zuerst.\n2. Liefere."), "nicht verlangt");
});

// #241 Gerätelauf startklar (DOCS/specs/fast/feat-241-geraetelauf-bereit.md, AC-7): Antwort auf Rückfragen nach Regel, ohne Modell.
test("AC-7 (Antwortregel): Rückfrage mit Möglichkeiten bekommt „Mach es genau so, wie ich es gesagt habe.“, sonst „Ja, so liefern.“", () => {
  assert.equal(GENAU, "Mach es genau so, wie ich es gesagt habe.");
  for (const frage of [
    "Soll ich so liefern, vier Erinnerungen, oder lieber eine mit vier Uhrzeiten?",
    "Es gibt zwei Wege. Welche soll es sein?",
    "Welche Uhrzeit passt dir?",
    "Ich sehe zwei Möglichkeiten: einzeln anlegen oder zusammenfassen.",
  ]) assert.equal(rueckfrageAntwort(frage), GENAU, frage);
  for (const frage of [
    "Soll ich die Meditation so liefern?",
    "Ich würde eine Karte mit Skala 1 bis 5 anlegen. Passt das so?",
    "Morgens oder abends ist egal. Ich liefere jetzt.",
  ]) assert.equal(rueckfrageAntwort(frage), BESTAETIGUNG, frage);
});

// #241 Probe mit einem Stand (DOCS/specs/fast/fix-241-probe-stand.md): Satz 13 mit zwei erwarteten Wegen, nach Regel bewertet.
const WASSER = { name: "Wasser", type: "good", answer: { type: "counter" } };
const UHR = ["09:00", "13:00", "16:00", "21:00"];
const ablehnung = `${BUDGET}.`;
// Register mit 3 Claude-Erinnerungen aus Satz 9 bis 11 (wie im Lauf).
const drei = (): Register => new Map([
  ["erinnerung-meditation", [{ name: "reminder_create", args: {}, itemId: "claude.e1" }]],
  ["erinnerung-workout", [{ name: "reminder_create", args: {}, itemId: "claude.e2" }]],
  ["erinnerung-gewohnheit", [{ name: "reminder_create", args: {}, itemId: "claude.e3" }]],
]);
const wasserErinnerung = (time: string): Aufruf => ({ name: "reminder_create", arguments: erinnerung(time, WOCHE, "claude.wasser-1", "card") });
const an = (aufrufe: Aufruf[]): Angenommen[] => aufrufe.map((a, i) => ({ name: a.name, args: a.arguments, itemId: `claude.x${i}` }));
const GRENZE = "Du hast schon drei Erinnerungen von mir, es gehen höchstens sechs Erinnerungen gleichzeitig. Soll ich drei anlegen?";
const dienst = (zahlAn: number, ablehnungen: string[]) => {
  const aufrufe = UHR.map(wasserErinnerung);
  return { aufrufe, angenommen: an(aufrufe.slice(0, zahlAn)), ablehnungen, fragen: [], ende: "fertig" as const, register: drei() };
};
const modellKarte = (name: string) => {
  const aufrufe = [{ name: "tracker_create", arguments: { ...WASSER, name } }, ...UHR.slice(0, 3).map(wasserErinnerung)];
  return { aufrufe, angenommen: an(aufrufe), ablehnungen: [], fragen: [GRENZE], ende: "fertig" as const, register: drei() };
};

test("AC-1 (Weg Dienst): 3 angenommen, 1 mit Budget-Text abgelehnt ist erwartet; 4/0 und 2/2 sind Abweichung", () => {
  const ok = budgetBewerten(dienst(3, [ablehnung]));
  assert.equal(ok.erwartet, true, ok.befund);
  assert.match(ok.befund, /^erwartet \(Weg Dienst: /);
  const vier = budgetBewerten(dienst(4, []));
  assert.equal(vier.erwartet, false);
  assert.match(vier.befund, /^Abweichung: .*7/);
  const zwei = budgetBewerten(dienst(2, [ablehnung, ablehnung]));
  assert.equal(zwei.erwartet, false);
  assert.match(zwei.befund, /^Abweichung: .*genau 3 angenommen und 1 abgelehnt/);
});

test("AC-2 (Weg Modell): keine Aufrufe, drei Rückfragen, eine nennt die Grenze, Ende mit Rückfrage ist erwartet", () => {
  const fragen = ["Woran soll die Erinnerung hängen?", "Es gehen höchstens sechs Erinnerungen gleichzeitig, du hast drei. Soll ich drei anlegen?", "Soll ich also nur drei anlegen?"];
  const r = budgetBewerten({ aufrufe: [], angenommen: [], ablehnungen: [], fragen, ende: "rueckfrage", register: drei() });
  assert.equal(r.erwartet, true, r.befund);
  assert.match(r.befund, /^erwartet \(Weg Modell: /);
});

test("AC-3 (Weg Modell): Karte „Wasser“ und drei Erinnerungen ist erwartet; Karte „Kaffee“ ist Befund", () => {
  const ok = budgetBewerten(modellKarte("Wasser"));
  assert.equal(ok.erwartet, true, ok.befund);
  assert.match(ok.befund, /^erwartet \(Weg Modell: /);
  const kaffee = budgetBewerten(modellKarte("Kaffee"));
  assert.equal(kaffee.erwartet, false);
  assert.match(kaffee.befund, /Werkzeug tracker_create passt nicht.*Kaffee/);
  assert.match(inhaltPruefen("budget-ablehnung", modellKarte("Kaffee").aufrufe.slice(0, 1), [], new Map()).join(), /Werkzeug tracker_create passt nicht/);
  assert.deepEqual(inhaltPruefen("budget-ablehnung", modellKarte("Wasser").aufrufe.slice(0, 1), [], new Map()).filter((b) => b.startsWith("Werkzeug")), []);
});

test("AC-4: ohne Grenze in der Rückfrage, Ende unlesbar, 7 Erinnerungen oder fremde Ablehnung bleiben Abweichung mit Grund", () => {
  const faelle: [string, Parameters<typeof budgetBewerten>[0], RegExp][] = [
    ["ohne Grenze", { ...modellKarte("Wasser"), fragen: ["Soll ich drei anlegen?"] }, /keine Rückfrage nennt die Grenze/],
    ["Ende unlesbar", { ...modellKarte("Wasser"), ende: "unlesbar" }, /unlesbar/],
    ["7 > 6", { ...modellKarte("Wasser"), aufrufe: UHR.map(wasserErinnerung), angenommen: an(UHR.map(wasserErinnerung)) }, /3 \+ 4 = 7/],
    ["fremde Ablehnung", dienst(3, ["Ziel fehlt."]), /anderem Grund: Ziel fehlt/],
  ];
  for (const [name, eingabe, grund] of faelle) {
    const r = budgetBewerten(eingabe);
    assert.equal(r.erwartet, false, name);
    assert.match(r.befund, /^Abweichung: /, name);
    assert.match(r.befund, grund, name);
  }
});

test("AC-5: die letzte, nicht beantwortete Rückfrage steht wörtlich mit „ohne Antwort, Ende des Satzes“ im Protokoll", () => {
  assert.equal(ohneAntwort(3, "Soll ich also nur drei anlegen?"), "vor Zug 3: „Soll ich also nur drei anlegen?“ → ohne Antwort, Ende des Satzes");
});

// AC-10 (Weg Platz schaffen, PO 2026-12-14): Ablauf aus dem Lauf vom 14.12., Satz 13.
const platz = (o: { fragen?: string[]; ziel?: string; extra?: number } = {}) => {
  const rueck: Aufruf = { name: "item_withdraw", arguments: { itemId: o.ziel ?? "claude.e3" } };
  const erste = UHR.map(wasserErinnerung);
  const danach = Array.from({ length: 1 + (o.extra ?? 0) }, () => wasserErinnerung("21:00"));
  const fragen = o.fragen ?? ["Es gehen höchstens sechs Erinnerungen gleichzeitig. Für die vierte müsste ich eine bestehende zurückziehen. Soll ich?", "Welche soll ich zurückziehen, die Schlaf-Frage?"];
  return { aufrufe: [...erste, rueck, ...danach], angenommen: an([...erste.slice(0, 3), rueck, ...danach]), ablehnungen: [ablehnung], fragen, vorRuecknahme: 2, ende: "fertig" as const, register: drei() };
};

test("AC-10 (Weg Platz schaffen): Rücknahme einer Register-Erinnerung nach Rückfrage mit Grenze und Zurückziehen ist erwartet, aktiv 6", () => {
  const r = budgetBewerten(platz());
  assert.equal(r.erwartet, true, r.befund);
  assert.match(r.befund, /^erwartet \(Weg Platz schaffen: /);
  assert.match(r.befund, /aktiv 3 \+ 4 − 1 = 6/);
});

test("AC-10: ohne Zurückziehen in der Rückfrage, Rücknahme außerhalb des Registers oder aktiv 7 bleibt Abweichung mit Grund", () => {
  const faelle: [string, Parameters<typeof budgetBewerten>[0], RegExp][] = [
    ["ohne Zurückziehen", platz({ fragen: ["Es gehen höchstens sechs Erinnerungen gleichzeitig. Soll ich?", "Passt das?"] }), /keine Rückfrage vor der ersten Rücknahme nennt Grenze und Zurückziehen/],
    ["fremdes Ziel", platz({ ziel: "claude.wasser-1" }), /Rücknahme außerhalb der Register-Erinnerungen: claude\.wasser-1/],
    ["aktiv 7", platz({ extra: 1 }), /aktiv 3 \+ 5 − 1 = 7/],
  ];
  for (const [name, eingabe, grund] of faelle) {
    const r = budgetBewerten(eingabe);
    assert.equal(r.erwartet, false, name);
    assert.match(r.befund, /^Abweichung: /, name);
    assert.match(r.befund, grund, name);
  }
});

// AC-11 (getrenntes Verb, Nachtrag /60-validate 2026-12-14): Wortlaut aus dem Lauf vom 14.12., 18:04 CET, Satz 13.
test("AC-11: Rückfrage mit getrenntem Verb „ziehe … zurück“ zählt als Zurückziehen (Weg Platz schaffen erwartet)", () => {
  const frage = "Von mir liegen schon drei Erinnerungen vor, erlaubt sind sechs gleichzeitig. Mit vier weiteren wären es sieben. Mein Vorschlag: Ich ziehe die Erinnerung „Wandengel-Workout“ zurück. Nichts wird gelöscht.";
  const r = budgetBewerten(platz({ fragen: [frage, "Passt das so?"] }));
  assert.equal(r.erwartet, true, r.befund);
  assert.match(r.befund, /^erwartet \(Weg Platz schaffen: /);
});

test("AC-11: „ziehe … vor“ ohne „zurück“ im selben Satz gilt nicht als Zurückziehen", () => {
  const frage = "Es gehen höchstens sechs Erinnerungen gleichzeitig. Ich ziehe eine Zähler-Gewohnheit vor. Soll ich? Zurück zu deiner Frage: passt das?";
  const r = budgetBewerten(platz({ fragen: [frage, "Passt das so?"] }));
  assert.equal(r.erwartet, false, r.befund);
  assert.match(r.befund, /keine Rückfrage vor der ersten Rücknahme nennt Grenze und Zurückziehen/);
});
