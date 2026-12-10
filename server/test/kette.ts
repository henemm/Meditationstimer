// Gerüst der Kette Eingabe -> Dienst -> Lieferung (S12 #229, Schnitt 0; aus karte-s9.test.ts gehoben, #177).
// Spec: DOCS/specs/features/feature-229-0-ketten-geruest-nebenbefunde.md, Entscheidung 1.
// Kein `.test.` im Namen: `node --test 'test/*.test.ts'` lädt diese Datei nicht als Test.
// Eingaben und erwartete Lieferungen stammen aus den Paaren unter Contracts/deliveries/vertrag/ (nie von Hand gebaut).
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { join } from "node:path";
import type pg from "pg";
import { migrate } from "../src/migrate.ts";
import { listDeliveries } from "../src/deliveries.ts";
import { freshPool } from "./db.ts";
import { call, connect, type Doc, type T } from "./mcp-client.ts";

const root = join(import.meta.dirname, "..", "..");
const migrations = join(import.meta.dirname, "..", "migrations");
const HENNING = "henning";
const DAY = 24 * 3_600_000;
export const day = (offset: number) => new Date(Date.now() + offset * DAY).toISOString().slice(0, 10);

export const read = (...parts: string[]): Doc => JSON.parse(readFileSync(join(root, "Contracts", "deliveries", ...parts), "utf8"));
export const pair = (file: string): Doc => read("vertrag", file);
export const deep = <V,>(v: V): V => JSON.parse(JSON.stringify(v));

/** Eingabe für tracker_create aus einer valid/-Datei: Felder des ersten Elements ohne Umschlagfelder, why aus der Lieferung. */
export function trackerInputFrom(file: string): Doc {
  const sample = read("valid", file).delivery;
  const { kind: _k, itemId: _i, revision: _r, ...input } = sample.items[0];
  return { ...input, why: sample.why };
}
/** Eingabe für challenge_create aus einer valid/-Datei. */
export function challengeInputFrom(file: string): Doc {
  const sample = read("valid", file).delivery;
  const { kind: _k, itemId: _i, revision: _r, ...input } = sample.items[0];
  return { ...input, startDate: day(1), why: sample.why };
}
/** Wendet ein `change` ({ path, value } oder { path, remove }) auf eine Kopie der Eingabe an; path ist durch Punkte getrennt. */
export function applyChange(input: Doc, change: Doc): Doc {
  const out = deep(input);
  const keys = (change.path as string).split(".");
  let o: Doc = out;
  for (const k of keys.slice(0, -1)) o = o[k];
  if (change.remove === true) delete o[keys[keys.length - 1] as string];
  else o[keys[keys.length - 1] as string] = deep(change.value);
  return out;
}
/** Eingabe einer Variante eines Paares (Platzhalter bleiben): ihr `change` gilt gegenüber `input` oder, mit `base`, gegenüber der genannten Variante (#229, AC-32). */
export function inputOfVariant(probe: Doc, name: string): Doc {
  const list = (Array.isArray(probe.variants) ? probe.variants : []) as Doc[];
  const variant = list.find((v) => v.name === name);
  assert.ok(variant, `Variante ${name} fehlt`);
  if (variant.base === undefined) return applyChange(probe.input, variant.change);
  const before = list.slice(0, list.indexOf(variant)).find((v) => v.name === variant.base);
  assert.ok(before, `Variante ${name}: base „${variant.base}“ steht nicht davor`);
  return applyChange(inputOfVariant(probe, before.name as string), variant.change);
}
/** Ersetzt jeden Platzhalter „+N“ unter dem Schlüssel `startDate` (rekursiv, auch in `update.input.fields`) durch day(N); ein festes Datum ist ein Fehler (#233, E2). */
export function withStartDates(value: unknown): any {
  if (Array.isArray(value)) return value.map(withStartDates);
  if (value === null || typeof value !== "object") return value;
  const out: Doc = {};
  for (const [k, v] of Object.entries(value)) {
    if (k !== "startDate") out[k] = withStartDates(v);
    else {
      assert.ok(typeof v === "string" && /^\+[0-9]+$/.test(v), `startDate ist kein Platzhalter „+N“ (ist ${JSON.stringify(v)})`);
      out[k] = day(Number(v.slice(1)));
    }
  }
  return out;
}
/** Ersetzt Kennung, Lieferkennung und Zeitstempel durch feste Werte (der Dienst vergibt sie zufällig); `startDate` wird zum Versatz „+N“ in Tagen zum UTC-Tag von createdAt (#233, E2); `claude.…` in `goal.trackerId` einer Stufe wird zu TRACKER (#233, O23). */
export function normalized(doc: Doc): Doc {
  const out = deep(doc);
  const created = Date.parse(String(out.createdAt).slice(0, 10));
  for (const item of out.items as Doc[]) {
    item.itemId = "ITEM";
    if (typeof item.startDate === "string") item.startDate = `+${Math.round((Date.parse(item.startDate) - created) / DAY)}`;
    for (const stage of (Array.isArray(item.stages) ? item.stages : []) as Doc[]) {
      const goal = stage?.content?.goal;
      if (goal && typeof goal.trackerId === "string" && goal.trackerId.startsWith("claude.")) goal.trackerId = "TRACKER";
    }
  }
  out.deliveryId = "DELIVERY";
  out.createdAt = "NOW";
  return out;
}

