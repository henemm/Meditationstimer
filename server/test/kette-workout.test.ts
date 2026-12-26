// S12 Schnitt 2, Wirkungsnachweis Workout (Issue #234), Teil Dienst.
// Spec: DOCS/specs/fast/feat-234-wirkungsnachweis-workout.md, Abschnitt 2 (AC-3/D2 Kette, AC-5/D5 Fassung je Angabe).
// Eingaben und erwartete Lieferungen stammen aus den Paaren unter Contracts/deliveries/vertrag/ (nie von Hand gebaut).
// Muster: karte-s9.test.ts. kette.ts bleibt unverändert (Schnitt 1 #233); fehlende Helfer stehen hier lokal.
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
import { applyChange, chainOf, deep, normalized, pair } from "./kette.ts";

const migrations = join(import.meta.dirname, "..", "migrations");
const HENNING = "henning";
const CLAIM = "/app/deliveries/claim";
const BOTH = ["hhhaven.delivery/1", "hhhaven.delivery/2"];
const V1 = "hhhaven.delivery/1";
const V2 = "hhhaven.delivery/2";
const TOOL = "program_create";

const TABATA_FILE = "zusatz-s1-tabata-klassisch.json";
const KRAFT_FILE = "s1-kraft-zu-hause.json";
const PHYSIO_FILE = "zusatz-s1-physio-ruecken.json";
const HUEFTE_FILE = "zusatz-s1-huefte-oeffnen.json";
const tabata = (): Doc => pair(TABATA_FILE);

async function migrated(t: T): Promise<pg.Pool> {
  const pool = await freshPool(t);
  await migrate(pool, migrations);
  return pool;
}
async function stored(pool: pg.Pool, deliveryId: string, account = HENNING): Promise<Doc> {
  const rows = await listDeliveries(pool, account, { deliveryId });
  assert.equal(rows.length, 1, "Lieferung nicht gespeichert");
  return rows[0] as unknown as Doc;
}
const storedDoc = async (pool: pg.Pool, deliveryId: string, account = HENNING): Promise<Doc> => (await stored(pool, deliveryId, account)).delivery as Doc;
function claimRequest(formats: string): Request {
  const headers: Record<string, string> = { "X-Test-Account": HENNING, "X-Device": randomUUID(), "Content-Type": "application/json", "X-Delivery-Formats": formats };
  return new Request(`http://localhost${CLAIM}`, { method: "POST", headers, body: "{}" });
}
const routesOf = (pool: pg.Pool) => appRoutes({ pool, appAccount: async (req) => req.headers.get("X-Test-Account") ?? undefined });
async function accepted(t: T, pool: pg.Pool, tool: string, input: Doc, account = HENNING): Promise<Doc> {
  const { text, isError } = await call(await connect(t, pool, account), tool, input);
  assert.equal(isError, false, text);
  return JSON.parse(text);
}
function variantsOf(file: string): Doc[] {
  const variants = pair(file).variants as Doc[] | undefined;
  assert.ok(Array.isArray(variants) && variants.length > 0, `${file}: keine variants`);
  return variants;
}

// ---------- 1. Kette: Eingabe -> Dienst -> Lieferung, je Paar (AC-3/D2) ----------

test("testKetteTabataInputErzeugtDelivery", async (t) => {
  await chainOf(t, TOOL, TABATA_FILE);
});
test("testKetteKraftZuHauseInputErzeugtDelivery", async (t) => {
  await chainOf(t, TOOL, KRAFT_FILE);
});
test("testKettePhysioRueckenInputErzeugtDelivery", async (t) => {
  await chainOf(t, TOOL, PHYSIO_FILE);
});
test("testKetteHuefteOeffnenInputErzeugtDelivery", async (t) => {
  await chainOf(t, TOOL, HUEFTE_FILE);
});

