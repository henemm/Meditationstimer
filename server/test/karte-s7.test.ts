// S7 Karte: Stufen nacheinander (Issue #175), Teil Dienst. Spec: DOCS/specs/features/feature-175-karte-stufen.md, AC-5.
// Der Dienst kann Stufenpläne schon; die Fälle belegen es mit denselben Beispieldateien, die die App liest. Muster: karte-s6.test.ts.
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

async function accepted(t: T, file: string, stageDays: number[]): Promise<void> {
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
    assert.equal(s.content.type, "impulses");
    assert.equal(s.content.impulses.length, s.days);
  }
}

test("testDehnenEinfuehrenWirdAngenommen: drei Stufen 3, 4 und 7 Tage", async (t) => {
  await accepted(t, "challenge-dehnen-einfuehren.json", [3, 4, 7]);
});

test("testMeditationEinuebenWirdAngenommen: drei Stufen 7, 7 und 14 Tage", async (t) => {
  await accepted(t, "challenge-meditation-einueben.json", [7, 7, 14]);
});

test("testAbendroutineWirdAngenommen: drei Stufen 5, 7 und 9 Tage, Moment evening", async (t) => {
  await accepted(t, "challenge-abendroutine.json", [5, 7, 9]);
});

test("testSiebenStufenWerdenAbgelehntMitFeldpfadUndAusweg", async (t) => {
  const pool = await migrated(t);
  const { text, isError } = await call(await connect(t, pool, HENNING), "challenge_create", inputFrom("invalid", "challenge-stages-seven.json"));
  assert.equal(isError, true, text);
  assert.match(text, /stages/);
  assert.match(text, /Ausweg/);
  assert.equal(await count(pool), 0, "nichts gespeichert");
});

test("testMehrAlsNeunzigTageWerdenAbgelehntMitFeldpfadUndAusweg", async (t) => {
  const pool = await migrated(t);
  const { text, isError } = await call(await connect(t, pool, HENNING), "challenge_create", inputFrom("invalid", "challenge-stages-91.json"));
  assert.equal(isError, true, text);
  assert.match(text, /items\/0/);
  assert.match(text, /90 Tage/);
  assert.match(text, /Ausweg/);
  assert.equal(await count(pool), 0, "nichts gespeichert");
});
