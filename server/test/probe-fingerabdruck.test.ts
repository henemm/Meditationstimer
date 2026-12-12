// #241 Nachträge (AC-2): Fingerabdruck der Beschreibung (INSTRUCTIONS + Werkzeugliste) lokal und aus einer JSON-Datei gleich gerechnet.
// Spec: DOCS/specs/fast/feat-241-nachtraege.md, Entscheidung 2. Kein Postgres, kein Netz, kein Modell.
import { test } from "node:test";
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { beschreibungAusDatei, fingerabdruck, PROTOKOLL, standWert, vergleichen, type Beschreibung } from "./probe/fingerabdruck.ts";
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

// #241 Gerätelauf startklar (DOCS/specs/fast/feat-241-geraetelauf-bereit.md, AC-2 bis AC-4): Vergleich als Befehl
// `node server/test/probe/fingerabdruck.ts <datei> --vergleich [<wert>]`, Exit 0 gleich, 1 abweichend, 2 kaputte Eingabe.
const BEFEHL = join(import.meta.dirname, "probe", "fingerabdruck.ts");
function vergleich(...args: string[]): { code: number | null; text: string } {
  const lauf = spawnSync(process.execPath, [BEFEHL, ...args], { encoding: "utf8" });
  return { code: lauf.status, text: `${lauf.stdout}${lauf.stderr}` };
}

test("AC-2 (Vergleich): ein geändertes Zeichen in einer description ergibt Exit 1 mit beiden Werten", async (t) => {
  const { beschreibung, tools, instructions } = await lokal(t);
  const wert = fingerabdruck(beschreibung);
  const geaendert = tools.map((w, i) => (i === 0 ? { ...w, description: `${w.description}`.replace(/.$/, "#") } : w));
  const pfad = datei(t, { instructions, tools: geaendert });
  const ist = fingerabdruck(beschreibungAusDatei(pfad));
  const { code, text } = vergleich(pfad, "--vergleich", wert);
  assert.equal(code, 1, text);
  assert.ok(text.includes(wert) && text.includes(ist), `beide Werte fehlen in der Ausgabe: ${text}`);
});

test("AC-3 (Vergleich): Zusatzfelder wie vom MCP Inspector ändern nichts, Exit 0 mit „gleich: <wert>“", async (t) => {
  const { beschreibung, tools, instructions } = await lokal(t);
  const wert = fingerabdruck(beschreibung);
  const inspector = tools.map((w) => ({
    ...w, title: `Titel ${w.name}`, annotations: { readOnlyHint: true }, outputSchema: { type: "object" }, _meta: { x: 1 }, execution: { taskSupport: "forbidden" },
  }));
  const pfad = datei(t, { protocolVersion: "2025-06-18", serverInfo: { name: "x", version: "1" }, capabilities: {}, nextCursor: null, _meta: {}, instructions, tools: inspector });
  const { code, text } = vergleich(pfad, "--vergleich", wert);
  assert.equal(code, 0, text);
  assert.equal(text.trim(), `gleich: ${wert}`);
});

test("AC-4 (Vergleich): kaputte Eingabe endet mit Exit 2", (t) => {
  const gut = "a".repeat(64);
  const ordner = mkdtempSync(join(tmpdir(), "fingerabdruck-"));
  t.after(() => rmSync(ordner, { recursive: true, force: true }));
  const keinJson = join(ordner, "kaputt.json");
  writeFileSync(keinJson, "kein json {");
  const ok = datei(t, { instructions: "x", tools: [{ name: "a", description: "b", inputSchema: {} }] });
  assert.equal(vergleich(join(ordner, "fehlt.json"), "--vergleich", gut).code, 2, "fehlende Datei");
  assert.equal(vergleich(keinJson, "--vergleich", gut).code, 2, "kein JSON");
  assert.equal(vergleich(datei(t, { tools: [] }), "--vergleich", gut).code, 2, "instructions fehlt");
  assert.equal(vergleich(datei(t, { instructions: "x" }), "--vergleich", gut).code, 2, "tools fehlt");
  assert.equal(vergleich(ok, "--vergleich", "abc").code, 2, "Wert zu kurz");
  assert.equal(vergleich(ok, "--vergleich", "g".repeat(64)).code, 2, "Wert kein Hex");
});

test("AC-4 (Vergleich): ohne Wert gilt der Fingerabdruck der Stand-Zeile von DOCS/probe/protokoll-lokal.md; fehlt sie, Exit 2", (t) => {
  const protokoll = readFileSync(PROTOKOLL, "utf8");
  const soll = standWert(protokoll);
  assert.match(soll, /^[0-9a-f]{64}$/);
  const pfad = datei(t, { instructions: "x", tools: [{ name: "a", description: "b", inputSchema: {} }] });
  const ist = fingerabdruck(beschreibungAusDatei(pfad));
  const { code, text } = vergleich(pfad, "--vergleich");
  assert.equal(code, ist === soll ? 0 : 1, text);
  assert.ok(text.includes(soll), `Wert der Stand-Zeile fehlt in der Ausgabe: ${text}`);
  assert.throws(() => standWert("# Protokoll\n\n- Lauf: ohne Stand-Zeile\n"), /Stand-Zeile/);
  const ohne = join(mkdtempSync(join(tmpdir(), "fingerabdruck-")), "protokoll.md");
  t.after(() => rmSync(join(ohne, ".."), { recursive: true, force: true }));
  writeFileSync(ohne, "# Protokoll\n\n- Lauf: ohne Stand-Zeile\n");
  assert.equal(vergleichen(pfad, undefined, ohne).code, 2);
  assert.equal(vergleichen(pfad, soll, ohne).code, ist === soll ? 0 : 1, "mit Wert wird das Protokoll nicht gelesen");
});
