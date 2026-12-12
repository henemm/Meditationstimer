// S12 Wirkungsnachweis, Schnitt 1 (Issue #233, Teil von #229): Gewohnheiten S3, S6, S7, S8, Teil Dienst, TDD RED.
// Spec: DOCS/specs/features/feature-233-wirkung-gewohnheiten.md, AC-G1, AC-G6, AC-G7, AC-G19 bis AC-G23.
// Zweite rote Phase: AC-G1 (sechs neue Paare), AC-G17, AC-G19, AC-G20, AC-G27, AC-G33 bis AC-G35, AC-G41 bis AC-G44, AC-G53, package.
// Eingaben und erwartete Lieferungen der Ketten stammen aus den Paaren unter Contracts/deliveries/vertrag/ (nie von Hand gebaut).
// Die Ablehnungen bauen ihre Eingabe aus Beispielen unter Contracts/deliveries/valid/ (kein Paar nötig). Vorbild: karte-s9.test.ts.
import { test } from "node:test";
import assert from "node:assert/strict";
import { randomUUID } from "node:crypto";
import { join } from "node:path";
import type pg from "pg";
import { migrate } from "../src/migrate.ts";
import { appRoutes } from "../src/app-routes.ts";
import { claimDelivery, listDeliveries } from "../src/deliveries.ts";
import { freshPool } from "./db.ts";
import { call, connect, type Doc, type T } from "./mcp-client.ts";
import { applyChange, challengeInputFrom, chainOf, chainWithTracker, day, inputOfVariant, normalized, pair, trackerInputFrom, withStartDates } from "./kette.ts";

const migrations = join(import.meta.dirname, "..", "migrations");
const HENNING = "henning";
const CLAIM = "/app/deliveries/claim";
const BOTH = ["hhhaven.delivery/1", "hhhaven.delivery/2"];

const HANDY = "s3-handy-beim-essen-weg.json";
const SCHLAF = "s6-schlaf-check.json";
const ABENDRUECKBLICK = "zusatz-s6-abendrueckblick.json";
const DANKBARKEIT = "zusatz-s6-dankbarkeit.json";
const DEHNEN = "s7-dehnen-einfuehren.json";
const MEDITATION_S7 = "zusatz-s7-meditation-einueben.json";
const ABENDROUTINE = "zusatz-s7-abendroutine.json";
const MEDITATION_S8 = "s8-meditation-einueben.json";
const BEWEGUNG = "zusatz-s8-bewegung-am-tag.json";
const NOALC = "zusatz-s8-noalc.json";
// Paare der zweiten roten Phase (Bestand tracker_create, Ziel-Stufe auf einen von Claude gelieferten Tracker)
const BESTAND_ZAEHLER = "zusatz-s6-bestand-zaehler.json";
const BESTAND_JA_NEIN = "zusatz-s6-bestand-ja-nein.json";
const BESTAND_STUFEN = "zusatz-s6-bestand-stufen.json";
const BESTAND_BEWUSSTSEIN = "zusatz-s6-bestand-bewusstsein.json";
const BESTAND_VERMEIDEN = "zusatz-s6-bestand-vermeiden.json";
const TRACKER_CLAUDE = "zusatz-s8-tracker-claude.json";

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

/** Eingabe eines Paares mit echtem Startdatum statt Platzhalter. */
const inputOf = (file: string): Doc => withStartDates(pair(file).input);
async function createFrom(t: T, pool: pg.Pool, tool: string, input: Doc, account = HENNING): Promise<Doc> {
  const { text, isError } = await call(await connect(t, pool, account), tool, input);
  assert.equal(isError, false, text);
  return JSON.parse(text);
}
/** Eingabe einer benannten Variante eines Paares (Grundeingabe plus `change`), mit echtem Startdatum. */
function variantInput(file: string, name: string): Doc {
  return withStartDates(inputOfVariant(pair(file), name));
}

// ---------- 1. Ketten: Eingabe -> Dienst -> Lieferung (AC-G1); die Lieferprobe zuerst ----------

