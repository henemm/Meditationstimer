// #342 Runde 342-2: Stufenplan als Ziel einer Erinnerung (Dienst), TDD RED.
// Spec: DOCS/specs/features/feature-342-2-erinnerung-stufenplan.md, AC-6 bis AC-9 (Festlegungen 8 bis 11).
// Muster: reminder-ohne-ziel.test.ts (migrated, stored, claimRequest, transcriptWith), s10-stock.ts.
import { test } from "node:test";
import assert from "node:assert/strict";
import { randomUUID } from "node:crypto";
import { readFileSync } from "node:fs";
import { join } from "node:path";
import type pg from "pg";
import { migrate } from "../src/migrate.ts";
import { appRoutes } from "../src/app-routes.ts";
import { listDeliveries } from "../src/deliveries.ts";
import { checkTranscript, putTranscript } from "../src/transcripts.ts";
import { freshPool } from "./db.ts";
import { call, connect, json, type Doc, type T } from "./mcp-client.ts";

const root = join(import.meta.dirname, "..", "..");
const migrations = join(import.meta.dirname, "..", "migrations");
const HENNING = "henning";
const CLAIM = "/app/deliveries/claim";
const DAY = 24 * 3_600_000;
const day = (offset: number) => new Date(Date.now() + offset * DAY).toISOString().slice(0, 10);

const readJson = (...parts: string[]): Doc => JSON.parse(readFileSync(join(root, ...parts), "utf8"));
const transcriptFile = (name: string): Doc => readJson("Contracts", "transcript", "v2", "valid", name).transcript;
const PLAN_ID = "claude.handy-woche-z2m4q8"; // laufender Plan in with-challenge.json, beendet in challenge-ended.json
const EVERY_DAY = ["monday", "tuesday", "wednesday", "thursday", "friday", "saturday", "sunday"];