// #341 AC-1: einseitige Übungen ohne Seite im Namen, ein Schritt mit bothSides.
test("testKetteSeitenwechselInputErzeugtDelivery", async (t) => {
  await chainOf(t, TOOL, "zusatz-s1-seitenwechsel.json");
});
// #341 AC-14: die alten Kennungen der Paare bleiben lieferbar, änderbar und lesbar.
test("testAlteSeitenKennungenBleibenGueltig", async (t) => {
  const pool = await migrated(t);
  const client = await connect(t, pool, HENNING);
  const ids = ["builtin.seitliche-planke-links", "builtin.seitliche-planke-rechts"];
  const steps = ids.map((exerciseId) => ({ exerciseId, workSeconds: 30, restSeconds: 10 }));
  const { text, isError } = await call(client, TOOL, { name: "Planke alt", symbol: "💪", rounds: 1, steps, why: "Bestand" });
  assert.equal(isError, false, text);
  const doc = await storedDoc(pool, JSON.parse(text).deliveryId);
  assert.deepEqual((doc.items as Doc[])[0].steps, steps);
  for (const id of ids) assert.equal(JSON.parse((await call(client, "show", { id })).text).item.id, id);
});

// #341 AC-14: auch item_update nimmt ein Programm mit alten Kennungen an.
test("testAlteSeitenKennungenLassenSichAktualisieren", async (t) => {
  const pool = await migrated(t);
  const steps = ["links", "rechts"].map((seite) => ({ exerciseId: `builtin.seitliche-planke-${seite}`, workSeconds: 30, restSeconds: 10 }));
  const fields = { name: "Planke alt", symbol: "💪", rounds: 1, steps };
  const first = await accepted(t, pool, TOOL, { ...fields, why: "Bestand" });
  const updated = await accepted(t, pool, "item_update", { itemId: first.itemId, basedOnRevision: 1, why: "Mehr Runden", fields: { ...fields, rounds: 2 } });
  const item = ((await storedDoc(pool, updated.deliveryId)).items as Doc[])[0];
  assert.deepEqual([item.revision, item.rounds, item.steps], [2, 2, steps]);
});

// ---------- 2. Varianten: jede wird angenommen und ergibt ihr delivery ----------

async function variantsChain(t: T, file: string, names: string[], tool = TOOL): Promise<void> {
  const pool = await migrated(t);
  const probe = pair(file);
  const variants = variantsOf(file);
  assert.deepEqual(variants.map((v) => v.name), names, `${file}: Varianten`);
  const ids = new Set<string>([probe.delivery?.items?.[0]?.itemId]);
  for (const [n, v] of variants.entries()) {
    const account = `variante-${n}`;
    const answer = await accepted(t, pool, tool, applyChange(probe.input, v.change), account);
    assert.deepEqual(normalized(await storedDoc(pool, answer.deliveryId, account)), normalized(v.delivery), `${file} / ${v.name}`);
    ids.add(v.delivery.items[0].itemId);
  }
  assert.equal(ids.size, variants.length + 1, `${file}: jede Variante hat eine eigene itemId`);
}

test("testKetteVariantenTabataErzeugenDelivery: zehn Varianten, je genau ein change", async (t) => {
  await variantsChain(t, TABATA_FILE, ["symbol", "beschreibung", "hinweis", "uebung", "arbeit-kurz", "pause-kurz", "runden-2", "seiten-an", "seiten-aus", "kurz"]);
});
test("testKetteVariantenKraftErzeugenDelivery: teil-name, teil-runden-2 und die Varianten aus #247 (AC-8)", async (t) => {
  await variantsChain(t, KRAFT_FILE, ["teil-name", "teil-runden-2", "reihenfolge-teile", "reihenfolge-schritte", "programm-name", "why",
    "teil-uebung", "teil-arbeit", "teil-pause", "teil-seiten"]);
});

// #247 AC-8 (Lieferprobe D1): reihenfolge-teile vertauscht die ersten beiden Teile, sonst nichts.
test("testKetteReihenfolgeTeileVertauschtTeile: Variante traegt Teil 1 vorn, Teil 0 an zweiter Stelle", () => {
  const probe = pair(KRAFT_FILE);
  const v = variantsOf(KRAFT_FILE).find((x) => x.name === "reihenfolge-teile");
  assert.ok(v, `${KRAFT_FILE}: Variante reihenfolge-teile fehlt`);
  const parts = deep(probe.input.parts) as Doc[];
  [parts[0], parts[1]] = [parts[1], parts[0]];
  assert.deepEqual(applyChange(probe.input, v.change).parts, parts, "change vertauscht nicht genau Teil 0 und 1");
  assert.deepEqual(v.delivery.items[0].parts, parts, "delivery traegt nicht die vertauschten Teile");
});

