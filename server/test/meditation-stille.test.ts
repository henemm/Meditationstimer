// S4 Meditation: Stille, Glocken, Abschnittstitel und Schlussgong (Issue #211), Teil Dienst: TDD RED.
// Spec: DOCS/specs/features/feature-211-meditation-stille-glocken.md, Test Plan Punkt 8 (AC-6, AC-10, AC-11). Muster: atem-abschnitte.test.ts (S2).
import { test } from "node:test";
import assert from "node:assert/strict";
import { randomUUID } from "node:crypto";
import { readFileSync, readdirSync } from "node:fs";
import { join } from "node:path";
import type pg from "pg";
import { migrate } from "../src/migrate.ts";
import { appRoutes } from "../src/app-routes.ts";
import { listDeliveries } from "../src/deliveries.ts";
import { validateDelivery } from "../../Contracts/validator/src/index.ts";
import { freshPool } from "./db.ts";
import { call, connect, json, type Doc, type T } from "./mcp-client.ts";

const root = join(import.meta.dirname, "..", "..");
const migrations = join(import.meta.dirname, "..", "migrations");
const HENNING = "henning";
const CLAIM = "/app/deliveries/claim";

const read = (...parts: string[]): any => JSON.parse(readFileSync(join(root, ...parts), "utf8"));
const zazen = (): Doc => read("Contracts", "deliveries", "vertrag", "s4-zazen-25.json").input;
const validItem = (file: string): Doc => read("Contracts", "deliveries", "valid", file).delivery.items[0];
const deep = <V,>(v: V): V => JSON.parse(JSON.stringify(v));

/** Eingabe für breath_create aus einer gültigen Beispieldatei (ohne kind, itemId, revision). */
function inputOf(file: string, why: string): Doc {
  const { kind, itemId, revision, ...fields } = validItem(file);
  return { ...fields, why };
}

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
function claimRequest(formats?: string): Request {
  const headers: Record<string, string> = { "X-Test-Account": HENNING, "X-Device": randomUUID(), "Content-Type": "application/json" };
  if (formats !== undefined) headers["X-Delivery-Formats"] = formats;
  return new Request(`http://localhost${CLAIM}`, { method: "POST", headers, body: "{}" });
}

// 1. Annahme Zazen 25 (Lieferprobe, AC-6); Umschlag /2

test("breath_create: Zazen 25 (Stille, Glocken, Titel, endGong) wird angenommen und mit /2 gespeichert", async (t) => {
  const pool = await migrated(t);
  const input = zazen();
  const { text, isError } = await call(await connect(t, pool, HENNING), "breath_create", input);
  assert.equal(isError, false, text);
  const answer = JSON.parse(text);
  assert.equal(answer.state, "waiting");
  const doc = (await stored(pool, answer.deliveryId)).delivery as Doc;
  assert.equal(doc.format, "hhhaven.delivery/2");
  assert.deepEqual(validateDelivery(doc).errors, []);
  const { why, ...fields } = input;
  assert.equal(doc.why, why);
  assert.deepEqual(doc.items, [{ kind: "breath", itemId: answer.itemId, revision: 1, ...fields }]);
});

test("breath_create: gespeicherter Eintrag zu s4-zazen-25.json gleicht valid/breath-zazen-25.json (ohne Kennungen und Zeitstempel)", async (t) => {
  const pool = await migrated(t);
  const answer = await json(await connect(t, pool, HENNING), "breath_create", zazen());
  const doc = (await stored(pool, answer.deliveryId)).delivery as Doc;
  const file = read("Contracts", "deliveries", "valid", "breath-zazen-25.json").delivery;
  const strip = (item: Doc) => { const { itemId, ...rest } = item; return rest; };
  assert.deepEqual(strip(doc.items[0]), strip(file.items[0]));
  assert.equal(doc.format, file.format);
});

for (const [label, file] of [
  ["Gehmeditation (3 Stille-Abschnitte)", "breath-gehmeditation.json"],
  ["Sitzen mit Ausklang (Atem und Stille gemischt)", "breath-sitzen-ausklang.json"],
  ["Einschlafen (Stille ohne Titel, endGong false)", "breath-einschlafen-still.json"],
  ["Kurze Stille (Testvorlage)", "breath-stille-kurz.json"],
] as const) {
  test(`breath_create: ${label} wird angenommen und mit /2 gespeichert`, async (t) => {
    const pool = await migrated(t);
    const { text, isError } = await call(await connect(t, pool, HENNING), "breath_create", inputOf(file, "Probe."));
    assert.equal(isError, false, text);
    const doc = (await stored(pool, JSON.parse(text).deliveryId)).delivery as Doc;
    assert.equal(doc.format, "hhhaven.delivery/2");
  });
}