test("testKetteDehnenEinfuehrenInputErzeugtDelivery", async (t) => {
  await chainOf(t, "challenge_create", DEHNEN);
});
test("testKetteHandyBeimEssenWegInputErzeugtDelivery", async (t) => {
  await chainOf(t, "challenge_create", HANDY);
});
test("testKetteSchlafCheckInputErzeugtDelivery", async (t) => {
  await chainOf(t, "tracker_create", SCHLAF);
});
test("testKetteAbendrueckblickInputErzeugtDelivery", async (t) => {
  await chainOf(t, "challenge_create", ABENDRUECKBLICK);
});
test("testKetteDankbarkeitInputErzeugtDelivery", async (t) => {
  await chainOf(t, "tracker_create", DANKBARKEIT);
});
test("testKetteMeditationEinuebenS7InputErzeugtDelivery", async (t) => {
  await chainOf(t, "challenge_create", MEDITATION_S7);
});
test("testKetteAbendroutineInputErzeugtDelivery", async (t) => {
  await chainOf(t, "challenge_create", ABENDROUTINE);
});
test("testKetteMeditationEinuebenS8InputErzeugtDelivery", async (t) => {
  await chainOf(t, "challenge_create", MEDITATION_S8);
});
test("testKetteBewegungAmTagInputErzeugtDelivery", async (t) => {
  await chainOf(t, "challenge_create", BEWEGUNG);
});
test("testKetteNoalcInputErzeugtDelivery", async (t) => {
  await chainOf(t, "challenge_create", NOALC); // rot bis E4: builtin.noalc ohne Prüfkontext
});

// Zweite rote Phase: die sechs neuen Paare. Die zweite Lieferprobe (AC-G53) zuerst: Ziel-Stufe auf einen von Claude gelieferten Tracker.
test("testKetteZielStufeAufClaudeTrackerInputErzeugtDelivery", async (t) => {
  // Aufruf 1 tracker_create (Paar Ja/Nein), Aufruf 2 challenge_create mit der zurückgegebenen itemId statt der Datei-Kennung (AC-G34)
  const { tracker, challenge } = await chainWithTracker(t, BESTAND_JA_NEIN, TRACKER_CLAUDE);
  assert.equal(tracker.items[0].kind, "tracker");
  assert.equal(challenge.items[0].kind, "challenge");
  assert.equal(challenge.items[0].stages[0].content.goal.trackerId, tracker.items[0].itemId, "die Ziel-Stufe zeigt auf den gelieferten Tracker");
});
test("testKetteBestandZaehlerInputErzeugtDelivery", async (t) => {
  await chainOf(t, "tracker_create", BESTAND_ZAEHLER);
});
test("testKetteBestandJaNeinInputErzeugtDelivery", async (t) => {
  await chainOf(t, "tracker_create", BESTAND_JA_NEIN);
});
test("testKetteBestandStufenInputErzeugtDelivery", async (t) => {
  await chainOf(t, "tracker_create", BESTAND_STUFEN);
});
test("testKetteBestandBewusstseinInputErzeugtDelivery", async (t) => {
  await chainOf(t, "tracker_create", BESTAND_BEWUSSTSEIN);
});
test("testKetteBestandVermeidenInputErzeugtDelivery", async (t) => {
  await chainOf(t, "tracker_create", BESTAND_VERMEIDEN);
});

// ---------- 2. Varianten: jede Variante wird angenommen und ergibt ihr delivery ----------

async function variantsGiveDelivery(t: T, tool: string, file: string, names: string[]): Promise<void> {
  const pool = await migrated(t);
  const probe = pair(file);
  const variants = probe.variants as Doc[] | undefined;
  assert.ok(Array.isArray(variants) && variants.length > 0, `${file}: keine variants`);
  assert.deepEqual(variants.map((v) => v.name).sort(), [...names].sort(), `${file}: Namen der Varianten`);
  let n = 0;
  for (const v of variants) {
    const account = `variante-${n++}`;
    const answer = await createFrom(t, pool, tool, withStartDates(inputOfVariant(probe, v.name as string)), account);
    assert.deepEqual(normalized(await storedDoc(pool, answer.deliveryId, account)), normalized(v.delivery), `${file} / ${v.name}`);
  }
}

