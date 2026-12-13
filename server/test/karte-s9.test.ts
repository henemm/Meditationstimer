// S9 Karte: einige Male pro Woche (Issue #177), Teil Dienst: TDD RED.
// Spec: DOCS/specs/features/feature-177-karte-woche.md, Test Plan AC-6, AC-10, AC-11, AC-13, AC-14 und Abschnitt „Kette“.
// Eingaben und erwartete Lieferungen stammen aus den Paaren unter Contracts/deliveries/vertrag/ (nie von Hand gebaut). Muster: karte-s6.test.ts, vertrag.test.ts.
import { test } from "node:test";
import assert from "node:assert/strict";
import { randomUUID } from "node:crypto";
import { join } from "node:path";
import type pg from "pg";
import { migrate } from "../src/migrate.ts";
import { appRoutes } from "../src/app-routes.ts";
import { claimDelivery, listDeliveries } from "../src/deliveries.ts";
import { validateDelivery } from "../../Contracts/validator/src/index.ts";
import { freshPool } from "./db.ts";
import { call, connect, type Doc, type T } from "./mcp-client.ts";
import { applyChange, challengeInputFrom, chainOf, deep, inputOfVariant, normalized, pair, read, trackerInputFrom } from "./kette.ts";
import { withStock } from "./s10-stock.ts";

const migrations = join(import.meta.dirname, "..", "migrations");
const HENNING = "henning";
const CLAIM = "/app/deliveries/claim";
const BOTH = ["hhhaven.delivery/1", "hhhaven.delivery/2"];

const KRAFT_FILE = "s9-kraft-dreimal-die-woche.json";
const RUECKBLICK_FILE = "zusatz-s9-wochenrueckblick-sonntag.json";
const DEHNEN_FILE = "zusatz-s9-dehnen-zweimal-die-woche.json";
const kraft = (): Doc => pair(KRAFT_FILE);

async function migrated(t: T): Promise<pg.Pool> {
  const pool = await freshPool(t);
  await migrate(pool, migrations);
  return pool;
}
const count = async (pool: pg.Pool) => (await listDeliveries(pool, HENNING)).length;
async function stored(pool: pg.Pool, deliveryId: string, account = HENNING): Promise<Doc> {
  const rows = await listDeliveries(pool, account, { deliveryId });
  assert.equal(rows.length, 1, "Lieferung nicht gespeichert");
  return rows[0] as unknown as Doc;
}
const storedDoc = async (pool: pg.Pool, deliveryId: string, account = HENNING): Promise<Doc> => (await stored(pool, deliveryId, account)).delivery as Doc;
function claimRequest(formats?: string): Request {
  const headers: Record<string, string> = { "X-Test-Account": HENNING, "X-Device": randomUUID(), "Content-Type": "application/json" };
  if (formats !== undefined) headers["X-Delivery-Formats"] = formats;
  return new Request(`http://localhost${CLAIM}`, { method: "POST", headers, body: "{}" });
}
const routesOf = (pool: pg.Pool) => appRoutes({ pool, appAccount: async (req) => req.headers.get("X-Test-Account") ?? undefined });

/** Lehnt der Dienst die Eingabe ab: isError, Feldpfad im Text, „Ausweg“, nichts gespeichert. */
async function refused(t: T, tool: string, input: Doc, pathPattern: RegExp): Promise<void> {
  const pool = await migrated(t);
  const { text, isError } = await call(await connect(t, pool, HENNING), tool, input);
  assert.equal(isError, true, text);
  assert.match(text, pathPattern);
  assert.match(text, /Ausweg/);
  assert.equal(await count(pool), 0, "nichts gespeichert");
}

// ---------- 1. Annahme der drei Beispiele (AC-6) ----------

async function acceptedExample(t: T, file: string): Promise<void> {
  const pool = await migrated(t);
  const input = trackerInputFrom(file);
  const { text, isError } = await call(await connect(t, pool, HENNING), "tracker_create", input);
  assert.equal(isError, false, text);
  const answer = JSON.parse(text);
  assert.equal(answer.state, "waiting");
  const doc = await storedDoc(pool, answer.deliveryId);
  assert.equal(doc.format, "hhhaven.delivery/2");
  assert.deepEqual(validateDelivery(doc).errors, []);
  const item = doc.items[0];
  assert.equal(item.kind, "tracker");
  assert.deepEqual(item.answer, input.answer);
  assert.deepEqual(item.rhythm, input.rhythm);
}

