// S5 Meditation: Satz je Abschnitt, leise Glocke, bis 30 Abschnitte (Issue #212), Teil Dienst: TDD RED.
// Spec: DOCS/specs/features/feature-212-meditation-satz.md, Test Plan Punkt 6 (AC-7). Muster: meditation-stille.test.ts (S4).
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { join } from "node:path";
import type pg from "pg";
import { migrate } from "../src/migrate.ts";
import { listDeliveries } from "../src/deliveries.ts";
import { validateDelivery } from "../../Contracts/validator/src/index.ts";
import { freshPool } from "./db.ts";
import { call, connect, json, type Doc, type T } from "./mcp-client.ts";

const root = join(import.meta.dirname, "..", "..");
const migrations = join(import.meta.dirname, "..", "migrations");
const HENNING = "henning";

const read = (...parts: string[]): any => JSON.parse(readFileSync(join(root, ...parts), "utf8"));
const koerperreise = (): Doc => read("Contracts", "deliveries", "vertrag", "s5-koerperreise-am-abend.json").input;
const deep = <V,>(v: V): V => JSON.parse(JSON.stringify(v));
const withReise = (edit: (p: Doc) => void): Doc => { const p = deep(koerperreise()); edit(p); return p; };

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

/** Fehlercodes, die der Prüfer für dieselbe Eingabe als Lieferung meldet (Code ↔ Meldung des Dienstes). */
function validatorKeys(input: Doc): string[] {
  const { why, ...fields } = input;
  const delivery = {
    format: "hhhaven.delivery/2", deliveryId: "6f1c2a9e-3b7d-4c11-9a0e-5d2f8b4e7a10", source: "claude",
    createdAt: "2026-12-06T10:15:00Z", why, items: [{ kind: "breath", itemId: "claude.koerperreise-probe", revision: 1, ...fields }],
  };
  return validateDelivery(delivery).errors.map((e) => `${e.code} @ ${e.path}`).sort();
}

// 1. Lieferprobe Körperreise am Abend (AC-7): angenommen, Umschlag /2, gleich dem Beispiel in valid/

test("breath_create: Körperreise am Abend (8 Abschnitte, Satz je Abschnitt, leise Glocke) wird angenommen und mit /2 gespeichert", async (t) => {
  const pool = await migrated(t);
  const input = koerperreise();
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
  const sections = (doc.items[0] as Doc).sections as Doc[];
  assert.equal(sections.length, 8);
  for (const s of sections) {
    assert.ok(typeof s.text === "string" && s.text.length > 0, "Satz je Abschnitt gespeichert");
    assert.equal(s.bell?.soft, true, "leise Glocke gespeichert");
  }
});

test("breath_create: gespeicherter Eintrag zu s5-koerperreise-am-abend.json gleicht valid/breath-koerperreise-am-abend.json (ohne Kennungen und Zeitstempel)", async (t) => {
  const pool = await migrated(t);
  const answer = await json(await connect(t, pool, HENNING), "breath_create", koerperreise());
  const doc = (await stored(pool, answer.deliveryId)).delivery as Doc;
  const file = read("Contracts", "deliveries", "valid", "breath-koerperreise-am-abend.json").delivery;
  const strip = (item: Doc) => { const { itemId, ...rest } = item; return rest; };
  assert.deepEqual(strip(doc.items[0]), strip(file.items[0]));
  assert.equal(doc.format, file.format);
  assert.equal(doc.why, file.why);
});

// 2. Die übrigen Raster-Beispiele (AC-6) nimmt der Dienst ebenfalls an

for (const file of ["breath-metta.json", "breath-muskelentspannung.json", "breath-leitsatz-tag.json"]) {
  test(`breath_create: valid/${file} wird angenommen und mit /2 gespeichert`, async (t) => {
    const pool = await migrated(t);
    const ex = read("Contracts", "deliveries", "valid", file).delivery;
    const { kind, itemId, revision, ...fields } = ex.items[0];
    const { text, isError } = await call(await connect(t, pool, HENNING), "breath_create", { ...fields, why: ex.why });
    assert.equal(isError, false, text);
    const doc = (await stored(pool, JSON.parse(text).deliveryId)).delivery as Doc;
    assert.equal(doc.format, "hhhaven.delivery/2");
    assert.deepEqual(doc.items[0].sections, fields.sections);
  });
}

// 3. Ablehnungen (AC-7): isError, Feldpfad, Meldung, „Ausweg:“, nichts gespeichert

const sentence = (n: number) => "A".repeat(n);
const rejections: [string, Doc, string, RegExp, string][] = [
  ["31 Abschnitte", withReise((p) => { p.sections = Array.from({ length: 31 }, () => ({ type: "silence", seconds: 60, text: "Ruhe." })); }),
    "/items/0/sections", /Die Folge hat 31 Abschnitte, erlaubt sind 1 bis 30/, "LIST_SIZE"],
  ["Satz über 300 Zeichen", withReise((p) => { p.sections[0].text = sentence(301); }),
    "/items/0/sections/0/text", /länger als 300/, "TEXT_TOO_LONG"],
  ["Satz nur aus Leerzeichen", withReise((p) => { p.sections[0].text = "   "; }),
    "/items/0/sections/0/text", /leer/, "TEXT_EMPTY"],
  ["Satz leer", withReise((p) => { p.sections[2].text = ""; }),
    "/items/0/sections/2/text", /leer/, "TEXT_EMPTY"],
];
for (const [label, input, path, message, code] of rejections) {
  test(`Ablehnung: ${label} -> isError, Pfad ${path}, Meldung, Ausweg, Code ${code}, nichts gespeichert`, async (t) => {
    const pool = await migrated(t);
    const { text, isError } = await call(await connect(t, pool, HENNING), "breath_create", input);
    assert.equal(isError, true, `wurde angenommen: ${text}`);
    assert.ok(text.includes(path), `Pfad ${path} fehlt in: ${text}`);
    assert.match(text, message);
    assert.match(text, /Ausweg:/);
    assert.deepEqual(validatorKeys(input), [`${code} @ ${path}`], "Prüfer meldet genau diesen Code");
    assert.deepEqual(await listDeliveries(pool, HENNING), []);
  });
}

// 4. Werkzeugbeschreibung (AC-7)

test("Werkzeugbeschreibung breath_create: nicht mehr „fünf Abschnitten“, Abschnitte bis 30 mit Satz und leiser Glocke", async (t) => {
  const tools = (await (await connect(t, await migrated(t), HENNING)).listTools()).tools;
  const tool = tools.find((x) => x.name === "breath_create");
  assert.ok(tool, "breath_create fehlt");
  const all = JSON.stringify({ description: tool.description, inputSchema: tool.inputSchema });
  assert.doesNotMatch(all, /fünf Abschnitten/, "Werkzeugbeschreibung nennt noch „fünf Abschnitten“");
  assert.doesNotMatch(all, /1 bis 5 Abschnitte/, "Feldbeschreibung nennt noch „1 bis 5 Abschnitte“");
  const sections = String((tool.inputSchema as Doc).properties?.sections?.description ?? "");
  assert.match(sections, /1 bis 30 Abschnitte/, `sections nennt die Grenze 30 nicht: ${sections}`);
  assert.match(sections, /\btext\b/, "sections nennt den Satz je Abschnitt (text) nicht");
  assert.match(sections, /soft/, "sections nennt die leise Glocke (soft) nicht");
});