// #247 AC-8: reihenfolge-schritte vertauscht die ersten beiden Schritte des ersten Teils, sonst nichts.
test("testKetteReihenfolgeSchritteVertauschtSchritte: Teil 0 mit vertauschten Schritten", () => {
  const probe = pair(KRAFT_FILE);
  const v = variantsOf(KRAFT_FILE).find((x) => x.name === "reihenfolge-schritte");
  assert.ok(v, `${KRAFT_FILE}: Variante reihenfolge-schritte fehlt`);
  const parts = deep(probe.input.parts) as Doc[];
  const steps = parts[0].steps as Doc[];
  [steps[0], steps[1]] = [steps[1], steps[0]];
  assert.deepEqual(applyChange(probe.input, v.change).parts, parts, "change vertauscht nicht genau Schritt 0 und 1 von Teil 0");
  assert.deepEqual(v.delivery.items[0].parts, parts, "delivery traegt nicht die vertauschten Schritte");
});
test("testKetteVariantenPhysioErzeugenDelivery: wiederholungen-7", async (t) => {
  await variantsChain(t, PHYSIO_FILE, ["wiederholungen-7"]);
});

// ---------- 3. Ändern und Zurücknehmen (AC-6) ----------

test("testKetteUpdateTabataErzeugtDelivery: item_update mit update.input ergibt update.delivery (Revision 2)", async (t) => {
  const pool = await migrated(t);
  const probe = tabata();
  assert.ok(probe.update, `${TABATA_FILE}: update fehlt`);
  const first = await accepted(t, pool, TOOL, probe.input);
  const answer = await accepted(t, pool, "item_update", { itemId: first.itemId, ...probe.update.input });
  assert.equal(answer.revision, 2);
  assert.deepEqual(normalized(await storedDoc(pool, answer.deliveryId)), normalized(probe.update.delivery));
  assert.equal(probe.update.delivery.items[0].itemId, probe.delivery.items[0].itemId, "update trägt die itemId der ersten Lieferung");
});

test("testKetteWithdrawTabataErzeugtDelivery: item_withdraw eines von der App abgeholten Programms ergibt withdraw.delivery", async (t) => {
  const pool = await migrated(t);
  const probe = tabata();
  assert.ok(probe.withdraw, `${TABATA_FILE}: withdraw fehlt`);
  const first = await accepted(t, pool, TOOL, probe.input);
  assert.equal((await claimDelivery(pool, HENNING, randomUUID(), new Date(), BOTH))?.deliveryId, first.deliveryId, "App holt das Programm ab");
  const answer = await accepted(t, pool, "item_withdraw", { itemId: first.itemId, ...probe.withdraw.input });
  const doc = await storedDoc(pool, answer.deliveryId);
  assert.deepEqual(doc.items, [{ kind: "withdrawal", itemId: first.itemId }]);
  assert.deepEqual(normalized(doc), normalized(probe.withdraw.delivery));
  assert.equal(probe.withdraw.delivery.items[0].itemId, probe.delivery.items[0].itemId, "withdraw trägt die itemId der ersten Lieferung");
});

// ---------- 4. Fassung je Angabe: ältere App bekommt nichts, was sie nicht liest (AC-5/D5) ----------

/** Tabata-Eingabe, die nur `parts` zusätzlich trägt: Runden und Schritte wandern unverändert in einen Teil. */
function onlyParts(): Doc {
  const { rounds, steps, ...rest } = deep(tabata().input);
  return { ...rest, parts: [{ name: "Intervalle", rounds, steps }] };
}
/** Tabata-Eingabe, die nur `reps` zusätzlich trägt: der erste Schritt endet nach Wiederholungen statt nach Zeit. */
function onlyReps(): Doc {
  const input = deep(tabata().input);
  delete input.steps[0].workSeconds;
  input.steps[0].reps = 8;
  return input;
}
const onlyBothSides = (value: boolean): Doc => applyChange(tabata().input, { path: "steps.0.bothSides", value });