// 2. Fassung (AC-11)

test("AC-11: flache Atemübung mit endGong false wird mit /2 gespeichert", async (t) => {
  const pool = await migrated(t);
  const input = { ...inputOf("breath.json", "Zum Runterkommen am Abend."), endGong: false };
  const { text, isError } = await call(await connect(t, pool, HENNING), "breath_create", input);
  assert.equal(isError, false, text);
  const doc = (await stored(pool, JSON.parse(text).deliveryId)).delivery as Doc;
  assert.equal(doc.format, "hhhaven.delivery/2");
  assert.equal(doc.items[0].endGong, false);
});

test("AC-11: flache Atemübung ohne endGong, sections und display bleibt hhhaven.delivery/1", async (t) => {
  const pool = await migrated(t);
  const answer = await json(await connect(t, pool, HENNING), "breath_create", inputOf("breath.json", "Zum Runterkommen am Abend."));
  assert.equal(((await stored(pool, answer.deliveryId)).delivery as Doc).format, "hhhaven.delivery/1");
});

test("Claim: App mit Header 1 bekommt Zazen 25 nicht, sie bleibt waiting; mit 1,2 schon", async (t) => {
  const pool = await migrated(t);
  const routes = appRoutes({ pool, appAccount: async (req) => req.headers.get("X-Test-Account") ?? undefined });
  const answer = await json(await connect(t, pool, HENNING), "breath_create", zazen());
  assert.equal((await routes[CLAIM](claimRequest("1"))).status, 204, "Header 1 darf die /2-Lieferung nicht sehen");
  assert.equal((await stored(pool, answer.deliveryId)).state, "waiting");
  const res = await routes[CLAIM](claimRequest("1,2"));
  assert.equal(res.status, 200);
  assert.equal(((await res.json()) as { deliveryId: string }).deliveryId, answer.deliveryId);
});

test("Claim: flache Atemübung mit endGong false bleibt für eine App mit Header 1 waiting", async (t) => {
  const pool = await migrated(t);
  const routes = appRoutes({ pool, appAccount: async (req) => req.headers.get("X-Test-Account") ?? undefined });
  const answer = await json(await connect(t, pool, HENNING), "breath_create", { ...inputOf("breath.json", "Probe."), endGong: false });
  assert.equal((await routes[CLAIM](claimRequest("1"))).status, 204);
  assert.equal((await stored(pool, answer.deliveryId)).state, "waiting");
});

// 3. Ablehnungen (AC-6, AC-10): isError, Feldpfad, „Ausweg:“, nichts gespeichert

const withZazen = (edit: (p: Doc) => void): Doc => { const p = deep(zazen()); edit(p); return p; };

const rejections: [string, Doc, string, RegExp?][] = [
  ["Meditation ohne Abschnitt", withZazen((p) => { p.sections = []; }), "/items/0/sections", /Die Folge hat 0 Abschnitte/],
  ["Folge ohne Atem oder Stille", withZazen((p) => { p.sections = [{ untilTap: true }]; }), "/items/0/sections", /keinen Abschnitt mit Atem oder Stille/],
  ["type unbekannt", withZazen((p) => { p.sections[0].type = "walking"; }), "/items/0/sections/0/type", /„breath“ oder „silence“/],
  ["Stille mit Atemzeiten", withZazen((p) => { p.sections[0].inhaleSeconds = 4; }), "/items/0/sections/0", /Stille-Abschnitt hat keine Atemzeiten/],
  ["bell im Atem-Abschnitt", withZazen((p) => { p.sections[0] = { inhaleSeconds: 4, exhaleSeconds: 6, bell: { atStart: true } }; }), "/items/0/sections/0/bell", /nur im Stille-Abschnitt/],
  ["Stille ohne seconds", withZazen((p) => { delete p.sections[0].seconds; }), "/items/0/sections/0/seconds"],
  ["seconds 3601", withZazen((p) => { p.sections[0].seconds = 3601; }), "/items/0/sections/0/seconds"],
  ["everyMinutes 61", withZazen((p) => { p.sections[0].bell.everyMinutes = 61; }), "/items/0/sections/0/bell/everyMinutes"],
  ["bell.volume (unbekannt, S5)", withZazen((p) => { p.sections[0].bell.volume = 0.3; }), "/items/0/sections/0/bell/volume", /nicht vorgesehen/],
  ["voice im Abschnitt (unbekannt, S5)", withZazen((p) => { p.sections[0].voice = "Anna"; }), "/items/0/sections/0/voice", /nicht vorgesehen/],
  ["title mit 41 Zeichen", withZazen((p) => { p.sections[0].title = "A".repeat(41); }), "/items/0/sections/0/title"],
  ["endGong kein Wahrheitswert", withZazen((p) => { p.endGong = "ja"; }), "/items/0/endGong"],
  ["Gesamtzeit über 3600 s", withZazen((p) => { p.sections = [{ type: "silence", seconds: 3600 }, { inhaleSeconds: 1, exhaleSeconds: 1 }]; }), "/items/0", /3602/],
];
for (const [label, input, path, extra] of rejections) {
  test(`Ablehnung: ${label} -> isError, Pfad ${path}, Ausweg, nichts gespeichert`, async (t) => {
    const pool = await migrated(t);
    const { text, isError } = await call(await connect(t, pool, HENNING), "breath_create", input);
    assert.equal(isError, true, `wurde angenommen: ${text}`);
    assert.ok(text.includes(path), `Pfad ${path} fehlt in: ${text}`);
    assert.match(text, /Ausweg:/);
    if (extra !== undefined) assert.match(text, extra);
    assert.deepEqual(await listDeliveries(pool, HENNING), []);
  });
}

