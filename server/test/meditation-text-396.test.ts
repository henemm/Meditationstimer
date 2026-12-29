// #396: Claude setzt den Satz für die freie Meditation (Werkzeug meditation_text_set), Teil Dienst.
// Eingaben und erwartete Lieferungen aus dem Paar Contracts/deliveries/vertrag/zusatz-s5-satz-gelassenheit.json.
import { test } from "node:test";
import assert from "node:assert/strict";
import { randomUUID } from "node:crypto";
import { join } from "node:path";
import type pg from "pg";
import { migrate } from "../src/migrate.ts";
import { appRoutes } from "../src/app-routes.ts";
import { listDeliveries } from "../src/deliveries.ts";
import { putTranscript } from "../src/transcripts.ts";
import { freshPool } from "./db.ts";
import { call, connect, json, type Doc, type T } from "./mcp-client.ts";
import { applyChange, chainOf, normalized, pair } from "./kette.ts";

const migrations = join(import.meta.dirname, "..", "migrations");
const HENNING = "henning";
const TOOL = "meditation_text_set";
const FILE = "zusatz-s5-satz-gelassenheit.json";
const CLAIM = "/app/deliveries/claim";

async function migrated(t: T): Promise<pg.Pool> {
  const pool = await freshPool(t);
  await migrate(pool, migrations);
  return pool;
}
const storedDoc = async (pool: pg.Pool, deliveryId: string): Promise<Doc> =>
  ((await listDeliveries(pool, HENNING, { deliveryId }))[0] as unknown as Doc).delivery as Doc;
function claimRequest(formats: string): Request {
  return new Request(`http://localhost${CLAIM}`, { method: "POST", body: "{}", headers: {
    "X-Test-Account": HENNING, "X-Device": randomUUID(), "Content-Type": "application/json", "X-Delivery-Formats": formats } });
}
const routesOf = (pool: pg.Pool) => appRoutes({ pool, appAccount: async (req) => req.headers.get("X-Test-Account") ?? undefined });

test("Kette: input des Paares ergibt genau delivery (Fassung 4, kind meditationText)", async (t) => {
  assert.equal(pair(FILE).tool, TOOL);
  await chainOf(t, TOOL, FILE);
});

test("Variante text-anders ergibt ihre Lieferung", async (t) => {
  const pool = await migrated(t);
  const v = (pair(FILE).variants as Doc[]).find((x) => x.name === "text-anders")!;
  const answer = await json(await connect(t, pool, HENNING), TOOL, applyChange(pair(FILE).input, v.change));
  assert.deepEqual(normalized(await storedDoc(pool, answer.deliveryId)), normalized(v.delivery));
});

test("Grenzen: leerer, zu langer oder mehrzeiliger Satz wird abgelehnt, nichts gespeichert", async (t) => {
  const pool = await migrated(t);
  const client = await connect(t, pool, HENNING);
  for (const text of ["   ", "a".repeat(301), "Zeile\nzwei"]) {
    const out = await call(client, TOOL, { text, why: "Probe" });
    assert.equal(out.isError, true, `${JSON.stringify(text)} angenommen`);
  }
  assert.equal((await listDeliveries(pool, HENNING, { limit: 20 })).length, 0);
});

test("Fassung 4: eine App, die nur 1 bis 3 meldet, bekommt den Satz nicht", async (t) => {
  const pool = await migrated(t);
  const answer = await json(await connect(t, pool, HENNING), TOOL, pair(FILE).input);
  const routes = routesOf(pool);
  assert.equal((await routes[CLAIM](claimRequest("1,2,3"))).status, 204);
  const status = await json(await connect(t, pool, HENNING), "delivery_status", { deliveryId: answer.deliveryId });
  assert.match(String(status.deliveries[0].note), /Fassung 4/);
  const res = await routes[CLAIM](claimRequest("1,2,3,4"));
  assert.equal(res.status, 200);
  assert.equal(((await res.json()) as { deliveryId: string }).deliveryId, answer.deliveryId);
});

test("Rücknahme: wartender Satz wird überholt; aus der App kommt die Rücknahme-Lieferung des Paares", async (t) => {
  const pool = await migrated(t);
  const client = await connect(t, pool, HENNING);
  const first = await json(client, TOOL, pair(FILE).input);
  const gone = await json(client, "item_withdraw", { itemId: first.itemId, ...pair(FILE).withdraw.input });
  assert.equal(gone.state, "withdrawn", "wartender Satz wird nur überholt");
  const second = await json(client, TOOL, pair(FILE).input);
  await routesOf(pool)[CLAIM](claimRequest("1,2,3,4"));
  const back = await json(client, "item_withdraw", { itemId: second.itemId, ...pair(FILE).withdraw.input });
  assert.equal(back.state, "waiting");
  const expected = deepWithItem(pair(FILE).withdraw.delivery, second.itemId);
  assert.deepEqual(normalized(await storedDoc(pool, back.deliveryId)), normalized(expected));
});

test("Abschrift: meditationText wird angenommen und in overview gezeigt; item_update setzt eine neue Fassung", async (t) => {
  const pool = await migrated(t);
  const client = await connect(t, pool, HENNING);
  const created = await json(client, TOOL, pair(FILE).input);
  const doc = { version: 2, generatedAt: new Date().toISOString(), exercises: [], programs: [], breaths: [], deliveries: [],
    history: { sessions: [], streaks: { meditation: { current: 0, longest: 0 }, workout: { current: 0, longest: 0 } } },
    meditationText: { text: pair(FILE).input.text, itemId: created.itemId } };
  assert.equal(await putTranscript(pool, HENNING, doc), "stored");
  assert.deepEqual((await json(client, "overview")).meditationText, doc.meditationText);
  const updated = await json(client, "item_update", { itemId: created.itemId, basedOnRevision: 1, why: "Neu", fields: { text: "Noch ruhiger." } });
  assert.equal(updated.revision, 2);
  const stored = await storedDoc(pool, updated.deliveryId);
  assert.equal(stored.format, "hhhaven.delivery/4");
  assert.deepEqual(stored.items, [{ text: "Noch ruhiger.", kind: "meditationText", itemId: created.itemId, revision: 2 }]);
  const bad = { ...doc, meditationText: { text: "", itemId: created.itemId } };
  assert.equal(await putTranscript(pool, HENNING, { ...bad, generatedAt: new Date(Date.now() + 1000).toISOString() }), "invalid");
});

function deepWithItem(delivery: Doc, itemId: string): Doc {
  const out = JSON.parse(JSON.stringify(delivery));
  for (const item of out.items as Doc[]) item.itemId = itemId;
  return out;
}