async function onlyForVersion2(t: T, input: Doc): Promise<void> {
  const pool = await migrated(t);
  const routes = routesOf(pool);
  const answer = await accepted(t, pool, TOOL, input);
  assert.equal((await storedDoc(pool, answer.deliveryId)).format, V2);
  assert.equal((await routes[CLAIM](claimRequest("1"))).status, 204, "Kopf 1 darf die /2-Lieferung nicht sehen");
  assert.equal((await stored(pool, answer.deliveryId)).state, "waiting");
  const res = await routes[CLAIM](claimRequest("1,2"));
  assert.equal(res.status, 200);
  assert.equal(((await res.json()) as { deliveryId: string }).deliveryId, answer.deliveryId);
}

test("testNurPartsHebtAufFassung2: Kopf 1 bekommt sie nicht (bleibt waiting), 1,2 schon", async (t) => {
  await onlyForVersion2(t, onlyParts());
});
test("testNurRepsHebtAufFassung2: Kopf 1 bekommt sie nicht (bleibt waiting), 1,2 schon", async (t) => {
  await onlyForVersion2(t, onlyReps());
});
test("testNurBothSidesTrueHebtAufFassung2: Kopf 1 bekommt sie nicht (bleibt waiting), 1,2 schon", async (t) => {
  await onlyForVersion2(t, onlyBothSides(true));
});
test("testNurBothSidesFalseHebtAufFassung2: Kopf 1 bekommt sie nicht (bleibt waiting), 1,2 schon", async (t) => {
  await onlyForVersion2(t, onlyBothSides(false));
});

test("testTabataOhneNeueAngabenBleibtFassung1: geht an eine App mit Kopf 1", async (t) => {
  const pool = await migrated(t);
  const routes = routesOf(pool);
  const probe = tabata();
  assert.equal(probe.delivery?.format, V1, `${TABATA_FILE}: delivery.format`);
  const answer = await accepted(t, pool, TOOL, probe.input);
  assert.equal((await storedDoc(pool, answer.deliveryId)).format, V1);
  const res = await routes[CLAIM](claimRequest("1"));
  assert.equal(res.status, 200, "Kopf 1 bekommt Tabata ohne neue Angaben");
  assert.equal(((await res.json()) as { deliveryId: string }).deliveryId, answer.deliveryId);
});

test("testItemUpdateMitRepsBleibtFuerFassung1Wartend: Revision 2 mit reps geht nicht an Kopf 1", async (t) => {
  const pool = await migrated(t);
  const routes = routesOf(pool);
  const first = await accepted(t, pool, TOOL, tabata().input);
  assert.equal((await routes[CLAIM](claimRequest("1"))).status, 200, "App mit Kopf 1 holt Revision 1");
  const { why, ...fields } = onlyReps();
  const updated = await accepted(t, pool, "item_update", { itemId: first.itemId, basedOnRevision: 1, why, fields });
  assert.equal(updated.revision, 2);
  assert.equal((await storedDoc(pool, updated.deliveryId)).format, V2);
  assert.equal((await routes[CLAIM](claimRequest("1"))).status, 204, "Kopf 1 darf Revision 2 nicht sehen");
  assert.equal((await stored(pool, updated.deliveryId)).state, "waiting");
  const res = await routes[CLAIM](claimRequest("1,2"));
  assert.equal(res.status, 200);
  assert.equal(((await res.json()) as { deliveryId: string }).deliveryId, updated.deliveryId);
});

test("testHinweisSymbolBeschreibungBleibenFassung1: die drei Varianten heben die Fassung nicht", async (t) => {
  const pool = await migrated(t);
  const probe = tabata();
  const variants = variantsOf(TABATA_FILE);
  for (const name of ["hinweis", "symbol", "beschreibung"]) {
    const v = variants.find((x) => x.name === name);
    assert.ok(v, `Variante ${name} fehlt in ${TABATA_FILE}`);
    assert.equal(v.delivery.format, V1, `${name}: delivery.format im Paar`);
    const account = `fassung-${name}`;
    const answer = await accepted(t, pool, TOOL, applyChange(probe.input, v.change), account);
    assert.equal((await storedDoc(pool, answer.deliveryId, account)).format, V1, name);
  }
});

