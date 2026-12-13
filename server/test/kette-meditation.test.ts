// S12 Wirkungsnachweis, Schnitt 3: Meditation samt Sperrbildschirm (S2, S4, S5, S11), Issue #235 (Teil von #229), Teil Dienst: TDD RED.
// Spec: DOCS/specs/features/feature-229-3-wirkungsnachweis-meditation.md, „Paar-Dateien“, „Wirkung je Angabe“ (Ebene Dienst),
// AC-S3-1, AC-S3-2, AC-S3-5, AC-S3-6. Muster: karte-s9.test.ts; Gerüst kette.ts (nur genutzt).
// Eingaben und erwartete Lieferungen stammen aus den Paaren unter Contracts/deliveries/vertrag/ (nie von Hand gebaut).
import { test } from "node:test";
import assert from "node:assert/strict";
import { randomUUID } from "node:crypto";
import { readdirSync } from "node:fs";
import { join } from "node:path";
import type pg from "pg";
import { migrate } from "../src/migrate.ts";
import { appRoutes } from "../src/app-routes.ts";
import { claimDelivery, listDeliveries } from "../src/deliveries.ts";
import { validateDelivery } from "../../Contracts/validator/src/index.ts";
import { freshPool } from "./db.ts";
import { call, connect, type Doc, type T } from "./mcp-client.ts";
import { applyChange, chainOf, deep, normalized, pair } from "./kette.ts";

const migrations = join(import.meta.dirname, "..", "migrations");
const VERTRAG_DIR = join(import.meta.dirname, "..", "..", "Contracts", "deliveries", "vertrag");
const HENNING = "henning";
const CLAIM = "/app/deliveries/claim";
const BOTH = ["hhhaven.delivery/1", "hhhaven.delivery/2"];
const TOOL = "breath_create";

const S2 = "s2-wim-hof-runden.json";
const S4 = "s4-zazen-25.json";
const S5 = "s5-koerperreise-am-abend.json";
const S11 = "s11-wim-hof-sperrbildschirm.json";
const ANHALTE = "zusatz-s2-anhalte-tabelle.json";
const ABENDATEM = "zusatz-s2-abendatem-kreis.json";
const KREIS_FLACH = "zusatz-s2-kreis-flach.json";
const EINSCHLAFEN = "zusatz-s4-einschlafen-still.json";
const STILLE_KURZ = "zusatz-s4-stille-kurz.json";

/** Die 15 Paare laut Spec „Paar-Dateien“ mit ihren Variantennamen (Reihenfolge wie in der Spec).
 * Getauscht nach Spec-Regel (Rasterbeispiel trägt die Variante nicht, Dienst-Beleg im Bericht #235):
 * muskelentspannung bell-soft-true -> bell-soft-false (soft ist schon true), leitsatz-tag endgong-true -> endgong-false
 * (endGong ist schon true); type-breath kann die flache Übung nicht tragen (Dienst: items[0].type nicht vorgesehen),
 * daher am ersten Atem-Abschnitt von zusatz-s2-abendatem-kreis. */
