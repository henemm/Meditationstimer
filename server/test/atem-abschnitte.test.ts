// S2 Meditation: Atem mit Abschnitten, Halten bis Tippen, Kreis und Runden der Folge (Issue #180), Teil Dienst: TDD RED.
// Spec: DOCS/specs/features/feature-180-atem-abschnitte.md, Test Plan Punkt 4 (AC-4, AC-9, AC-10). Muster: workout-teile.test.ts (S1).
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
import { call, connect, json, type Doc, type T } from "./mcp-client.ts";

const root = join(import.meta.dirname, "..", "..");
const migrations = join(import.meta.dirname, "..", "migrations");
const HENNING = "henning";
const CLAIM = "/app/deliveries/claim";

const read = (...parts: string[]): any => JSON.parse(readFileSync(join(root, ...parts), "utf8"));
const wimHof = (): Doc => read("Contracts", "deliveries", "vertrag", "s2-wim-hof-runden.json").input;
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

// 1. Annahme mit Abschnitten, Halten bis Tippen, Kreis und Folgerunden; Umschlag /2

test("breath_create: Wim-Hof-Runden (sections, untilTap, display, Folgerunden) wird angenommen und mit /2 gespeichert", async (t) => {
  const pool = await migrated(t);
  const input = wimHof();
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

test("breath_create: gespeicherter Eintrag zu s2-wim-hof-runden.json gleicht valid/breath-wim-hof-runden.json (ohne Kennungen und Zeitstempel)", async (t) => {
  const pool = await migrated(t);
  const answer = await json(await connect(t, pool, HENNING), "breath_create", wimHof());
  const doc = (await stored(pool, answer.deliveryId)).delivery as Doc;
  const file = read("Contracts", "deliveries", "valid", "breath-wim-hof-runden.json").delivery;
  const strip = (item: Doc) => { const { itemId, ...rest } = item; return rest; };
  assert.deepEqual(strip(doc.items[0]), strip(file.items[0]));
  assert.equal(doc.format, file.format);
  assert.equal(doc.why, file.why);
});

for (const [label, file] of [
  ["Anhalte-Tabelle (5 Abschnitte)", "breath-anhalte-tabelle.json"],
  ["Abendatem mit Kreis (2 Abschnitte, display)", "breath-abendatem-kreis.json"],
  ["flache Atemübung mit display circle", "breath-kreis-flach.json"],
] as const) {
  test(`breath_create: ${label} wird angenommen und mit /2 gespeichert`, async (t) => {
    const pool = await migrated(t);
    const { text, isError } = await call(await connect(t, pool, HENNING), "breath_create", inputOf(file, "Probe."));
    assert.equal(isError, false, text);
    const doc = (await stored(pool, JSON.parse(text).deliveryId)).delivery as Doc;
    assert.equal(doc.format, "hhhaven.delivery/2");
  });
}

test("breath_create: flache Atemübung ohne sections und display bleibt hhhaven.delivery/1 (Bestand)", async (t) => {
  const pool = await migrated(t);
  const answer = await json(await connect(t, pool, HENNING), "breath_create", inputOf("breath.json", "Zum Runterkommen am Abend."));
  const doc = (await stored(pool, answer.deliveryId)).delivery as Doc;
  assert.equal(doc.format, "hhhaven.delivery/1");
  assert.equal(doc.items[0].sections, undefined);
  assert.equal(doc.items[0].display, undefined);
});

// 2. Fassung im Abgleich (AC-4)

test("Claim AC-4: App mit Header 1 bekommt die Atemübung mit Abschnitten nicht, sie bleibt waiting; mit 1,2 schon", async (t) => {
  const pool = await migrated(t);
  const routes = appRoutes({ pool, appAccount: async (req) => req.headers.get("X-Test-Account") ?? undefined });
  const answer = await json(await connect(t, pool, HENNING), "breath_create", wimHof());
  assert.equal((await routes[CLAIM](claimRequest("1"))).status, 204, "Header 1 darf die /2-Lieferung nicht sehen");
  assert.equal((await stored(pool, answer.deliveryId)).state, "waiting");
  const res = await routes[CLAIM](claimRequest("1,2"));
  assert.equal(res.status, 200);
  assert.equal(((await res.json()) as { deliveryId: string }).deliveryId, answer.deliveryId);
});

// 3. Ablehnungen (AC-4, AC-9): isError, Feldpfad, „Ausweg:“, nichts gespeichert

const wimWith = (edit: (p: Doc) => void): Doc => { const p = deep(wimHof()); edit(p); return p; };
const sec = (inhale: number, exhale: number, over: Doc = {}): Doc => ({ inhaleSeconds: inhale, exhaleSeconds: exhale, ...over });

const rejections: [string, Doc, string, RegExp?][] = [
  ["31 Abschnitte (S5, Grenze 30)", wimWith((p) => { p.rounds = 1; p.sections = Array.from({ length: 31 }, () => sec(4, 6)); }), "/items/0/sections", /31 Abschnitte.*1 bis 30/s],
  ["sections und flache Atemzeiten zugleich", wimWith((p) => { p.inhaleSeconds = 4; p.exhaleSeconds = 4; }), "/items/0", /sections.*Atemzeiten/s],
  ["Halten bis Tippen mit weiterem Feld", wimWith((p) => { p.sections[1] = { untilTap: true, inhaleSeconds: 4 }; }), "/items/0/sections/1", /untilTap.*inhaleSeconds/s],
  ["untilTap false", wimWith((p) => { p.sections[1] = { untilTap: false }; }), "/items/0/sections/1/untilTap", /nur „true“/],
  ["kein Atem-Abschnitt", wimWith((p) => { p.rounds = 1; p.sections = [{ untilTap: true }]; }), "/items/0/sections", /keinen Abschnitt mit Atem oder Stille/],
  ["ausgerollt 32 Abschnitte", wimWith((p) => { p.rounds = 8; p.sections = [sec(1, 1), { untilTap: true }, sec(1, 1), { untilTap: true }]; }), "/items/0/sections", /32/],
  ["Gesamtzeit über 3600 s", wimWith((p) => { p.rounds = 2; p.sections = [sec(31, 31, { rounds: 30 }), { untilTap: true }]; }), "/items/0", /3720/],
  ["display nicht circle", wimWith((p) => { p.display = "rings"; }), "/items/0/display", /nur „circle“/],
  ["text im Abschnitt über 300 Zeichen (S5)", wimWith((p) => { p.sections[0].text = "A".repeat(301); }), "/items/0/sections/0/text", /länger als 300/],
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

// 4. Seit S5 (#212) angenommen: sechs Abschnitte und ein Satz im Atem-Abschnitt

for (const [label, input] of [
  ["sechs Abschnitte", wimWith((p) => { p.rounds = 1; p.sections = Array.from({ length: 6 }, () => sec(4, 6)); })],
  ["text im Atem-Abschnitt", wimWith((p) => { p.sections[0].text = "Atme ruhig."; })],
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