test("testKetteVariantenErzeugenDeliveryHandyBeimEssenWeg", async (t) => {
  await variantsGiveDelivery(t, "challenge_create", HANDY, ["moment-evening", "symbol", "titel-andere", "beschreibung-andere", "impuls-text-andere", "nachfrage"]); // AC-G27, AC-G29
});
test("testKetteVariantenErzeugenDeliverySchlafCheck", async (t) => {
  await variantsGiveDelivery(t, "tracker_create", SCHLAF, ["note-false", "text-andere", "name-andere", "symbol-andere", "art-notiz"]); // AC-G27, AC-G28, AC-G10
});
test("testKetteVariantenErzeugenDeliveryDehnenEinfuehren", async (t) => {
  await variantsGiveDelivery(t, "challenge_create", DEHNEN, ["stufen-zwei", "stufen-sechs"]);
});
test("testKetteVariantenErzeugenDeliveryMeditationEinuebenS8", async (t) => {
  await variantsGiveDelivery(t, "challenge_create", MEDITATION_S8, ["minutes-andere", "stufen-gemischt"]);
});
test("testKetteVariantenErzeugenDeliveryBewegungAmTag", async (t) => {
  await variantsGiveDelivery(t, "challenge_create", BEWEGUNG, ["minutes-andere"]);
});
test("testKetteVariantenErzeugenDeliveryNoalc", async (t) => {
  await variantsGiveDelivery(t, "challenge_create", NOALC, ["quelle-meditation"]);
});
// Zweite rote Phase
test("testKetteVariantenErzeugenDeliveryAbendrueckblick", async (t) => {
  await variantsGiveDelivery(t, "challenge_create", ABENDRUECKBLICK, ["kind-impulse"]); // AC-G33: Vergleich mit variant.delivery
});
test("testKetteVariantenErzeugenDeliveryBestandZaehler", async (t) => {
  await variantsGiveDelivery(t, "tracker_create", BESTAND_ZAEHLER, ["ziel-andere"]);
});
test("testKetteVariantenErzeugenDeliveryBestandStufen", async (t) => {
  await variantsGiveDelivery(t, "tracker_create", BESTAND_STUFEN, ["stufen-vier", "typ-saboteur", "mit-joker", "tagesstart-vier",
    "stufe-umbenannt", "mit-joker-mittlere-erfolg", "mit-joker-mittlere-bricht", "mit-joker-vorrat-eins", "stufen-icon-anders", "joker-alle-14-tage"]);
});
/** Alle Angaben eines Werts als „Pfad = Wert“, Listen mit Index. */
function leaves(value: unknown, path = ""): string[] {
  if (value === null || typeof value !== "object") return [`${path} = ${JSON.stringify(value)}`];
  return Object.entries(value).flatMap(([k, v]) => leaves(v, path === "" ? k : `${path}.${k}`));
}
// #229 Runde 3 (AC-5): Verhalten: Die vier Wirkungs-Varianten unterscheiden sich in der Lieferung von ihrer Basis in genau der einen Angabe.
test("testVariantenUnterscheidenSichVonIhrerBasisInEinerAngabe", () => {
  const probe = pair(BESTAND_STUFEN);
  const expected: [string, string | undefined, string][] = [
    ["stufe-umbenannt", undefined, "levels.1.name"],
    ["mit-joker-mittlere-erfolg", "mit-joker", "levels.1.effect"],
    ["mit-joker-mittlere-bricht", "mit-joker", "levels.1.effect"],
    ["mit-joker-vorrat-eins", "mit-joker", "joker.maxOnHand"],
  ];
  const variant = (name: string): Doc => {
    const found = (probe.variants as Doc[]).find((v) => v.name === name);
    assert.ok(found, `Variante ${name} fehlt in ${BESTAND_STUFEN}`);
    return found;
  };
  for (const [name, base, path] of expected) {
    assert.equal(variant(name).base, base, `${name}: base`);
    const mine = leaves(normalized(variant(name).delivery).items[0]);
    const other = leaves(normalized(base === undefined ? probe.delivery : variant(base).delivery).items[0]);
    const changed = [...mine.filter((l) => !other.includes(l)), ...other.filter((l) => !mine.includes(l))].map((l) => l.split(" = ")[0]);
    assert.deepEqual(changed, [path, path], `${name}: abweichende Angaben`);
  }
});
test("testKetteVariantenErzeugenDeliveryBestandBewusstsein", async (t) => {
  await variantsGiveDelivery(t, "tracker_create", BESTAND_BEWUSSTSEIN, ["name-andere", "modus-vermeiden"]);
});
test("testKetteVariantenErzeugenDeliveryZielStufeAufClaudeTracker", async (t) => {
  await variantsGiveDelivery(t, "challenge_create", TRACKER_CLAUDE, ["quelle-noalc"]); // builtin.noalc braucht keinen gelieferten Tracker
});

// ---------- 3. Ändern (AC-G22): item_update mit update.input ergibt update.delivery, Revision 2 ----------

async function updateGivesDelivery(t: T, tool: string, file: string): Promise<void> {
  const pool = await migrated(t);
  const probe = pair(file);
  assert.ok(probe.update, `${file}: kein update`);
  const client = await connect(t, pool, HENNING);
  const first = JSON.parse((await call(client, tool, withStartDates(probe.input))).text);
  assert.ok(first.itemId, "Grundfassung nicht angenommen");
  const { text, isError } = await call(client, "item_update", { itemId: first.itemId, ...withStartDates(probe.update.input) });
  assert.equal(isError, false, text);
  const answer = JSON.parse(text);
  assert.equal(answer.revision, 2);
  const doc = await storedDoc(pool, answer.deliveryId);
  assert.equal(doc.items[0].revision, 2);
  assert.deepEqual(normalized(doc), normalized(probe.update.delivery));
}

