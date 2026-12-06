// S1 Workout: Teile, Wiederholungen und Seiten (Issue #193), Teil Dienst: TDD RED.
// Spec: DOCS/specs/features/feature-193-workout-teile.md, Test Plan Punkt 3 (AC-4, AC-5). Muster: mcp-write.test.ts, app-routes.test.ts.
import { test } from "node:test";
import assert from "node:assert/strict";
import { randomUUID } from "node:crypto";
import { readFileSync } from "node:fs";
import { join } from "node:path";
import type pg from "pg";
import { migrate } from "../src/migrate.ts";
import { appRoutes } from "../src/app-routes.ts";
import { listDeliveries } from "../src/deliveries.ts";
import { catalogDoc } from "../src/read-tools.ts";
import { validateDelivery } from "../../Contracts/validator/src/index.ts";
import { freshPool } from "./db.ts";
import { call, connect, json, type Doc, type T } from "./mcp-client.ts";

const root = join(import.meta.dirname, "..", "..");
const migrations = join(import.meta.dirname, "..", "migrations");
const HENNING = "henning";
const CLAIM = "/app/deliveries/claim";

const read = (...parts: string[]): any => JSON.parse(readFileSync(join(root, ...parts), "utf8"));
const vertragInput = (file: string): Doc => read("Contracts", "deliveries", "vertrag", file).input;
const validFile = (file: string): Doc => read("Contracts", "deliveries", "valid", file);
const kraft = (): Doc => vertragInput("s1-kraft-zu-hause.json");
const deep = <V,>(v: V): V => JSON.parse(JSON.stringify(v));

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

// 1. Annahme mit Teilen, Wiederholungen und Seiten; Umschlag /2

test("program_create: Kraft zu Hause (Teile, reps, bothSides) wird angenommen und mit /2 gespeichert", async (t) => {
  const pool = await migrated(t);
  const client = await connect(t, pool, HENNING);
  const input = kraft();
  const { text, isError } = await call(client, "program_create", input);
  assert.equal(isError, false, text);
  const answer = JSON.parse(text);
  assert.equal(answer.state, "waiting");
  const doc = (await stored(pool, answer.deliveryId)).delivery as Doc;
  assert.equal(doc.format, "hhhaven.delivery/2");
  assert.deepEqual(validateDelivery(doc).errors, []);
  const { why, ...fields } = input;
  assert.equal(doc.why, why);
  assert.deepEqual(doc.items, [{ kind: "program", itemId: answer.itemId, revision: 1, ...fields }]);
});

test("program_create: AC-5 gespeicherter Eintrag gleicht program-kraft-zu-hause.json (ohne Kennungen und Zeitstempel)", async (t) => {
  const pool = await migrated(t);
  const client = await connect(t, pool, HENNING);
  const answer = await json(client, "program_create", kraft());
  const doc = (await stored(pool, answer.deliveryId)).delivery as Doc;
  const file = validFile("program-kraft-zu-hause.json").delivery;
  const strip = (item: Doc) => { const { itemId, ...rest } = item; return rest; };
  assert.deepEqual(strip(doc.items[0]), strip(file.items[0]));
  assert.equal(doc.format, file.format);
  assert.equal(doc.why, file.why);
});

test("program_create: Programm im Bestandsformat bleibt hhhaven.delivery/1", async (t) => {
  const pool = await migrated(t);
  const client = await connect(t, pool, HENNING);
  const tabata = vertragInput("zusatz-s1-tabata-klassisch.json");
  const answer = await json(client, "program_create", tabata);
  const doc = (await stored(pool, answer.deliveryId)).delivery as Doc;
  assert.equal(doc.format, "hhhaven.delivery/1");
});

for (const [label, file] of [["Hüfte öffnen (bothSides)", "zusatz-s1-huefte-oeffnen.json"], ["Physio (parts, reps, bothSides, hint)", "zusatz-s1-physio-ruecken.json"]] as const) {
  test(`program_create: ${label} wird angenommen und mit /2 gespeichert`, async (t) => {
    const pool = await migrated(t);
    const { text, isError } = await call(await connect(t, pool, HENNING), "program_create", vertragInput(file));
    assert.equal(isError, false, text);
    const doc = (await stored(pool, JSON.parse(text).deliveryId)).delivery as Doc;
    assert.equal(doc.format, "hhhaven.delivery/2");
  });
}

// 2. Fassung im Abgleich (AC-4)

