// #342 Runde 342-1: Erinnerung von Claude ohne Ziel, Fassung 3 (Dienst), TDD RED.
// Spec: DOCS/specs/features/feature-342-1-erinnerung-ohne-ziel.md, AC-6 bis AC-10.
// Muster: reminder-s10.test.ts (Fassung im Abgleich), mcp-reminder.test.ts, kettendienst.test.ts (note).
import { test } from "node:test";
import assert from "node:assert/strict";
import { randomUUID } from "node:crypto";
import { readFileSync } from "node:fs";
import { join } from "node:path";
import type pg from "pg";
import { migrate } from "../src/migrate.ts";
import { appRoutes } from "../src/app-routes.ts";
import { listDeliveries } from "../src/deliveries.ts";
import { checkTranscript } from "../src/transcripts.ts";
import { freshPool } from "./db.ts";
import { call, connect, json, type Doc, type T } from "./mcp-client.ts";
import { reminderItem, withStock } from "./s10-stock.ts";

const root = join(import.meta.dirname, "..", "..");
const migrations = join(import.meta.dirname, "..", "migrations");
const HENNING = "henning";
const CLAIM = "/app/deliveries/claim";

const readJson = (...parts: string[]): Doc => JSON.parse(readFileSync(join(root, ...parts), "utf8"));
const ohneZiel = (over: Doc = {}): Doc => ({
  title: "Kurz innehalten", message: "Einmal tief durchatmen.", time: "09:30",
  weekdays: ["monday", "tuesday", "wednesday", "thursday", "friday", "saturday", "sunday"], why: "Erinnerung zum Innehalten.", ...over,
});

async function migrated(t: T): Promise<pg.Pool> {
  const pool = await freshPool(t);
  await migrate(pool, migrations);
  return pool;
}
async function stored(pool: pg.Pool, deliveryId: string): Promise<Doc> {
  const rows = await listDeliveries(pool, HENNING, { deliveryId });
  assert.equal(rows.length, 1, "Lieferung nicht gespeichert");
  return rows[0] as unknown as Doc;
}
function claimRequest(formats: string): Request {
  return new Request(`http://localhost${CLAIM}`, {
    method: "POST", body: "{}",
    headers: { "X-Test-Account": HENNING, "X-Device": randomUUID(), "Content-Type": "application/json", "X-Delivery-Formats": formats },
  });
}
const routesFor = (pool: pg.Pool) => appRoutes({ pool, appAccount: async (req) => req.headers.get("X-Test-Account") ?? undefined });

/** Eingabe von reminder_create aus einer Lieferung der Beispiele. */
function inputOf(delivery: Doc): Doc {
  const { kind, itemId, revision, ...fields } = reminderItem(delivery);
  return { ...fields, why: delivery.why };
}

// ---------- AC-6: Fassung nach Ziel ----------

/** Verhalten: Eine Erinnerung ohne Ziel liegt als Fassung 3 bereit, ohne target und ohne Rückblick. */
test("AC-6: reminder_create ohne target schreibt hhhaven.delivery/3", async (t) => {
  const pool = await migrated(t);
  const { text, isError } = await call(await connect(t, pool, HENNING), "reminder_create", ohneZiel());
  assert.equal(isError, false, text);
  const answer = JSON.parse(text);
  assert.equal(answer.state, "waiting");
  const doc = (await stored(pool, answer.deliveryId)).delivery as Doc;
  assert.equal(doc.format, "hhhaven.delivery/3");
  assert.ok(!("target" in doc.items[0]), "target darf nicht gespeichert werden");
  assert.ok(!("lookbackHours" in doc.items[0]), "lookbackHours darf nicht erfunden werden");
});

/** Verhalten: Eine Erinnerung mit Ziel samt Inhalt bleibt Fassung 2. */
test("AC-6: reminder_create mit target meditation und itemId bleibt /2", async (t) => {
  const pool = await migrated(t);
  const delivery = readJson("Contracts", "deliveries", "valid", "reminder-zazen-25.json").delivery as Doc;
  await withStock(pool, HENNING, delivery);
  const { text, isError } = await call(await connect(t, pool, HENNING), "reminder_create", inputOf(delivery));
  assert.equal(isError, false, text);
  assert.equal(((await stored(pool, JSON.parse(text).deliveryId)).delivery as Doc).format, "hhhaven.delivery/2");
});

/** Verhalten: Eine Erinnerung mit Bestandsziel ohne itemId bleibt Fassung 1. */
test("AC-6: reminder_create mit Bestandsziel ohne itemId bleibt /1", async (t) => {
  const pool = await migrated(t);
  const input = ohneZiel({ lookbackHours: 12, target: { type: "meditation" } });
  const { text, isError } = await call(await connect(t, pool, HENNING), "reminder_create", input);
  assert.equal(isError, false, text);
  assert.equal(((await stored(pool, JSON.parse(text).deliveryId)).delivery as Doc).format, "hhhaven.delivery/1");
});

// ---------- AC-7: Fassung im Abgleich ----------

/** Verhalten: Nur eine App, die Fassung 3 meldet, bekommt die Lieferung; sonst 204 und sie bleibt wartend. */
test("AC-7: claim mit 1,2,3 bekommt /3, mit 1,2 gibt es 204 und die Lieferung bleibt waiting", async (t) => {
  const pool = await migrated(t);
  const routes = routesFor(pool);
  const answer = JSON.parse((await call(await connect(t, pool, HENNING), "reminder_create", ohneZiel())).text);
  assert.equal((await routes[CLAIM](claimRequest("1,2"))).status, 204, "Header 1,2 darf die /3-Lieferung nicht sehen");
  assert.equal((await stored(pool, answer.deliveryId)).state, "waiting");
  const res = await routes[CLAIM](claimRequest("1,2,3"));
  assert.equal(res.status, 200);
  const body = (await res.json()) as { deliveryId: string; delivery?: Doc };
  assert.equal(body.deliveryId, answer.deliveryId);
});