test("testUpdateKarteSchlafCheck", async (t) => {
  await updateGivesDelivery(t, "tracker_create", SCHLAF);
});
test("testUpdateStufenplanDehnen", async (t) => {
  await updateGivesDelivery(t, "challenge_create", DEHNEN); // Update mit startDate „+1“ wird angenommen
});
test("testUpdateZielStufeMeditation", async (t) => {
  await updateGivesDelivery(t, "challenge_create", MEDITATION_S8);
});
test("testUpdateKarteHandyBeimEssenWeg", async (t) => {
  await updateGivesDelivery(t, "challenge_create", HANDY); // AC-G41: S3 mit startDate „+1“ in fields, neuer Titel, Revision 2
});

// ---------- 4. Zurücknehmen (AC-G23): item_withdraw einer abgeholten Lieferung ergibt withdraw.delivery ----------

async function withdrawGivesDelivery(t: T, tool: string, file: string): Promise<void> {
  const pool = await migrated(t);
  const probe = pair(file);
  assert.ok(probe.withdraw, `${file}: kein withdraw`);
  const client = await connect(t, pool, HENNING);
  const first = await createFrom(t, pool, tool, withStartDates(probe.input));
  assert.equal((await claimDelivery(pool, HENNING, randomUUID(), new Date(), BOTH))?.deliveryId, first.deliveryId, "App holt die Lieferung ab");
  const { text, isError } = await call(client, "item_withdraw", { itemId: first.itemId, ...probe.withdraw.input });
  assert.equal(isError, false, text);
  const doc = await storedDoc(pool, JSON.parse(text).deliveryId);
  assert.equal(doc.format, "hhhaven.delivery/1");
  assert.equal(doc.items[0].kind, "withdrawal");
  assert.deepEqual(normalized(doc), normalized(probe.withdraw.delivery));
}

test("testWithdrawKarteSchlafCheck", async (t) => {
  await withdrawGivesDelivery(t, "tracker_create", SCHLAF);
});
test("testWithdrawStufenplanDehnen", async (t) => {
  await withdrawGivesDelivery(t, "challenge_create", DEHNEN);
});
test("testWithdrawZielStufeMeditation", async (t) => {
  await withdrawGivesDelivery(t, "challenge_create", MEDITATION_S8);
});
test("testWithdrawKarteHandyBeimEssenWeg", async (t) => {
  await withdrawGivesDelivery(t, "challenge_create", HANDY); // AC-G41
});

// ---------- 5. Ablehnungen (AC-G19, AC-G6, AC-G7): Feldpfad, Grund, Ausweg, nichts gespeichert ----------

const LEVELS = [{ name: "Steady", icon: "💧", effect: "success" }, { name: "Easy", icon: "⚡", effect: "needsGrace" }, { name: "Wild", icon: "💥", effect: "breaksStreak" }];
const OWN = "own.0a1b2c3d-4e5f-4a6b-8c7d-9e0f1a2b3c4d";
/** Karte mit Skala und Notiz (Schlaf-Check aus valid/). */
const card = (over: Doc = {}): Doc => ({ ...trackerInputFrom("tracker-schlaf-check.json"), ...over });
/** Challenge mit Ziel-Stufe Meditation (aus valid/). */
const goalChallenge = (over: Doc = {}): Doc => ({ ...challengeInputFrom("challenge-goal-meditation-einueben.json"), ...over });
const goalStage = (days: number, goal: Doc, extra: Doc = {}): Doc => ({ days, content: { type: "goal", goal, ...extra } });
const MED = { type: "meditation", minutes: 10 };

/** Lehnt der Dienst ab: isError, genau der Feldpfad (JSON-Pointer) am Zeilenanfang, „Ausweg“, nichts gespeichert. */
async function refused(t: T, tool: string, input: Doc, path: string): Promise<void> {
  const pool = await migrated(t);
  const { text, isError } = await call(await connect(t, pool, HENNING), tool, input);
  assert.equal(isError, true, text);
  assert.ok(text.split("\n").some((line) => line.startsWith(`${path} (`)), `Feldpfad ${path} erwartet, Antwort: ${text}`);
  assert.match(text, /Ausweg/);
  assert.equal(await count(pool), 0, "nichts gespeichert");
}

