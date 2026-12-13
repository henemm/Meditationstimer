// Fix #306: Karte mit Frage über die Verbindung lieferbar. Spec: DOCS/specs/fast/fix-306-tracker-schema.md
// Das Eingabeschema von tracker_create deklariert text, answer, fulfilled und rhythm; der Wert geht weiter unverändert an validateDelivery.
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { join } from "node:path";
import type pg from "pg";
import { migrate } from "../src/migrate.ts";
import { listDeliveries } from "../src/deliveries.ts";
import { freshPool } from "./db.ts";
import { call, connect, type Doc, type T } from "./mcp-client.ts";
import { normalized, pair } from "./kette.ts";

const root = join(import.meta.dirname, "..", "..");
const migrations = join(import.meta.dirname, "..", "migrations");
const HENNING = "henning";
const schema: Doc = JSON.parse(readFileSync(join(root, "Contracts", "schema", "delivery-v1.schema.json"), "utf8"));
const TOOLS: Record<string, string> = {
  exercise_define: "exercise", program_create: "program", breath_create: "breath",
  reminder_create: "reminder", challenge_create: "challenge", tracker_create: "tracker",
};
const SET_BY_SERVICE = new Set(["itemId", "kind", "revision"]);

async function migrated(t: T): Promise<pg.Pool> {
  const pool = await freshPool(t);
  await migrate(pool, migrations);
  return pool;
}
async function toolSchemas(t: T): Promise<Record<string, Doc>> {
  const client = await connect(t, await migrated(t), HENNING);
  const { tools } = await client.listTools();
  return Object.fromEntries(tools.map((tool) => [tool.name, tool.inputSchema as Doc]));
}

// ---------- AC-1: Typen und Beschreibungen der vier Felder ----------

test("AC-1: tracker_create deklariert text (string) sowie answer, fulfilled, rhythm (object) mit Beschreibung", async (t) => {
  const props = (await toolSchemas(t)).tracker_create?.properties ?? {};
  const expected: Record<string, string> = { text: "string", answer: "object", fulfilled: "object", rhythm: "object" };
  for (const [name, type] of Object.entries(expected)) {
    assert.ok(props[name], `${name} fehlt im Eingabeschema`);
    assert.equal(props[name].type, type, `${name}: Typ`);
    assert.equal(typeof props[name].description, "string", `${name}: Beschreibung`);
    assert.ok(props[name].description.length > 0, `${name}: Beschreibung leer`);
  }
});

// ---------- AC-2: Abgleich Vertrag ↔ Eingabeschema ----------

test("AC-2: jede Vertragseigenschaft jeder Art ist im Eingabeschema ihres Lieferwerkzeugs deklariert", async (t) => {
  const schemas = await toolSchemas(t);
  const missing: string[] = [];
  for (const [tool, kind] of Object.entries(TOOLS)) {
    const contract = Object.keys(schema.$defs[kind].properties).filter((p) => !SET_BY_SERVICE.has(p));
    assert.ok(contract.length > 0, `${kind}: keine Eigenschaften im Vertrag`);
    const declared = schemas[tool]?.properties ?? {};
    for (const p of contract) if (!(p in declared)) missing.push(`${tool}.${p}`);
  }
  assert.deepEqual(missing, []);
});

// ---------- AC-3: drei Karten über den MCP-Client ----------

for (const file of ["s6-schlaf-check.json", "zusatz-s9-dehnen-zweimal-die-woche.json", "s9-kraft-dreimal-die-woche.json"]) {
  test(`AC-3: ${file} wird mit Objektwerten angenommen und landet unverändert als Lieferung`, async (t) => {
    const probe = pair(file);
    const pool = await migrated(t);
    const { text, isError } = await call(await connect(t, pool, HENNING), "tracker_create", probe.input);
    assert.equal(isError, false, text);
    const { deliveryId } = JSON.parse(text);
    const rows = await listDeliveries(pool, HENNING, { deliveryId });
    assert.equal(rows.length, 1, "Lieferung nicht gespeichert");
    const doc = (rows[0] as unknown as Doc).delivery as Doc;
    assert.deepEqual(normalized(doc), normalized(probe.delivery));
    for (const key of ["answer", "fulfilled", "rhythm"]) {
      if (key in probe.input) assert.deepEqual(doc.items[0][key], probe.input[key], key);
    }
  });
}

// ---------- AC-4: ungültige Werte weiter mit Grund aus validateDelivery ----------

test("AC-4: answer als Text lehnt der Dienst mit dem Grund aus validateDelivery ab, nicht mit Werkzeug-Schemafehler", async (t) => {
  const input = { ...pair("s6-schlaf-check.json").input, answer: "{\"type\":\"scale\",\"note\":true}" };
  const pool = await migrated(t);
  const { text, isError } = await call(await connect(t, pool, HENNING), "tracker_create", input);
  assert.equal(isError, true, text);
  assert.match(text, /answer/);
  assert.match(text, /ein Objekt/);
  assert.match(text, /Ausweg/);
  assert.doesNotMatch(text, /Input validation error|invalid_type/i);
  assert.equal((await listDeliveries(pool, HENNING)).length, 0, "nichts gespeichert");
});
