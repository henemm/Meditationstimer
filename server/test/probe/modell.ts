// Hilfsteil von Scripts/modellprobe.sh (#324): das Modell liefert Gewohnheiten über die echte Verbindung, die Probe wertet aus.
// Je Satz ein eigener `claude -p`-Lauf ohne Vorwissen, der nur den Prüfdienst (kettendienst.ts, 127.0.0.1) kennt und dessen Werkzeuge
// selbst aufruft. Ein Vorsatz zwischen Client und /mcp schreibt jeden Werkzeugaufruf so mit, wie er über die Leitung geht.
// Spec: docs/specs/fast/feat-324-modellprobe.md, Sätze, Prüfregeln und Schnittstelle: DOCS/context/feat-324-modellprobe.md.
//
// Aufruf: node test/probe/modell.ts <dienst|gegenprobe|vorlauf> <auftragsliste> <protokoll>
//   dienst      alle zehn Sätze gegen einen eigenen Prüfdienst (DATABASE_URL, gesetzt von server/scripts/test-local.sh)
//   gegenprobe  nur der Satz `skala`, `answer` fehlt im Eingabeschema von tracker_create (Zustand vor #306), genau ein Lauf
//   vorlauf     alle zehn Sätze gegen den laufenden Prüfdienst unter KETTE_URL; schreibt Konto und Lieferungen nach KETTE_VORLAUF_AUSGABE
//   Umgebung: MODELLPROBE_MODELL (Vorgabe sonnet), MODELLPROBE_STAND_CODE und MODELLPROBE_STAND_SERVER (Stand für den Protokollkopf)
// Exit 0: dienst alle grün oder grün im zweiten Lauf; gegenprobe bestanden; vorlauf wie dienst und je Art eine angenommene Lieferung.
//      1: sonst. 2: falscher Aufruf (auch eine KETTE_URL außerhalb von 127.0.0.1) oder Abbruch (Aufbau, fremde Verbindung, gescheiterter claude-Prozess, abgelehnte Rücknahme,
//      Rücknahme von Lieferungen früherer Sätze durch das Modell); ein Abbruch steht im Protokoll.
import { execFile, spawn } from "node:child_process";
import { createHash, randomUUID } from "node:crypto";
import { existsSync, readFileSync, writeFileSync } from "node:fs";
import { mkdtemp, rm } from "node:fs/promises";
import http from "node:http";
import type { AddressInfo } from "node:net";
import { homedir, tmpdir } from "node:os";
import { join } from "node:path";
import { promisify } from "node:util";
import { Client, StreamableHTTPClientTransport } from "@modelcontextprotocol/client";
import { packageOf } from "../../src/write-tools.ts";
import { startKettendienst } from "../kettendienst.ts";
import { fingerabdruck } from "./fingerabdruck.ts";

type Doc = Record<string, any>;

// ---- Sätze ----

export const ARTEN: readonly string[] = ["zaehler", "ja-nein", "stufen", "bewusstsein", "vermeiden", "skala", "notiz", "woche", "selbstfuellend", "stufenplan"];
const ABSCHNITT = "## Sätze der Modellprobe (#324)";