// ---------- 5. Eigene Übung (exercise_define) und Programm, das sie verwendet (Spec Abschnitt 7) ----------

const EX_TOOL = "exercise_define";
const UEBUNG_FILE = "zusatz-s1-uebung-wandengel.json";
const PROGRAMM_FILE = "zusatz-s1-programm-eigene-uebung.json";
const uebung = (): Doc => pair(UEBUNG_FILE);
const STEP_EXERCISE = "steps.0.exerciseId";

test("testKetteUebungWandengelInputErzeugtDelivery", async (t) => {
  await chainOf(t, EX_TOOL, UEBUNG_FILE);
});

test("testKetteVariantenUebungErzeugenDelivery: sechs Varianten, je genau ein change", async (t) => {
  await variantsChain(t, UEBUNG_FILE, ["name", "name-en", "kategorie", "wirkung", "anleitung", "notizen"], EX_TOOL);
  const probe = uebung();
  assert.ok(!("nameEn" in probe.input) && !("notes" in probe.input), "Basis trägt weder nameEn noch notes (fehlt / gesetzt)");
});

test("testKetteUpdateUebungErzeugtDelivery: item_update mit gleichem Namen ergibt update.delivery (Revision 2)", async (t) => {
  const pool = await migrated(t);
  const probe = uebung();
  assert.ok(probe.update, `${UEBUNG_FILE}: update fehlt`);
  assert.equal(probe.update.input.fields.name, probe.input.name, "update behält den Namen (keine Dublette, vgl. valid/exercise-update-same-name.json)");
  const first = await accepted(t, pool, EX_TOOL, probe.input);
  const answer = await accepted(t, pool, "item_update", { itemId: first.itemId, ...probe.update.input });
  assert.equal(answer.revision, 2);
  assert.deepEqual(normalized(await storedDoc(pool, answer.deliveryId)), normalized(probe.update.delivery));
  assert.equal(probe.update.delivery.items[0].itemId, probe.delivery.items[0].itemId, "update trägt die itemId der ersten Lieferung");
});

test("testKetteWithdrawUebungErzeugtDelivery: item_withdraw einer von der App abgeholten Übung ergibt withdraw.delivery", async (t) => {
  const pool = await migrated(t);
  const probe = uebung();
  assert.ok(probe.withdraw, `${UEBUNG_FILE}: withdraw fehlt`);
  const first = await accepted(t, pool, EX_TOOL, probe.input);
  assert.equal((await claimDelivery(pool, HENNING, randomUUID(), new Date(), BOTH))?.deliveryId, first.deliveryId, "App holt die Übung ab");
  const answer = await accepted(t, pool, "item_withdraw", { itemId: first.itemId, ...probe.withdraw.input });
  const doc = await storedDoc(pool, answer.deliveryId);
  assert.deepEqual(doc.items, [{ kind: "withdrawal", itemId: first.itemId }]);
  assert.deepEqual(normalized(doc), normalized(probe.withdraw.delivery));
  assert.equal(probe.withdraw.delivery.items[0].itemId, probe.delivery.items[0].itemId, "withdraw trägt die itemId der ersten Lieferung");
});

/** Eingabe der Übung je fester Kennung des Übungs-Paars (Basis und jede Variante). */
function exerciseInputs(): Map<string, Doc> {
  const probe = uebung();
  assert.ok(probe.delivery, `${UEBUNG_FILE}: delivery fehlt`);
  const out = new Map<string, Doc>([[probe.delivery.items[0].itemId, probe.input]]);
  for (const v of variantsOf(UEBUNG_FILE)) {
    assert.ok(v.delivery, `${UEBUNG_FILE} / ${v.name}: delivery fehlt`);
    out.set(v.delivery.items[0].itemId, applyChange(probe.input, v.change));
  }
  return out;
}
/** Liefert erst die Übung, auf die der erste Schritt zeigt, dann das Programm. Der Dienst vergibt die Kennung der Übung
 *  zufällig: im Aufruf steht die echte, im Rückgabewert `doc` wieder die feste Kennung des Paars (wie `normalized`). */
