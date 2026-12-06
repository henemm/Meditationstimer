// S6 Karte: Frage und Skala 1 bis 5 mit Notiz (Issue #173), Teil Dienst: TDD RED.
// Spec: DOCS/specs/features/feature-173-checkin.md, Test Plan AC-6 und Teile von AC-3/AC-4. Muster: workout-teile.test.ts, mcp-habit.test.ts.
import { test } from "node:test";
import assert from "node:assert/strict";
import { randomUUID } from "node:crypto";
import { readFileSync } from "node:fs";
import { join } from "node:path";
import type pg from "pg";
import { migrate } from "../src/migrate.ts";
import { appRoutes } from "../src/app-routes.ts";
import { listDeliveries } from "../src/deliveries.ts";
import { validateDelivery } from "../../Contracts/validator/src/index.ts";
import { freshPool } from "./db.ts";
import { call, connect, type Doc, type T } from "./mcp-client.ts";

const root = join(import.meta.dirname, "..", "..");
const migrations = join(import.meta.dirname, "..", "migrations");
const HENNING = "henning";
const CLAIM = "/app/deliveries/claim";
const DAY = 24 * 3_600_000;
const day = (offset: number) => new Date(Date.now() + offset * DAY).toISOString().slice(0, 10);

const vertragInput = (file: string): Doc => JSON.parse(readFileSync(join(root, "Contracts", "deliveries", "vertrag", file), "utf8")).input;
const withStart = (input: Doc): Doc => ({ ...input, startDate: day(1) });
const schlaf = (): Doc => vertragInput("s6-schlaf-check.json");
const abend = (): Doc => withStart(vertragInput("zusatz-s6-abendrueckblick.json"));
const dank = (): Doc => vertragInput("zusatz-s6-dankbarkeit.json");
const deep = <V,>(v: V): V => JSON.parse(JSON.stringify(v));

async function migrated(t: T): Promise<pg.Pool> {
  const pool = await freshPool(t);
  await migrate(pool, migrations);
  return pool;
}
const count = async (pool: pg.Pool) => (await listDeliveries(pool, HENNING)).length;
async function stored(pool: pg.Pool, deliveryId: string): Promise<Doc> {
  const rows = await listDeliveries(pool, HENNING, { deliveryId });
  assert.equal(rows.length, 1, "Lieferung nicht gespeichert");
  return rows[0] as unknown as Doc;
}
function claimRequest(formats?: string): Request {
  const headers: Record<string, string> = { "X-Test-Account": HENNING, "X-Device": randomUUID(), "Content-Type": "application/json" };
  if (formats !== undefined) headers["X-Delivery-Formats"] = formats;
  return new Request(`http://localhost${CLAIM}`, { method: "POST", headers, body: "{}" });
}

// 1. Annahme

test("testSchlafCheckWirdAngenommenTrackerCreate: Skala mit Notiz, ohne mode, Umschlag /2, besteht den Prüfer", async (t) => {
  const pool = await migrated(t);
  const input = schlaf();
  const { text, isError } = await call(await connect(t, pool, HENNING), "tracker_create", input);
  assert.equal(isError, false, text);
  const answer = JSON.parse(text);
  assert.equal(answer.state, "waiting");
  const doc = (await stored(pool, answer.deliveryId)).delivery as Doc;
  assert.equal(doc.format, "hhhaven.delivery/2");
  assert.deepEqual(validateDelivery(doc).errors, []);
  const item = doc.items[0];
  assert.equal(item.kind, "tracker");
  assert.equal(item.text, "Wie erholt bist du aufgewacht?");
  assert.deepEqual(item.answer, { type: "scale", note: true });
  assert.deepEqual(item.fulfilled, { rule: "entered" });
  assert.equal(item.mode, undefined, "mit answer gibt es kein mode");
});

test("testAbendrueckblickMitQuestionWirdAngenommenChallengeCreate: 14 Fragen kind question, Umschlag /2", async (t) => {
  const pool = await migrated(t);
  const { text, isError } = await call(await connect(t, pool, HENNING), "challenge_create", abend());
  assert.equal(isError, false, text);
  const doc = (await stored(pool, JSON.parse(text).deliveryId)).delivery as Doc;
  assert.equal(doc.format, "hhhaven.delivery/2");
  assert.deepEqual(validateDelivery(doc).errors, []);
  const impulses = doc.items[0].stages[0].content.impulses as Doc[];
  assert.equal(impulses.length, 14);
  for (const imp of impulses) {
    assert.equal(imp.kind, "question");
    assert.equal(imp.moment, "evening");
    assert.equal(imp.question, undefined);
  }
});

