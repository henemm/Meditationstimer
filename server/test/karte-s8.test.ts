// S8 Karte füllt sich aus Meditation, Workout oder Tracker (Issue #213), Teil Dienst. Spec: DOCS/specs/features/feature-213-karte-quelle.md, AC-5.
// Der Dienst kann Ziel-Stufen schon; die Fälle belegen es mit denselben Beispieldateien, die die App liest. Muster: karte-s7.test.ts.
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { join } from "node:path";
import type pg from "pg";
import { migrate } from "../src/migrate.ts";
import { listDeliveries } from "../src/deliveries.ts";
import { validateDelivery } from "../../Contracts/validator/src/index.ts";
import { freshPool } from "./db.ts";
import { call, connect, type Doc, type T } from "./mcp-client.ts";

const root = join(import.meta.dirname, "..", "..");
const migrations = join(import.meta.dirname, "..", "migrations");
const HENNING = "henning";
const DAY = 24 * 3_600_000;
const day = (offset: number) => new Date(Date.now() + offset * DAY).toISOString().slice(0, 10);

/** Eingabe für challenge_create aus einer Beispieldatei (valid/ oder invalid/): Feld des ersten Elements ohne Umschlagfelder. */
function inputFrom(dir: "valid" | "invalid", file: string): Doc {
  const sample = JSON.parse(readFileSync(join(root, "Contracts", "deliveries", dir, file), "utf8")).delivery;
  const { kind: _k, itemId: _i, revision: _r, ...input } = sample.items[0];
  return { ...input, startDate: day(1), why: sample.why };
}

async function migrated(t: T): Promise<pg.Pool> {
  const pool = await freshPool(t);
  await migrate(pool, migrations);
  return pool;
}
const count = async (pool: pg.Pool) => (await listDeliveries(pool, HENNING)).length;

async function accepted(t: T, file: string, stageDays: number[], goal: Doc): Promise<void> {
  const pool = await migrated(t);
  const { text, isError } = await call(await connect(t, pool, HENNING), "challenge_create", inputFrom("valid", file));
  assert.equal(isError, false, text);
  const rows = await listDeliveries(pool, HENNING, { deliveryId: JSON.parse(text).deliveryId });
  assert.equal(rows.length, 1, "Lieferung nicht gespeichert");
  const doc = (rows[0] as Doc).delivery as Doc;
  assert.deepEqual(validateDelivery(doc).errors, []);
  const stages = doc.items[0].stages as Doc[];
  assert.deepEqual(stages.map((s) => s.days), stageDays);
  for (const s of stages) {
    assert.equal(s.content.type, "goal");
    assert.deepEqual(s.content.goal, goal);
  }
}

test("testMeditationEinuebenZielWirdAngenommen: eine Stufe 7 Tage, 10 Minuten Meditation", async (t) => {
  await accepted(t, "challenge-goal-meditation-einueben.json", [7], { type: "meditation", minutes: 10 });
});

test("testBewegungAmTagWirdAngenommen: eine Stufe 14 Tage, 20 Minuten Workout", async (t) => {
  await accepted(t, "challenge-goal-bewegung-am-tag.json", [14], { type: "workout", minutes: 20 });
});

test("testZiel181MinutenWirdAbgelehntMitFeldpfadUndAusweg", async (t) => {
  const pool = await migrated(t);
  const { text, isError } = await call(await connect(t, pool, HENNING), "challenge_create", inputFrom("invalid", "challenge-goal-minutes-181.json"));
  assert.equal(isError, true, text);
  assert.match(text, /goal\/minutes|goal\.minutes/);
  assert.match(text, /Ausweg/);
  assert.equal(await count(pool), 0, "nichts gespeichert");
});

test("testUnbekannterTrackerWirdAbgelehntMitFeldpfadUndAusweg", async (t) => {
  const pool = await migrated(t);
  const { text, isError } = await call(await connect(t, pool, HENNING), "challenge_create", inputFrom("invalid", "challenge-goal-tracker-unknown.json"));
  assert.equal(isError, true, text);
  assert.match(text, /goal\/trackerId|goal\.trackerId/);
  assert.match(text, /kein bekannter Tracker/); // Der Dienst nennt keinen Code TARGET_UNKNOWN (den vergibt erst die App).
  assert.match(text, /Ausweg/);
  assert.equal(await count(pool), 0, "nichts gespeichert");
});