test("Claim AC-4: App mit Header 1 bekommt die Lieferung mit Teilen nicht, sie bleibt waiting; mit 1,2 schon", async (t) => {
  const pool = await migrated(t);
  const routes = appRoutes({ pool, appAccount: async (req) => req.headers.get("X-Test-Account") ?? undefined });
  const answer = await json(await connect(t, pool, HENNING), "program_create", kraft());
  assert.equal((await routes[CLAIM](claimRequest("1"))).status, 204, "Header 1 darf die /2-Lieferung nicht sehen");
  assert.equal((await stored(pool, answer.deliveryId)).state, "waiting");
  const res = await routes[CLAIM](claimRequest("1,2"));
  assert.equal(res.status, 200);
  assert.equal(((await res.json()) as { deliveryId: string }).deliveryId, answer.deliveryId);
});

// 3. Ablehnungen: Pfad, Ausweg, nichts gespeichert

const part = (name: string, rounds: number, steps: Doc[]): Doc => ({ name, rounds, steps });
const timed = (over: Doc = {}): Doc => ({ exerciseId: "builtin.planke", workSeconds: 30, restSeconds: 10, ...over });
const withParts = (parts: Doc[]): Doc => ({ name: "Teile", symbol: "💪", parts, why: "Probe." });

const kraftWith = (edit: (p: Doc) => void): Doc => { const p = deep(kraft()); edit(p); return p; };
const manySteps = (n: number, over: Doc = {}): Doc[] => Array.from({ length: n }, () => timed(over));

const rejections: [string, Doc, string, RegExp?][] = [
  ["Schritt ohne Ende (weder workSeconds noch reps)", kraftWith((p) => { delete p.parts[1].steps[0].reps; }), "/items/0/parts/1/steps/0", /weder.*workSeconds.*reps/s],
  ["Schritt mit workSeconds und reps", kraftWith((p) => { p.parts[1].steps[0].workSeconds = 30; }), "/items/0/parts/1/steps/0", /workSeconds.*reps/s],
  ["parts zusammen mit rounds und steps", kraftWith((p) => { p.rounds = 2; p.steps = [timed()]; }), "/items/0", /parts.*rounds/s],
  ["weder parts noch rounds und steps", kraftWith((p) => { delete p.parts; }), "/items/0", /parts.*rounds/s],
  ["9 Teile", withParts(Array.from({ length: 9 }, (_, i) => part(`Teil ${i + 1}`, 1, [timed()]))), "/items/0/parts", /1 bis 8/],
  ["121 ausgerollte Schritte", withParts([part("A", 3, manySteps(40)), part("B", 1, manySteps(1))]), "/items/0/parts", /121/],
  ["Gesamtzeit über 14 400 s", withParts([part("Lang", 1, manySteps(13, { workSeconds: 600, restSeconds: 600 }))]), "/items/0", /14400/],
  ["reps 0", withParts([part("A", 1, [{ exerciseId: "builtin.planke", reps: 0, restSeconds: 10 }])]), "/items/0/parts/0/steps/0/reps", /1 bis 99/],
  ["reps 100", withParts([part("A", 1, [{ exerciseId: "builtin.planke", reps: 100, restSeconds: 10 }])]), "/items/0/parts/0/steps/0/reps", /1 bis 99/],
  ["bothSides kein Wahrheitswert", withParts([part("A", 1, [timed({ bothSides: "ja" })])]), "/items/0/parts/0/steps/0/bothSides"],
];
for (const [label, input, path, extra] of rejections) {
  test(`Ablehnung: ${label} -> isError, Pfad ${path}, Ausweg, nichts gespeichert`, async (t) => {
    const pool = await migrated(t);
    const { text, isError } = await call(await connect(t, pool, HENNING), "program_create", input);
    assert.equal(isError, true, `wurde angenommen: ${text}`);
    assert.ok(text.includes(path), `Pfad ${path} fehlt in: ${text}`);
    assert.match(text, /Ausweg:/);
    if (extra !== undefined) assert.match(text, extra);
    assert.deepEqual(await listDeliveries(pool, HENNING), []);
  });
}

// 4. Summen über Teile (read-tools, Abschrift-Eintrag mit parts)

test("catalog: Kraft zu Hause zählt 12 Schritte und 560 s über alle Teile", () => {
  const item = validFile("program-kraft-zu-hause.json").delivery.items[0];
  const { kind, itemId, revision, ...fields } = item;
  const entry = { id: itemId, origin: "claude", ...fields };
  const transcript = { version: 2, generatedAt: new Date().toISOString(), exercises: [], programs: [entry], breaths: [], deliveries: [] };
  const doc = catalogDoc(transcript as any, { kind: "program" });
  const row = (doc.items as Doc[])[0];
  assert.equal(row.steps, 12, JSON.stringify(row));
  assert.equal(row.durationSeconds, 560, JSON.stringify(row));
});