const PAIRS: Record<string, string[]> = {
  [S2]: ["display-fehlt", "abschnitts-rounds-1", "atemzeiten-3-3", "titel-gesetzt", "untiltap-weg", "folge-rounds-1", "text-gesetzt"],
  [S4]: ["stille-seconds-60", "titel-anders", "bell-soft-true", "bell-atstart-false", "bell-everyminutes-fehlt", "bell-leer", "endgong-false", "text-gesetzt"],
  [S5]: ["text-fehlt", "titel-fehlt", "bell-soft-false", "endgong-true"],
  [S11]: ["untiltap-weg", "abschnitts-rounds-1"],
  [ANHALTE]: ["rounds-1", "display-circle", "halten-laenger"],
  [ABENDATEM]: ["display-fehlt", "exhale-laenger", "type-breath", "einatmen-laenger"],
  [KREIS_FLACH]: ["symbol-anders", "description-fehlt", "zeiten-flach-anders", "rounds-flach-1", "endgong-false",
    "halten-ein-flach", "ausatmen-flach", "halten-aus-flach"],
  "zusatz-s4-gehmeditation.json": ["bell-everyminutes-anders", "bell-atstart-false"],
  "zusatz-s4-sitzen-ausklang.json": ["endgong-false", "titel-anders"],
  [EINSCHLAFEN]: ["bell-leer", "stille-seconds-anders"],
  [STILLE_KURZ]: ["bell-soft-true", "endgong-false", "why"],
  "zusatz-s5-metta.json": ["text-fehlt", "bell-soft-false"],
  "zusatz-s5-muskelentspannung.json": ["titel-fehlt", "bell-soft-false"],
  "zusatz-s5-leitsatz-tag.json": ["text-anders", "endgong-false"],
  "zusatz-s5-startgong-runden.json": ["bell-soft-false"],
};
const FILES = Object.keys(PAIRS);
/** Je Schritt genau ein Paar mit update und withdraw. */
const STEP_FILES = [S2, S4, S5, S11];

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
function claimRequest(formats?: string): Request {
  const headers: Record<string, string> = { "X-Test-Account": HENNING, "X-Device": randomUUID(), "Content-Type": "application/json" };
  if (formats !== undefined) headers["X-Delivery-Formats"] = formats;
  return new Request(`http://localhost${CLAIM}`, { method: "POST", headers, body: "{}" });
}
const routesOf = (pool: pg.Pool) => appRoutes({ pool, appAccount: async (req) => req.headers.get("X-Test-Account") ?? undefined });

async function create(t: T, pool: pg.Pool, input: Doc, account = HENNING): Promise<Doc> {
  const { text, isError } = await call(await connect(t, pool, account), TOOL, input);
  assert.equal(isError, false, text);
  return JSON.parse(text);
}
function variantOf(file: string, name: string): Doc {
  const v = ((pair(file).variants ?? []) as Doc[]).find((x) => x.name === name);
  assert.ok(v, `Variante ${name} fehlt in ${file}`);
  return v;
}
const withVariant = (file: string, name: string): Doc => applyChange(pair(file).input, variantOf(file, name).change);
const withoutDisplay = (input: Doc): Doc => applyChange(input, { path: "display", remove: true });

// ---------- 1. Kette: input -> Dienst -> delivery je Paar (AC-S3-1) ----------

test("testKetteJedesPaarInputErzeugtDelivery: alle 15 Meditations-Paare ergeben ihr delivery", async (t) => {
  const onDisk = readdirSync(VERTRAG_DIR).filter((f) => f.endsWith(".json") && pair(f).tool === TOOL).sort();
  assert.deepEqual(onDisk, [...FILES].sort(), "Paar-Dateien mit breath_create weichen von den 15 der Spec ab");
  for (const file of FILES) {
    await t.test(file, async (st) => {
      const probe = pair(file);
      assert.ok(probe.delivery, `${file}: delivery fehlt`);
      assert.equal(probe.delivery.format, "hhhaven.delivery/2", `${file}: Fassung`);
      assert.equal(probe.delivery.items[0].kind, "breath", `${file}: Element ist keine Atemübung`);
      assert.deepEqual(validateDelivery(probe.delivery).errors, [], `${file}: delivery besteht den Prüfer nicht`);
      await chainOf(st, TOOL, file);
    });
  }
});

test("testKetteJedesPaarHatEigeneItemId: s11 und s2 kollidieren nicht", () => {
  const ids = FILES.map((f) => pair(f).delivery?.items?.[0]?.itemId);
  for (const [i, id] of ids.entries()) assert.ok(typeof id === "string", `${FILES[i]}: keine feste itemId`);
  assert.equal(new Set(ids).size, ids.length, `itemId doppelt: ${ids.join(", ")}`);
});

