// #267 D1 Rückmeldung der Gewohnheiten (Dienst und Vertrag): TDD RED.
// Spec: DOCS/specs/features/feature-267-rueckmeldung-gewohnheiten.md, Schnittstelle: DOCS/context/feat-267-schnittstelle-d1.md
// Prüft den Dienst gegen die Paare in Contracts/transcript/rueckweg/ (eine Datei je Art) und die neuen Regeln der Abschrift (Fassung 2).
// Reine Funktionen (checkTranscript, historyDoc); kein Postgres nötig.
import { test } from "node:test";
import assert from "node:assert/strict";
import { existsSync, readdirSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { validateDelivery } from "../../Contracts/validator/src/index.ts";
import { historyDoc } from "../src/history.ts";
import { checkTranscript } from "../src/transcripts.ts";

type Doc = Record<string, any>;
const root = join(import.meta.dirname, "..", "..");
const PAIR_DIR = join(root, "Contracts", "transcript", "rueckweg");
const V2_DIR = join(root, "Contracts", "transcript", "v2");
const readJson = (...parts: string[]): Doc => JSON.parse(readFileSync(join(root, ...parts), "utf8"));
const day = (text: string): number => Date.parse(`${text}T00:00:00Z`) / 86_400_000;

const STREAKS = { meditation: { current: 0, longest: 0 }, workout: { current: 0, longest: 0 } };
function base(generatedAt: string, extra: Doc = {}): Doc {
  return { version: 2, generatedAt, exercises: [], programs: [], breaths: [], deliveries: [], history: { sessions: [], streaks: STREAKS }, ...extra };
}
const history = (doc: Doc, args: Doc = {}): Doc => {
  const result = historyDoc(doc as any, args);
  assert.equal(typeof result, "object", `historyDoc lehnt ab: ${String(result)}`);
  return result as Doc;
};
function rejected(doc: Doc, label: string): string {
  const reason = checkTranscript(doc);
  assert.equal(typeof reason, "string", `${label} muss abgelehnt werden`);
  assert.ok((reason as string).length > 0, `${label}: Grund darf nicht leer sein`);
  return reason as string;
}

// 1. Die Arten kommen aus felder.json und dem Liefer-Schema, nie aus einer Handliste (AC-2)

function arten(): string[] {
  const felder = readJson("DOCS", "vertrag", "felder.json");
  const names = new Set((felder.fields as Doc[]).map((f) => f.name));
  for (const name of ["answer", "mode", "kind", "goal", "levels"]) assert.ok(names.has(name), `felder.json kennt das Feld ${name} nicht`);
  const defs = readJson("Contracts", "schema", "delivery-v1.schema.json").$defs;
  const answerTypes: string[] = defs.tracker.properties.answer.properties.type.enum;
  const modes: string[] = defs.tracker.properties.mode.enum;
  const impulseKinds: string[] = defs.impulse.properties.kind.enum;
  const stageTypes: string[] = defs.stage.properties.content.properties.type.enum;
  assert.ok(stageTypes.includes("goal"), "Liefer-Schema kennt keine Ziel-Stufe");
  return [...answerTypes, ...modes, ...impulseKinds, "goal"];
}

const ERWARTET = ["scale", "note", "auto", "counter", "yesNo", "levels", "awareness", "avoidance", "impulse", "question", "goal"];

test("Arten: felder.json und Liefer-Schema ergeben die elf bekannten Arten", () => {
  assert.deepEqual([...arten()].sort(), [...ERWARTET].sort());
});

test("Vollständigkeit: je Art genau ein Paar, und kein Paar ohne Art", () => {
  assert.ok(existsSync(PAIR_DIR), "Ordner fehlt: Contracts/transcript/rueckweg/");
  const files = readdirSync(PAIR_DIR).filter((f) => f.endsWith(".json")).map((f) => f.replace(/\.json$/, "")).sort();
  assert.deepEqual(files, [...arten()].sort(), "Paare und Arten stimmen nicht überein (eine neue Art braucht ein Paar)");
});

// 2. Paare: Lieferung, Antwort, Abschrift, Rückblick

const pairOf = (art: string): Doc => {
  const file = join(PAIR_DIR, `${art}.json`);
  assert.ok(existsSync(file), `Paar fehlt: Contracts/transcript/rueckweg/${art}.json`);
  return JSON.parse(readFileSync(file, "utf8"));
};
const generatedOf = (pair: Doc): string => new Date(pair.now).toISOString().replace(".000Z", "Z");
const docOf = (pair: Doc): Doc => base(generatedOf(pair), pair.transcript);
const listName = (pair: Doc): "trackers" | "challenges" => ("trackers" in pair.transcript ? "trackers" : "challenges");

for (const art of ERWARTET) {
  test(`Paar ${art}: Form, Lieferung besteht das Liefer-Schema, Eintrag gehört zur Lieferung`, () => {
    const pair = pairOf(art);
    assert.equal(pair.art, art);
    for (const key of ["note", "now", "timeZone", "deliveredAt", "delivery", "answers", "transcript", "history"]) assert.ok(key in pair, `${art}: Feld ${key} fehlt`);
    assert.deepEqual(validateDelivery(pair.delivery).errors, [], `${art}: Lieferung besteht das heutige Liefer-Schema nicht`);
    assert.equal(pair.delivery.createdAt, pair.deliveredAt, `${art}: deliveredAt muss dem Zeitpunkt der Annahme entsprechen`);
    assert.ok(Array.isArray(pair.answers) && pair.answers.length > 0, `${art}: Antworten fehlen`);
    const name = listName(pair);
    const entry = pair.transcript[name][0];
    const item = pair.delivery.items[0];
    assert.equal(entry.id, item.itemId);
    assert.equal(entry.origin, "claude");
    assert.equal(entry.deliveredAt, pair.deliveredAt);
    assert.equal(entry.revision, item.revision);
    if (name === "trackers") {
      assert.equal(entry.name, item.name);
      if (item.answer === undefined) assert.equal(entry.mode, item.mode, `${art}: mode`);
      else {
        assert.equal(entry.mode, undefined, `${art}: Karte trägt kein mode`);
        assert.deepEqual(entry.card.answer, item.answer);
        assert.equal(entry.card.text, item.text);
        assert.deepEqual(entry.card.rhythm, item.rhythm);
        assert.deepEqual(entry.card.fulfilled, item.fulfilled);
      }
    } else {
      assert.equal(entry.title, item.title);
      assert.equal(entry.startDate, item.startDate);
      assert.deepEqual(entry.stages, item.stages);
    }
  });

  test(`Paar ${art}: der Dienst nimmt die Abschrift an`, () => {
    const pair = pairOf(art);
    assert.equal(checkTranscript(docOf(pair)), undefined, `${art}: Abschrift muss angenommen werden`);
  });

  test(`Paar ${art}: der Rückblick zeigt Feld für Feld die erwartete Zeile`, () => {
    const pair = pairOf(art);
    const doc = history(docOf(pair));
    const name = listName(pair);
    assert.deepEqual(doc[name], pair.history[name], `${art}: Zeile im Rückblick`);
    const other = name === "trackers" ? "challenges" : "trackers";
    assert.deepEqual(doc[other], [], `${art}: die andere Liste bleibt leer`);
  });
}

// 3. Gegenprobe (AC-9): derselbe Vergleich gegen einen absichtlich falschen Wert schlägt nachweislich fehl

// Ändert den ersten Zahl- oder Textwert, den es gibt (nie Schlüssel).
function falsify(value: unknown): unknown {
  const copy = structuredClone(value);
  const walk = (node: any): boolean => {
    for (const key of Object.keys(node)) {
      const child = node[key];
      if (typeof child === "number") { node[key] = child + 1; return true; }
      if (typeof child === "string" && /^[A-Za-zÄÖÜäöüß]/.test(child)) { node[key] = `${child} (falsch)`; return true; }
      if (child !== null && typeof child === "object" && walk(child)) return true;
    }
    return false;
  };
  assert.ok(walk(copy as object), "nichts zum Verfälschen gefunden");
  return copy;
}

for (const art of ERWARTET) {
  test(`Gegenprobe ${art}: der echte Rückblick stimmt, ein absichtlich falscher Wert fällt nachweislich durch`, () => {
    const pair = pairOf(art);
    const name = listName(pair);
    const actual = history(docOf(pair))[name];
    assert.deepEqual(actual, pair.history[name], `${art}: Ausgangslage (richtiger Wert) muss stimmen`);
    assert.throws(() => assert.deepEqual(actual, falsify(pair.history[name])), assert.AssertionError, `${art}: falscher Wert wurde nicht erkannt`);
  });
}

// 4. Neue Regeln der Abschrift: je Regel ein gültiges und ein ungültiges Beispiel

const NEU_GUELTIG = [
  "tracker-card-scale-week", "tracker-card-note", "tracker-card-auto", "tracker-modes-progress", "tracker-day-plus-one", "challenge-day-plus-one",
  "challenge-question-kind", "tracker-days-90", "trackers-50", "challenges-20", "goal-tracker-unknown",
];
const NEU_UNGUELTIG = [
  "tracker-mode-and-card", "tracker-neither-mode-nor-card", "tracker-card-own", "tracker-card-builtin", "tracker-progress-own", "tracker-progress-builtin",
  "tracker-week-without-rhythm", "tracker-week-met-above-of", "tracker-day-value-on-yesno", "tracker-day-level-unknown", "tracker-day-note-on-counter",
  "tracker-day-value-missing-counter", "tracker-day-scale-value-6", "tracker-day-scale-value-missing", "tracker-day-counter-negative", "tracker-day-auto-unfulfilled",
  "tracker-days-unsorted", "tracker-days-duplicate", "tracker-day-too-old", "tracker-day-plus-two", "tracker-days-91", "trackers-51", "challenges-21",
  "tracker-note-301", "tracker-note-newline", "tracker-card-auto-without-goal", "tracker-card-note-flag-on-note-type", "challenge-question-with-question",
  "challenge-day-after-generated", "tracker-entries", "tracker-note",
];

function example(kind: "valid" | "invalid", name: string): Doc {
  const file = join(V2_DIR, kind, `${name}.json`);
  assert.ok(existsSync(file), `Beispiel fehlt: Contracts/transcript/v2/${kind}/${name}.json`);
  return JSON.parse(readFileSync(file, "utf8"));
}

for (const name of NEU_GUELTIG) {
  test(`Beispiel gültig: ${name} wird angenommen`, () => {
    const ex = example("valid", name);
    assert.equal(ex.expected.accepted, true);
    assert.equal(checkTranscript(ex.transcript), undefined);
  });
}

// Alle Zeichenketten eines Dokuments (Blätter), um zu prüfen, dass kein Inhalt in einer Ablehnung steht.
function leaves(value: unknown, out: string[] = []): string[] {
  if (typeof value === "string") out.push(value);
  else if (value !== null && typeof value === "object") for (const v of Object.values(value)) leaves(v, out);
  return out;
}

for (const name of NEU_UNGUELTIG) {
  test(`Beispiel ungültig: ${name} wird mit Pfad und ohne Inhalt abgelehnt`, () => {
    const ex = example("invalid", name);
    assert.equal(ex.expected.accepted, false);
    const reason = rejected(ex.transcript, name);
    if (typeof ex.expected.rejectPath === "string") {
      assert.ok(reason.startsWith(ex.expected.rejectPath), `${name}: Grund beginnt nicht mit ${ex.expected.rejectPath}: ${reason}`);
    }
    for (const text of leaves(ex.transcript).filter((t) => t.length >= 6 && /[ \d]/.test(t))) assert.ok(!reason.includes(text), `${name}: Grund nennt Inhalt „${text}“`);
  });
}

test("Beispiele: jedes ungültige Beispiel zu den neuen Regeln nennt seinen Ablehnungspfad (rejectPath)", () => {
  for (const name of NEU_UNGUELTIG.filter((n) => !["tracker-entries", "tracker-note"].includes(n))) {
    const ex = example("invalid", name);
    assert.equal(typeof ex.expected.rejectPath, "string", `${name}: expected.rejectPath fehlt`);
  }
});

test("goal-tracker-unknown liegt nicht mehr unter invalid", () => {
  assert.equal(existsSync(join(V2_DIR, "invalid", "goal-tracker-unknown.json")), false);
});

// 5. Höchstzahlen und Ablehnung nur mit Pfad (AC-7)

const claudeTracker = (n: number, extra: Doc = {}): Doc => ({
  id: `claude.gewohnheit-${String(n).padStart(2, "0")}`, name: "GEHEIM-NAME-4711", symbol: "⭐", type: "good", mode: "yesNo", origin: "claude", revision: 1, state: "active",
  deliveredAt: "2026-11-01T18:00:00Z", ...extra,
});

test("Höchstzahl: 50 Gewohnheiten gehen, 51 werden ohne Inhalt abgelehnt", () => {
  const ok = base("2026-11-13T10:00:00Z", { trackers: Array.from({ length: 50 }, (_, i) => claudeTracker(i)) });
  assert.equal(checkTranscript(ok), undefined);
  const reason = rejected(base("2026-11-13T10:00:00Z", { trackers: Array.from({ length: 51 }, (_, i) => claudeTracker(i)) }), "51 Gewohnheiten");
  assert.ok(reason.startsWith("/trackers"), reason);
  assert.ok(!reason.includes("GEHEIM-NAME-4711"), "Grund nennt Inhalt");
});

test("Höchstzahl: 20 Stufenpläne gehen, 21 werden ohne Inhalt abgelehnt", () => {
  const plan = (n: number): Doc => ({
    id: `claude.plan-${String(n).padStart(2, "0")}-p1l3a5`, title: "GEHEIM-TITEL-4711", symbol: "👣", startDate: "2026-11-13",
    stages: [{ days: 1, content: { type: "impulses", impulses: [{ text: "Ein Schritt.", moment: "day" }] } }],
    origin: "claude", revision: 1, state: "active", deliveredAt: "2026-11-12T19:00:00Z", progress: { days: [{ date: "2026-11-13", status: "open" }], extendedBy: 0 },
  });
  assert.equal(checkTranscript(base("2026-11-13T10:00:00Z", { challenges: Array.from({ length: 20 }, (_, i) => plan(i)) })), undefined);
  const reason = rejected(base("2026-11-13T10:00:00Z", { challenges: Array.from({ length: 21 }, (_, i) => plan(i)) }), "21 Stufenpläne");
  assert.ok(reason.startsWith("/challenges"), reason);
  assert.ok(!reason.includes("GEHEIM-TITEL-4711"), "Grund nennt Inhalt");
});

test("Höchstzahl: 90 Tage Verlauf gehen, 91 werden ohne Inhalt abgelehnt", () => {
  const days = (n: number) => Array.from({ length: n }, (_, i) => ({
    date: new Date(Date.parse("2026-11-13T00:00:00Z") - (n - 1 - i) * 86_400_000).toISOString().slice(0, 10), fulfilled: true, note: "GEHEIM-NOTIZ-4711",
  }));
  const card = (n: number): Doc => claudeTracker(0, { mode: undefined, card: { text: "Wie war es?", answer: { type: "note" } }, progress: { days: days(n) } });
  const withoutMode = (t: Doc) => { delete t.mode; return t; };
  assert.equal(checkTranscript(base("2026-11-13T10:00:00Z", { trackers: [withoutMode(card(90))] })), undefined);
  const reason = rejected(base("2026-11-13T10:00:00Z", { trackers: [withoutMode(card(91))] }), "91 Tage");
  assert.ok(reason.startsWith("/trackers/0/progress/days"), reason);
  assert.ok(!reason.includes("GEHEIM-NOTIZ-4711"), "Grund nennt Inhalt");
});

// 6. Ältere App ohne trackers und challenges (AC-7)

test("Ältere App: Abschrift ohne trackers und challenges wird angenommen, Rückblick sonst unverändert, trackers ist leer", () => {
  const session = { startedAt: "2026-12-08T07:00:00Z", kind: "meditation", durationSeconds: 600, completed: true };
  const doc = base("2026-12-09T19:00:00Z", { history: { sessions: [session], streaks: STREAKS } });
  assert.equal("trackers" in doc, false);
  assert.equal("challenges" in doc, false);
  assert.equal(checkTranscript(doc), undefined);
  assert.deepEqual(history(doc), {
    generatedAt: "2026-12-09T19:00:00Z", range: { from: "2026-11-09", to: "2026-12-09" }, count: 1,
    sessions: [{ startedAt: "2026-12-08T07:00:00Z", kind: "meditation", durationSeconds: 600, completed: true }],
    summary: {
      byKind: { meditation: { count: 1, completed: 1, minutes: 10 }, workout: { count: 0, completed: 0, minutes: 0 }, breath: { count: 0, completed: 0, minutes: 0 } },
      byProgram: [],
    },
    streaks: STREAKS, challenges: [], trackers: [],
  });
});

// 7. Nur Gewohnheiten von Claude im Rückblick (AC-6), Zeitraum, Notizen

const NOALC = { id: "builtin.noalc", name: "NoAlc", symbol: "🍷", type: "saboteur", mode: "levels", origin: "builtin", levels: [{ name: "Steady", icon: "💧", effect: "success" }, { name: "Wild", icon: "💥", effect: "breaksStreak" }] };
const OWN = { id: "own.0a1b2c3d-4e5f-4a6b-8c7d-9e0f1a2b3c4d", name: "Dankbarkeit", symbol: "🙏", type: "good", mode: "yesNo", origin: "own" };

test("Rückblick: eigene und eingebaute Gewohnheiten erscheinen nie, Gewohnheiten von Claude in der Reihenfolge der Abschrift", () => {
  const a = claudeTracker(1, { name: "Erste", progress: { days: [{ date: "2026-11-13", fulfilled: true }] } });
  const b = claudeTracker(2, { name: "Zweite" });
  const doc = base("2026-11-13T10:00:00Z", { trackers: [NOALC, a, OWN, b] });
  assert.equal(checkTranscript(doc), undefined);
  const rows = history(doc).trackers as Doc[];
  assert.deepEqual(rows.map((r) => r.id), [a.id, b.id]);
  assert.deepEqual(rows.map((r) => r.name), ["Erste", "Zweite"]);
  assert.deepEqual(rows[0], { id: a.id, name: "Erste", mode: "yesNo", days: [{ date: "2026-11-13", fulfilled: true }] });
  assert.deepEqual(rows[1], { id: b.id, name: "Zweite", mode: "yesNo" }, "ohne progress: kein Schlüssel days (D3), kein week");
});

test("Rückblick: Zeitraum filtert die Tage einschließlich from und to", () => {
  const days = ["2026-11-09", "2026-11-10", "2026-11-11", "2026-11-12", "2026-11-13"].map((date) => ({ date, fulfilled: true }));
  const doc = base("2026-11-13T10:00:00Z", { trackers: [claudeTracker(1, { progress: { days } })] });
  assert.equal(checkTranscript(doc), undefined);
  const seen = (args: Doc) => (history(doc, args).trackers[0].days as Doc[]).map((d) => d.date);
  assert.deepEqual(seen({ from: "2026-11-10", to: "2026-11-12" }), ["2026-11-10", "2026-11-11", "2026-11-12"]);
  assert.deepEqual(seen({ from: "2026-11-13", to: "2026-11-13" }), ["2026-11-13"]);
  assert.deepEqual(seen({}), days.map((d) => d.date), "Vorgabe: letzte 30 Tage bis heute");
  assert.deepEqual(seen({ from: "2026-10-01", to: "2026-11-08" }), [], "Gewohnheit erscheint auch ohne Tage im Zeitraum");
});

// 8. Nach Mitternacht (AC-13)

test("Nach Mitternacht: Tag +1 wird angenommen, +2 abgelehnt; Rückblick ohne Zeitraum zeigt den deutschen Tag", () => {
  const card = (date: string): Doc => ({
    id: "claude.nachtblick-n1a3c5", name: "Nachtblick", symbol: "🌙", type: "good", origin: "claude", revision: 1, state: "active", deliveredAt: "2026-12-01T18:00:00Z",
    card: { text: "Wie war der Abend?", answer: { type: "scale", note: true } }, progress: { days: [{ date, fulfilled: true, value: 4, note: "Ruhig." }] },
  });
  const plan: Doc = {
    id: "claude.nachtplan-n1p3l5", title: "Nachtplan", symbol: "🌌", startDate: "2026-12-09",
    stages: [{ days: 5, content: { type: "impulses", impulses: Array.from({ length: 5 }, (_, i) => ({ text: `Tag ${i + 1}: Ein Schritt.`, moment: "day" })) } }],
    origin: "claude", revision: 1, state: "active", deliveredAt: "2026-12-08T19:00:00Z",
    progress: { days: [{ date: "2026-12-09", status: "done" }, { date: "2026-12-10", status: "open" }], extendedBy: 0 },
  };
  const night = "2026-12-09T23:30:00Z"; // in Deutschland 00:30 Uhr am 10.12.
  const doc = base(night, { trackers: [card("2026-12-10")], challenges: [plan] });
  assert.equal(checkTranscript(doc), undefined, "Tag +1 muss angenommen werden");
  const result = history(doc);
  assert.equal(result.range.to, "2026-12-10", "heute ist der spätere von UTC-Tag und letztem gemeldetem Tag");
  assert.equal(result.range.from, "2026-11-10");
  assert.deepEqual(result.trackers[0].days, [{ date: "2026-12-10", fulfilled: true, value: 4, note: "Ruhig." }]);
  assert.equal(result.challenges[0].day, 2, "Stufenplan: heute ist der 10.12.");
  // Gegenprobe: nach UTC wäre „heute“ noch der 9.12.; dieselben Vergleiche fallen dann durch.
  for (const [ist, falsch] of [[result.range.to, "2026-12-09"], [result.challenges[0].day, 1], [result.trackers[0].days, falsify(result.trackers[0].days)]]) {
    assert.throws(() => assert.deepEqual(ist, falsch), assert.AssertionError);
  }
  const utcTag = history(base(night, { challenges: [{ ...plan, progress: { days: plan.progress.days.slice(0, 1), extendedBy: 0 } }] }));
  assert.equal(utcTag.range.to, "2026-12-09", "ohne gemeldeten deutschen Tag bleibt es beim UTC-Tag: der Vergleich hängt am gemeldeten Tag");
  rejected(base(night, { trackers: [card("2026-12-11")] }), "Tag +2 an der Gewohnheit");
  const planTwo = structuredClone(plan);
  planTwo.progress.days.push({ date: "2026-12-11", status: "open" });
  rejected(base(night, { challenges: [planTwo] }), "Tag +2 am Stufenplan");
});

test("Heute: ohne gemeldeten späteren Tag bleibt der UTC-Tag von generatedAt maßgeblich", () => {
  const doc = base("2026-12-09T19:00:00Z", { trackers: [claudeTracker(1, { progress: { days: [{ date: "2026-12-09", fulfilled: true }] } })] });
  assert.equal(history(doc).range.to, "2026-12-09");
});

// 9. completed (Stufenplan abgeschlossen)

function planDoc(opts: { start: string; days: number; extendedBy?: number; through: string; last: string; today: string }): Doc {
  const total = opts.days + (opts.extendedBy ?? 0);
  const first = day(opts.start);
  const count = day(opts.through) - first + 1;
  const progressDays = Array.from({ length: count }, (_, i) => ({
    date: new Date((first + i) * 86_400_000).toISOString().slice(0, 10), status: i === count - 1 ? opts.last : "done",
  }));
  assert.ok(count <= total, "Testaufbau: mehr Tage als Dauer");
  const plan = {
    id: "claude.abschluss-a1b3s5", title: "Abschluss", symbol: "🏁", startDate: opts.start,
    stages: [{ days: opts.days, content: { type: "impulses", impulses: Array.from({ length: opts.days }, (_, i) => ({ text: `Tag ${i + 1}: Ein Schritt.`, moment: "day" })) } }],
    origin: "claude", revision: 1, state: "active", deliveredAt: "2026-11-30T19:00:00Z", progress: { days: progressDays, extendedBy: opts.extendedBy ?? 0 },
  };
  return base(`${opts.today}T19:00:00Z`, { challenges: [plan] });
}
const completedOf = (doc: Doc): unknown => {
  assert.equal(checkTranscript(doc), undefined, "Testaufbau muss gültig sein");
  return history(doc).challenges[0].completed;
};

test("completed: nach dem letzten Tag wahr, auch mit offenen und übersprungenen Tagen", () => {
  assert.equal(completedOf(planDoc({ start: "2026-12-01", days: 3, through: "2026-12-03", last: "open", today: "2026-12-09" })), true);
  assert.equal(completedOf(planDoc({ start: "2026-12-01", days: 3, through: "2026-12-03", last: "skipped", today: "2026-12-09" })), true);
});

test("completed: am letzten Tag nur, wenn er erledigt ist (done oder made_up)", () => {
  assert.equal(completedOf(planDoc({ start: "2026-12-07", days: 3, through: "2026-12-09", last: "done", today: "2026-12-09" })), true);
  assert.equal(completedOf(planDoc({ start: "2026-12-07", days: 3, through: "2026-12-09", last: "made_up", today: "2026-12-09" })), true);
  assert.equal(completedOf(planDoc({ start: "2026-12-07", days: 3, through: "2026-12-09", last: "open", today: "2026-12-09" })), false);
  assert.equal(completedOf(planDoc({ start: "2026-12-07", days: 3, through: "2026-12-09", last: "skipped", today: "2026-12-09" })), false);
});

test("completed: vor dem letzten Tag falsch; Verlängerung verschiebt den letzten Tag", () => {
  assert.equal(completedOf(planDoc({ start: "2026-12-08", days: 3, through: "2026-12-09", last: "done", today: "2026-12-09" })), false);
  assert.equal(completedOf(planDoc({ start: "2026-12-05", days: 3, extendedBy: 2, through: "2026-12-09", last: "done", today: "2026-12-09" })), true);
  assert.equal(completedOf(planDoc({ start: "2026-12-05", days: 3, extendedBy: 3, through: "2026-12-09", last: "done", today: "2026-12-09" })), false);
});

// 10. completed bei Ziel-Stufe als letzter Stufe (5 Tage, nur Summen)

function goalPlanDoc(opts: { met: number; extendedBy?: number; today: string }): Doc {
  const plan = {
    id: "claude.ziel-fuenf-g5z5t5", title: "Ziel fünf", symbol: "🎯", startDate: "2026-12-05",
    stages: [{ days: 5, content: { type: "goal", goal: { type: "tracker", trackerId: "builtin.noalc" } } }],
    origin: "claude", revision: 1, state: "active", deliveredAt: "2026-12-03T10:00:00Z",
    progress: { days: [], goals: [{ stage: 0, met: opts.met, of: 5 }], extendedBy: opts.extendedBy ?? 0 },
  };
  return base(`${opts.today}T19:00:00Z`, { challenges: [plan] });
}

test("completed (Ziel-Stufe): am letzten Tag 5 von 5 wahr, 4 von 5 falsch", () => {
  assert.equal(completedOf(goalPlanDoc({ met: 5, today: "2026-12-09" })), true);
  assert.equal(completedOf(goalPlanDoc({ met: 4, today: "2026-12-09" })), false);
});

test("completed (Ziel-Stufe): mit Verlängerung am bisherigen letzten Tag falsch", () => {
  assert.equal(completedOf(goalPlanDoc({ met: 5, extendedBy: 1, today: "2026-12-09" })), false);
});

test("completed (Ziel-Stufe): am Folgetag auch mit 4 von 5 wahr", () => {
  assert.equal(completedOf(goalPlanDoc({ met: 4, today: "2026-12-10" })), true);
});

// Gegenprobe zu completed: genau eine geänderte Angabe kippt den Wert, in beide Richtungen; ein fester Wert bestünde das nie.
test("Gegenprobe completed: je eine geänderte Angabe kippt wahr zu falsch", () => {
  const plan = { start: "2026-12-07", days: 3, through: "2026-12-09", last: "done", today: "2026-12-09" };
  const ziel = { met: 5, today: "2026-12-09" };
  assert.equal(completedOf(planDoc(plan)), true);
  assert.equal(completedOf(goalPlanDoc(ziel)), true);
  const gekippt: [string, Doc][] = [
    ["letzter Tag offen", planDoc({ ...plan, last: "open" })], ["ein Tag länger", planDoc({ ...plan, days: 4 })],
    ["um einen Tag verlängert", planDoc({ ...plan, extendedBy: 1 })],
    ["Ziel einmal verfehlt", goalPlanDoc({ ...ziel, met: 4 })], ["Ziel-Stufe verlängert", goalPlanDoc({ ...ziel, extendedBy: 1 })],
  ];
  for (const [label, doc] of gekippt) {
    assert.equal(completedOf(doc), false, label);
    assert.throws(() => assert.equal(completedOf(doc), true), assert.AssertionError, `${label}: falscher Erwartungswert wurde nicht erkannt`);
  }
});