async function programAfterExercise(t: T, pool: pg.Pool, input: Doc, account = HENNING): Promise<{ exercise: Doc; program: Doc; doc: Doc }> {
  const pairId = input.steps[0].exerciseId as string;
  const exerciseInput = exerciseInputs().get(pairId);
  assert.ok(exerciseInput, `${PROGRAMM_FILE}: ${pairId} ist keine Kennung aus ${UEBUNG_FILE}`);
  const exercise = await accepted(t, pool, EX_TOOL, exerciseInput, account);
  const program = await accepted(t, pool, TOOL, applyChange(input, { path: STEP_EXERCISE, value: exercise.itemId }), account);
  const doc = await storedDoc(pool, program.deliveryId, account);
  assert.equal(doc.items[0].steps[0].exerciseId, exercise.itemId, "Schritt zeigt auf die gelieferte Übung");
  doc.items[0].steps[0].exerciseId = pairId;
  return { exercise, program, doc };
}

test("testKetteProgrammEigeneUebungInputErzeugtDelivery: program_create nach vorheriger Übungslieferung", async (t) => {
  const pool = await migrated(t);
  const probe = pair(PROGRAMM_FILE);
  assert.equal(probe.input.steps[0].exerciseId, uebung().delivery?.items?.[0]?.itemId, "Schritt zeigt auf die Basis des Übungs-Paars");
  const { doc } = await programAfterExercise(t, pool, probe.input);
  assert.equal(doc.items.length, 1, "die Lieferung trägt nur das Programm");
  assert.deepEqual(normalized(doc), normalized(probe.delivery));
});

// #252: Paket aus Übung plus Programm, zwei Aufrufe mit gleichem package-Namen (packageOf: gleiche packageId).
const PAKET_UEBUNG_FILE = "zusatz-s1-paket-uebung.json";
const PAKET_PROGRAMM_FILE = "zusatz-s1-paket-programm.json";

test("testKettePaketUebungUndProgrammErzeugenDelivery: gleiche packageId, Rücknahme per package zieht beide zurück", async (t) => {
  const pool = await migrated(t);
  const ex = pair(PAKET_UEBUNG_FILE), prog = pair(PAKET_PROGRAMM_FILE);
  assert.equal(ex.input.package, prog.input.package, "beide Dateien tragen denselben package-Namen");
  const pairExId = ex.delivery.items[0].itemId as string;
  assert.equal(prog.input.steps[0].exerciseId, pairExId, "Schritt zeigt auf die Übung der Paket-Übung");
  const exercise = await accepted(t, pool, EX_TOOL, ex.input);
  const exDoc = await storedDoc(pool, exercise.deliveryId);
  assert.deepEqual(normalized(exDoc), normalized(ex.delivery), PAKET_UEBUNG_FILE);
  const program = await accepted(t, pool, TOOL, applyChange(prog.input, { path: STEP_EXERCISE, value: exercise.itemId }));
  const progDoc = await storedDoc(pool, program.deliveryId);
  assert.equal(progDoc.items[0].steps[0].exerciseId, exercise.itemId, "Schritt zeigt auf die gelieferte Übung");
  progDoc.items[0].steps[0].exerciseId = pairExId;
  assert.deepEqual(normalized(progDoc), normalized(prog.delivery), PAKET_PROGRAMM_FILE);
  assert.equal(exDoc.package?.packageId, "claude.schultern-loesen");
  assert.equal(progDoc.package?.packageId, exDoc.package?.packageId, "beide Lieferungen tragen dieselbe packageId");
  for (const want of [exercise.deliveryId, program.deliveryId]) {
    assert.equal((await claimDelivery(pool, HENNING, randomUUID(), new Date(), BOTH))?.deliveryId, want, "App holt beide Lieferungen ab");
  }
  const answer = await accepted(t, pool, "item_withdraw", { package: ex.input.package, why: "Paket nicht mehr nötig." });
  const doc = await storedDoc(pool, answer.deliveryId);
  assert.deepEqual(doc.items, [{ kind: "withdrawal", packageId: exDoc.package.packageId }], "eine Rücknahme für das ganze Paket");
  assert.deepEqual(doc.package, exDoc.package);
  const again = await call(await connect(t, pool, HENNING), "item_withdraw", { itemId: program.itemId, why: "Nochmal." });
  assert.match(again.text, /Rücknahme liegt schon bereit/, "das Programm ist mit dem Paket zurückgezogen");
  const againEx = await call(await connect(t, pool, HENNING), "item_withdraw", { itemId: exercise.itemId, why: "Nochmal." });
  assert.match(againEx.text, /Rücknahme liegt schon bereit/, "die Übung ist mit dem Paket zurückgezogen");
});