// ---------- 2. Varianten: jede Angabe ändert die Lieferung (AC-S3-2) ----------

test("testVariantenErgebenAndereLieferung: je Variante gespeicherte Lieferung gleich variants[i].delivery und verschieden von der Basis", async (t) => {
  for (const file of FILES) {
    await t.test(file, async (st) => {
      const probe = pair(file);
      const variants = (probe.variants ?? []) as Doc[];
      assert.deepEqual(variants.map((v) => v.name), PAIRS[file], `${file}: Variantennamen laut Spec`);
      assert.ok(probe.delivery, `${file}: Basis-delivery fehlt`);
      const pool = await migrated(st);
      let n = 0;
      for (const v of variants) {
        assert.ok(v.delivery, `${file} / ${v.name}: delivery fehlt`);
        const account = `variante-${n++}`;
        const answer = await create(st, pool, applyChange(probe.input, v.change), account);
        const got = normalized(await storedDoc(pool, answer.deliveryId, account));
        assert.deepEqual(got, normalized(v.delivery), `${file} / ${v.name}: gespeicherte Lieferung weicht von variants[].delivery ab`);
        assert.notDeepEqual(got, normalized(probe.delivery), `${file} / ${v.name}: Variante ergibt dieselbe Lieferung wie die Basis`);
      }
    });
  }
});

// ---------- 3. Ändern und Zurücknehmen je Schritt (AC-S3-6) ----------

async function updated(t: T, pool: pg.Pool, file: string): Promise<{ first: Doc; answer: Doc }> {
  const probe = pair(file);
  assert.ok(probe.update?.input, `${file}: update.input fehlt`);
  assert.equal(probe.update.input.basedOnRevision, 1, `${file}: update.input.basedOnRevision ist nicht 1`);
  const client = await connect(t, pool, HENNING);
  const first = await create(t, pool, probe.input);
  const { text, isError } = await call(client, "item_update", { itemId: first.itemId, ...probe.update.input });
  assert.equal(isError, false, text);
  return { first, answer: JSON.parse(text) };
}
async function withdrawn(t: T, pool: pg.Pool, file: string, itemId: string): Promise<Doc> {
  const probe = pair(file);
  assert.ok(probe.withdraw?.input, `${file}: withdraw.input fehlt`);
  const { text, isError } = await call(await connect(t, pool, HENNING), "item_withdraw", { itemId, ...probe.withdraw.input });
  assert.equal(isError, false, text);
  return JSON.parse(text);
}

test("testUpdateRevision2JeSchritt: item_update mit update.input ergibt update.delivery (Revision 2) für S2, S4, S5, S11", async (t) => {
  for (const file of STEP_FILES) {
    await t.test(file, async (st) => {
      const pool = await migrated(st);
      const probe = pair(file);
      assert.ok(probe.update?.delivery, `${file}: update.delivery fehlt`);
      const { first, answer } = await updated(st, pool, file);
      assert.equal(answer.revision, 2);
      assert.equal(answer.itemId ?? first.itemId, first.itemId, "Revision 2 gehört zum selben Element");
      const doc = await storedDoc(pool, answer.deliveryId);
      assert.equal(doc.items[0].revision, 2);
      assert.equal(doc.items[0].itemId, first.itemId);
      assert.deepEqual(normalized(doc), normalized(probe.update.delivery), `${file}: Revision 2 weicht von update.delivery ab`);
      assert.notDeepEqual(normalized(doc).items, normalized(probe.delivery).items.map((i: Doc) => ({ ...i, revision: 2 })), `${file}: update ändert keine Angabe`);
      assert.deepEqual(validateDelivery(doc).errors, []);
    });
  }
});