test("testAnswerTypeCheckWirdAbgelehnt", async (t) => {
  await refused(t, "tracker_create", card({ answer: { type: "check" } }), "/items/0/answer/type");
});
test("testAnswerTypeCountWirdAbgelehnt", async (t) => {
  await refused(t, "tracker_create", card({ answer: { type: "count" } }), "/items/0/answer/type");
});
test("testAnswerTypeLevelsWirdAbgelehnt", async (t) => {
  await refused(t, "tracker_create", card({ answer: { type: "levels" } }), "/items/0/answer/type");
});
test("testAnswerMinNullWirdAbgelehnt", async (t) => {
  await refused(t, "tracker_create", card({ answer: { type: "scale", min: 0, note: true } }), "/items/0/answer/min");
});
test("testAnswerMinZweiWirdAbgelehnt", async (t) => {
  await refused(t, "tracker_create", card({ answer: { type: "scale", min: 2, note: true } }), "/items/0/answer/min");
});
const weekly = { rhythm: { unit: "week", times: 3 } };
test("testFulfilledValueNullWirdAbgelehnt", async (t) => {
  await refused(t, "tracker_create", card({ ...weekly, fulfilled: { rule: "atLeast", value: 0 } }), "/items/0/fulfilled/value");
});
test("testFulfilledValueSechsWirdAbgelehnt", async (t) => {
  await refused(t, "tracker_create", card({ ...weekly, fulfilled: { rule: "atLeast", value: 6 } }), "/items/0/fulfilled/value");
});
test("testAtMostAnTaeglicherKarteWirdAbgelehnt", async (t) => {
  await refused(t, "tracker_create", card({ fulfilled: { rule: "atMost", value: 3 } }), "/items/0/fulfilled/rule");
});
test("testSaboteurMitSkalaWirdAbgelehnt", async (t) => {
  await refused(t, "tracker_create", card({ type: "saboteur" }), "/items/0/type"); // rot bis E1
});
test("testSaboteurMitNotizWirdAbgelehnt", async (t) => {
  await refused(t, "tracker_create", card({ type: "saboteur", answer: { type: "note" } }), "/items/0/answer/type");
});
test("testAnswerMitLevelsWirdAbgelehnt", async (t) => {
  await refused(t, "tracker_create", card({ levels: LEVELS }), "/items/0/levels");
});
test("testAnswerMitDailyGoalWirdAbgelehnt", async (t) => {
  await refused(t, "tracker_create", card({ dailyGoal: 6 }), "/items/0/dailyGoal");
});
test("testAnswerMitJokerWirdAbgelehnt", async (t) => {
  await refused(t, "tracker_create", card({ joker: { earnEveryDays: 7, maxOnHand: 3 } }), "/items/0/joker");
});
test("testAnswerMitDayStartHourWirdAbgelehnt", async (t) => {
  await refused(t, "tracker_create", card({ dayStartHour: 4 }), "/items/0/dayStartHour");
});
test("testMomentAnZielStufeWirdAbgelehnt", async (t) => {
  await refused(t, "challenge_create", goalChallenge({ stages: [goalStage(7, MED, { moment: "day" })] }), "/items/0/stages/0/content/moment");
});
test("testNullStufenWerdenAbgelehnt", async (t) => {
  await refused(t, "challenge_create", goalChallenge({ stages: [] }), "/items/0/stages");
});
test("testStufeUeberNeunzigTageWirdAbgelehnt", async (t) => {
  await refused(t, "challenge_create", goalChallenge({ stages: [goalStage(91, MED)] }), "/items/0/stages/0/days");
});
test("testGesamtdauerUeberNeunzigTageWirdAbgelehnt", async (t) => {
  await refused(t, "challenge_create", goalChallenge({ stages: [goalStage(50, MED), goalStage(41, MED)] }), "/items/0");
});
test("testUpdateOhneStartdatumWirdAbgelehnt", async (t) => {
  const pool = await migrated(t);
  const client = await connect(t, pool, HENNING);
  const first = JSON.parse((await call(client, "challenge_create", goalChallenge())).text);
  assert.ok(first.itemId, "Challenge nicht angenommen");
  const { startDate: _s, why: _w, ...fields } = goalChallenge({ title: "Meditation neu" });
  const { text, isError } = await call(client, "item_update", { itemId: first.itemId, basedOnRevision: 1, why: "Neuer Titel.", fields });
  assert.equal(isError, true, text);
  assert.ok(text.split("\n").some((line) => line.startsWith("/items/0/startDate (")), `Feldpfad /items/0/startDate erwartet, Antwort: ${text}`);
  assert.match(text, /Ausweg/);
  assert.equal(await count(pool), 1, "keine zweite Lieferung gespeichert");
});
test("testUnbekannterTrackerBleibtAbgelehnt", async (t) => {
  await refused(t, "challenge_create", goalChallenge({ stages: [goalStage(7, { type: "tracker", trackerId: OWN })] }), "/items/0/stages/0/content/goal/trackerId");
});
test("testImpulsesAnTrackerCreateWirdAbgelehnt", async (t) => {
  await refused(t, "tracker_create", card({ impulses: [{ text: "Tag 1: Trink ein Glas Wasser.", moment: "day" }] }), "/items/0/impulses");
});

