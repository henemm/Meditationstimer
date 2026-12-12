// Fingerabdruck der Beschreibung des Dienstes (#241, Nachtrag 2, AC-2): sha256 über kanonisches JSON (Schlüssel sortiert) aus
// {instructions, werkzeuge: [{name, description, inputSchema}] nach Name sortiert}. Dieselbe Rechnung für die lokale Beschreibung
// (server/test/probe/auftraege.ts, Stand-Zeile des Protokolls) und für die im Gerätelauf über die Verbindung gelesene Liste.
//
// Aufruf: node server/test/probe/fingerabdruck.ts <datei.json> [--vergleich [<wert>]]
//   Ohne --vergleich: Ausgabe des Fingerabdrucks. Mit --vergleich (#241 Gerätelauf startklar, AC-2 bis AC-4): Vergleich mit <wert>
//   bzw. ohne Wert mit dem Fingerabdruck der Stand-Zeile von DOCS/probe/protokoll-lokal.md. Exit 0 gleich („gleich: <wert>“),
//   1 abweichend (beide Werte), 2 kaputte Eingabe (Datei fehlt, kein JSON, instructions/tools fehlen, keine Stand-Zeile, Wert kein sha256-Hex).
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

export const PROTOKOLL = resolve(import.meta.dirname, "../../../DOCS/probe/protokoll-lokal.md");
const HEX = /^[0-9a-f]{64}$/;

// Fingerabdruck aus der Stand-Zeile („- Stand: Code …, server/ …, Fingerabdruck <sha256>“) eines Protokolls.
export function standWert(protokoll: string): string {
  const zeile = protokoll.split("\n").find((z) => z.startsWith("- Stand:"));
  const wert = zeile?.match(/Fingerabdruck ([0-9a-f]{64})\s*$/)?.[1];
  if (!wert) throw new Error("keine Stand-Zeile mit Fingerabdruck im Protokoll");
  return wert;
}

export type Vergleich = { code: 0 | 1 | 2; ausgabe: string };

export function vergleichen(datei: string, wert?: string, protokoll = PROTOKOLL): Vergleich {
  let soll: string, ist: string;
  try {
    soll = wert ?? standWert(readFileSync(protokoll, "utf8"));
    if (!HEX.test(soll)) throw new Error(`Vergleichswert ist kein sha256 (64 Zeichen Hex): ${soll}`);
    ist = fingerabdruck(beschreibungAusDatei(datei));
  } catch (e) {
    return { code: 2, ausgabe: `kaputte Eingabe: ${(e as Error).message}` };
  }
  if (ist === soll) return { code: 0, ausgabe: `gleich: ${ist}` };
  return { code: 1, ausgabe: `abweichend: Datei ${ist}, erwartet ${soll}` };
}

if (process.argv[1] && resolve(process.argv[1]) === import.meta.filename) {
  const [datei, schalter, wert] = process.argv.slice(2);
  if (!datei || (schalter !== undefined && schalter !== "--vergleich")) {
    console.error("Aufruf: node server/test/probe/fingerabdruck.ts <datei.json> [--vergleich [<wert>]]");
    process.exit(2);
  }
  if (schalter === undefined) {
    console.log(fingerabdruck(beschreibungAusDatei(datei)));
  } else {
    const { code, ausgabe } = vergleichen(datei, wert);
    (code === 0 ? console.log : console.error)(ausgabe);
    process.exit(code);
  }
}