test("testWithdrawJeSchritt: item_withdraw einer abgeholten Meditation ergibt withdraw.delivery für S2, S4, S5, S11", async (t) => {
  for (const file of STEP_FILES) {
    await t.test(file, async (st) => {
      const pool = await migrated(st);
      const probe = pair(file);
      assert.ok(probe.withdraw?.delivery, `${file}: withdraw.delivery fehlt`);
      const first = await create(st, pool, probe.input);
      assert.equal((await claimDelivery(pool, HENNING, randomUUID(), new Date(), BOTH))?.deliveryId, first.deliveryId, "App holt die Meditation ab");
      const answer = await withdrawn(st, pool, file, first.itemId);
      const doc = await storedDoc(pool, answer.deliveryId);
      assert.deepEqual(doc.items, [{ kind: "withdrawal", itemId: first.itemId }]);
      assert.deepEqual(normalized(doc), normalized(probe.withdraw.delivery), `${file}: Rücknahme weicht von withdraw.delivery ab`);
      assert.deepEqual(validateDelivery(doc).errors, []);
    });
  }
});

test("testUpdateUndWithdrawJeSchritt: Revision 2 abholen, dann zurücknehmen; beides gleich den Paar-Lieferungen", async (t) => {
  for (const file of STEP_FILES) {
    await t.test(file, async (st) => {
      const pool = await migrated(st);
      const probe = pair(file);
      const { first, answer } = await updated(st, pool, file);
      assert.ok(probe.update?.delivery, `${file}: update.delivery fehlt`);
      assert.deepEqual(normalized(await storedDoc(pool, answer.deliveryId)), normalized(probe.update.delivery));
      const claimed = [];
      for (let i = 0; i < 2; i++) claimed.push((await claimDelivery(pool, HENNING, randomUUID(), new Date(), BOTH))?.deliveryId);
      assert.ok(claimed.includes(answer.deliveryId), "App holt Revision 2 ab");
      const gone = await withdrawn(st, pool, file, first.itemId);
      assert.ok(probe.withdraw?.delivery, `${file}: withdraw.delivery fehlt`);
      assert.deepEqual(normalized(await storedDoc(pool, gone.deliveryId)), normalized(probe.withdraw.delivery));
    });
  }
});

// ---------- 4. Ältere App: jede /2-Angabe einzeln (AC-S3-5) ----------

async function onlyForVersion2(t: T, input: Doc): Promise<void> {
  const pool = await migrated(t);
  const routes = routesOf(pool);
  const answer = await create(t, pool, input);
  assert.equal((await storedDoc(pool, answer.deliveryId)).format, "hhhaven.delivery/2", "Angabe muss Fassung /2 ergeben");
  assert.equal((await routes[CLAIM](claimRequest("1"))).status, 204, "Header 1 darf die /2-Lieferung nicht sehen");
  assert.equal((await stored(pool, answer.deliveryId)).state, "waiting");
  const res = await routes[CLAIM](claimRequest("1,2"));
  assert.equal(res.status, 200);
  assert.equal(((await res.json()) as { deliveryId: string }).deliveryId, answer.deliveryId);
}

test("testAeltereAppJeAngabe_text: Satz in Stille (s5) nur für Fassung 2", async (t) => {
  await onlyForVersion2(t, pair(S5).input);
});
test("testAeltereAppJeAngabe_bellSoft: leise Glocke (zusatz-s4-stille-kurz / bell-soft-true) nur für Fassung 2", async (t) => {
  await onlyForVersion2(t, withVariant(STILLE_KURZ, "bell-soft-true"));
});
test("testAeltereAppJeAngabe_displayFlach: flache Übung mit display circle (zusatz-s2-kreis-flach) nur für Fassung 2", async (t) => {
  await onlyForVersion2(t, pair(KREIS_FLACH).input);
});
test("testAeltereAppJeAngabe_endGongFlach: flache Übung nur mit endGong (ohne display) nur für Fassung 2", async (t) => {
  await onlyForVersion2(t, withoutDisplay(withVariant(KREIS_FLACH, "endgong-false")));
});
test("testAeltereAppJeAngabe_sections: Abschnitte ohne weitere neue Angabe (zusatz-s2-anhalte-tabelle) nur für Fassung 2", async (t) => {
  await onlyForVersion2(t, pair(ANHALTE).input);
});
test("testAeltereAppJeAngabe_stille: Stille-Abschnitt (zusatz-s4-einschlafen-still) nur für Fassung 2", async (t) => {
  await onlyForVersion2(t, pair(EINSCHLAFEN).input);
});
test("testAeltereAppJeAngabe_bell: Glocken mit Intervall (s4) nur für Fassung 2", async (t) => {
  await onlyForVersion2(t, pair(S4).input);
});