// ----- Zweite rote Phase: weitere Ablehnungen (AC-G19, AC-G34, AC-G35, AC-G42) -----

test("testZielStufeAufUnbekanntenClaudeTrackerWirdAbgelehnt", async (t) => {
  // Eingabe des Paares unverändert: Die Datei-Kennung des Trackers wurde in diesem Konto nie geliefert.
  const input = inputOf(TRACKER_CLAUDE);
  assert.match(String(input.stages[0].content.goal.trackerId), /^claude\./, "das Paar zeigt auf einen Claude-Tracker");
  await refused(t, "challenge_create", input, "/items/0/stages/0/content/goal/trackerId");
});
test("testWhyLeerWirdAbgelehnt", async (t) => {
  await refused(t, "challenge_create", { ...inputOf(HANDY), why: "   " }, "/why");
  await refused(t, "tracker_create", { ...inputOf(SCHLAF), why: "   " }, "/why");
});
test("testWhyUeberDreihundertZeichenWirdAbgelehnt", async (t) => {
  await refused(t, "challenge_create", { ...inputOf(HANDY), why: "x".repeat(301) }, "/why");
  await refused(t, "tracker_create", { ...inputOf(SCHLAF), why: "x".repeat(301) }, "/why");
});
test("testStartdatumZuFruehWirdAbgelehnt", async (t) => {
  await refused(t, "challenge_create", { ...inputOf(DEHNEN), startDate: day(-2) }, "/items/0/startDate"); // Fenster: ab einem Tag vor createdAt
});
test("testStartdatumZuSpaetWirdAbgelehnt", async (t) => {
  await refused(t, "challenge_create", { ...inputOf(DEHNEN), startDate: day(31) }, "/items/0/startDate"); // Fenster: bis 30 Tage nach createdAt
});
test("testTypPasstNichtZumModusWirdAbgelehnt", async (t) => {
  await refused(t, "tracker_create", { ...inputOf(BESTAND_JA_NEIN), type: "saboteur" }, "/items/0/mode"); // nur der Typ geändert
});
test("testDailyGoalNullWirdAbgelehnt", async (t) => {
  await refused(t, "tracker_create", { ...inputOf(BESTAND_ZAEHLER), dailyGoal: 0 }, "/items/0/dailyGoal");
});
test("testDailyGoalEinhunderteinsWirdAbgelehnt", async (t) => {
  await refused(t, "tracker_create", { ...inputOf(BESTAND_ZAEHLER), dailyGoal: 101 }, "/items/0/dailyGoal");
});
test("testLevelsEinsWirdAbgelehnt", async (t) => {
  const input = inputOf(BESTAND_STUFEN);
  await refused(t, "tracker_create", { ...input, levels: [input.levels[0]] }, "/items/0/levels");
});
test("testLevelsSechsWirdAbgelehnt", async (t) => {
  const input = inputOf(BESTAND_STUFEN);
  assert.equal(input.levels.length, 3, "das Paar trägt drei Stufen");
  const more = (input.levels as Doc[]).map((level, i) => ({ ...level, name: `Zusatz ${i + 1}` }));
  await refused(t, "tracker_create", { ...input, levels: [...input.levels, ...more] }, "/items/0/levels");
});
/** Variante `mit-joker` des Stufen-Paares mit einem geänderten Joker-Wert. */
const withJoker = (over: Doc): Doc => {
  const input = variantInput(BESTAND_STUFEN, "mit-joker");
  return { ...input, joker: { ...input.joker, ...over } };
};
test("testJokerEarnEveryDaysNullWirdAbgelehnt", async (t) => {
  await refused(t, "tracker_create", withJoker({ earnEveryDays: 0 }), "/items/0/joker/earnEveryDays");
});
test("testJokerEarnEveryDaysEinunddreissigWirdAbgelehnt", async (t) => {
  await refused(t, "tracker_create", withJoker({ earnEveryDays: 31 }), "/items/0/joker/earnEveryDays");
});
test("testJokerMaxOnHandNullWirdAbgelehnt", async (t) => {
  await refused(t, "tracker_create", withJoker({ maxOnHand: 0 }), "/items/0/joker/maxOnHand");
});
test("testJokerMaxOnHandElfWirdAbgelehnt", async (t) => {
  await refused(t, "tracker_create", withJoker({ maxOnHand: 11 }), "/items/0/joker/maxOnHand");
});
test("testDayStartHourMinusEinsWirdAbgelehnt", async (t) => {
  await refused(t, "tracker_create", { ...variantInput(BESTAND_STUFEN, "tagesstart-vier"), dayStartHour: -1 }, "/items/0/dayStartHour");
});
test("testDayStartHourVierundzwanzigWirdAbgelehnt", async (t) => {
  await refused(t, "tracker_create", { ...variantInput(BESTAND_STUFEN, "tagesstart-vier"), dayStartHour: 24 }, "/items/0/dayStartHour");
});
test("testFulfilledOhneAnswerWirdAbgelehnt", async (t) => {
  // Schlaf-Check ohne Antwort und ohne Frage, als einfache Ja/Nein-Gewohnheit: fulfilled hat dann nichts, woran es wirken könnte.
  const { answer: _a, text: _t, ...rest } = inputOf(SCHLAF);
  assert.ok(rest.fulfilled, "das Paar trägt fulfilled");
  await refused(t, "tracker_create", { ...rest, mode: "yesNo" }, "/items/0/fulfilled");
});

