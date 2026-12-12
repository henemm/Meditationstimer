// #59 (AC-15): Der Dienst nimmt die von der App erzeugten Goldendateien (Abschrift Fassung 2) an.
import { test } from "node:test";
import assert from "node:assert/strict";
import { existsSync, readdirSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { checkTranscript } from "../src/transcripts.ts";

const GOLDEN_DIR = join(import.meta.dirname, "..", "..", "Contracts", "transcript", "app-generated");
// habits.json: #267 D1 (Gewohnheiten und Antworten), von Hand geschrieben vom App-Agenten.
// habits-beendet.json: #267 D5 (vorzeitig beendeter Stufenplan, `ended`).
// habits-stufenplaene.json und habits-gekuerzt.json: #267 D3 (Stufenpläne, Vermerk bei Kürzung).
const REQUIRED = ["empty.json", "full.json", "limits.json", "habits.json", "habits-defekt.json", "habits-geaendert.json", "habits-stufenplaene.json", "habits-gekuerzt.json", "habits-gekuerzt-ab-tag.json", "habits-gekuerzt-ohne-tage.json", "habits-beendet.json"];

type Obj = Record<string, any>;
const read = (name: string): Obj => JSON.parse(readFileSync(join(GOLDEN_DIR, name), "utf8"));

test("Goldendateien der App sind vorhanden und Fassung 2", () => {
  assert.ok(existsSync(GOLDEN_DIR), `Ordner fehlt: ${GOLDEN_DIR}`);
  const names = readdirSync(GOLDEN_DIR).filter((n) => n.endsWith(".json"));
  for (const name of REQUIRED) {
    assert.ok(names.includes(name), `${name} fehlt in app-generated/`);
    const doc = read(name);
    assert.equal(doc.version, 2, `${name}: version muss 2 sein`);
    assert.ok(Array.isArray(doc.history?.sessions), `${name}: history.sessions fehlt`);
  }
});

for (const name of REQUIRED) {
  test(`Dienst nimmt ${name} an (Schema, Zeitfenster, Bausteinbezug, current <= longest)`, () => {
    const doc = read(name);
    assert.equal(doc.version, 2, `${name}: Fassung 2 erwartet, Fassung 1 beweist nichts über history`);
    assert.equal(checkTranscript(doc), undefined);
  });
}

test("Dienst lehnt veränderte Kopien von full.json je mit Begründung ab", () => {
  const fresh = (): Obj => {
    const doc = structuredClone(read("full.json"));
    assert.equal(doc.version, 2, "full.json muss Fassung 2 sein");
    assert.ok(doc.history.sessions.length > 0, "full.json braucht Einheiten");
    return doc;
  };
  assert.equal(checkTranscript(fresh()), undefined, "unveränderte full.json muss gültig sein");

  const mutations: [string, (doc: Obj) => void][] = [
    ["Einheit außerhalb des Zeitfensters", (doc) => { doc.history.sessions[0].startedAt = "2026-01-01T00:00:00Z"; }],
    ["Einheit mit unbekannter programId", (doc) => {
      const workout = doc.history.sessions.find((s: Obj) => s.kind === "workout");
      assert.ok(workout, "kein Workout in full.json");
      workout.programId = "own.00000000-0000-4000-8000-0000000000ff";
    }],
    ["current größer als longest", (doc) => { doc.history.streaks.meditation = { current: 5, longest: 2 }; }],
  ];
  for (const [label, mutate] of mutations) {
    const doc = fresh();
    mutate(doc);
    const reason = checkTranscript(doc);
    assert.equal(typeof reason, "string", `Mutation „${label}“ wurde nicht abgelehnt`);
    assert.ok((reason as string).length > 0, `Mutation „${label}“: Grund darf nicht leer sein`);
  }
});