test("testKraftWirdAngenommen", async (t) => {
  await acceptedExample(t, "tracker-kraft-dreimal-die-woche.json");
});
test("testWochenrueckblickWirdAngenommen", async (t) => {
  await acceptedExample(t, "tracker-wochenrueckblick-sonntag.json");
});
test("testDehnenWirdAngenommen", async (t) => {
  await acceptedExample(t, "tracker-dehnen-zweimal-die-woche.json");
});

test("testKarteQuelleTrackerWirdAngenommen: Variante quelle-tracker (builtin.noalc) wird angenommen", async (t) => {
  const pool = await migrated(t);
  const variant = (kraft().variants as Doc[]).find((v) => v.name === "quelle-tracker");
  assert.ok(variant, "Variante quelle-tracker fehlt in " + KRAFT_FILE);
  const { text, isError } = await call(await connect(t, pool, HENNING), "tracker_create", applyChange(kraft().input, variant.change));
  assert.equal(isError, false, text);
  const doc = await storedDoc(pool, JSON.parse(text).deliveryId);
  assert.deepEqual(validateDelivery(doc).errors, []);
  assert.deepEqual(doc.items[0].answer.goal, { type: "tracker", trackerId: "builtin.noalc" });
});

// ---------- 2. Ablehnungen: Feldpfad, Ausweg, nichts gespeichert (AC-6, Tabelle „wirkt / wird abgelehnt“) ----------

const withRhythm = (rhythm: unknown): Doc => ({ ...kraft().input, rhythm });

test("testRhythmNullMalWirdAbgelehntMitFeldpfadUndAusweg", async (t) => {
  await refused(t, "tracker_create", withRhythm({ unit: "week", times: 0 }), /rhythm\.times/);
});
test("testRhythmAchtMalWirdAbgelehntMitFeldpfadUndAusweg", async (t) => {
  await refused(t, "tracker_create", withRhythm({ unit: "week", times: 8 }), /rhythm\.times/);
});
test("testRhythmUnitDayWirdAbgelehnt", async (t) => {
  await refused(t, "tracker_create", withRhythm({ unit: "day", times: 3 }), /rhythm\.unit/);
});
test("testRhythmOhneAnswerWirdAbgelehnt", async (t) => {
  const { answer: _a, ...input } = kraft().input;
  await refused(t, "tracker_create", input, /(?=[\s\S]*rhythm)(?=[\s\S]*answer)/); // Feldpfad rhythm, Ausweg „answer ergänzen“
});
test("testAutoOhneRhythmWirdAbgelehnt", async (t) => {
  const { rhythm: _r, ...input } = kraft().input;
  await refused(t, "tracker_create", input, /rhythm/);
});
test("testAutoMitFulfilledWirdAbgelehnt", async (t) => {
  await refused(t, "tracker_create", { ...kraft().input, fulfilled: { rule: "entered" } }, /fulfilled/);
});
test("testAutoZielUnbekannterTypWirdAbgelehnt", async (t) => {
  const input = deep(kraft().input);
  input.answer.goal = { type: "steps", minutes: 15 };
  await refused(t, "tracker_create", input, /answer\.goal\.type/);
});
test("testAtLeastAnTaeglicherKarteWirdAbgelehnt", async (t) => {
  const variant = (pair(DEHNEN_FILE).variants as Doc[]).find((v) => v.name === "ohne-rhythmus");
  assert.ok(variant, "Variante ohne-rhythmus fehlt in " + DEHNEN_FILE);
  const input = applyChange(pair(DEHNEN_FILE).input, variant.change);
  input.fulfilled = { rule: "atLeast", value: 4 };
  await refused(t, "tracker_create", input, /fulfilled\.rule/);
});

// ----- #233, zweite rote Phase (AC-G37): jede Ablehnung, die bisher nur der Prüfer zeigt, am Dienst-Aufruf -----
// Eingaben aus den drei S9-Paaren (auto: Kraft, Skala: Dehnen, Notiz: Wochenrückblick); geprüft wird der genaue Feldpfad am Zeilenanfang.

