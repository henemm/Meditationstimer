// #267 D4 (AC-24): Rückblick erklärt Ziel-Stufen (`goalsMissing`, Beschreibung von `history`): TDD RED.
// Spec: DOCS/specs/features/feature-267-rueckmeldung-gewohnheiten.md (AC-24), Schnittstelle: DOCS/context/feat-267-schnittstelle-d4.md
// Reine Funktionen (checkTranscript, historyDoc) und die Werkzeugliste; kein Postgres-Zugriff in den Rechentests.
import { test } from "node:test";
import assert from "node:assert/strict";
import { historyDoc } from "../src/history.ts";
import { checkTranscript } from "../src/transcripts.ts";
import { freshPool } from "./db.ts";
import { migrate } from "../src/migrate.ts";
import { connect } from "./mcp-client.ts";
import { join } from "node:path";

type Doc = Record<string, any>;
const STREAKS = { meditation: { current: 0, longest: 0 }, workout: { current: 0, longest: 0 } };
const base = (generatedAt: string, extra: Doc = {}): Doc =>
  ({ version: 2, generatedAt, exercises: [], programs: [], breaths: [], deliveries: [], history: { sessions: [], streaks: STREAKS }, ...extra });

type Stage = { days: number; goal?: boolean };
type Sum = { stage: number; met: number; of: number };
/** Ein Stufenplan ab `start`; Stufen mit goal: true sind Ziel-Stufen, die anderen Impuls-Stufen. */
function plan(start: string, stages: Stage[], goals?: Sum[], days: Doc[] = []): Doc {
  return {
    id: "claude.ziele-g4m5s6", title: "Ziele", symbol: "🎯", startDate: start,
    stages: stages.map((s) => ({
      days: s.days,
      content: s.goal === true
        ? { type: "goal", goal: { type: "tracker", trackerId: "builtin.noalc" } }
        : { type: "impulses", impulses: Array.from({ length: s.days }, (_, i) => ({ text: `Tag ${i + 1}: Ein Schritt.`, moment: "day" })) },
    })),
    origin: "claude", revision: 1, state: "active", deliveredAt: "2026-11-01T10:00:00Z",
    progress: { days, ...(goals === undefined ? {} : { goals }), extendedBy: 0 },
  };
}
/** Rückblick für `today` (UTC-Tag von generatedAt) mit genau einem Stufenplan; liefert dessen Zeile. */
function row(today: string, p: Doc): Doc {
  const doc = base(`${today}T12:00:00Z`, { challenges: [p] });
  assert.equal(checkTranscript(doc), undefined, "Testaufbau muss gültig sein");
  const result = historyDoc(doc as any, {});
  assert.equal(typeof result, "object", `historyDoc lehnt ab: ${String(result)}`);
  return (result as Doc).challenges[0];
}

// Plan: Impuls-Stufe 3 Tage, Ziel-Stufe 5 Tage ab Start+3. Start 2026-12-01: Ziel-Stufe läuft 04.12. bis 08.12.
const ZIEL = [{ days: 3 }, { days: 5, goal: true }];
const START = "2026-12-01";

test("goalsMissing: Ziel-Stufe noch nicht begonnen, ohne Summe: notStarted (Stufe 1, 0-basiert)", () => {
  const r = row("2026-12-02", plan(START, ZIEL));
  assert.deepEqual(r.goalsMissing, [{ stage: 1, reason: "notStarted" }]);
  assert.deepEqual(r.goals, [], "goals bleibt wie es ist");
});

test("goalsMissing: Grenztag, erster Tag der Ziel-Stufe ist heute: nicht notStarted, sondern unknown", () => {
  const r = row("2026-12-04", plan(START, ZIEL));
  assert.deepEqual(r.goalsMissing, [{ stage: 1, reason: "unknown" }]);
});

test("goalsMissing: Tag vor dem Grenztag ist noch notStarted (Gegenprobe zum Grenztag)", () => {
  assert.deepEqual(row("2026-12-03", plan(START, ZIEL)).goalsMissing, [{ stage: 1, reason: "notStarted" }]);
});