// ---------- 6. Fassung (AC-G20): /2 je Angabe, ältere App (Header 1) bekommt nichts, was sie nicht liest ----------

test("testFassungNotizIstZwei", async (t) => {
  const pool = await migrated(t);
  const answer = await createFrom(t, pool, "tracker_create", inputOf(DANKBARKEIT));
  const doc = await storedDoc(pool, answer.deliveryId);
  assert.equal(doc.format, "hhhaven.delivery/2");
  assert.equal(doc.items[0].answer.type, "note");
});
test("testFassungKindQuestionIstZwei", async (t) => {
  const pool = await migrated(t);
  const answer = await createFrom(t, pool, "challenge_create", inputOf(ABENDRUECKBLICK));
  const doc = await storedDoc(pool, answer.deliveryId);
  assert.equal(doc.format, "hhhaven.delivery/2");
  assert.equal(doc.items[0].stages[0].content.impulses[0].kind, "question");
});
test("testFassungKindImpulseIstZwei", async (t) => {
  const pool = await migrated(t);
  const probe = pair(ABENDRUECKBLICK);
  const variant = (probe.variants as Doc[] | undefined)?.find((v) => v.name === "kind-impulse");
  assert.ok(variant, `Variante kind-impulse fehlt in ${ABENDRUECKBLICK}`);
  const answer = await createFrom(t, pool, "challenge_create", withStartDates(applyChange(probe.input, variant.change)));
  const doc = await storedDoc(pool, answer.deliveryId);
  assert.equal(doc.format, "hhhaven.delivery/2");
  assert.equal(doc.items[0].stages[0].content.impulses[0].kind, "impulse");
});

/** Fassung 2: Header 1 sieht die Lieferung nicht (bleibt waiting), Header 1,2 holt sie. */
async function onlyForVersion2(t: T, tool: string, input: Doc): Promise<void> {
  const pool = await migrated(t);
  const routes = routesOf(pool);
  const answer = await createFrom(t, pool, tool, input);
  assert.equal((await storedDoc(pool, answer.deliveryId)).format, "hhhaven.delivery/2");
  assert.equal((await routes[CLAIM](claimRequest("1"))).status, 204, "Header 1 darf die /2-Lieferung nicht sehen");
  assert.equal((await stored(pool, answer.deliveryId)).state, "waiting");
  const res = await routes[CLAIM](claimRequest("1,2"));
  assert.equal(res.status, 200);
  assert.equal(((await res.json()) as { deliveryId: string }).deliveryId, answer.deliveryId);
}

test("testFassungStufenplanS7IstZweiUndWartetBeiAlterApp", async (t) => {
  await onlyForVersion2(t, "challenge_create", inputOf(DEHNEN));
});
test("testFassungZielStufeS8IstZweiUndWartetBeiAlterApp", async (t) => {
  await onlyForVersion2(t, "challenge_create", inputOf(MEDITATION_S8));
});

// ----- Zweite rote Phase: ältere App je Angabe (AC-G20, AC-G41 bis AC-G44) -----

/** Fassung 1: Die Lieferung ist hhhaven.delivery/1 und eine App mit Header 1 bekommt sie (nicht waiting). */
async function arrivesAtOldApp(t: T, tool: string, input: Doc): Promise<void> {
  const pool = await migrated(t);
  const routes = routesOf(pool);
  const answer = await createFrom(t, pool, tool, input);
  assert.equal((await storedDoc(pool, answer.deliveryId)).format, "hhhaven.delivery/1");
  const res = await routes[CLAIM](claimRequest("1"));
  assert.equal(res.status, 200, "Header 1 bekommt die /1-Lieferung");
  assert.equal(((await res.json()) as { deliveryId: string }).deliveryId, answer.deliveryId);
  assert.notEqual((await stored(pool, answer.deliveryId)).state, "waiting");
}

