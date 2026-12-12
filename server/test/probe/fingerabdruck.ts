// Fingerabdruck der Beschreibung des Dienstes (#241, Nachtrag 2, AC-2): sha256 über kanonisches JSON (Schlüssel sortiert) aus
// {instructions, werkzeuge: [{name, description, inputSchema}] nach Name sortiert}. Dieselbe Rechnung für die lokale Beschreibung
// (server/test/probe/auftraege.ts, Stand-Zeile des Protokolls) und für die im Gerätelauf über die Verbindung gelesene Liste.
//
// Aufruf: node server/test/probe/fingerabdruck.ts <datei.json>
//   Datei in der Form der Antwort von tools/list plus instructions: {"instructions": "…", "tools": [{name, description, inputSchema, …}]}
//   (statt "tools" auch "werkzeuge"; weitere Felder der Werkzeuge zählen nicht). Ausgabe: der Fingerabdruck (64 Zeichen Hex).
import { createHash } from "node:crypto";
import { readFileSync } from "node:fs";
import { resolve } from "node:path";

type Doc = Record<string, any>;
export type Werkzeug = { name: string; description?: string; inputSchema?: unknown };
export type Beschreibung = { instructions: string; werkzeuge: Werkzeug[] };

// JSON mit sortierten Schlüsseln auf jeder Ebene; Reihenfolge in Arrays bleibt (sie ist Teil des Schemas).
export function kanonisch(wert: unknown): string {
  if (Array.isArray(wert)) return `[${wert.map((x) => kanonisch(x === undefined ? null : x)).join(",")}]`;
  if (wert !== null && typeof wert === "object") {
    const paare = Object.keys(wert as Doc).filter((k) => (wert as Doc)[k] !== undefined).sort().map((k) => `${JSON.stringify(k)}:${kanonisch((wert as Doc)[k])}`);
    return `{${paare.join(",")}}`;
  }
  return JSON.stringify(wert);
}

export function fingerabdruck(b: Beschreibung): string {
  const werkzeuge = b.werkzeuge
    .map((w) => ({ name: w.name, description: w.description, inputSchema: w.inputSchema }))
    .sort((x, y) => (x.name < y.name ? -1 : x.name > y.name ? 1 : 0));
  return createHash("sha256").update(kanonisch({ instructions: b.instructions, werkzeuge })).digest("hex");
}

export function beschreibungAusJson(doc: Doc): Beschreibung {
  if (typeof doc?.instructions !== "string") throw new Error("instructions (Text) fehlt in der Beschreibung");
  const liste = doc.tools ?? doc.werkzeuge;
  if (!Array.isArray(liste)) throw new Error("tools (Werkzeugliste wie tools/list) fehlt in der Beschreibung");
  return { instructions: doc.instructions, werkzeuge: liste as Werkzeug[] };
}

export function beschreibungAusDatei(pfad: string): Beschreibung {
  return beschreibungAusJson(JSON.parse(readFileSync(pfad, "utf8")));
}

if (process.argv[1] && resolve(process.argv[1]) === import.meta.filename) {
  const datei = process.argv[2];
  if (!datei) {
    console.error("Aufruf: node server/test/probe/fingerabdruck.ts <datei.json>");
    process.exit(2);
  }
  console.log(fingerabdruck(beschreibungAusDatei(datei)));
}