async function migrated(t: T): Promise<pg.Pool> {
  const pool = await freshPool(t);
  await migrate(pool, migrations);
  return pool;
}
async function storedDoc(pool: pg.Pool, deliveryId: string): Promise<Doc> {
  const rows = await listDeliveries(pool, HENNING, { deliveryId });
  assert.equal(rows.length, 1, "Lieferung nicht gespeichert");
  return (rows[0] as unknown as Doc).delivery as Doc;
}

/** Kette eines Paares: ruft `tool` mit `input` der Paar-Datei auf und vergleicht die gespeicherte Lieferung mit `delivery` (nach `normalized`). */
export async function chainOf(t: T, tool: string, file: string): Promise<void> {
  const pool = await migrated(t);
  const probe = pair(file);
  const { text, isError } = await call(await connect(t, pool, HENNING), tool, withStartDates(probe.input));
  assert.equal(isError, false, text);
  assert.deepEqual(normalized(await storedDoc(pool, JSON.parse(text).deliveryId)), normalized(probe.delivery));
}

/** Die zwei gespeicherten Lieferungen einer Kette über zwei Aufrufe (erst Tracker, dann Challenge), wie der Dienst sie abgelegt hat. */
export type TrackerChain = { tracker: Doc; challenge: Doc };
/**
 * Kette über zwei Aufrufe (#233, AC-G-34, O23): `tracker_create` mit `input` von `trackerFile`, dann `challenge_create` mit `input` von
 * `challengeFile`, worin die Datei-Kennung des Trackers (`delivery.items[0].itemId` von `trackerFile`) durch die vom Dienst vergebene
 * `itemId` ersetzt ist. Vergleicht beide gespeicherten Lieferungen mit dem `delivery` ihrer Datei (nach `normalized`; bei der Challenge-Datei nur
 * deren Eintrag `kind: challenge`, Rückfall O23) und gibt sie zurück.
 */
export async function chainWithTracker(t: T, trackerFile: string, challengeFile: string): Promise<TrackerChain> {
  const pool = await migrated(t);
  const client = await connect(t, pool, HENNING);
  const trackerPair = pair(trackerFile);
  const challengePair = pair(challengeFile);
  const first = await call(client, "tracker_create", withStartDates(trackerPair.input));
  assert.equal(first.isError, false, first.text);
  const given = JSON.parse(first.text) as Doc;
  const fileId = trackerPair.delivery.items[0].itemId as string;
  const input = JSON.parse(JSON.stringify(withStartDates(challengePair.input)).split(JSON.stringify(fileId)).join(JSON.stringify(given.itemId)));
  const second = await call(client, "challenge_create", input);
  assert.equal(second.isError, false, second.text);
  const tracker = await storedDoc(pool, given.deliveryId);
  const challenge = await storedDoc(pool, JSON.parse(second.text).deliveryId);
  assert.deepEqual(normalized(tracker), normalized(trackerPair.delivery), trackerFile);
  // Rückfall O23 (#233): Die Datei trägt den Tracker als weiteren Eintrag mit (gültig ohne Prüfkontext); der Dienst liefert
  // die Challenge allein, verglichen wird mit ihrem Eintrag.
  const expected = { ...challengePair.delivery, items: (challengePair.delivery.items as Doc[]).filter((i) => i.kind === "challenge") };
  assert.deepEqual(normalized(challenge), normalized(expected), challengeFile);
  return { tracker, challenge };
}