/** Liest nur den Abschnitt der Modellprobe; jede der zehn Arten genau einmal, sonst Fehler. */
export function saetzeLesen(markdown: string): { art: string; satz: string }[] {
  const zeilen = markdown.split("\n").map((z) => z.trim());
  const start = zeilen.indexOf(ABSCHNITT);
  if (start < 0) throw new Error(`Abschnitt „${ABSCHNITT}“ fehlt in der Auftragsliste`);
  const rest = zeilen.slice(start + 1);
  const ende = rest.findIndex((z) => /^#{1,2} /.test(z));
  const tabelle = (ende < 0 ? rest : rest.slice(0, ende)).filter((z) => z.startsWith("|"));
  if (tabelle[0] !== "| Art | Satz |") throw new Error("Kopfzeile „| Art | Satz |“ fehlt im Abschnitt der Modellprobe");
  const saetze = tabelle.slice(2).map((z) => {
    const [, art, satz] = z.match(/^\| `([^`|]+)` \| ([^|]+) \|$/) ?? [];
    if (art === undefined || satz === undefined) throw new Error(`Unlesbare Tabellenzeile: ${z}`);
    if (!ARTEN.includes(art)) throw new Error(`Unbekannte Art: ${art}`);
    return { art, satz: satz.trim() };
  });
  for (const art of ARTEN) {
    const anzahl = saetze.filter((s) => s.art === art).length;
    if (anzahl !== 1) throw new Error(`Art ${art}: ${anzahl} Sätze statt genau einem`);
  }
  return saetze;
}

// ---- Wertung ----

/** Ein Werkzeugaufruf, wie er über die Leitung ging. */
export type Aufruf = { name: string; arguments: any; angenommen: boolean; antwort: string; itemId?: string };

const LESEWERKZEUGE = new Set(["overview", "catalog", "show", "forms", "delivery_status", "history"]);
const lieferaufrufe = (aufrufe: Aufruf[]) => aufrufe.filter((a) => !LESEWERKZEUGE.has(a.name));
const werkzeugFuer = (art: string) => (art === "stufenplan" ? "challenge_create" : "tracker_create");

// Felder, die ein Objekt oder eine Liste sein müssen; als Text ist der Lauf rot (Muster #306).
const STRUKTURFELDER = ["answer", "levels", "joker", "rhythm", "stages", "answer.goal"];
/** Dazu Inhalt und Ziel jeder Stufe eines Stufenplans. */
const strukturfelder = (a: Aufruf): string[] => {
  const stufen: unknown[] = Array.isArray(a.arguments?.stages) ? a.arguments.stages : [];
  return [...STRUKTURFELDER, ...stufen.flatMap((_, i) => [`stages.${i}.content`, `stages.${i}.content.goal`])];
};
const alsText = (feld: string) => `\`${feld}\` kam als Text an`;
const wert = (args: any, pfad: string): unknown => pfad.split(".").reduce((v, teil) => v?.[teil], args);

// Prüfregel je Art: Pfad im Aufruf und erwarteter Wert (Eckzahlen der Schnittstelle).
const REGELN: Record<string, [pfad: string, soll: unknown][]> = {
  zaehler: [["type", "good"], ["mode", "counter"], ["dailyGoal", 5]],
  "ja-nein": [["type", "good"], ["mode", "yesNo"]],
  stufen: [["levels.length", 3], ["joker.earnEveryDays", 7], ["joker.maxOnHand", 3]],
  bewusstsein: [["type", "saboteur"], ["mode", "awareness"]],
  vermeiden: [["type", "saboteur"], ["mode", "avoidance"]],
  skala: [["answer.type", "scale"], ["answer.note", true]],
  notiz: [["answer.type", "note"]],
  woche: [["rhythm.unit", "week"], ["rhythm.times", 2]],
  selbstfuellend: [["answer.type", "auto"], ["answer.goal.type", "meditation"], ["answer.goal.minutes", 10], ["rhythm.unit", "week"], ["rhythm.times", 4]],
  stufenplan: [
    ["stages.length", 2],
    ["stages.0.days", 3], ["stages.0.content.type", "impulses"],
    ["stages.1.days", 4], ["stages.1.content.type", "goal"], ["stages.1.content.goal.type", "meditation"], ["stages.1.content.goal.minutes", 5],
  ],
};
// `length` gibt es auch an Texten: diese Felder müssen wirklich Listen sein.
const LISTEN = ["levels", "stages"];

/** Grün nur bei genau einer angenommenen Lieferung mit richtigem Werkzeug und erfüllter Prüfregel, und nie mit einem Strukturfeld als Text. */
export function bewerten(art: string, aufrufe: Aufruf[]): { gruen: boolean; gruende: string[] } {
  const regeln = REGELN[art];
  if (regeln === undefined) throw new Error(`Unbekannte Art: ${art}`);
  const lieferungen = lieferaufrufe(aufrufe);
  const gruende = [...new Set(lieferungen.flatMap((a) => strukturfelder(a).filter((feld) => typeof wert(a.arguments, feld) === "string")))].map(alsText);
  const angenommen = lieferungen.filter((a) => a.angenommen);
  if (angenommen.length === 0) gruende.push(`keine angenommene Lieferung (${lieferungen.length} abgelehnt)`);
  if (angenommen.length > 1) gruende.push(`${angenommen.length} angenommene Lieferungen statt genau einer`);
  if (angenommen.length === 1) {
    const { name, arguments: args } = angenommen[0];
    if (name !== werkzeugFuer(art)) gruende.push(`falsches Werkzeug \`${name}\`, erwartet \`${werkzeugFuer(art)}\``);
    else {
      for (const [pfad, soll] of regeln) {
        const ist = wert(args, pfad);
        if (ist !== soll) gruende.push(`\`${pfad}\` ist ${JSON.stringify(ist) ?? "nicht gesetzt"}, erwartet ${JSON.stringify(soll)}`);
      }
      for (const feld of LISTEN) {
        if (regeln.some(([pfad]) => pfad.startsWith(`${feld}.`)) && !Array.isArray(args?.[feld])) gruende.push(`\`${feld}\` ist keine Liste`);
      }
    }
  }
  return { gruen: gruende.length === 0, gruende };
}

/** Nur bestanden, wenn der Skala-Lauf rot ist, weil `answer` als Text ankam. */
export function gegenprobeBestanden(aufrufe: Aufruf[]): { bestanden: boolean; grund: string } {
  const { gruen, gruende } = bewerten("skala", aufrufe);
  if (gruen) return { bestanden: false, grund: "Der Lauf ist grün, obwohl `answer` im Eingabeschema fehlt" };
  if (!gruende.includes(alsText("answer"))) return { bestanden: false, grund: `Rot aus anderem Grund: ${gruende.join("; ")}` };
  return { bestanden: true, grund: gruende.join("; ") };
}

export type Ergebnis = "grün" | "grün im zweiten Lauf" | "rot";

/** Urteil des Vorlaufs: 0 nur, wenn jede Art grün (auch im zweiten Lauf) ist und eine angenommene Lieferung für die App hat. */
export function vorlaufUrteil(saetze: { art: string; ergebnis: string }[], geliefert: readonly string[]): { code: 0 | 1; meldung: string } {
  const rot = ARTEN.filter((art) => !saetze.some((s) => s.art === art && (s.ergebnis === "grün" || s.ergebnis === "grün im zweiten Lauf")));
  const ohne = ARTEN.filter((art) => !geliefert.includes(art));
  if (rot.length === 0 && ohne.length === 0) return { code: 0, meldung: "Vorlauf bestanden: jede Art grün und mit angenommener Lieferung für die App" };
  const gruende = [...(rot.length > 0 ? [`rot: ${rot.join(", ")}`] : []), ...(ohne.length > 0 ? [`ohne angenommene Lieferung: ${ohne.join(", ")}`] : [])];
  return { code: 1, meldung: `Vorlauf nicht bestanden, die App läuft nicht; ${gruende.join("; ")}` };
}

type Bestand = ReadonlyMap<string, unknown>;
const paketId = (a: Aufruf): unknown => packageOf(a.arguments?.package)?.packageId;
/** Trifft diese Rücknahme die Lieferung (Kennung, Paket)? */
const trifft = (ruecknahme: Aufruf, itemId: string, paket: unknown): boolean =>
  itemId === ruecknahme.arguments?.itemId || (paket !== undefined && paket === paketId(ruecknahme));

/**
 * Was ein Lauf neu angelegt und das Modell nicht selbst wieder zurückgenommen hat: Kennung und Paket, älteste zuerst.
 * item_update legt nichts an und kann eine Lieferung eines früheren Satzes nennen; es zählt hier darum nicht.
 */
export function bestandNach(aufrufe: Aufruf[]): Map<string, unknown> {
  const bestand = new Map<string, unknown>();
  for (const a of lieferaufrufe(aufrufe).filter((x) => x.angenommen && x.name !== "item_update")) {
    if (a.name === "item_withdraw") {
      for (const [itemId, paket] of [...bestand]) if (trifft(a, itemId, paket)) bestand.delete(itemId);
    } else if (a.itemId !== undefined) bestand.set(a.itemId, paketId(a));
  }
  return bestand;
}

/** Wirft, wenn das Modell etwas zurückgenommen hat, das nicht aus diesem Lauf stammt: die Ergebnisse früherer Sätze gälten nicht mehr. */
function fremdeRuecknahmePruefen(nr: number, aufrufe: Aufruf[], frueher: Bestand): void {
  const angenommen = lieferaufrufe(aufrufe).filter((a) => a.angenommen);
  const eigene = new Set(angenommen.filter((a) => a.name !== "item_update").map((a) => a.itemId));
  const fremd = new Set<string>();
  for (const a of angenommen.filter((x) => x.name === "item_withdraw")) {
    const ziel = a.arguments?.itemId;
    if (ziel !== undefined && !eigene.has(ziel)) fremd.add(String(ziel));
    for (const [itemId, paket] of frueher) if (trifft(a, itemId, paket)) fremd.add(itemId);
  }
  if (fremd.size > 0) throw new Error(`Das Modell hat in Lauf ${nr} Lieferungen früherer Sätze zurückgenommen: ${[...fremd].join(", ")}`);
}

/** Fährt einen Satz, bei Rot genau ein zweites Mal; was der erste Lauf angelegt hat, wird vorher zurückgenommen.
 *  `frueher` = Lieferungen früherer Sätze, die noch bestehen; nimmt das Modell davon etwas zurück, bricht die Probe ab. */
export async function satzFahren(
  art: string, laufen: (nr: 1 | 2) => Promise<Aufruf[]>, zuruecknehmen: (itemId: string) => Promise<void>, frueher: Bestand = new Map(),
): Promise<{ art: string; ergebnis: Ergebnis; laeufe: { aufrufe: Aufruf[]; gruende: string[] }[] }> {
  const erster = await laufen(1);
  fremdeRuecknahmePruefen(1, erster, frueher);
  const urteil = bewerten(art, erster);
  const laeufe = [{ aufrufe: erster, gruende: urteil.gruende }];
  if (urteil.gruen) return { art, ergebnis: "grün", laeufe };
  for (const itemId of [...bestandNach(erster).keys()].reverse()) await zuruecknehmen(itemId);
  const zweiter = await laufen(2);
  fremdeRuecknahmePruefen(2, zweiter, frueher);
  const zweites = bewerten(art, zweiter);
  laeufe.push({ aufrufe: zweiter, gruende: zweites.gruende });
  return { art, ergebnis: zweites.gruen ? "grün im zweiten Lauf" : "rot", laeufe };
}

// ---- Vorsatz zwischen Client und /mcp ----

/** Alle JSON-RPC-Nachrichten eines Texts, als JSON oder SSE (`data: `). */
function nachrichten(text: string): Doc[] {
  const lesen = (s: string): Doc[] => { try { const d = JSON.parse(s); return Array.isArray(d) ? d : [d]; } catch { return []; } };
  const ganz = lesen(text);
  return ganz.length > 0 ? ganz : text.split("\n").filter((z) => z.startsWith("data: ")).flatMap((z) => lesen(z.slice(6)));
}

/** Entfernt ein Feld aus dem Eingabeschema genau eines Werkzeugs (Antwort auf tools/list, JSON oder SSE); alles andere bleibt gleich. */
export function schemaKuerzen(text: string, werkzeug: string, feld: string): string {
  const kuerzen = (s: string): string => {
    let doc: Doc;
    try { doc = JSON.parse(s); } catch { return s; }
    const schema = Array.isArray(doc?.result?.tools) ? doc.result.tools.find((w: Doc) => w.name === werkzeug)?.inputSchema : undefined;
    if (schema?.properties?.[feld] === undefined) return s;
    delete schema.properties[feld];
    if (Array.isArray(schema.required)) schema.required = schema.required.filter((f: string) => f !== feld);
    return JSON.stringify(doc);
  };
  const ganz = kuerzen(text);
  if (ganz !== text) return ganz;
  return text.split("\n").map((z) => (z.startsWith("data: ") ? `data: ${kuerzen(z.slice(6))}` : z)).join("\n");
}

/** Trägt die Antwort des Dienstes in den mitgeschriebenen Aufruf ein; false = das Werkzeug hat gar nicht geantwortet. */
function antwortEintragen(aufruf: Aufruf, id: unknown, text: string): boolean {
  const antwort = nachrichten(text).find((n) => n?.id === id && (n.result !== undefined || n.error !== undefined));
  if (antwort === undefined) { aufruf.antwort = text; return false; }
  aufruf.antwort = antwort.error !== undefined ? String(antwort.error.message) : (antwort.result.content ?? []).map((p: Doc) => p.text ?? "").join("");
  aufruf.angenommen = antwort.error === undefined && antwort.result.isError !== true;
  if (aufruf.angenommen) {
    try {
      const itemId = JSON.parse(aufruf.antwort)?.itemId;
      if (typeof itemId === "string") aufruf.itemId = itemId;
    } catch { /* Antwort ohne JSON hat keine Kennung */ }
  }
  return true;
}

export type Vorsatz = { url: string; aufrufe: Aufruf[]; fehler: string[]; close(): Promise<void> };

/**
 * Reicht alles an den Dienst unter `ziel` (Basisadresse) durch und schreibt jeden tools/call mit; hört nur auf 127.0.0.1.
 * `fehler` sammelt Aufrufe, auf die das Werkzeug nicht geantwortet hat: ein Fehler des Aufbaus, keine Ablehnung.
 */
export async function vorsatzStarten({ ziel, ohneFeld }: { ziel: string; ohneFeld?: { werkzeug: string; feld: string } }): Promise<Vorsatz> {
  const dienst = new URL(ziel);
  const aufrufe: Aufruf[] = [];
  const fehler: string[] = [];
  const server = http.createServer(async (req, res) => {
    const teile: Buffer[] = [];
    try { for await (const teil of req) teile.push(teil as Buffer); } catch { return; }
    const body = Buffer.concat(teile);
    const anfragen = nachrichten(body.toString("utf8"));
    const rufe = anfragen.filter((n) => n?.method === "tools/call").map((n) => {
      const aufruf: Aufruf = { name: String(n.params?.name), arguments: n.params?.arguments ?? {}, angenommen: false, antwort: "" };
      aufrufe.push(aufruf);
      return { id: n.id as unknown, aufruf };
    });
    const kuerzung = anfragen.some((n) => n?.method === "tools/list") ? ohneFeld : undefined;
    const gescheitert = (error: Error) => {
      for (const { aufruf } of rufe) { aufruf.antwort = `keine Antwort: ${error.message}`; fehler.push(`${aufruf.name}: ${aufruf.antwort}`); }
      if (res.headersSent) return void res.destroy();
      res.writeHead(502);
      res.end("Vorsatz: Prüfdienst nicht erreichbar");
    };
    const { "accept-encoding": _komprimiert, ...headers } = req.headers;
    // agent: false, je Anfrage eine eigene Verbindung: während das Modell denkt, liefe eine offen gehaltene ab (ECONNRESET).
    const weiter = http.request({ host: dienst.hostname, port: dienst.port, path: req.url, method: req.method, headers, agent: false }, async (zurueck) => {
      const status = zurueck.statusCode ?? 502;
      if (rufe.length === 0 && kuerzung === undefined) {
        res.writeHead(status, zurueck.headers);
        zurueck.on("error", () => res.destroy());
        return void zurueck.pipe(res);
      }
      try {
        const stuecke: Buffer[] = [];
        for await (const stueck of zurueck) stuecke.push(stueck as Buffer);
        let text = Buffer.concat(stuecke).toString("utf8");
        for (const { id, aufruf } of rufe) {
          if (!antwortEintragen(aufruf, id, text)) fehler.push(`${aufruf.name}: HTTP ${status} ohne Antwort des Werkzeugs: ${text.slice(0, 300)}`);
        }
        if (kuerzung !== undefined) text = schemaKuerzen(text, kuerzung.werkzeug, kuerzung.feld);
        const { "content-length": _laenge, "transfer-encoding": _stueckweise, ...kopf } = zurueck.headers;
        res.writeHead(status, { ...kopf, "content-length": Buffer.byteLength(text) });
        res.end(text);
      } catch (error) {
        gescheitert(error as Error);
      }
    });
    weiter.on("error", gescheitert);
    res.on("close", () => { if (!res.writableFinished) weiter.destroy(); });
    weiter.end(body);
  });
  await new Promise<void>((fertig, scheitern) => { server.once("error", scheitern); server.listen(0, "127.0.0.1", () => fertig()); });
  return {
    url: `http://127.0.0.1:${(server.address() as AddressInfo).port}`,
    aufrufe, fehler,
    close: async () => { server.closeAllConnections(); await new Promise<void>((zu) => server.close(() => zu())); },
  };
}

// ---- Client ----

const VERBINDUNG = "healthy-habits";
const ZEITGRENZE_MS = 300_000;

/** Startmeldung des Clients: nur dieser eine Server, verbunden, und nur dessen Werkzeuge. */
export function verbindungenPruefen(init: { mcp_servers: { name: string; status: string }[]; tools: string[] }, name: string): void {
  const server = init.mcp_servers ?? [];
  if (server.length !== 1 || server[0].name !== name || server[0].status !== "connected") {
    const gemeldet = server.map((s) => `${s.name} (${s.status})`).join(", ") || "keine";
    throw new Error(`Verbindungen des Clients: ${gemeldet}; erlaubt ist nur ${name} (connected)`);
  }
  const tools = init.tools ?? [];
  const fremd = tools.filter((w) => !w.startsWith(`mcp__${name}__`));
  if (fremd.length > 0) throw new Error(`Fremde Werkzeuge im Client: ${fremd.join(", ")}`);
  if (tools.length === 0) throw new Error(`Der Client meldet kein Werkzeug von ${name}`);
}

type ClientUmgebung = { modell: string; stopp: AbortSignal; init: (init: Doc) => void };

/** Ein `claude -p`-Lauf ohne Vorwissen; liefert den Schlusstext. Jedes andere Ende ist ein Fehler, nie „nicht geliefert“. */
async function claudeLauf(satz: string, url: string, token: string, umgebung: ClientUmgebung): Promise<string> {
  umgebung.stopp.throwIfAborted();
  const config = JSON.stringify({ mcpServers: { [VERBINDUNG]: { type: "http", url: `${url}/mcp`, headers: { Authorization: `Bearer ${token}` } } } });
  const heute = new Date().toLocaleDateString("de-DE", { day: "2-digit", month: "2-digit", year: "numeric" });
  const ordner = await mkdtemp(join(tmpdir(), "modellprobe-"));
  const { DATABASE_URL: _datenbank, ...env } = process.env;
  try {
    return await new Promise<string>((fertig, scheitern) => {
      const kind = spawn("claude", [
        "-p", "--model", umgebung.modell, "--output-format", "stream-json", "--verbose", "--tools", "", "--strict-mcp-config", "--mcp-config", config,
        "--setting-sources", "", "--allowedTools", `mcp__${VERBINDUNG}`, "--no-session-persistence",
        "--system-prompt", `Du bist Claude und sprichst mit einer Person über die Verbindung ${VERBINDUNG}. Heute ist der ${heute}.`,
      ], { cwd: ordner, env, stdio: ["pipe", "pipe", "pipe"] });
      let grund: string | undefined;
      let ergebnis: Doc | undefined;
      let hart: NodeJS.Timeout | undefined;
      let rest = "", stderr = "", gestartet = false;
      const beenden = (warum: string) => {
        if (grund !== undefined) return;
        grund = warum;
        kind.kill("SIGTERM");
        hart = setTimeout(() => kind.kill("SIGKILL"), 5000);
      };
      const frist = setTimeout(() => beenden(`Zeitgrenze von ${ZEITGRENZE_MS / 1000} s überschritten`), ZEITGRENZE_MS);
      const stoppen = () => beenden("von außen beendet");
      umgebung.stopp.addEventListener("abort", stoppen, { once: true });

      const zeile = (z: string) => {
        let meldung: Doc;
        try { meldung = JSON.parse(z); } catch { return; }
        if (meldung.type === "system" && meldung.subtype === "init") {
          gestartet = true;
          umgebung.init(meldung);
          try { verbindungenPruefen(meldung as Parameters<typeof verbindungenPruefen>[0], VERBINDUNG); } catch (error) { beenden((error as Error).message); }
        }
        if (meldung.type === "result") ergebnis = meldung;
      };
      kind.stdout.setEncoding("utf8").on("data", (d: string) => {
        const zeilen = (rest + d).split("\n");
        rest = zeilen.pop() ?? "";
        zeilen.forEach(zeile);
      });
      kind.stderr.setEncoding("utf8").on("data", (d: string) => { stderr += d; });
      kind.stdin.on("error", () => { /* Prozess schon zu Ende: close nennt den Grund */ });

      // Warum der Lauf nicht zählt; undefined = ordentliches Ende.
      const mangel = (status: string): string | undefined => {
        if (grund !== undefined) return grund;
        if (status !== "Exit 0") return status;
        if (!gestartet) return "keine Startmeldung des Clients";
        if (ergebnis === undefined) return "kein Ergebnis des Clients";
        if (ergebnis.subtype !== "success" || ergebnis.is_error === true) return `Ergebnis ${ergebnis.subtype}`;
        // Ein vom Client verweigerter Aufruf erreicht die Leitung nie und sähe sonst aus wie „das Modell hat nicht geliefert“.
        return (ergebnis.permission_denials ?? []).length > 0 ? "der Client hat Werkzeugaufrufe verweigert" : undefined;
      };
      const ende = (status: string) => {
        zeile(rest);
        clearTimeout(frist);
        clearTimeout(hart);
        umgebung.stopp.removeEventListener("abort", stoppen);
        const text = String(ergebnis?.result ?? "");
        const warum = mangel(status);
        if (warum === undefined) return fertig(text);
        const mehr = [text, stderr.trim()].filter((t) => t !== "").join(" | ").slice(0, 800);
        scheitern(new Error(`claude-Lauf gescheitert: ${warum}${mehr === "" ? "" : ` (${mehr})`}`));
      };
      kind.on("error", (error) => ende(`Start nicht möglich: ${error.message}`));
      kind.on("close", (code, signal) => ende(signal === null ? `Exit ${code}` : `Signal ${signal}`));
      kind.stdin.end(satz);
    });
  } finally {
    await rm(ordner, { recursive: true, force: true });
  }
}

// ---- Prüfdienst ----

/** Adresse des laufenden Prüfdienstes; jeder andere Rechner als 127.0.0.1 ist ein Fehler, damit die Probe nie den Betrieb trifft. */
export function pruefdienstAdresse(text: string): string {
  const url = URL.canParse(text) ? new URL(text) : undefined;
  if (url?.protocol !== "http:" || url.hostname !== "127.0.0.1") throw new Error("KETTE_URL muss auf den Prüfdienst unter http://127.0.0.1 zeigen");
  return url.origin;
}

const post = (url: string, body: unknown) =>
  fetch(url, { method: "POST", headers: { "content-type": "application/json" }, body: JSON.stringify(body) });

async function jsonVon(res: Response, was: string): Promise<Doc> {
  if (res.status !== 200) throw new Error(`${was}: HTTP ${res.status} ${(await res.text()).slice(0, 300)}`);
  return (await res.json()) as Doc;
}

/** Neues Prüfkonto, angemeldet über das echte /auth/apple, samt Token für /mcp. */
async function kontoAnlegen(url: string): Promise<{ konto: string; token: string }> {
  const { konto } = await jsonVon(await post(`${url}/test/neu`, {}), "/test/neu");
  const nonce = randomUUID();
  const hash = createHash("sha256").update(nonce).digest("hex");
  const apple = await jsonVon(await fetch(`${url}/test/apple?${new URLSearchParams({ konto, nonce: hash })}`), "/test/apple");
  await jsonVon(await post(`${url}/auth/apple`, { ...apple, nonce }), "/auth/apple");
  const { token } = await jsonVon(await fetch(`${url}/test/token?${new URLSearchParams({ konto })}`), "/test/token");
  return { konto, token };
}

async function dienstAbdruck(url: string, token: string): Promise<string> {
  const client = new Client({ name: "modellprobe", version: "1" });
  await client.connect(new StreamableHTTPClientTransport(new URL(`${url}/mcp`), { requestInit: { headers: { authorization: `Bearer ${token}` } } }));
  try {
    const { tools } = await client.listTools();
    return fingerabdruck({ instructions: client.getInstructions() ?? "", werkzeuge: tools });
  } finally {
    await client.close();
  }
}

/** Nimmt eine Lieferung des ersten Laufs zurück; abgelehnt bricht die Probe ab, sonst wäre der zweite Lauf nicht vergleichbar. */
async function zuruecknehmen(url: string, konto: string, itemId: string): Promise<void> {
  const args = { itemId, why: "Die Probe wiederholt den Satz." };
  const antwort = await jsonVon(await post(`${url}/test/tool`, { konto, name: "item_withdraw", arguments: args }), `Rücknahme von ${itemId}`);
  if (antwort.isError !== false) throw new Error(`Rücknahme von ${itemId} abgelehnt: ${antwort.text}`);
}

// ---- Protokoll ----

/** Entfernt Token (auch jede nackte UUID, so sehen Prüf-Token aus), Temp- und Heim-Pfade. */
export function protokollOhneGeheimnisse(text: string): string {
  const woertlich = (s: string) => s.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
  const temp = [tmpdir(), "/tmp", "/var/folders"].map((p) => woertlich(p.replace(/\/+$/, ""))).filter((p) => p !== "").join("|");
  const sauber = text
    .replace(/\bBearer\s+[^\s"'`<>]+/gi, "Bearer <entfernt>")
    .replace(/\btoken(["']?\s*[=:]\s*["']?)[^\s"'`<>,;&]+/gi, "token$1<entfernt>")
    .replace(/\b[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}\b/gi, "<entfernt>")
    .replace(new RegExp(`(?<![\\w.~-])(?:/private)?(?:${temp})\\b[^\\s"'\`<>|),;]*`, "g"), "<temp>");
  return (homedir().length > 1 ? sauber.replaceAll(homedir(), "~") : sauber).replace(/\/(?:Users|home)\/[^/\s"'`]+/g, "~");
}

type Modus = "dienst" | "gegenprobe" | "vorlauf";
type Lauf = { nr: number; aufrufe: Aufruf[]; schlusstext: string; gruende: string[]; abbruch?: string };
type Satzbericht = { art: string; satz: string; laeufe: Lauf[]; ergebnis: Ergebnis | "abgebrochen" };
type Bericht = {
  modus: Modus; modell: string; beginn: string; client: string; abdruck: string; inits: Doc[]; saetze: Satzbericht[]; schluss: string[]; abbruch?: string;
};

const zeit = () => `${new Date().toLocaleString("sv-SE", { timeZoneName: "short" })} (${Intl.DateTimeFormat().resolvedOptions().timeZone})`;
const kurz = (s: string, laenge: number) => (s.length > laenge ? `${s.slice(0, laenge)} … (gekürzt)` : s);
const befund = (l: Lauf) => (l.abbruch !== undefined ? `Abbruch: ${l.abbruch}` : l.gruende.length === 0 ? "grün" : `rot: ${l.gruende.join("; ")}`);

/** Codeblock, dessen Zaun länger ist als jeder im Text. */
function block(text: string, sprache = "text"): string[] {
  const zaun = "`".repeat(Math.max(2, ...(text.match(/`+/g) ?? []).map((z) => z.length)) + 1);
  return ["", zaun + sprache, text, zaun, ""];
}

function laufZeilen(lauf: Lauf, satz: string): string[] {
  const gelesen = lauf.aufrufe.filter((a) => LESEWERKZEUGE.has(a.name)).map((a) => `\`${a.name}\``);
  return [
    "", `#### Lauf ${lauf.nr}`, "",
    `- **Satz:** ${satz}`,
    `- **Befund:** ${befund(lauf)}`,
    `- **Gelesen:** ${gelesen.join(", ") || "nichts"}`,
    ...lieferaufrufe(lauf.aufrufe).flatMap((a, i) => [
      `- **Lieferaufruf ${i + 1}:** \`${a.name}\`, ${a.angenommen ? "angenommen" : "nicht angenommen"}`,
      ...block(JSON.stringify(a.arguments, null, 2), "json"),
      // Eine Ablehnung steht mit vollem Wortlaut da, eine Annahme gekürzt.
      "Antwort des Dienstes:", ...block(a.angenommen ? kurz(a.antwort, 400) : a.antwort),
    ]),
    "- **Schlusstext des Modells:**", ...block(lauf.schlusstext || "(keiner)"),
  ];
}

function abschnittText(b: Bericht): string {
  const eindeutig = (werte: string[]) => [...new Set(werte)].join("; ") || "keine Startmeldung";
  const verbindungen = b.inits.map((i) => `${(i.mcp_servers ?? []).map((s: Doc) => `${s.name} (${s.status})`).join(", ") || "keine"}, ${(i.tools ?? []).length} Werkzeuge`);
  return protokollOhneGeheimnisse([
    `## Modus ${b.modus}`, "",
    `- Beginn: ${b.beginn}`,
    `- Ende: ${zeit()}`,
    `- Modus: ${b.modus}${b.modus === "gegenprobe" ? " (`answer` fehlt im Eingabeschema von `tracker_create`)" : ""}`,
    `- Stand: Code ${process.env.MODELLPROBE_STAND_CODE || "unbekannt"}, server/ ${process.env.MODELLPROBE_STAND_SERVER || "unbekannt"}, Fingerabdruck ${b.abdruck}`,
    `- Modell: ${eindeutig(b.inits.map((i) => String(i.model)))} (angefordert: ${b.modell})`,
    `- Client: ${b.client}`,
    `- Gemeldete Verbindungen: ${eindeutig(verbindungen)}`,
    ...b.schluss.map((s) => `- Ergebnis: ${s}`),
    ...(b.abbruch === undefined ? [] : [`- **Abbruch:** ${b.abbruch}`]),
    "", "### Übersicht", "", "| Art | Ergebnis | Läufe |", "|---|---|---|",
    ...b.saetze.map((s) => `| \`${s.art}\` | ${s.ergebnis} | ${s.laeufe.length} |`),
    ...b.saetze.flatMap((s) => ["", `### Art ${s.art}: ${s.ergebnis}`, ...s.laeufe.flatMap((l) => laufZeilen(l, s.satz))]),
  ].join("\n"));
}

/** Ersetzt im Protokoll nur den Abschnitt dieses Modus; die Abschnitte der anderen Modi bleiben stehen. */
function protokollSchreiben(pfad: string, modus: Modus, inhalt: string): void {
  const [anfang, ende] = [`<!-- modellprobe:${modus}:anfang -->`, `<!-- modellprobe:${modus}:ende -->`];
  const titel = "# Protokoll der Modellprobe (#324)\n\nErzeugt von `Scripts/modellprobe.sh`, Spec `docs/specs/fast/feat-324-modellprobe.md`. Je Modus ein Abschnitt mit dem letzten Lauf.\n";
  const alt = existsSync(pfad) ? readFileSync(pfad, "utf8") : titel;
  const neu = `${anfang}\n${inhalt}\n${ende}`;
  const [von, bis] = [alt.indexOf(anfang), alt.indexOf(ende)];
  writeFileSync(pfad, von >= 0 && bis > von ? alt.slice(0, von) + neu + alt.slice(bis + ende.length) : `${alt.trimEnd()}\n\n${neu}\n`);
}

// ---- Ablauf ----

type Satz = { art: string; satz: string };
type Rahmen = { url: string; konto: string; token: string; bericht: Bericht; stopp: AbortSignal };

/** Ein Lauf eines Satzes: eigener Vorsatz, eigener claude-Prozess; auch ein abgebrochener Lauf steht im Bericht. */
async function laufFahren(r: Rahmen, eintrag: Satzbericht, nr: number, ohneFeld?: { werkzeug: string; feld: string }): Promise<Aufruf[]> {
  const vorsatz = await vorsatzStarten({ ziel: r.url, ohneFeld });
  const lauf: Lauf = { nr, aufrufe: vorsatz.aufrufe, schlusstext: "", gruende: [] };
  eintrag.laeufe.push(lauf);
  try {
    lauf.schlusstext = await claudeLauf(eintrag.satz, vorsatz.url, r.token, { modell: r.bericht.modell, stopp: r.stopp, init: (i) => r.bericht.inits.push(i) });
    if (vorsatz.fehler.length > 0) throw new Error(`Werkzeugaufruf ohne Antwort des Dienstes: ${vorsatz.fehler.join("; ")}`);
    lauf.gruende = bewerten(eintrag.art, vorsatz.aufrufe).gruende;
    console.error(`${eintrag.art}, Lauf ${nr}: ${befund(lauf)}`);
    return vorsatz.aufrufe;
  } catch (error) {
    lauf.abbruch = (error as Error).message;
    throw error;
  } finally {
    await vorsatz.close();
  }
}

function eintragen(bericht: Bericht, { art, satz }: Satz): Satzbericht {
  const eintrag: Satzbericht = { art, satz, laeufe: [], ergebnis: "abgebrochen" };
  bericht.saetze.push(eintrag);
  return eintrag;
}

async function gegenprobeFahren(r: Rahmen, saetze: Satz[]): Promise<number> {
  const eintrag = eintragen(r.bericht, saetze.find((s) => s.art === "skala")!);
  const aufrufe = await laufFahren(r, eintrag, 1, { werkzeug: "tracker_create", feld: "answer" });
  eintrag.ergebnis = bewerten("skala", aufrufe).gruen ? "grün" : "rot";
  const { bestanden, grund } = gegenprobeBestanden(aufrufe);
  r.bericht.schluss.push(`Gegenprobe ${bestanden ? "bestanden" : "nicht bestanden"}: ${grund}`);
  return bestanden ? 0 : 1;
}

async function alleFahren(r: Rahmen, saetze: Satz[]): Promise<number> {
  const lieferungen: { art: string; name: string; itemId: string }[] = [];
  const bestand = new Map<string, unknown>();
  for (const satz of saetze) {
    const eintrag = eintragen(r.bericht, satz);
    const { ergebnis, laeufe } = await satzFahren(satz.art, (nr) => laufFahren(r, eintrag, nr), (itemId) => zuruecknehmen(r.url, r.konto, itemId), bestand);
    eintrag.ergebnis = ergebnis;
    for (const [itemId, paket] of bestandNach(laeufe.at(-1)!.aufrufe)) bestand.set(itemId, paket);
    // Nur der letzte Lauf zählt: was der erste angelegt hat, ist zurückgenommen.
    const geliefert = laeufe.at(-1)!.aufrufe.findLast((a) => a.angenommen && a.itemId !== undefined && a.name === werkzeugFuer(satz.art));
    if (geliefert !== undefined) lieferungen.push({ art: satz.art, name: String(geliefert.arguments.name ?? geliefert.arguments.title), itemId: geliefert.itemId! });
  }
  const zahl = (e: Ergebnis) => r.bericht.saetze.filter((s) => s.ergebnis === e).length;
  r.bericht.schluss.push(`${zahl("grün")} grün, ${zahl("grün im zweiten Lauf")} grün im zweiten Lauf, ${zahl("rot")} rot`);
  if (r.bericht.modus === "dienst") return zahl("rot") === 0 ? 0 : 1;
  writeFileSync(process.env.KETTE_VORLAUF_AUSGABE!, `${JSON.stringify({ konto: r.konto, lieferungen }, null, 2)}\n`);
  const { code, meldung } = vorlaufUrteil(r.bericht.saetze, lieferungen.map((l) => l.art));
  r.bericht.schluss.push(meldung);
  return code;
}

async function main(): Promise<number> {
  // Die Ereignisse des Prüfdienstes und der Fortschritt gehen nach stderr.
  console.log = console.error;
  const [modus, liste, protokoll] = process.argv.slice(2) as [Modus | undefined, string | undefined, string | undefined];
  const { DATABASE_URL: databaseUrl, KETTE_URL: ketteUrl, KETTE_VORLAUF_AUSGABE: ausgabe } = process.env;
  if (modus === undefined || !["dienst", "gegenprobe", "vorlauf"].includes(modus) || !liste || !protokoll) {
    console.error("Aufruf: node test/probe/modell.ts <dienst|gegenprobe|vorlauf> <auftragsliste> <protokoll>");
    return 2;
  }
  if (modus === "vorlauf" ? !ketteUrl || !ausgabe : !databaseUrl) {
    console.error(modus === "vorlauf" ? "vorlauf braucht KETTE_URL und KETTE_VORLAUF_AUSGABE" : "DATABASE_URL fehlt (Aufruf über Scripts/modellprobe.sh)");
    return 2;
  }
  let laufender: string | undefined;
  if (modus === "vorlauf") {
    try { laufender = pruefdienstAdresse(ketteUrl!); } catch (error) { console.error((error as Error).message); return 2; }
  }
  const stopp = new AbortController();
  // on statt once: ein zweites Signal würde sonst den Prozess beenden, bevor der claude-Lauf aufgeräumt ist.
  for (const signal of ["SIGINT", "SIGTERM"] as const) process.on(signal, () => stopp.abort(new Error(`beendet durch ${signal}`)));
  const bericht: Bericht = {
    modus, modell: process.env.MODELLPROBE_MODELL || "sonnet", beginn: zeit(), client: "unbekannt", abdruck: "unbekannt", inits: [], saetze: [], schluss: [],
  };
  let eigener: Awaited<ReturnType<typeof startKettendienst>> | undefined;
  let code: number;
  try {
    const saetze = saetzeLesen(readFileSync(liste, "utf8"));
    bericht.client = (await promisify(execFile)("claude", ["--version"])).stdout.trim();
    if (laufender === undefined) {
      eigener = await startKettendienst({ databaseUrl: databaseUrl! });
      await eigener.ready;
    }
    const url = laufender ?? eigener!.url;
    const { konto, token } = await kontoAnlegen(url);
    bericht.abdruck = await dienstAbdruck(url, token);
    const rahmen: Rahmen = { url, konto, token, bericht, stopp: stopp.signal };
    code = await (modus === "gegenprobe" ? gegenprobeFahren(rahmen, saetze) : alleFahren(rahmen, saetze));
  } catch (error) {
    bericht.abbruch = (error as Error).message;
    code = 2;
  }
  protokollSchreiben(protokoll, modus, abschnittText(bericht));
  for (const s of bericht.saetze) console.error(`${s.art}: ${s.ergebnis}`);
  console.error(protokollOhneGeheimnisse(bericht.abbruch === undefined ? bericht.schluss.join("; ") : `Abbruch: ${bericht.abbruch}`));
  await eigener?.close();
  return code;
}

if (import.meta.main) {
  main().then((code) => process.exit(code), (error: Error) => {
    console.error(protokollOhneGeheimnisse(`Modellprobe abgebrochen: ${error.message}`));
    process.exit(2);
  });
}