test("testKetteVariantenProgrammEigeneUebungErzeugenDelivery: je Variante der Übung ein Programm, das auf sie zeigt", async (t) => {
  const pool = await migrated(t);
  const probe = pair(PROGRAMM_FILE);
  const variants = variantsOf(PROGRAMM_FILE);
  const exercises = variantsOf(UEBUNG_FILE);
  assert.deepEqual(variants.map((v) => v.name), exercises.map((v) => `uebung-${v.name}`), `${PROGRAMM_FILE}: Varianten`);
  const ids = new Set<string>([probe.delivery?.items?.[0]?.itemId]);
  for (const [n, v] of variants.entries()) {
    assert.deepEqual(v.change, { path: STEP_EXERCISE, value: exercises[n]!.delivery?.items?.[0]?.itemId }, `${v.name}: zeigt auf die Variante der Übung`);
    const { doc } = await programAfterExercise(t, pool, applyChange(probe.input, v.change), `programm-variante-${n}`);
    assert.deepEqual(normalized(doc), normalized(v.delivery), `${PROGRAMM_FILE} / ${v.name}`);
    ids.add(v.delivery.items[0].itemId);
  }
  assert.equal(ids.size, variants.length + 1, `${PROGRAMM_FILE}: jede Variante hat eine eigene itemId`);
});

// Fassung: weder die Übung noch ein Programm mit eigener Übung tragen eine Angabe der Fassung 2.
async function claimWith(routes: ReturnType<typeof routesOf>, formats: string): Promise<string | undefined> {
  const res = await routes[CLAIM](claimRequest(formats));
  return res.status === 200 ? ((await res.json()) as { deliveryId: string }).deliveryId : undefined;
}

test("testUebungBleibtFassung1: geht an eine App mit Kopf 1", async (t) => {
  const pool = await migrated(t);
  const routes = routesOf(pool);
  const probe = uebung();
  assert.equal(probe.delivery?.format, V1, `${UEBUNG_FILE}: delivery.format`);
  const answer = await accepted(t, pool, EX_TOOL, probe.input);
  assert.equal((await storedDoc(pool, answer.deliveryId)).format, V1);
  assert.equal(await claimWith(routes, "1"), answer.deliveryId, "Kopf 1 bekommt die Übung");
});

test("testProgrammMitEigenerUebungBleibtFassung1: Kopf 1 bekommt erst die Übung, dann das Programm", async (t) => {
  const pool = await migrated(t);
  const routes = routesOf(pool);
  const probe = pair(PROGRAMM_FILE);
  assert.equal(probe.delivery?.format, V1, `${PROGRAMM_FILE}: delivery.format`);
  const { exercise, program } = await programAfterExercise(t, pool, probe.input);
  assert.equal((await storedDoc(pool, program.deliveryId)).format, V1);
  assert.equal(await claimWith(routes, "1"), exercise.deliveryId, "Kopf 1 bekommt zuerst die Übung");
  assert.equal(await claimWith(routes, "1"), program.deliveryId, "Kopf 1 bekommt danach das Programm");
  assert.equal(await claimWith(routes, "1"), undefined, "danach wartet nichts mehr");
});
