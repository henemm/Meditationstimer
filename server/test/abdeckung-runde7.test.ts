// #229 Runde 7 (AC-47, AC-2), TDD RED. Spec: DOCS/specs/fast/feat-229-runde7-abdeckung-paare.md.
// Ablehnungen und Pflichtangaben, die in der App keine sichtbare Wirkung haben: Jeder Test ändert genau EINE Angabe der Eingabe
// eines Paars unter Contracts/deliveries/vertrag/ und prüft, dass der Dienst mit Feldpfad und Ausweg ablehnt und nichts speichert.
// Belegt in `DOCS/vertrag/wirkungstabelle.md`: tracker.answer.min, tracker.answer.max, tracker.joker.earnEveryDays (Ablehnung) sowie
// reminder.why und exercise.why (Vermerk: Pflichtangabe ohne Anzeige, ohne `why` wird abgelehnt).
// Auch die gültigen Randwerte (min 1, max 5, earnEveryDays 1 und 30) werden angenommen, damit die Ablehnung nicht an etwas anderem hängt.
import { test } from "node:test";
import assert from "node:assert/strict";
import { join } from "node:path";
import type pg from "pg";
import { migrate } from "../src/migrate.ts";
import { listDeliveries } from "../src/deliveries.ts";
import { freshPool } from "./db.ts";
import { call, connect, type Doc, type T } from "./mcp-client.ts";
import { deep, inputOfVariant, pair, withStartDates } from "./kette.ts";
import { withStock } from "./s10-stock.ts";

const migrations = join(import.meta.dirname, "..", "migrations");
const HENNING = "henning";
const SCHLAF = "s6-schlaf-check.json";
const BESTAND_STUFEN = "zusatz-s6-bestand-stufen.json";
const ZAZEN_2000 = "s10b-zazen-25-2000.json";
const WANDENGEL = "zusatz-s1-uebung-wandengel.json";

async function migrated(t: T): Promise<pg.Pool> {
  const pool = await freshPool(t);
  await migrate(pool, migrations);
  return pool;
}
const count = async (pool: pg.Pool) => (await listDeliveries(pool, HENNING)).length;

/** Eingabe des Paars mit echtem Startdatum. */
const inputOf = (file: string): Doc => withStartDates(deep(pair(file).input));
/** Setzt `value` an `path` (Punktschreibweise) einer Kopie der Eingabe. */
function withValue(input: Doc, path: string, value: unknown): Doc {
  const out = deep(input);
  const keys = path.split(".");
  let o: Doc = out;
  for (const k of keys.slice(0, -1)) o = o[k];
  o[keys[keys.length - 1] as string] = value;
  return out;
}

/** Der Dienst lehnt ab: Fehler, Zeile mit Feldpfad `pointer` und Ausweg, nichts gespeichert. */
async function refusedAt(t: T, tool: string, input: Doc, pointer: string, stock?: Doc): Promise<void> {
  const pool = await migrated(t);
  if (stock) await withStock(pool, HENNING, stock);
  const before = await count(pool);
  const { text, isError } = await call(await connect(t, pool, HENNING), tool, input);
  assert.equal(isError, true, text);
  assert.ok(text.split("\n").some((line) => line.startsWith(`${pointer} (`)), `Feldpfad ${pointer} erwartet, Antwort: ${text}`);
  assert.match(text, /Ausweg/);
  assert.equal(await count(pool), before, "nichts gespeichert");
}

async function accepted(t: T, tool: string, input: Doc, stock?: Doc): Promise<void> {
  const pool = await migrated(t);
  if (stock) await withStock(pool, HENNING, stock);
  const { text, isError } = await call(await connect(t, pool, HENNING), tool, input);
  assert.equal(isError, false, text);
}

// ---------- tracker.answer.min / max (Paar s6-schlaf-check) ----------

test("testAnswerMinAusPaarSchlafCheckNullUndZweiWerdenAbgelehnt", async (t) => {
  const base = inputOf(SCHLAF);
  assert.equal(base.answer.type, "scale", "Paar: Schlaf-Check ist eine Skala");
  for (const bad of [0, 2]) await refusedAt(t, "tracker_create", withValue(base, "answer.min", bad), "/items/0/answer/min");
  await accepted(t, "tracker_create", withValue(base, "answer.min", 1));
});

test("testAnswerMaxAusPaarSchlafCheckSiebenUndVierWerdenAbgelehnt", async (t) => {
  const base = inputOf(SCHLAF);
  for (const bad of [7, 4]) await refusedAt(t, "tracker_create", withValue(base, "answer.max", bad), "/items/0/answer/max");
  await accepted(t, "tracker_create", withValue(base, "answer.max", 5));
});

// ---------- tracker.joker.earnEveryDays (Variante mit-joker des Paars zusatz-s6-bestand-stufen) ----------

test("testJokerEarnEveryDaysAusPaarBestandStufenNullUndEinunddreissigWerdenAbgelehnt", async (t) => {
  const base = withStartDates(inputOfVariant(pair(BESTAND_STUFEN), "mit-joker"));
  assert.equal(base.joker.earnEveryDays, 7, "Paar: mit-joker liefert earnEveryDays 7");
  for (const bad of [0, 31]) await refusedAt(t, "tracker_create", withValue(base, "joker.earnEveryDays", bad), "/items/0/joker/earnEveryDays");
  for (const good of [1, 30]) await accepted(t, "tracker_create", withValue(base, "joker.earnEveryDays", good));
});

// ---------- why: Pflichtangabe ohne Anzeige (Vermerk) ----------

test("testReminderOhneWhyWirdAbgelehnt", async (t) => {
  const p = pair(ZAZEN_2000);
  const { why: _why, ...ohne } = deep(p.input);
  assert.ok(p.input.why, "Paar: die Eingabe trägt why");
  await refusedAt(t, "reminder_create", ohne, "/why", p.delivery);
  await accepted(t, "reminder_create", p.input, p.delivery);
});

test("testUebungOhneWhyWirdAbgelehnt", async (t) => {
  const p = pair(WANDENGEL);
  const { why: _why, ...ohne } = deep(p.input);
  assert.ok(p.input.why, "Paar: die Eingabe trägt why");
  await refusedAt(t, "exercise_define", ohne, "/why");
  await accepted(t, "exercise_define", p.input);
});