// 4. Beispiele: der Dienst liest dieselben Dateien wie der Prüfer (AC-10)

const invalidFiles = readdirSync(join(root, "Contracts", "deliveries", "invalid")).filter((f) => /^breath-(sections-empty|silence-|bell-|type-unknown|title-41|endgong-)/.test(f));
test("die zehn neuen ungültigen Beispiele liegen vor", () => {
  assert.equal(invalidFiles.length, 10, invalidFiles.join(", "));
});
for (const f of invalidFiles) {
  test(`Prüfer lehnt invalid/${f} mit dem erwarteten Feldpfad ab`, () => {
    const ex = read("Contracts", "deliveries", "invalid", f);
    const errs = validateDelivery(ex.delivery).errors;
    assert.deepEqual(errs.map((e) => `${e.code} @ ${e.path}`).sort(), ex.expected.errors.map((e: Doc) => `${e.code} @ ${e.path}`).sort());
  });
}

// 4b. „Stille bis Tippen“ gibt es nicht (S12 #229, Schnitt 0, AC-12 Abweisung). Beleg-Test: die Abweisung besteht schon
// (FIELD_UNKNOWN am Abschnittspfad), neu ist die Meldung, die statt auf „type: breath“ auf feste Dauer oder einen eigenen Abschnitt verweist.

test("testStilleBisTippenWirdAmDienstAbgelehnt: Pfad, Grund, Ausweg, nichts gespeichert", async (t) => {
  const pool = await migrated(t);
  const input = withZazen((p) => { p.sections = [{ type: "silence", seconds: 600, untilTap: true }]; });
  const { text, isError } = await call(await connect(t, pool, HENNING), "breath_create", input);
  assert.equal(isError, true, `wurde angenommen: ${text}`);
  assert.ok(text.includes("/items/0/sections/0"), `Pfad fehlt in: ${text}`);
  assert.ok(text.includes("items[0].sections[0]"), `Pfad in Punktschreibweise fehlt in: ${text}`);
  assert.ok(text.includes("Stille gibt es nur mit fester Dauer"), `Grund fehlt in: ${text}`);
  assert.match(text, /Ausweg:/);
  assert.ok(text.includes("untilTap"), `Ausweg nennt untilTap nicht: ${text}`);
  assert.deepEqual(await listDeliveries(pool, HENNING), []);
});

// 5. Seit S5 (#212) angenommen: leise Glocke und Satz im Stille-Abschnitt

for (const [label, input] of [
  ["bell.soft", withZazen((p) => { p.sections[0].bell.soft = true; })],
  ["text im Stille-Abschnitt", withZazen((p) => { p.sections[0].text = "Atme ruhig."; })],
] as const) {
  test(`S5: ${label} wird angenommen und mit /2 gespeichert`, async (t) => {
    const pool = await migrated(t);
    const { text, isError } = await call(await connect(t, pool, HENNING), "breath_create", input);
    assert.equal(isError, false, text);
    const doc = (await stored(pool, JSON.parse(text).deliveryId)).delivery as Doc;
    assert.equal(doc.format, "hhhaven.delivery/2");
    assert.deepEqual(validateDelivery(doc).errors, []);
  });
}