// ---------- AC-8: Hinweis bei wartender Lieferung ----------

/** Verhalten: delivery_status erklärt, warum eine /3-Lieferung wartet; /1 ohne Hinweis, /2 mit bisherigem Text. */
test("AC-8: delivery_status note: /3 nennt Fassung 3, /1 ohne note, /2 bisheriger Text", async (t) => {
  const pool = await migrated(t);
  const client = await connect(t, pool, HENNING);
  const f3 = JSON.parse((await call(client, "reminder_create", ohneZiel())).text).deliveryId;
  const f1 = JSON.parse((await call(client, "reminder_create", ohneZiel({ title: "Eins", lookbackHours: 12, target: { type: "meditation" } }))).text).deliveryId;
  const zazen = readJson("Contracts", "deliveries", "valid", "reminder-zazen-25.json").delivery as Doc;
  await withStock(pool, HENNING, zazen);
  const f2 = JSON.parse((await call(client, "reminder_create", inputOf(zazen))).text).deliveryId;
  const rows: Doc[] = (await json(client, "delivery_status")).deliveries;
  const row = (id: string): Doc => rows.find((r) => r.deliveryId === id) as Doc;
  assert.ok(row(f3), "/3-Lieferung fehlt im Status");
  assert.match(String(row(f3).note), /Fassung 3/);
  assert.equal(row(f1).note, undefined, "/1 trägt kein note");
  assert.match(String(row(f2).note), /Fassung 2/);
});

// ---------- AC-9: Abschrift ----------

const transcriptWith = (reminder: Doc): Doc => {
  const doc = readJson("Contracts", "transcript", "v2", "valid", "with-reminders.json").transcript;
  doc.reminders = [reminder];
  return doc;
};
const claudeOhneZiel: Doc = {
  id: "claude.erinnerung-ohne-ziel", title: "Kurz innehalten", message: "Einmal tief durchatmen.", time: "09:30",
  weekdays: ["monday"], enabled: true, origin: "claude", revision: 1, state: "active",
};

/** Verhalten: Die Abschrift mit einer Erinnerung ohne Ziel wird über den Dienstweg angenommen (204), ohne Absturz. */
test("AC-9: Abschrift mit Erinnerung ohne target wird angenommen (204)", async (t) => {
  assert.equal(checkTranscript(transcriptWith(claudeOhneZiel) as never), undefined);
  const pool = await migrated(t);
  const doc = transcriptWith(claudeOhneZiel);
  doc.generatedAt = new Date().toISOString();
  const res = await routesFor(pool)["/app/transcript"](new Request("http://localhost/app/transcript", {
    method: "POST", body: JSON.stringify(doc),
    headers: { "X-Test-Account": HENNING, "X-Device": randomUUID(), "Content-Type": "application/json" },
  }));
  assert.equal(res.status, 204);
});

/** Verhalten: Ein Ziel ohne Art bleibt abgelehnt. */
test("AC-9: Abschrift mit target ohne type wird abgelehnt", () => {
  assert.notEqual(checkTranscript(transcriptWith({ ...claudeOhneZiel, lookbackHours: 12, target: {} }) as never), undefined);
});

/** Verhalten: Ein unbekanntes Programm als Ziel bleibt abgelehnt. */
test("AC-9: Abschrift mit unbekanntem Programm als Ziel wird abgelehnt", () => {
  const target = { type: "workout", programId: "claude.gibt-es-nicht-abcdef" };
  assert.notEqual(checkTranscript(transcriptWith({ ...claudeOhneZiel, lookbackHours: 12, target }) as never), undefined);
});

// ---------- AC-10: Texte ----------

const OPTIONAL = /target[`"“”„']?[^.\n]{0,60}optional|optional[^.\n]{0,60}target/i;
const KEIN_RUECKBLICK = /ohne[ `"„“]{0,2}target[`"“”']?[^.\n]{0,80}kein(en)?\s+Rückblick/i;

/** Verhalten: Werkzeugtext, Bauplan und Grundtext sagen, dass target optional ist und ohne target kein Rückblick gilt. */
test("AC-10: Werkzeugtext, forms reminder und Grundtext beschreiben target als optional ohne Rückblick", async (t) => {
  const client = await connect(t, await migrated(t), HENNING);
  const tool = (await client.listTools()).tools.find((x) => x.name === "reminder_create");
  assert.ok(tool, "reminder_create fehlt");
  const texts: [string, string][] = [
    ["reminder_create", JSON.stringify(tool)],
    ["forms reminder", (await call(client, "forms", { kind: "reminder" })).text],
    ["Grundtext", client.getInstructions() ?? ""],
  ];
  for (const [where, text] of texts) {
    assert.match(text, OPTIONAL, `${where}: target nicht als optional beschrieben`);
    assert.match(text, KEIN_RUECKBLICK, `${where}: „ohne target kein Rückblick“ fehlt`);
  }
});

/** Verhalten: Das Werkzeugschema verlangt target und lookbackHours nicht mehr. */
test("AC-10: reminder_create verlangt target und lookbackHours nicht", async (t) => {
  const client = await connect(t, await migrated(t), HENNING);
  const tool = (await client.listTools()).tools.find((x) => x.name === "reminder_create");
  const required = ((tool?.inputSchema as Doc | undefined)?.required ?? []) as string[];
  assert.ok(!required.includes("target"), `target ist Pflicht: ${required}`);
  assert.ok(!required.includes("lookbackHours"), `lookbackHours ist Pflicht: ${required}`);
});