const toPlan = (itemId: string): Doc => ({ type: "challenge", itemId });
const planReminder = (itemId: string, over: Doc = {}): Doc => ({
  title: "Impuls wartet", message: "Dein Impuls für heute wartet.", time: "18:00", weekdays: EVERY_DAY,
  lookbackHours: 12, target: toPlan(itemId), why: "Erinnerung an den Stufenplan.", ...over,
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
const count = async (pool: pg.Pool) => (await listDeliveries(pool, HENNING)).length;
function claimRequest(formats: string): Request {
  return new Request(`http://localhost${CLAIM}`, {
    method: "POST", body: "{}",
    headers: { "X-Test-Account": HENNING, "X-Device": randomUUID(), "Content-Type": "application/json", "X-Delivery-Formats": formats },
  });
}
const routesFor = (pool: pg.Pool) => appRoutes({ pool, appAccount: async (req) => req.headers.get("X-Test-Account") ?? undefined });

/** Legt eine Abschrift ab; plan = Datei aus transcript/v2/valid mit dem Plan, mods verändert den Plan. */
async function withPlan(pool: pg.Pool, file = "with-challenge.json", mods: Doc = {}, reminders: Doc[] = []): Promise<void> {
  const doc = transcriptFile(file);
  doc.generatedAt = new Date().toISOString();
  doc.challenges = doc.challenges.map((c: Doc) => ({ ...c, ...mods }));
  doc.reminders = reminders;
  assert.equal(await putTranscript(pool, HENNING, doc), "stored", "Abschrift mit Plan wurde nicht angenommen");
}
const existingClaudeReminder = (target: Doc): Doc => ({
  id: "claude.erinnerung-plan", title: "Impuls wartet", message: "Dein Impuls für heute wartet.", time: "18:00", weekdays: ["monday"],
  enabled: true, origin: "claude", revision: 1, state: "active", lookbackHours: 12, target,
});

// ---------- AC-6: Plan bekannt, Fassung 3 ----------

/** Verhalten: Ein Plan aus der Abschrift ist als Ziel erlaubt, die Lieferung liegt als Fassung 3 bereit. */
test("AC-6: reminder_create auf Plan aus der Abschrift schreibt hhhaven.delivery/3 mit Ziel challenge", async (t) => {
  const pool = await migrated(t);
  await withPlan(pool);
  const { text, isError } = await call(await connect(t, pool, HENNING), "reminder_create", planReminder(PLAN_ID));
  assert.equal(isError, false, text);
  const answer = JSON.parse(text);
  assert.equal(answer.state, "waiting");
  const doc = (await stored(pool, answer.deliveryId)).delivery as Doc;
  assert.equal(doc.format, "hhhaven.delivery/3");
  assert.deepEqual(doc.items[0].target, toPlan(PLAN_ID));
});

/** Verhalten: Ein Plan aus einer wartenden Lieferung ist ebenfalls ein bekanntes Ziel. */
test("AC-6: reminder_create auf Plan aus wartender Lieferung schreibt hhhaven.delivery/3", async (t) => {
  const pool = await migrated(t);
  const client = await connect(t, pool, HENNING);
  const plan = await call(client, "challenge_create", {
    title: "Fensterblick", symbol: "🪟", startDate: day(1), why: "Ruhe.",
    stages: [{ days: 3, content: { type: "impulses", impulses: [1, 2, 3].map((n) => ({ text: `Tag ${n}: Schau eine Minute aus dem Fenster.`, moment: "day", question: "Was ist dir aufgefallen?" })) } }],
  });
  assert.equal(plan.isError, false, plan.text);
  const planId = JSON.parse(plan.text).itemId as string;
  const { text, isError } = await call(client, "reminder_create", planReminder(planId));
  assert.equal(isError, false, text);
  const doc = (await stored(pool, JSON.parse(text).deliveryId)).delivery as Doc;
  assert.equal(doc.format, "hhhaven.delivery/3");
  assert.deepEqual(doc.items[0].target, toPlan(planId));
});

/** Verhalten: item_update einer Erinnerung auf einen laufenden Plan legt Fassung 3 ab. */
test("AC-6: item_update auf Plan als Ziel schreibt hhhaven.delivery/3", async (t) => {
  const pool = await migrated(t);
  await withPlan(pool, "with-challenge.json", {}, [existingClaudeReminder({ type: "meditation" })]);
  const { why, ...fields } = planReminder(PLAN_ID);
  const { text, isError } = await call(await connect(t, pool, HENNING), "item_update", { itemId: "claude.erinnerung-plan", basedOnRevision: 1, why, fields });
  assert.equal(isError, false, text);
  const doc = (await stored(pool, JSON.parse(text).deliveryId)).delivery as Doc;
  assert.equal(doc.format, "hhhaven.delivery/3");
  assert.deepEqual(doc.items[0].target, toPlan(PLAN_ID));
});

/** Verhalten: Bestand: Erinnerungen mit Bestandsziel behalten ihre Fassung (/1 Ziel ohne Kennung, /3 ohne Ziel). */
test("AC-6: Bestand: Bestandsziele behalten ihre Fassung, auch wenn ein Plan im Bestand liegt", async (t) => {
  const pool = await migrated(t);
  await withPlan(pool);
  const client = await connect(t, pool, HENNING);
  const meditation = JSON.parse((await call(client, "reminder_create", planReminder(PLAN_ID, { target: { type: "meditation" }, title: "Eins" }))).text);
  assert.equal(((await stored(pool, meditation.deliveryId)).delivery as Doc).format, "hhhaven.delivery/1");
  const { target: _t, lookbackHours: _l, ...ohneZiel } = planReminder(PLAN_ID, { title: "Drei" });
  const none = JSON.parse((await call(client, "reminder_create", ohneZiel)).text);
  assert.equal(((await stored(pool, none.deliveryId)).delivery as Doc).format, "hhhaven.delivery/3");
});

/** Verhalten: Eine unbekannte Plankennung wird mit Grund abgelehnt, der den Stufenplan nennt; nichts wird abgelegt. */
test("AC-6: reminder_create auf unbekannten Plan wird abgelehnt, nichts abgelegt", async (t) => {
  const pool = await migrated(t);
  await withPlan(pool);
  const { text, isError } = await call(await connect(t, pool, HENNING), "reminder_create", planReminder("claude.gibt-es-nicht"));
  assert.equal(isError, true, text);
  assert.match(text, /Stufenplan/i);
  assert.equal(await count(pool), 0);
});

// ---------- AC-7: beendeter / zurückgenommener Plan ----------

const GRUND = /(beendet|zur(ü|ue)ckgenommen|nicht (mehr )?bekannt|nicht gefunden|unbekannt)/i;

/** Verhalten: Ein beendeter Plan (ended) ist kein Ziel mehr: verständlicher Grund, nichts abgelegt. */
test("AC-7: reminder_create auf beendeten Plan wird mit Grund abgelehnt", async (t) => {
  const pool = await migrated(t);
  await withPlan(pool, "challenge-ended.json");
  const { text, isError } = await call(await connect(t, pool, HENNING), "reminder_create", planReminder(PLAN_ID));
  assert.equal(isError, true, text);
  assert.match(text, /Stufenplan/i);
  assert.match(text, GRUND);
  assert.equal(await count(pool), 0);
});

/** Verhalten: Ein zurückgenommener Plan (Abschrift: withdrawn) ist kein Ziel mehr. */
test("AC-7: reminder_create auf zurückgenommenen Plan (Abschrift) wird mit Grund abgelehnt", async (t) => {
  const pool = await migrated(t);
  await withPlan(pool, "with-challenge.json", { state: "withdrawn" });
  const { text, isError } = await call(await connect(t, pool, HENNING), "reminder_create", planReminder(PLAN_ID));
  assert.equal(isError, true, text);
  assert.match(text, /Stufenplan/i);
  assert.equal(await count(pool), 0);
});

/** Verhalten: Ein Plan, den Claude aus einer wartenden Lieferung zurückzog, ist kein Ziel mehr. */
test("AC-7: reminder_create auf zurückgezogenen Plan (Lieferung) wird mit Grund abgelehnt", async (t) => {
  const pool = await migrated(t);
  const client = await connect(t, pool, HENNING);
  const plan = await call(client, "challenge_create", {
    title: "Fensterblick", symbol: "🪟", startDate: day(1), why: "Ruhe.",
    stages: [{ days: 1, content: { type: "impulses", impulses: [{ text: "Schau eine Minute aus dem Fenster.", moment: "day", question: "Was ist dir aufgefallen?" }] } }],
  });
  const planId = JSON.parse(plan.text).itemId as string;
  const before = await count(pool);
  const withdraw = await call(client, "item_withdraw", { itemId: planId, why: "Doch nicht." });
  assert.equal(withdraw.isError, false, withdraw.text);
  const { text, isError } = await call(client, "reminder_create", planReminder(planId));
  assert.equal(isError, true, text);
  assert.match(text, /Stufenplan/i);
  assert.ok((await count(pool)) <= before + 1, "nur die Rücknahme darf neu sein");
  const rows = (await listDeliveries(pool, HENNING)) as unknown as Doc[];
  assert.ok(!rows.some((r) => r.delivery.items.some((i: Doc) => i.kind === "reminder")), "keine Erinnerung abgelegt");
});

/** Verhalten: item_update auf einen beendeten Plan wird abgelehnt, es entsteht keine neue Lieferung. */
test("AC-7: item_update auf beendeten Plan wird mit Grund abgelehnt, nichts abgelegt", async (t) => {
  const pool = await migrated(t);
  await withPlan(pool, "challenge-ended.json", {}, [existingClaudeReminder({ type: "meditation" })]);
  const { why, ...fields } = planReminder(PLAN_ID);
  const { text, isError } = await call(await connect(t, pool, HENNING), "item_update", { itemId: "claude.erinnerung-plan", basedOnRevision: 1, why, fields });
  assert.equal(isError, true, text);
  assert.match(text, /Stufenplan/i);
  assert.equal(await count(pool), 0);
});

/** Verhalten: item_update auf einen zurückgenommenen Plan wird abgelehnt, es entsteht keine neue Lieferung. */
test("AC-7: item_update auf zurückgenommenen Plan wird mit Grund abgelehnt, nichts abgelegt", async (t) => {
  const pool = await migrated(t);
  await withPlan(pool, "with-challenge.json", { state: "withdrawn" }, [existingClaudeReminder({ type: "meditation" })]);
  const { why, ...fields } = planReminder(PLAN_ID);
  const { text, isError } = await call(await connect(t, pool, HENNING), "item_update", { itemId: "claude.erinnerung-plan", basedOnRevision: 1, why, fields });
  assert.equal(isError, true, text);
  assert.match(text, /Stufenplan/i);
  assert.equal(await count(pool), 0);
});

// ---------- AC-8: Abschrift ----------

const transcriptWith = (reminder: Doc, file = "with-challenge.json"): Doc => {
  const doc = transcriptFile(file);
  doc.reminders = [reminder];
  return doc;
};

/** Verhalten: Die Abschrift mit einer Erinnerung auf einen laufenden Plan wird angenommen, show nennt das Ziel. */
test("AC-8: Abschrift mit Ziel challenge wird angenommen, show nennt das Ziel", async (t) => {
  const reminder = existingClaudeReminder(toPlan(PLAN_ID));
  assert.equal(checkTranscript(transcriptWith(reminder) as never), undefined);
  const pool = await migrated(t);
  const doc = transcriptWith(reminder);
  doc.generatedAt = new Date().toISOString();
  const res = await routesFor(pool)["/app/transcript"](new Request("http://localhost/app/transcript", {
    method: "POST", body: JSON.stringify(doc),
    headers: { "X-Test-Account": HENNING, "X-Device": randomUUID(), "Content-Type": "application/json" },
  }));
  assert.equal(res.status, 204);
  const shown = await json(await connect(t, pool, HENNING), "show", { id: reminder.id });
  assert.deepEqual(shown.item.target, toPlan(PLAN_ID));
});

/** Verhalten: Auch bei beendetem Plan nimmt der Dienst die Abschrift an (kein Nachschlagen), die Erinnerung bleibt für Claude sichtbar. */
test("AC-8: Abschrift mit Ziel challenge auf beendeten Plan wird angenommen, show nennt das Ziel", async (t) => {
  const reminder = existingClaudeReminder(toPlan(PLAN_ID));
  assert.equal(checkTranscript(transcriptWith(reminder, "challenge-ended.json") as never), undefined);
  const pool = await migrated(t);
  const doc = transcriptWith(reminder, "challenge-ended.json");
  doc.generatedAt = new Date().toISOString();
  assert.equal(await putTranscript(pool, HENNING, doc), "stored");
  const shown = await json(await connect(t, pool, HENNING), "show", { id: reminder.id });
  assert.deepEqual(shown.item.target, toPlan(PLAN_ID));
});

/** Verhalten: Ohne itemId wird die Abschrift abgelehnt. */
test("AC-8: Abschrift mit Ziel challenge ohne itemId wird abgelehnt", () => {
  const reminder = existingClaudeReminder({ type: "challenge" });
  assert.notEqual(checkTranscript(transcriptWith(reminder) as never), undefined);
  // Gegenprobe: dieselbe Erinnerung mit itemId ist gültig, der Fehler liegt also an der fehlenden Kennung.
  assert.equal(checkTranscript(transcriptWith(existingClaudeReminder(toPlan(PLAN_ID))) as never), undefined);
});

/** Verhalten: Ein neuer Abgleich über den Dienstweg mit Fassungen 1,2,3 liefert die Plan-Erinnerung aus (Fassung 3). */
test("AC-8: claim mit 1,2,3 liefert die Plan-Erinnerung, mit 1,2 nicht", async (t) => {
  const pool = await migrated(t);
  await withPlan(pool);
  const answer = JSON.parse((await call(await connect(t, pool, HENNING), "reminder_create", planReminder(PLAN_ID))).text);
  const routes = routesFor(pool);
  assert.equal((await routes[CLAIM](claimRequest("1,2"))).status, 204);
  const res = await routes[CLAIM](claimRequest("1,2,3"));
  assert.equal(res.status, 200);
  assert.equal(((await res.json()) as { deliveryId: string }).deliveryId, answer.deliveryId);
});

// ---------- AC-9: Texte ----------

const ENTFAELLT = /(entf[aä]ll|f[aä]llt[\s\S]{0,40}weg|kommt[\s\S]{0,40}nicht)[\s\S]{0,200}(erledigt|geschafft|abgeschlossen)|(erledigt|geschafft|abgeschlossen)[\s\S]{0,200}(entf[aä]ll|f[aä]llt[\s\S]{0,40}weg|kommt[\s\S]{0,40}nicht|keine (Erinnerung|Mitteilung))/i;
const STILLE = /(nach dem letzten[\s\S]{0,30}tag|nach (dem )?(Plan)?ende|nach Ende des Plans)[\s\S]{0,200}(still|keine|nichts|nicht mehr)|(still|keine (Erinnerung|Mitteilung))[\s\S]{0,120}nach dem letzten[\s\S]{0,30}tag/i;
const PLATZ = /(Platz|Pl[aä]tze)[\s\S]{0,200}(belegt|belegen|bleibt|z[aä]hlt)|(belegt|belegen)[\s\S]{0,120}(Platz|Pl[aä]tze)/i;
const LOOKBACK = /lookbackHours[\s\S]{0,200}(keine Wirkung|wirkungslos|ohne Wirkung|ignoriert|wirkt nicht)|(keine Wirkung|wirkungslos|ohne Wirkung)[\s\S]{0,120}lookbackHours/i;

async function texte(t: T): Promise<[string, string][]> {
  const client = await connect(t, await migrated(t), HENNING);
  const tool = (await client.listTools()).tools.find((x) => x.name === "reminder_create");
  assert.ok(tool, "reminder_create fehlt");
  return [
    ["reminder_create", JSON.stringify(tool)],
    ["forms reminder", (await call(client, "forms", { kind: "reminder" })).text],
    ["Grundtext", client.getInstructions() ?? ""],
  ];
}

/** Verhalten: Werkzeugtext, Bauplan und Grundtext nennen das Ziel challenge (Stufenplan). */
test("AC-9: Texte nennen das Ziel challenge", async (t) => {
  for (const [where, text] of await texte(t)) assert.match(text, /challenge/, `${where}: Ziel challenge fehlt`);
});

/** Verhalten: Die Texte sagen, dass die Erinnerung an erledigten Plantagen entfällt. */
test("AC-9: Texte nennen das Entfallen an erledigten Tagen", async (t) => {
  for (const [where, text] of await texte(t)) assert.match(text, ENTFAELLT, `${where}: Entfallen an erledigten Tagen fehlt`);
});

/** Verhalten: Die Texte sagen, dass es nach dem letzten Plantag still bleibt. */
test("AC-9: Texte nennen die Stille nach dem letzten Plantag", async (t) => {
  for (const [where, text] of await texte(t)) assert.match(text, STILLE, `${where}: Stille nach dem letzten Plantag fehlt`);
});

/** Verhalten: Die Texte sagen, dass die Erinnerung nach Planende weiter einen der sechs Plätze belegt. */
test("AC-9: Texte nennen den weiter belegten Platz", async (t) => {
  for (const [where, text] of await texte(t)) assert.match(text, PLATZ, `${where}: weiter belegter Platz fehlt`);
});

/** Verhalten: Die Texte sagen, dass lookbackHours beim Stufenplan keine Wirkung hat. */
test("AC-9: Texte nennen den wirkungslosen lookbackHours", async (t) => {
  for (const [where, text] of await texte(t)) assert.match(text, LOOKBACK, `${where}: wirkungsloser lookbackHours fehlt`);
});