test("testDankbarkeitWirdAngenommen: Antwort Notiz, Umschlag /2", async (t) => {
  const pool = await migrated(t);
  const { text, isError } = await call(await connect(t, pool, HENNING), "tracker_create", dank());
  assert.equal(isError, false, text);
  const doc = (await stored(pool, JSON.parse(text).deliveryId)).delivery as Doc;
  assert.equal(doc.format, "hhhaven.delivery/2");
  assert.deepEqual(validateDelivery(doc).errors, []);
  assert.deepEqual(doc.items[0].answer, { type: "note" });
  assert.equal(doc.items[0].text, "Wofür bist du heute dankbar?");
});

// 2. Fassung im Abgleich: /2 nur an Apps, die 2 melden

test("testSchlafCheckNurAnAppsMitFassung2: Header 1 bekommt ihn nicht (bleibt waiting), 1,2 schon", async (t) => {
  const pool = await migrated(t);
  const routes = appRoutes({ pool, appAccount: async (req) => req.headers.get("X-Test-Account") ?? undefined });
  const answer = JSON.parse((await call(await connect(t, pool, HENNING), "tracker_create", schlaf())).text);
  assert.equal((await routes[CLAIM](claimRequest("1"))).status, 204, "Header 1 darf die /2-Lieferung nicht sehen");
  assert.equal((await stored(pool, answer.deliveryId)).state, "waiting");
  const res = await routes[CLAIM](claimRequest("1,2"));
  assert.equal(res.status, 200);
  assert.equal(((await res.json()) as { deliveryId: string }).deliveryId, answer.deliveryId);
});

// 3. Ablehnungen: Feldpfad, Ausweg, nichts gespeichert

test("testSkalaMax7WirdAbgelehntMitFeldpfadUndAusweg", async (t) => {
  const pool = await migrated(t);
  const input = deep(schlaf());
  input.answer.max = 7;
  const { text, isError } = await call(await connect(t, pool, HENNING), "tracker_create", input);
  assert.equal(isError, true, text);
  assert.match(text, /answer\.max/);
  assert.match(text, /Ausweg/);
  assert.equal(await count(pool), 0, "nichts gespeichert");
});

test("testUnbekannteAntwortartWirdAbgelehnt", async (t) => {
  const pool = await migrated(t);
  const input = deep(schlaf());
  input.answer = { type: "slider" };
  const { text, isError } = await call(await connect(t, pool, HENNING), "tracker_create", input);
  assert.equal(isError, true, text);
  assert.match(text, /answer\.type/);
  assert.match(text, /Ausweg/);
  assert.equal(await count(pool), 0);
});

test("testTextOhneAnswerWirdAbgelehnt", async (t) => {
  const pool = await migrated(t);
  const { text, isError } = await call(await connect(t, pool, HENNING), "tracker_create", {
    name: "Wasser", symbol: "💧", type: "good", mode: "counter", dailyGoal: 6, text: "Wie war dein Tag?", why: "Probe.",
  });
  assert.equal(isError, true, text);
  assert.match(text, /text/);
  assert.match(text, /Ausweg/);
  assert.equal(await count(pool), 0);
});

test("testQuestionFeldBeiKindQuestionWirdAbgelehnt", async (t) => {
  const pool = await migrated(t);
  const input = deep(abend());
  input.stages[0].content.impulses[0].question = "Was ist dir aufgefallen?";
  const { text, isError } = await call(await connect(t, pool, HENNING), "challenge_create", input);
  assert.equal(isError, true, text);
  assert.match(text, /question/);
  assert.match(text, /Ausweg/);
  assert.equal(await count(pool), 0);
});

test("testAnswerMitModeWirdAbgelehnt: mit answer ist mode verboten, nichts gespeichert", async (t) => {
  const pool = await migrated(t);
  const input = deep(schlaf());
  input.mode = "levels";
  const { text, isError } = await call(await connect(t, pool, HENNING), "tracker_create", input);
  assert.equal(isError, true, text);
  assert.match(text, /mode/);
  assert.equal(await count(pool), 0);
});

test("testBestandOhneAnswerBleibtFassung1: Zähler ohne neue Felder bleibt hhhaven.delivery/1", async (t) => {
  const pool = await migrated(t);
  const { text, isError } = await call(await connect(t, pool, HENNING), "tracker_create", {
    name: "Wasser", symbol: "💧", type: "good", mode: "counter", dailyGoal: 6, why: "Probe.",
  });
  assert.equal(isError, false, text);
  const doc = (await stored(pool, JSON.parse(text).deliveryId)).delivery as Doc;
  assert.equal(doc.format, "hhhaven.delivery/1");
});
