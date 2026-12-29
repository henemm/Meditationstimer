// #395: Satz und Rückblick (`intention`) an Meditations-Sitzungen der Abschrift: TDD RED.
// Schema prüft Form und Art; `history` gibt `intention` unverändert weiter.
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { historyDoc } from "../src/history.ts";
import { checkTranscript } from "../src/transcripts.ts";

type Doc = Record<string, any>;
const root = join(import.meta.dirname, "..", "..");
const NOW = "2026-11-24T08:30:00Z";
const STREAKS = { meditation: { current: 1, longest: 1 }, workout: { current: 0, longest: 0 } };

function doc(sessions: Doc[]): Doc {
  const d = JSON.parse(readFileSync(join(root, "Contracts", "transcript", "v2", "valid", "full.json"), "utf8")).transcript;
  d.generatedAt = NOW;
  d.history = { sessions, streaks: STREAKS };
  return d;
}
const meditation = (extra: Doc = {}): Doc =>
  ({ startedAt: "2026-11-23T07:00:00Z", kind: "meditation", durationSeconds: 600, completed: true, ...extra });
const ok = (d: Doc) => assert.equal(checkTranscript(d), undefined, "muss gültig sein");
const bad = (d: Doc, label: string) => assert.equal(typeof checkTranscript(d), "string", `${label} muss abgelehnt werden`);

test("Satz mit Antwort und Notiz an einer Meditation ist gültig und erscheint im Verlauf", () => {
  const intention = { text: "Ich bin hier.", carried: "partly", note: "Am Ende unruhig" };
  const d = doc([meditation({ intention }), meditation({ startedAt: "2026-11-23T08:00:00Z" })]);
  ok(d);
  const h = historyDoc(d as any, { from: "2026-11-01", to: "2026-11-24" }) as Doc;
  assert.equal(typeof h, "object");
  const s = h.sessions.find((x: Doc) => x.startedAt === "2026-11-23T07:00:00Z");
  assert.deepEqual(s.intention, intention);
  assert.equal(h.sessions.find((x: Doc) => x.startedAt === "2026-11-23T08:00:00Z").intention, undefined);
});

test("Satz allein ist gültig; drei Antworten erlaubt, andere nicht", () => {
  ok(doc([meditation({ intention: { text: "Ruhig atmen." } })]));
  for (const carried of ["yes", "partly", "barely"]) ok(doc([meditation({ intention: { text: "x", carried } })]));
  bad(doc([meditation({ intention: { text: "x", carried: "no" } })]), "Antwort no");
});

test("Satz fehlt, ist leer oder über 300 Zeichen: abgelehnt; genau 300 erlaubt", () => {
  bad(doc([meditation({ intention: { carried: "yes" } })]), "ohne Satz");
  bad(doc([meditation({ intention: { text: "" } })]), "leerer Satz");
  ok(doc([meditation({ intention: { text: "x".repeat(300) } })]));
  bad(doc([meditation({ intention: { text: "x".repeat(301) } })]), "301 Zeichen");
  bad(doc([meditation({ intention: { text: "x", note: "y".repeat(201) } })]), "Notiz 201 Zeichen");
  bad(doc([meditation({ intention: { text: "x", extra: 1 } })]), "fremdes Feld");
});

test("intention an Workout oder Atemübung wird abgelehnt", () => {
  const intention = { text: "x" };
  bad(doc([{ startedAt: "2026-11-23T07:00:00Z", kind: "workout", programId: "builtin.tabata", durationSeconds: 240, completed: true, intention }]), "Workout");
  bad(doc([{ startedAt: "2026-11-23T07:00:00Z", kind: "breath", programId: "claude.abendatem-p0x8rt", durationSeconds: 240, completed: true, intention }]), "Atem");
});

test("Beispiele im Vertrag: gültig und ungültig", () => {
  const read = (...p: string[]) => JSON.parse(readFileSync(join(root, "Contracts", "transcript", "v2", ...p), "utf8")).transcript;
  assert.equal(checkTranscript(read("valid", "meditation-intention.json")), undefined);
  assert.equal(typeof checkTranscript(read("invalid", "intention-on-workout.json")), "string");
});