const at = (path: string): RegExp => new RegExp(`^${path.replace(/[/.]/g, "\\$&")} \\(`, "m");
const GOAL: Doc = { type: "workout", minutes: 15 };
const OWN_UNKNOWN = "own.11111111-2222-4333-8444-555555555555";
/** Karte, die sich selbst füllt (Kraft), mit geändertem `answer`. */
const autoCard = (answer: Doc, over: Doc = {}): Doc => ({ ...kraft().input, answer, ...over });
const autoGoal = (goal: Doc): Doc => autoCard({ type: "auto", goal });
/** Wochenkarte mit Skala (Dehnen) bzw. mit Notiz (Wochenrückblick). */
const scaleCard = (over: Doc = {}): Doc => ({ ...pair(DEHNEN_FILE).input, ...over });
const noteCard = (over: Doc = {}): Doc => ({ ...pair(RUECKBLICK_FILE).input, ...over });

test("testAutoOhneGoalWirdAbgelehnt", async (t) => {
  await refused(t, "tracker_create", autoCard({ type: "auto" }), at("/items/0/answer/goal"));
});
test("testAutoMitSaboteurWirdAbgelehnt", async (t) => {
  await refused(t, "tracker_create", { ...kraft().input, type: "saboteur" }, at("/items/0/type"));
});
test("testGoalMinutenNullWirdAbgelehnt", async (t) => {
  await refused(t, "tracker_create", autoGoal({ type: "workout", minutes: 0 }), at("/items/0/answer/goal/minutes"));
});
test("testGoalMinutenEinhunderteinundachtzigWirdAbgelehnt", async (t) => {
  await refused(t, "tracker_create", autoGoal({ type: "workout", minutes: 181 }), at("/items/0/answer/goal/minutes"));
});
test("testGoalTrackerOhneIdWirdAbgelehnt", async (t) => {
  await refused(t, "tracker_create", autoGoal({ type: "tracker" }), at("/items/0/answer/goal/trackerId"));
});
test("testGoalTrackerUnbekanntWirdAbgelehnt", async (t) => {
  await refused(t, "tracker_create", autoGoal({ type: "tracker", trackerId: OWN_UNKNOWN }), at("/items/0/answer/goal/trackerId"));
});
test("testGoalGemischtTrackerMitMinutenWirdAbgelehnt", async (t) => {
  await refused(t, "tracker_create", autoGoal({ type: "tracker", trackerId: "builtin.noalc", minutes: 15 }), at("/items/0/answer/goal/minutes"));
});
test("testGoalGemischtWorkoutMitTrackerIdWirdAbgelehnt", async (t) => {
  await refused(t, "tracker_create", autoGoal({ type: "workout", minutes: 15, trackerId: "builtin.noalc" }), at("/items/0/answer/goal/trackerId"));
});
test("testGoalAnSkalaWirdAbgelehnt", async (t) => {
  const input = scaleCard();
  assert.equal(input.answer.type, "scale", "das Paar Dehnen ist eine Skala");
  await refused(t, "tracker_create", { ...input, answer: { ...input.answer, goal: GOAL } }, at("/items/0/answer/goal"));
});
test("testGoalAnNotizWirdAbgelehnt", async (t) => {
  const input = noteCard();
  assert.equal(input.answer.type, "note", "das Paar Wochenrückblick ist eine Notiz");
  await refused(t, "tracker_create", { ...input, answer: { ...input.answer, goal: GOAL } }, at("/items/0/answer/goal"));
});
test("testAutoMitNoteWirdAbgelehnt", async (t) => {
  await refused(t, "tracker_create", autoCard({ type: "auto", goal: GOAL, note: true }), at("/items/0/answer/note"));
});
test("testAutoMitMinWirdAbgelehnt", async (t) => {
  await refused(t, "tracker_create", autoCard({ type: "auto", goal: GOAL, min: 1 }), at("/items/0/answer/min"));
});
test("testAutoMitMaxWirdAbgelehnt", async (t) => {
  await refused(t, "tracker_create", autoCard({ type: "auto", goal: GOAL, max: 5 }), at("/items/0/answer/max"));
});
test("testAutoMitTextWirdAbgelehnt", async (t) => {
  await refused(t, "tracker_create", { ...kraft().input, text: "Hast du trainiert?" }, at("/items/0/text"));
});
test("testAtLeastAtMostAnNotizWirdAbgelehnt", async (t) => {
  const pathPattern = /^\/items\/0\/fulfilled(\/rule|\/value)? \(/m; // einer der drei Pfade, wie im Prüfer-Test
  await refused(t, "tracker_create", noteCard({ fulfilled: { rule: "atLeast", value: 3 } }), pathPattern);
  await refused(t, "tracker_create", noteCard({ fulfilled: { rule: "atMost", value: 3 } }), pathPattern);
});
test("testAutoMitAtLeastWirdAbgelehnt", async (t) => {
  await refused(t, "tracker_create", { ...kraft().input, fulfilled: { rule: "atLeast", value: 3 } }, at("/items/0/fulfilled"));
});

// ----- #233, zweite rote Phase (AC-G38): Randwerte von rhythm.times -----

test("testRhythmEinsUndSiebenWerdenAngenommen", async (t) => {
  const pool = await migrated(t);
  const client = await connect(t, pool, HENNING);
  for (const times of [1, 7]) {
    const { text, isError } = await call(client, "tracker_create", withRhythm({ unit: "week", times }));
    assert.equal(isError, false, `times ${times}: ${text}`);
    const doc = await storedDoc(pool, JSON.parse(text).deliveryId);
    assert.deepEqual(doc.items[0].rhythm, { unit: "week", times });
    assert.deepEqual(validateDelivery(doc).errors, []);
  }
  assert.equal(await count(pool), 2);
});

// ---------- 3. Kette: Eingabe -> Dienst -> Lieferung (AC-11) ----------

async function createFrom(t: T, pool: pg.Pool, input: Doc, account: string): Promise<Doc> {
  const { text, isError } = await call(await connect(t, pool, account), "tracker_create", input);
  assert.equal(isError, false, text);
  return JSON.parse(text);
}

test("testKetteKraftInputErzeugtDelivery", async (t) => {
  await chainOf(t, "tracker_create", KRAFT_FILE);
});
test("testKetteWochenrueckblickInputErzeugtDelivery", async (t) => {
  await chainOf(t, "tracker_create", RUECKBLICK_FILE);
});
test("testKetteDehnenInputErzeugtDelivery", async (t) => {
  await chainOf(t, "tracker_create", DEHNEN_FILE);
});

test("testKetteVariantenErzeugenDelivery: jede Variante der Paare wird angenommen und ergibt ihr delivery", async (t) => {
  const pool = await migrated(t);
  let n = 0;
  for (const file of [KRAFT_FILE, DEHNEN_FILE]) {
    const probe = pair(file);
    const variants = probe.variants as Doc[];
    assert.ok(Array.isArray(variants) && variants.length > 0, `${file}: keine variants`);
    for (const v of variants) {
      const account = `variante-${n++}`;
      // Runde 7 (#229): Eine Variante mit `base` baut auf der genannten Variante auf. Zeigt die Quelle auf einen Claude-Tracker,
      // trägt das Paar ihn als weiteren Eintrag mit (wie zusatz-s8-tracker-claude); er ist dann Bestand, der Dienst liefert die Karte allein.
      const expected = deep(v.delivery);
      const extra = (expected.items as Doc[]).slice(1);
      if (extra.length > 0) await withStock(pool, account, { ...expected, items: extra });
      expected.items = (expected.items as Doc[]).slice(0, 1);
      const answer = await createFrom(t, pool, inputOfVariant(probe, v.name as string), account);
      assert.deepEqual(normalized(await storedDoc(pool, answer.deliveryId, account)), normalized(expected), `${file} / ${v.name}`);
    }
  }
  assert.equal(n, 8, "fünf Varianten bei Kraft, drei bei Dehnen");
});

test("testKetteUpdateKraftErzeugtDelivery: item_update mit update.input ergibt update.delivery (Revision 2)", async (t) => {
  const pool = await migrated(t);
  const probe = kraft();
  const client = await connect(t, pool, HENNING);
  const first = JSON.parse((await call(client, "tracker_create", probe.input)).text);
  const { text, isError } = await call(client, "item_update", { itemId: first.itemId, ...probe.update.input });
  assert.equal(isError, false, text);
  const answer = JSON.parse(text);
  assert.equal(answer.revision, 2);
  assert.deepEqual(normalized(await storedDoc(pool, answer.deliveryId)), normalized(probe.update.delivery));
});

test("testKetteWithdrawKraftErzeugtDelivery: item_withdraw einer von der App abgeholten Karte ergibt withdraw.delivery", async (t) => {
  const pool = await migrated(t);
  const probe = kraft();
  const client = await connect(t, pool, HENNING);
  const first = await createFrom(t, pool, probe.input, HENNING);
  assert.equal((await claimDelivery(pool, HENNING, randomUUID(), new Date(), BOTH))?.deliveryId, first.deliveryId, "App holt die Karte ab");
  const { text, isError } = await call(client, "item_withdraw", { itemId: first.itemId, ...probe.withdraw.input });
  assert.equal(isError, false, text);
  assert.deepEqual(normalized(await storedDoc(pool, JSON.parse(text).deliveryId)), normalized(probe.withdraw.delivery));
});

test("testValidGleichtKettenDelivery: valid/ und das delivery des Paares sind inhaltsgleich (Kennungen und Zeitstempel eingeschlossen)", () => {
  const pairs: [string, string][] = [
    ["tracker-kraft-dreimal-die-woche.json", KRAFT_FILE],
    ["tracker-wochenrueckblick-sonntag.json", RUECKBLICK_FILE],
    ["tracker-dehnen-zweimal-die-woche.json", DEHNEN_FILE],
  ];
  for (const [validFile, pairFile] of pairs) {
    assert.deepEqual(read("valid", validFile).delivery, pair(pairFile).delivery, `${validFile} gegen ${pairFile}`);
  }
});

// ---------- 4. Fassung: ältere App bekommt nichts, was sie nicht liest (AC-13) ----------

async function onlyForVersion2(t: T, tool: string, input: Doc): Promise<void> {
  const pool = await migrated(t);
  const routes = routesOf(pool);
  const answer = JSON.parse((await call(await connect(t, pool, HENNING), tool, input)).text);
  assert.ok(answer.deliveryId, "nicht angenommen");
  assert.equal((await routes[CLAIM](claimRequest("1"))).status, 204, "Header 1 darf die /2-Lieferung nicht sehen");
  assert.equal((await stored(pool, answer.deliveryId)).state, "waiting");
  const res = await routes[CLAIM](claimRequest("1,2"));
  assert.equal(res.status, 200);
  assert.equal(((await res.json()) as { deliveryId: string }).deliveryId, answer.deliveryId);
}

test("testRhythmNurAnAppsMitFassung2: Header 1 bekommt Kraft nicht (bleibt waiting), 1,2 schon", async (t) => {
  await onlyForVersion2(t, "tracker_create", kraft().input);
});
test("testGoalNurAnAppsMitFassung2: Ziel-Stufe (challenge-goal-meditation-einueben.json) nur mit Header 2", async (t) => {
  await onlyForVersion2(t, "challenge_create", challengeInputFrom("challenge-goal-meditation-einueben.json"));
});
test("testStufenplanNurAnAppsMitFassung2: Stufenplan mit drei Stufen (challenge-dehnen-einfuehren.json) nur mit Header 2", async (t) => {
  await onlyForVersion2(t, "challenge_create", challengeInputFrom("challenge-dehnen-einfuehren.json"));
});
test("testEineImpulsStufeBleibtFassung1: challenge-week.json bleibt hhhaven.delivery/1 und geht an Header 1", async (t) => {
  const pool = await migrated(t);
  const routes = routesOf(pool);
  const answer = JSON.parse((await call(await connect(t, pool, HENNING), "challenge_create", challengeInputFrom("challenge-week.json"))).text);
  assert.equal((await storedDoc(pool, answer.deliveryId)).format, "hhhaven.delivery/1");
  const res = await routes[CLAIM](claimRequest("1"));
  assert.equal(res.status, 200, "Header 1 bekommt die Challenge mit einer Impuls-Stufe");
  assert.equal(((await res.json()) as { deliveryId: string }).deliveryId, answer.deliveryId);
});

// ----- #233, zweite rote Phase (AC-G45): jede Angabe der Wochenkarte einzeln gegen die ältere App -----

const WEEKLY: Doc = { unit: "week", times: 3 };
test("testRhythmAnSkalaNurAnAppsMitFassung2", async (t) => {
  const input = { ...pair("s6-schlaf-check.json").input, rhythm: WEEKLY };
  assert.equal(input.answer.type, "scale");
  await onlyForVersion2(t, "tracker_create", input);
});
test("testRhythmAnNotizNurAnAppsMitFassung2", async (t) => {
  const input = { ...pair("zusatz-s6-dankbarkeit.json").input, rhythm: WEEKLY };
  assert.equal(input.answer.type, "note");
  await onlyForVersion2(t, "tracker_create", input);
});
test("testFulfilledAtLeastNurAnAppsMitFassung2", async (t) => {
  const variant = (pair(DEHNEN_FILE).variants as Doc[]).find((v) => v.name === "erfuellt-atleast-4");
  assert.ok(variant, "Variante erfuellt-atleast-4 fehlt in " + DEHNEN_FILE);
  const input = applyChange(pair(DEHNEN_FILE).input, variant.change);
  assert.deepEqual(input.fulfilled, { rule: "atLeast", value: 4 });
  await onlyForVersion2(t, "tracker_create", input);
});

// ---------- 5. Ändern und Zurücknehmen (AC-14) ----------

const updateFields = (): Doc => kraft().update.input.fields;

test("testItemUpdateKraftDreiAufZweiMal: Revision 2, /2, rhythm.times 2, Prüfer ohne Fehler", async (t) => {
  const pool = await migrated(t);
  const client = await connect(t, pool, HENNING);
  const first = JSON.parse((await call(client, "tracker_create", kraft().input)).text);
  assert.ok(first.itemId, "Kraft nicht angenommen");
  const { text, isError } = await call(client, "item_update", { itemId: first.itemId, basedOnRevision: 1, why: "Zwei reichen.", fields: updateFields() });
  assert.equal(isError, false, text);
  const answer = JSON.parse(text);
  assert.equal(answer.revision, 2);
  const doc = await storedDoc(pool, answer.deliveryId);
  assert.equal(doc.format, "hhhaven.delivery/2");
  assert.equal(doc.items[0].revision, 2);
  assert.equal(doc.items[0].rhythm.times, 2);
  assert.deepEqual(validateDelivery(doc).errors, []);
});

test("testItemUpdateKraftMitFassung1BleibtWartend: Revision 2 geht nicht an eine App mit Header 1", async (t) => {
  const pool = await migrated(t);
  const routes = routesOf(pool);
  const client = await connect(t, pool, HENNING);
  const first = JSON.parse((await call(client, "tracker_create", kraft().input)).text);
  assert.ok(first.deliveryId, "Kraft nicht angenommen");
  assert.equal((await routes[CLAIM](claimRequest("1,2"))).status, 200, "App holt Revision 1");
  const updated = JSON.parse((await call(client, "item_update", { itemId: first.itemId, basedOnRevision: 1, why: "Zwei reichen.", fields: updateFields() })).text);
  assert.equal((await routes[CLAIM](claimRequest("1"))).status, 204, "Header 1 darf Revision 2 nicht sehen");
  assert.equal((await stored(pool, updated.deliveryId)).state, "waiting");
  const res = await routes[CLAIM](claimRequest("1,2"));
  assert.equal(res.status, 200);
  assert.equal(((await res.json()) as { deliveryId: string }).deliveryId, updated.deliveryId);
});

test("testItemWithdrawKraft: Rücknahme einer angenommenen Karte erzeugt kind withdrawal mit der itemId", async (t) => {
  const pool = await migrated(t);
  const client = await connect(t, pool, HENNING);
  const first = JSON.parse((await call(client, "tracker_create", kraft().input)).text);
  assert.ok(first.deliveryId, "Kraft nicht angenommen");
  assert.equal((await claimDelivery(pool, HENNING, randomUUID(), new Date(), BOTH))?.deliveryId, first.deliveryId);
  const { text, isError } = await call(client, "item_withdraw", { itemId: first.itemId, why: "Nicht mehr nötig." });
  assert.equal(isError, false, text);
  const doc = await storedDoc(pool, JSON.parse(text).deliveryId);
  assert.deepEqual(doc.items, [{ kind: "withdrawal", itemId: first.itemId }]);
  assert.deepEqual(validateDelivery(doc).errors, []);
});
