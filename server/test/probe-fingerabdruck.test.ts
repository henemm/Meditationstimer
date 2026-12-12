// #241 Nachträge (AC-2): Fingerabdruck der Beschreibung (INSTRUCTIONS + Werkzeugliste) lokal und aus einer JSON-Datei gleich gerechnet.
// Spec: DOCS/specs/fast/feat-241-nachtraege.md, Entscheidung 2. Kein Postgres, kein Netz, kein Modell.
import { test } from "node:test";
import assert from "node:assert/strict";
import { mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { beschreibungAusDatei, fingerabdruck, type Beschreibung } from "./probe/fingerabdruck.ts";
import { connect, type Doc } from "./mcp-client.ts";

async function lokal(t: Parameters<typeof connect>[0]): Promise<{ beschreibung: Beschreibung; tools: Doc[]; instructions: string }> {
  const client = await connect(t, null as never);
  const { tools } = await client.listTools();
  const instructions = client.getInstructions() ?? "";
  const beschreibung = { instructions, werkzeuge: tools.map((w: Doc) => ({ name: w.name, description: w.description, inputSchema: w.inputSchema })) };
  return { beschreibung, tools: tools as Doc[], instructions };
}

function datei(t: { after: (f: () => void) => void }, inhalt: unknown): string {
  const ordner = mkdtempSync(join(tmpdir(), "fingerabdruck-"));
  t.after(() => rmSync(ordner, { recursive: true, force: true }));
  const pfad = join(ordner, "betrieb.json");
  writeFileSync(pfad, JSON.stringify(inhalt, null, 2));
  return pfad;
}

test("AC-2: lokale Beschreibung und dieselbe Beschreibung als JSON-Datei (tools/list + instructions) ergeben denselben Fingerabdruck", async (t) => {
  const { beschreibung, tools, instructions } = await lokal(t);
  assert.ok(beschreibung.werkzeuge.length > 5, "Werkzeugliste leer");
  const wert = fingerabdruck(beschreibung);
  assert.match(wert, /^[0-9a-f]{64}$/, "Fingerabdruck ist kein sha256 in Hex");
  const pfad = datei(t, { instructions, tools });
  assert.equal(fingerabdruck(beschreibungAusDatei(pfad)), wert);
});

test("AC-2: ein geändertes Zeichen in einer description ergibt einen anderen Fingerabdruck", async (t) => {
  const { beschreibung, tools, instructions } = await lokal(t);
  const geaendert = tools.map((w, i) => (i === 0 ? { ...w, description: `${w.description}.` } : w));
  assert.notEqual(fingerabdruck(beschreibungAusDatei(datei(t, { instructions, tools: geaendert }))), fingerabdruck(beschreibung));
});

test("AC-2: geänderte INSTRUCTIONS ergeben einen anderen Fingerabdruck", async (t) => {
  const { beschreibung, tools, instructions } = await lokal(t);
  assert.notEqual(fingerabdruck(beschreibungAusDatei(datei(t, { instructions: `${instructions} `, tools }))), fingerabdruck(beschreibung));
});

test("AC-2: die Reihenfolge der Werkzeuge und der Schlüssel ändert den Fingerabdruck nicht", async (t) => {
  const { beschreibung, tools, instructions } = await lokal(t);
  const umgedreht = [...tools].reverse().map((w) => Object.fromEntries(Object.entries(w).reverse()));
  assert.equal(fingerabdruck(beschreibungAusDatei(datei(t, { tools: umgedreht, instructions }))), fingerabdruck(beschreibung));
});

test("AC-2: Datei ohne instructions oder ohne tools wird abgelehnt", (t) => {
  assert.throws(() => beschreibungAusDatei(datei(t, { tools: [] })), /instructions/);
  assert.throws(() => beschreibungAusDatei(datei(t, { instructions: "x" })), /tools/);
});