test("goalsMissing: mitten in der Ziel-Stufe ohne Summe: unknown", () => {
  assert.deepEqual(row("2026-12-06", plan(START, ZIEL)).goalsMissing, [{ stage: 1, reason: "unknown" }]);
});

test("goalsMissing: nach der Ziel-Stufe ohne Summe: unknown, nie notStarted", () => {
  assert.deepEqual(row("2026-12-20", plan(START, ZIEL)).goalsMissing, [{ stage: 1, reason: "unknown" }]);
});

test("goalsMissing: Ziel-Stufe mit Summe (vor, in und nach der Stufe): Schlüssel fehlt, goals unverändert", () => {
  const sums = [{ stage: 1, met: 2, of: 3 }];
  for (const today of ["2026-12-02", "2026-12-06", "2026-12-20"]) {
    const of = today === "2026-12-02" ? 0 : sums[0]!.of;
    const goals = today === "2026-12-02" ? [{ stage: 1, met: 0, of }] : sums;
    const r = row(today, plan(START, ZIEL, goals));
    assert.equal("goalsMissing" in r, false, `${today}: goalsMissing muss fehlen, wenn jede Ziel-Stufe eine Summe hat`);
    assert.deepEqual(r.goals, goals, `${today}: goals unverändert`);
  }
});

test("goalsMissing: Plan ohne Ziel-Stufe: weder goals noch goalsMissing", () => {
  const r = row("2026-12-02", plan(START, [{ days: 3 }, { days: 2 }]));
  assert.equal("goalsMissing" in r, false);
  assert.equal("goals" in r, false);
});

test("goalsMissing: fehlendes progress.goals (Feld ganz weg) zählt wie keine Summe", () => {
  const p = plan(START, ZIEL);
  assert.equal("goals" in p.progress, false);
  assert.deepEqual(row("2026-12-06", p).goalsMissing, [{ stage: 1, reason: "unknown" }]);
});

// Drei Ziel-Stufen: Stufe 0 (Start..+1, bereits vorbei, mit Summe), Impuls-Stufe, Stufe 2 (lesbar fehlt), Stufe 3 (noch nicht begonnen), Stufe 4 (mit Summe, noch nicht begonnen)
const MIX: Stage[] = [{ days: 2, goal: true }, { days: 2 }, { days: 2, goal: true }, { days: 2, goal: true }, { days: 2, goal: true }];
// Start 01.12.: Stufe 0 = 01.-02., Stufe 1 = 03.-04., Stufe 2 = 05.-06., Stufe 3 = 07.-08., Stufe 4 = 09.-10.

test("goalsMissing: mehrere Ziel-Stufen gemischt: nur die ohne Summe, aufsteigend nach stage, 0-basiert, mit je eigenem Grund", () => {
  const sums = [{ stage: 4, met: 0, of: 0 }, { stage: 0, met: 2, of: 2 }]; // Reihenfolge der Summen absichtlich nicht aufsteigend
  const r = row("2026-12-05", plan(START, MIX, sums));
  assert.deepEqual(r.goalsMissing, [{ stage: 2, reason: "unknown" }, { stage: 3, reason: "notStarted" }]);
  assert.deepEqual(r.goals, sums, "goals unverändert, auch in der gemeldeten Reihenfolge");
});

test("goalsMissing: alle Ziel-Stufen ohne Summe, heute mitten drin: Reihenfolge nach stage, Gründe nach Beginn", () => {
  const r = row("2026-12-07", plan(START, MIX));
  assert.deepEqual(r.goalsMissing, [
    { stage: 0, reason: "unknown" }, { stage: 2, reason: "unknown" }, { stage: 3, reason: "unknown" }, { stage: 4, reason: "notStarted" },
  ]);
});

test("goalsMissing: Gegenprobe, eine hinzugefügte Summe nimmt genau diese Stufe heraus", () => {
  const ohne = row("2026-12-07", plan(START, MIX)).goalsMissing as Doc[];
  const mit = row("2026-12-07", plan(START, MIX, [{ stage: 2, met: 1, of: 2 }])).goalsMissing as Doc[];
  assert.deepEqual(ohne.map((m) => m.stage), [0, 2, 3, 4]);
  assert.deepEqual(mit.map((m) => m.stage), [0, 3, 4]);
});