test("testFlacheUebungOhneNeueAngabeIstFassung1: zusatz-s2-kreis-flach ohne display wird /1 und geht an Header 1", async (t) => {
  const pool = await migrated(t);
  const routes = routesOf(pool);
  const answer = await create(t, pool, withoutDisplay(pair(KREIS_FLACH).input));
  assert.equal((await storedDoc(pool, answer.deliveryId)).format, "hhhaven.delivery/1");
  const res = await routes[CLAIM](claimRequest("1"));
  assert.equal(res.status, 200, "Header 1 bekommt die flache Übung ohne neue Angabe");
  assert.equal(((await res.json()) as { deliveryId: string }).deliveryId, answer.deliveryId);
});

test("testEndGongFlachNurFuerFassung2: endGong macht die flache Übung zu /2, die Variante endgong-false trägt endGong false", async (t) => {
  const variant = variantOf(KREIS_FLACH, "endgong-false");
  assert.ok(variant.delivery, "zusatz-s2-kreis-flach / endgong-false: delivery fehlt");
  assert.equal(variant.delivery.format, "hhhaven.delivery/2");
  assert.equal(variant.delivery.items[0].endGong, false);
  const pool = await migrated(t);
  const plain = await create(t, pool, withoutDisplay(pair(KREIS_FLACH).input), "ohne-endgong");
  const withGong = await create(t, pool, withoutDisplay(withVariant(KREIS_FLACH, "endgong-false")), "mit-endgong");
  assert.equal((await storedDoc(pool, plain.deliveryId, "ohne-endgong")).format, "hhhaven.delivery/1");
  const doc = await storedDoc(pool, withGong.deliveryId, "mit-endgong");
  assert.equal(doc.format, "hhhaven.delivery/2", "flaches endGong verlangt Fassung 2");
  assert.equal(doc.items[0].endGong, false, "endGong wird nicht verworfen");
});

// ---------- 5. type: breath ausdrücklich (gewollte Gleichheit; flach nicht tragbar, daher an einem Atem-Abschnitt) ----------

test("testTypeBreathAusdruecklichGleichOhneType: type breath am Atem-Abschnitt wird angenommen und ändert sonst nichts an der Lieferung", async (t) => {
  const variant = variantOf(ABENDATEM, "type-breath");
  assert.ok(variant.delivery, "zusatz-s2-abendatem-kreis / type-breath: delivery fehlt");
  const pool = await migrated(t);
  const answer = await create(t, pool, withVariant(ABENDATEM, "type-breath"));
  const doc = normalized(await storedDoc(pool, answer.deliveryId));
  assert.deepEqual(doc, normalized(variant.delivery));
  assert.equal(doc.items[0].sections[0].type, "breath", "type breath bleibt in der Lieferung stehen");
  const strip = (d: Doc): Doc => {
    const out = deep(d);
    for (const item of out.items as Doc[]) for (const s of (item.sections ?? []) as Doc[]) if (s.type === "breath") delete s.type;
    return out;
  };
  assert.deepEqual(strip(doc), normalized(pair(ABENDATEM).delivery), "ohne type gleich der Basis");
  const flat = await call(await connect(t, pool, "flach"), TOOL, { ...pair(KREIS_FLACH).input, type: "breath" });
  assert.equal(flat.isError, true, "an der flachen Übung ist type nicht vorgesehen");
  assert.match(flat.text, /items\[0\]\.type|„type“/);
});