test("testFassungAnswerTypeNoteWartetBeiAlterApp", async (t) => {
  await onlyForVersion2(t, "tracker_create", inputOf(DANKBARKEIT)); // answer.type note
});
test("testFassungKindQuestionWartetBeiAlterApp", async (t) => {
  await onlyForVersion2(t, "challenge_create", inputOf(ABENDRUECKBLICK)); // Impuls mit moment und kind
});
test("testFassungKindImpulseWartetBeiAlterApp", async (t) => {
  await onlyForVersion2(t, "challenge_create", variantInput(ABENDRUECKBLICK, "kind-impulse"));
});
test("testFassungAnswerWartetBeiAlterApp", async (t) => {
  // answer ist der Auslöser, note nicht: Grundfassung (note true, mit fulfilled) und Variante note-false warten beide.
  await onlyForVersion2(t, "tracker_create", inputOf(SCHLAF));
  await onlyForVersion2(t, "tracker_create", variantInput(SCHLAF, "note-false"));
});
test("testFassungHandyBeimEssenWegIstEinsUndKommtBeiAlterAppAn", async (t) => {
  // S3: Impulse mit moment ohne kind lösen kein /2 aus (AC-G41); das gilt für die Grundfassung und für jede Variante.
  await arrivesAtOldApp(t, "challenge_create", inputOf(HANDY));
  const pool = await migrated(t);
  let n = 0;
  for (const name of ["moment-evening", "symbol", "titel-andere", "beschreibung-andere", "impuls-text-andere", "nachfrage"]) {
    const account = `fassung-${n++}`;
    const answer = await createFrom(t, pool, "challenge_create", variantInput(HANDY, name), account);
    assert.equal((await storedDoc(pool, answer.deliveryId, account)).format, "hhhaven.delivery/1", `Variante ${name}`);
  }
  await arrivesAtOldApp(t, "challenge_create", variantInput(HANDY, "nachfrage"));
});
test("testFassungBestandJaNeinKommtBeiAlterAppAn", async (t) => {
  await arrivesAtOldApp(t, "tracker_create", inputOf(BESTAND_JA_NEIN)); // Tracker ohne answer bleibt /1 (Gegenprobe zu testFassungAnswerWartetBeiAlterApp)
});
test("testFassungMeditationEinuebenS7WartetBeiAlterApp", async (t) => {
  await onlyForVersion2(t, "challenge_create", inputOf(MEDITATION_S7));
});
test("testFassungAbendroutineWartetBeiAlterApp", async (t) => {
  await onlyForVersion2(t, "challenge_create", inputOf(ABENDROUTINE));
});
test("testFassungStufenSechsWartetBeiAlterApp", async (t) => {
  await onlyForVersion2(t, "challenge_create", variantInput(DEHNEN, "stufen-sechs"));
});
test("testFassungBewegungAmTagWartetBeiAlterApp", async (t) => {
  await onlyForVersion2(t, "challenge_create", inputOf(BEWEGUNG));
});
test("testFassungNoalcWartetBeiAlterApp", async (t) => {
  await onlyForVersion2(t, "challenge_create", inputOf(NOALC));
});

// ---------- 7. Paket (Tabelle „Angabe → Wirkungstest“, Zeile package) ----------

test("testPackageNimmtTrackerUndChallengeZusammenZurueck", async (t) => {
  const pool = await migrated(t);
  const PAKET = "Abendpaket";
  const tracker = await createFrom(t, pool, "tracker_create", { ...inputOf(SCHLAF), package: PAKET });
  const challenge = await createFrom(t, pool, "challenge_create", { ...inputOf(HANDY), package: PAKET });
  for (const answer of [tracker, challenge]) {
    assert.deepEqual((await storedDoc(pool, answer.deliveryId)).package, { packageId: "claude.abendpaket", name: PAKET }, "beide Lieferungen tragen dasselbe Paket");
  }
  const claimed: (string | undefined)[] = [];
  for (let i = 0; i < 2; i++) claimed.push((await claimDelivery(pool, HENNING, randomUUID(), new Date(), BOTH))?.deliveryId);
  assert.deepEqual([...claimed].sort(), [tracker.deliveryId, challenge.deliveryId].sort(), "die App holt beide Lieferungen ab");
  const { text, isError } = await call(await connect(t, pool, HENNING), "item_withdraw", { package: PAKET, why: "Das Abendpaket wird nicht mehr gebraucht." });
  assert.equal(isError, false, text);
  const doc = await storedDoc(pool, JSON.parse(text).deliveryId);
  assert.equal(doc.format, "hhhaven.delivery/1");
  assert.deepEqual(doc.items, [{ kind: "withdrawal", packageId: "claude.abendpaket" }], "ein Aufruf nimmt Tracker und Challenge gemeinsam zurück");
  assert.equal(await count(pool), 3, "genau eine Rücknahme-Lieferung für beide");
});