test("goalsMissing: „heute“ rechnet wie day und completed (späterer gemeldeter Tag nach Mitternacht)", () => {
  // generatedAt 09.12. 23:30 UTC = 10.12. in Deutschland. Tage meldet nur ein Impuls-Plan (zweiter Plan im selben Dokument,
  // Start 08.12., 5 Tage); der Ziel-Plan (Start 07.12.) meldet keine Tage. Gelesen wird die Zeile des Ziel-Plans.
  const tage = (daten: string[]): Doc =>
    ({ ...plan("2026-12-08", [{ days: 5 }], undefined, daten.map((date) => ({ date, status: "open" }))), id: "claude.ziele-b4m5s6" });
  const at = (b: Doc): Doc => {
    const doc = base("2026-12-09T23:30:00Z", { challenges: [plan("2026-12-07", ZIEL), b] });
    assert.equal(checkTranscript(doc), undefined, "Testaufbau muss gültig sein");
    return (historyDoc(doc as any, {}) as Doc).challenges[0];
  };
  // Ziel-Stufe beginnt am 10.12. (Start 07.12. + 3 Tage): mit gemeldetem 10.12. ist heute der 10.12.: Stufe hat begonnen.
  const gemeldet = at(tage(["2026-12-08", "2026-12-09", "2026-12-10"]));
  assert.equal(gemeldet.day, 4, "day rechnet mit dem 10.12.");
  assert.deepEqual(gemeldet.goalsMissing, [{ stage: 1, reason: "unknown" }]);
  // Ohne gemeldeten 10.12. bleibt heute der UTC-Tag 09.12.: dieselbe Stufe ist noch nicht begonnen.
  const utc = at(tage(["2026-12-08", "2026-12-09"]));
  assert.equal(utc.day, 3);
  assert.deepEqual(utc.goalsMissing, [{ stage: 1, reason: "notStarted" }]);
});

test("goalsMissing: Pläne einzeln pro Zeile, ein Plan mit Summe daneben bleibt ohne Schlüssel", () => {
  const a = plan(START, ZIEL);
  const b = { ...plan(START, ZIEL, [{ stage: 1, met: 1, of: 3 }]), id: "claude.ziele-b4m5s6" };
  const doc = base("2026-12-06T12:00:00Z", { challenges: [a, b] });
  assert.equal(checkTranscript(doc), undefined);
  const rows = (historyDoc(doc as any, {}) as Doc).challenges as Doc[];
  assert.deepEqual(rows[0]!.goalsMissing, [{ stage: 1, reason: "unknown" }]);
  assert.equal("goalsMissing" in rows[1]!, false);
});

// Beschreibung von history (AC-24): der Satz aus der Schnittstelle wörtlich
const SATZ = "Ziel-Stufen stehen in `goals`: `stage` zählt ab 0, `of` sind die vergangenen Tage der Stufe mit heute, `met` die geschafften. Fehlt dort eine Stufe, nennt `goalsMissing` den Grund: `notStarted` heißt noch nicht begonnen, `unknown` heißt unbekannt (Tagebuch der App nicht lesbar oder voll, Beginn der Stufe vor den letzten 90 Tagen oder Ziel gelöscht), nie nicht geschafft.";

test("Beschreibung von history: der Satz zu goals und goalsMissing steht wörtlich da, hinter dem Satz zu challenges", async (t) => {
  const pool = await freshPool(t);
  await migrate(pool, join(import.meta.dirname, "..", "migrations"));
  const client = await connect(t, pool, "konto-a");
  const tools = (await client.listTools()).tools;
  const description = tools.find((x) => x.name === "history")?.description ?? "";
  assert.ok(description.includes(SATZ), "Beschreibung von history trägt den Satz zu goals/goalsMissing nicht wörtlich");
  const challenges = description.indexOf("`challenges`: Stand, Notizen und Abschluss (`completed`) deiner Stufenpläne.");
  assert.ok(challenges >= 0 && description.indexOf(SATZ) > challenges, "Satz muss hinter dem Satz zu `challenges` stehen");
});
