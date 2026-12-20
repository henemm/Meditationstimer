// #337 AC-3: Beschreibungen und Vertragstexte nennen das Tagebuch der App und die Grenze von 90 Tagen: TDD RED.
// Spec: docs/specs/fast/feat-337-abschrift-tagebuch.md (AC-3)
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { freshPool } from "./db.ts";
import { migrate } from "../src/migrate.ts";
import { connect } from "./mcp-client.ts";

const ROOT = join(import.meta.dirname, "..", "..");
/** Datei als ein Text mit einfachen Leerzeichen, damit Zeilenumbrüche mitten im Satz nichts ändern. */
const flat = (rel: string): string => readFileSync(join(ROOT, rel), "utf8").replace(/\s+/g, " ");

const SATZ = "Serien, Minuten und selbstfüllende Karten rechnet die App aus ihrem eigenen Tagebuch der letzten 90 Tage, nicht aus Apple Health; laufende und längste Serie sind darum höchstens 90 Tage.";

test("Beschreibung von history: nennt das Tagebuch der letzten 90 Tage als Quelle, nicht mehr „Health nicht lesbar“", async (t) => {
  const pool = await freshPool(t);
  await migrate(pool, join(import.meta.dirname, "..", "migrations"));
  const client = await connect(t, pool, "konto-a");
  const description = (await client.listTools()).tools.find((x) => x.name === "history")?.description ?? "";
  assert.ok(description.includes(SATZ), "Beschreibung von history trägt den Satz zum Tagebuch nicht wörtlich");
  assert.ok(!description.includes("Health nicht lesbar"), "„Health nicht lesbar“ darf nicht mehr vorkommen");
});

test("Schema: history.streaks trägt eine Beschreibung mit Tagebuch und 90", () => {
  const schema = JSON.parse(readFileSync(join(ROOT, "Contracts/transcript/transcript-v2.schema.json"), "utf8"));
  const description: unknown = schema.$defs?.history?.properties?.streaks?.description
    ?? schema.properties?.history?.properties?.streaks?.description;
  assert.equal(typeof description, "string", "history.streaks hat keine description");
  assert.ok((description as string).includes("Tagebuch"), "description nennt das Tagebuch nicht");
  assert.ok((description as string).includes("90"), "description nennt die 90 nicht");
});

for (const rel of [
  "openspec/specs/integrations/claude-rueckblick.md",
  "openspec/specs/integrations/claude-gewohnheit-stufenplan.md",
  "DOCS/vertrag/lieferformat.md",
]) {
  test(`${rel}: Tagebuch der App und 90 Tage als Quelle, „Health nicht lesbar“ entfällt`, () => {
    const text = flat(rel);
    assert.ok(text.includes("Tagebuch der App"), "nennt das Tagebuch der App nicht");
    assert.ok(text.includes("90 Tage"), "nennt 90 Tage nicht");
    assert.ok(!/(wenn )?Health nicht lesbar/.test(text), "„Health nicht lesbar“ kommt noch vor");
  });
}
