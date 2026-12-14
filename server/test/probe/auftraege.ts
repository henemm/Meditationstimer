// Hilfsteil von Scripts/probe-auftraege.sh (#241, S14, AC-2 und AC-5 lokal): spielt die Auftragsliste gegen den lokalen Prüfdienst.
// Je Satz baut ein Claude-Teilagent (Sonnet, ohne Werkzeuge) den Werkzeugaufruf nur aus Werkzeugliste, INSTRUCTIONS, forms und
// catalog des Prüfdienstes; der Versand geht über die Testtür (PROBE_VERSAND, /test/tool), das Protokoll folgt
// DOCS/probe/protokoll-vorlage.md. Start nur über das Skript (server/scripts/test-local.sh setzt DATABASE_URL).
// Nachträge (DOCS/specs/fast/feat-241-nachtraege.md): Stand-Zeile aus PROBE_STAND_CODE, PROBE_STAND_SERVER und dem Fingerabdruck
// der Beschreibung (AC-1); Inhaltsprüfung in inhalt.ts (AC-3); fragt der Teilagent zurück, antwortet die Probe nach der Regel
// rueckfrageAntwort (inhalt.ts; BESTAETIGUNG oder GENAU) und führt weiter (Zug „Rückfrage“, AC-7); die gegebene Antwort steht
// je Rückfrage wörtlich im Protokoll (DOCS/specs/fast/feat-241-geraetelauf-bereit.md, AC-7).
//
// Aufruf: node test/probe/auftraege.ts <auftragsliste.md> <protokoll.md>
// Exit 0: jeder Satz hat Aufruf und erwartetes Ergebnis (Budget-Satz: erwartete Ablehnung). 1: Abweichung. 2: Aufbau gescheitert.
import { spawn } from "node:child_process";
import { createHash, randomUUID } from "node:crypto";
import { readFileSync, writeFileSync } from "node:fs";
import pg from "pg";
import { Client, StreamableHTTPClientTransport } from "@modelcontextprotocol/client";
import { mcpHandler } from "../../src/mcp.ts";
import { startKettendienst } from "../kettendienst.ts";
import { fingerabdruck } from "./fingerabdruck.ts";
import { antwortLesen, BUDGET, budgetBewerten, inhaltPruefen, nachfrageVerlangt, ohneAntwort, rueckfrageAntwort, type Angenommen, type Antwort, type Aufruf, type Doc, type Ende, type Register } from "./inhalt.ts";

type Satz = { nr: string; satz: string; art: string; wirkung: string };
type DienstAntwort = { status: number; isError: boolean; text: string; data: unknown };

const KINDS = ["exercise", "program", "breath", "reminder", "challenge", "tracker"];
const versand = process.env.PROBE_VERSAND ?? "";
const modell = process.env.PROBE_MODELL || "sonnet";

// Liest die Tabelle | Nr | Satz | Lieferart | Erwartete Wirkung | Quellpaar | (Format: Tests/release/test-241-probe.sh).
function saetze(datei: string): Satz[] {
  const zellen = (z: string) => (z.trim().startsWith("|") && z.trim().endsWith("|") ? z.trim().slice(1, -1).split("|").map((c) => c.trim()) : null);
  const zeilen = readFileSync(datei, "utf8").split("\n");
  const start = zeilen.findIndex((z) => zellen(z)?.map((c) => c.toLowerCase()).join("|") === "nr|satz|lieferart|erwartete wirkung|quellpaar");
  if (start < 0) throw new Error(`Kopfzeile der Auftragsliste fehlt in ${datei}`);
  const liste: Satz[] = [];
  for (const z of zeilen.slice(start + 2)) {
    const c = zellen(z);
    if (c === null) break;
    liste.push({ nr: c[0], satz: c[1], art: c[2].replaceAll("`", ""), wirkung: c[3] });
  }
  return liste;
}

const post = (url: string, body: unknown) =>
  fetch(url, { method: "POST", headers: { "content-type": "application/json" }, body: JSON.stringify(body) });

// Neues Testkonto des Prüfdienstes, angemeldet über das echte /auth/apple (wie server/test/kettendienst.test.ts).
async function konto(url: string): Promise<string> {
  const neu = await post(`${url}/test/neu`, {});
  if (neu.status !== 200) throw new Error(`/test/neu: ${neu.status} ${await neu.text()}`);
  const { konto } = (await neu.json()) as Doc;
  const nonce = randomUUID();
  const apple = await fetch(`${url}/test/apple?${new URLSearchParams({ konto, nonce: createHash("sha256").update(nonce).digest("hex") })}`);
  if (apple.status !== 200) throw new Error(`/test/apple: ${apple.status}`);
  const angemeldet = await post(`${url}/auth/apple`, { ...((await apple.json()) as Doc), nonce });
  if (angemeldet.status !== 200) throw new Error(`/auth/apple: ${angemeldet.status}`);
  return konto;
}

async function werkzeug(url: string, konto: string, aufruf: Aufruf): Promise<DienstAntwort> {
  const res = await post(`${url}${versand}`, { konto, name: aufruf.name, arguments: aufruf.arguments });
  if (res.status !== 200) return { status: res.status, isError: true, text: await res.text(), data: null };
  const body = (await res.json()) as Doc;
  return { status: 200, isError: body.isError === true, text: String(body.text ?? ""), data: body.data ?? null };
}

// Werkzeugliste und INSTRUCTIONS aus demselben MCP-Server, den der Prüfdienst unter /mcp anbietet (src/mcp.ts).
async function beschreibung(databaseUrl: string): Promise<{ werkzeuge: Doc[]; instructions: string }> {
  const pool = new pg.Pool({ connectionString: databaseUrl, max: 1 });
  const handler = mcpHandler(pool);
  const client = new Client({ name: "probe-auftraege", version: "1" });
  await client.connect(new StreamableHTTPClientTransport(new URL("http://probe.test/mcp"), {
    fetch: (u, init) => handler.fetch(new Request(u, init), {}),
  }));
  try {
    const { tools } = await client.listTools();
    return { werkzeuge: tools.map((t: Doc) => ({ name: t.name, description: t.description, inputSchema: t.inputSchema })), instructions: client.getInstructions() ?? "" };
  } finally {
    await client.close();
    await handler.close();
    await pool.end();
  }
}


const ZUEGE = 3;
// Rückfragen zählen nicht als Zug; höchstens so viele je Satz werden beantwortet, eine weitere beendet den Satz (Ende mit Rückfrage).
const FRAGEN = 2;
type Kontext = { werkzeuge: Doc[]; instructions: string; forms: string; catalog: string };

function auftrag(satz: Satz, kontext: Kontext, bisher: string, zug: number): string {
  return [
    "Du bist Claude und sprichst über den Connector „healthy-habits“ mit Henning. Henning hat den folgenden Satz gesagt.",
    "Baue daraus die Werkzeugaufrufe und halte dich an die INSTRUCTIONS des Dienstes. Lesewerkzeuge sind schon gelesen (unten); rufe sie nicht erneut auf.",
    "Antworte NUR mit JSON, ohne Text davor oder danach: entweder ein Array von Aufrufen in Reihenfolge [{\"name\": \"<werkzeug>\", \"arguments\": {…}}],",
    "oder, wenn du Henning vor dem Liefern etwas fragen oder dir etwas bestätigen lassen willst, nur {\"rueckfrage\": \"<deine Frage an Henning>\"}; seine Antwort steht danach unter „Bisher in diesem Lauf“.",
    "Kennungen früherer Lieferungen dieses Laufs stehen unter „Bisher in diesem Lauf“.",
    `Du arbeitest in Zügen wie im echten Connector (höchstens ${ZUEGE}). Kennungen neuer Bausteine vergibt der Dienst erst in der Antwort; braucht ein Aufruf die Kennung aus der Antwort eines anderen, liefere in diesem Zug nur den anderen. Danach bekommst du die Antworten unter „Bisher in diesem Lauf“ und reichst die weiteren Aufrufe nach.`,
    zug === 1 ? "Dies ist Zug 1 für diesen Satz." : `Dies ist Zug ${zug} für diesen Satz. Die Antworten deiner bisherigen Aufrufe zu diesem Satz stehen unter „Bisher in diesem Lauf“. Ist der Satz damit vollständig erfüllt, antworte mit [].`,
    "", "## INSTRUCTIONS des Dienstes", kontext.instructions,
    "", "## Werkzeugliste (Name, Beschreibung, Eingabeschema)", JSON.stringify(kontext.werkzeuge),
    "", "## forms", kontext.forms,
    "", "## catalog", kontext.catalog,
    "", "## Bisher in diesem Lauf", bisher || "(nichts)",
    "", "## Satz von Henning", satz.satz,
  ].join("\n");
}

// Ein Claude-Teilagent je Zug: kein Werkzeug, keine Sitzung auf Platte, keine MCP-Server; nur Text hinein, JSON heraus.
// Asynchron, nicht spawnSync: Prüfdienst und Versand laufen im selben Prozess. Ein blockierter Prozess lässt die Keep-Alive-
// Verbindung des Dienstes ablaufen, der nächste fetch trifft sie geschlossen (ECONNRESET, „fetch failed“).
async function teilagent(prompt: string, leerErlaubt = false): Promise<{ antwort: Antwort; roh: string }> {
  const lauf = await new Promise<{ status: number | null; stdout: string; stderr: string }>((resolve) => {
    const kind = spawn("claude", ["-p", "--model", modell, "--output-format", "text", "--tools", "", "--strict-mcp-config", "--no-session-persistence"],
      { stdio: ["pipe", "pipe", "pipe"], timeout: 600_000 });
    let stdout = "", stderr = "";
    kind.stdout.setEncoding("utf8").on("data", (d: string) => { stdout += d; });
    kind.stderr.setEncoding("utf8").on("data", (d: string) => { stderr += d; });
    kind.on("error", (error) => resolve({ status: null, stdout, stderr: `${stderr}${error.message}` }));
    kind.on("close", (status) => resolve({ status, stdout, stderr }));
    kind.stdin.end(prompt);
  });
  const roh = `${lauf.stdout}${lauf.status === 0 ? "" : `\n[Teilagent Exit ${lauf.status}] ${lauf.stderr}`}`.trim();
  return { antwort: antwortLesen(lauf.stdout, lauf.status === 0, leerErlaubt), roh };
}

const zeit = () => {
  const d = new Date();
  const zone = Intl.DateTimeFormat().resolvedOptions().timeZone;
  const text = d.toLocaleString("sv-SE", { timeZoneName: "short" });
  return `${text} (${zone})`;
};
const block = (s: string) => "\n\n```json\n" + s + "\n```";

// Ergebnis eines Satzes über alle Züge; ende = wie der Satz endet, fragenText = Rückfragen wörtlich, vorRuecknahme = Zahl der
// Rückfragen vor dem ersten item_withdraw (Bewertung Satz 13).
type Lauf = {
  aufrufe: Aufruf[] | null; roh: string; zuege: string[]; fragen: string[]; ergebnisse: string[]; wirkungen: string[]; belege: string[];
  angenommene: Angenommen[]; angenommen: number; abgelehnt: number; budget: number; geliefert: number;
  ende: Ende; fragenText: string[]; ablehnungen: string[]; vorRuecknahme?: number;
};
type Umgebung = { url: string; id: string; kontext: Kontext; bisher: { text: string } };

async function aufrufSenden(satz: Satz, aufruf: Aufruf, u: Umgebung, l: Lauf): Promise<void> {
  if (aufruf.name === "item_withdraw" && l.vorRuecknahme === undefined) l.vorRuecknahme = l.fragenText.length;
  const antwort = await werkzeug(u.url, u.id, aufruf);
  const data = (antwort.data ?? {}) as Doc;
  if (antwort.isError) {
    l.abgelehnt += 1;
    if (antwort.text.includes(BUDGET)) l.budget += 1;
    l.ablehnungen.push(antwort.text);
    l.ergebnisse.push(`\`${aufruf.name}\` abgelehnt: ${antwort.text}`);
  } else {
    l.angenommen += 1;
    l.angenommene.push({ name: aufruf.name, args: aufruf.arguments, itemId: typeof data.itemId === "string" ? data.itemId : undefined });
    l.ergebnisse.push(`\`${aufruf.name}\` angenommen: ${antwort.text}`);
    if (typeof data.deliveryId === "string") {
      l.geliefert += 1;
      const status = await werkzeug(u.url, u.id, { name: "delivery_status", arguments: { deliveryId: data.deliveryId } });
      l.belege.push(`delivery_status ${data.deliveryId}: ${status.text}`);
      // AC-5 lokal: ohne App holt niemand ab, der Prüfdienst kennt keine Bestätigung.
      l.wirkungen.push(`${aufruf.name}: liegt bereit (Prüfdienst ohne App, niemand holt ab; „ist in der App“ belegt erst der Gerätelauf)`);
    }
    // Rücknahme einer noch nicht abgeholten Lieferung: der Dienst zieht sie direkt zurück, ohne neue Lieferung.
    if (data.state === "withdrawn" && Array.isArray(data.superseded) && data.superseded.length > 0) {
      l.geliefert += 1;
      l.wirkungen.push(`${aufruf.name}: Lieferung ${data.superseded.join(", ")} vor der Abholung zurückgezogen (state withdrawn)`);
      l.belege.push(`${aufruf.name}: ${antwort.text}`);
    }
  }
  u.bisher.text += `- Satz ${satz.nr}: ${JSON.stringify(aufruf)} → ${antwort.isError ? "abgelehnt" : "angenommen"}: ${antwort.text}\n`;
}

// Züge wie im Connector: nach jedem Zug sieht der Teilagent die Antworten und darf nachreichen ([] = fertig). Eine Rückfrage
// (AC-7) beantwortet die Probe nach rueckfrageAntwort; sie zählt nicht als Zug. Die Rückfrage nach FRAGEN beantworteten beendet
// den Satz und steht wörtlich mit „ohne Antwort, Ende des Satzes“ im Protokoll (fix-241-probe-stand, Entscheidung 2).
async function satzSpielen(satz: Satz, u: Umgebung): Promise<Lauf> {
  const l: Lauf = { aufrufe: null, roh: "", zuege: [], fragen: [], ergebnisse: [], wirkungen: [], belege: [], angenommene: [], angenommen: 0, abgelehnt: 0, budget: 0, geliefert: 0, ende: "zuege", fragenText: [], ablehnungen: [] };
  for (let zug = 1; zug <= ZUEGE;) {
    const { antwort, roh } = await teilagent(auftrag(satz, u.kontext, u.bisher.text, zug), zug > 1);
    if (antwort.art === "rueckfrage") l.fragenText.push(antwort.frage);
    if (antwort.art === "rueckfrage" && l.fragen.length < FRAGEN) {
      const gegeben = rueckfrageAntwort(antwort.frage);
      l.fragen.push(`vor Zug ${zug}: „${antwort.frage}“ → Antwort der Probe: „${gegeben}“`);
      l.zuege.push(`Rückfrage vor Zug ${zug}, Antwort der Probe „${gegeben}“`);
      u.bisher.text += `- Satz ${satz.nr}: Rückfrage an Henning: ${antwort.frage} → Henning: ${gegeben}\n`;
      continue;
    }
    if (antwort.art === "rueckfrage") {
      l.ende = "rueckfrage";
      l.fragen.push(ohneAntwort(zug, antwort.frage));
      l.zuege.push(`Rückfrage vor Zug ${zug}, ohne Antwort, Ende des Satzes`);
      if (l.aufrufe === null) l.roh = roh;
      break;
    }
    if (antwort.art !== "aufrufe") {
      l.ende = "unlesbar";
      if (l.aufrufe === null) l.roh = roh;
      else l.zuege.push(`Zug ${zug}: kein lesbarer Aufruf (${roh.slice(0, 300)})`);
      break;
    }
    if (antwort.aufrufe.length === 0) { l.ende = "fertig"; l.zuege.push(`Zug ${zug}: fertig ([])`); break; }
    l.zuege.push(`Zug ${zug}: ${antwort.aufrufe.map((a) => a.name).join(", ")}`);
    l.aufrufe = [...(l.aufrufe ?? []), ...antwort.aufrufe];
    for (const aufruf of antwort.aufrufe) await aufrufSenden(satz, aufruf, u, l);
    zug += 1;
  }
  return l;
}

// Bewertet einen Satz (ohne Satz 13); ein Satz mit Rückfrage und richtigem Aufruf ist „wie erwartet“.
function bewerten(satz: Satz, l: Lauf, register: Register): { erwartet: boolean; befund: string } {
  if (satz.art === "budget-ablehnung") {
    const b = budgetBewerten({ aufrufe: l.aufrufe ?? [], angenommen: l.angenommene, ablehnungen: l.ablehnungen, fragen: l.fragenText, ende: l.ende, register, vorRuecknahme: l.vorRuecknahme });
    return b.erwartet ? b : { erwartet: false, befund: `${b.befund}; erwartet war: ${satz.wirkung}` };
  }
  const inhalt = l.aufrufe === null ? [] : inhaltPruefen(satz.art, l.aufrufe, l.angenommene, register);
  const zahlen = l.aufrufe === null ? false : l.abgelehnt === 0 && l.geliefert >= 1;
  const erwartet = zahlen && inhalt.length === 0;
  const befund = l.aufrufe === null ? "Abweichung: Der Teilagent hat keinen lesbaren Aufruf gebaut."
    : erwartet ? "erwartet"
    : `Abweichung: ${[...(zahlen ? [] : [`${l.angenommen} angenommen (${l.geliefert} mit Lieferung oder Rücknahme), ${l.abgelehnt} abgelehnt`]), ...inhalt].join("; ")}; erwartet war: ${satz.wirkung}`;
  return { erwartet, befund };
}

// Schreibt den Block eines Satzes nach der Vorlage.
function satzBlock(satz: Satz, l: Lauf, register: Register): { erwartet: boolean; zeilen: string[] } {
  const { erwartet, befund } = bewerten(satz, l, register);
  const rueckfrage = l.fragen.length === 0 ? "nein" : `ja (${l.fragen.join("; ")})`;
  return {
    erwartet,
    zeilen: [
      "", `### Satz ${satz.nr}: ${satz.art}`, "",
      `- **Satz:** ${satz.satz}`,
      `- **Rückfrage:** ${rueckfrage}`,
      `- **Gebauter Aufruf:** ${l.zuege.join("; ") || "Zug 1: kein lesbarer Aufruf"}${block(l.aufrufe === null ? l.roh : JSON.stringify(l.aufrufe, null, 2))}`,
      `- **Ergebnis:** ${l.ergebnisse.join("; ") || "kein Aufruf"}`,
      `- **Zeitpunkt:** Ortszeit mit Zone ${zeit()}`,
      `- **Wirkung:** ${l.wirkungen.join("; ") || (l.aufrufe === null ? "keine" : "keine neue Lieferung")}`,
      `- **Beleg:** Statusantwort ${l.belege.join("; ") || l.ergebnisse.join("; ") || "keine"}`,
      `- **Befund:** ${befund}`,
    ],
  };
}

// Protokollkopf: zuerst die Stand-Zeile (AC-1), dann Lauf, Modell, Beginn, Werkzeuge und ob die INSTRUCTIONS Nachfragen verlangen (AC-7).
function kopf(werkzeuge: Doc[], instructions: string): string[] {
  const code = process.env.PROBE_STAND_CODE || "unbekannt";
  const server = process.env.PROBE_STAND_SERVER || "unbekannt";
  return [
    "# Protokoll des lokalen Laufs (#241, S14)", "",
    `- Stand: Code ${code}, server/ ${server}, Fingerabdruck ${fingerabdruck({ instructions, werkzeuge: werkzeuge as { name: string }[] })}`, "",
    "Vorlage: `DOCS/probe/protokoll-vorlage.md`. Erzeugt von `Scripts/probe-auftraege.sh`.", "",
    "- Lauf: lokal (Prüfdienst `server/test/kettendienst.ts`, Wegwerf-Datenbank, erfundenes Testkonto)",
    `- Modell: Claude-Teilagent (${modell}), je Zug ein eigener Aufruf ohne Werkzeuge`,
    `- Beginn: ${zeit()}`,
    `- Werkzeuge: ${werkzeuge.map((w) => w.name).join(", ")}`,
    `- Nachfragen laut INSTRUCTIONS: ${nachfrageVerlangt(instructions)}`,
  ];
}

async function alleSaetze(alle: Satz[], url: string, databaseUrl: string, teile: string[]): Promise<number> {
  const id = await konto(url);
  const { werkzeuge, instructions } = await beschreibung(databaseUrl);
  const forms = (await werkzeug(url, id, { name: "forms", arguments: {} })).text;
  teile.push(...kopf(werkzeuge, instructions));
  const bisher = { text: "" };
  const register: Register = new Map();
  const abschluss: string[] = [];
  let code = 0;
  for (const satz of alle) {
    const catalog = (await Promise.all(KINDS.map(async (kind) => `### ${kind}\n${(await werkzeug(url, id, { name: "catalog", arguments: { kind } })).text}`))).join("\n");
    const l = await satzSpielen(satz, { url, id, kontext: { werkzeuge, instructions, forms, catalog }, bisher });
    register.set(satz.art, [...(register.get(satz.art) ?? []), ...l.angenommene]);
    const { erwartet, zeilen } = satzBlock(satz, l, register);
    if (!erwartet) code = 1;
    teile.push(...zeilen);
    const gefragt = l.fragen.length > 0 ? ", mit Rückfrage" : "";
    abschluss.push(`- Satz ${satz.nr} (${satz.art}): ${erwartet ? "wie erwartet" : "Abweichung"}${gefragt}; Beleg: Block Satz ${satz.nr}`);
    console.error(`Satz ${satz.nr} (${satz.art}): ${erwartet ? "wie erwartet" : "ABWEICHUNG"}${gefragt}`);
  }
  teile.push("", "## Abschluss", "", `- Ende: ${zeit()}`, ...abschluss,
    "- Offen und nicht belegbar: #267 D5 (abgebrochener Stufenplan ohne Vermerk im Rückblick), „ist in der App“ und Wirkung am Gerät (erst im Gerätelauf).");
  return code;
}

async function main(): Promise<number> {
  const [liste, protokoll] = process.argv.slice(2);
  const databaseUrl = process.env.DATABASE_URL;
  if (!liste || !protokoll || !databaseUrl || versand !== "/test/tool") {
    console.error("Aufruf nur über Scripts/probe-auftraege.sh (Liste, Protokoll, DATABASE_URL, PROBE_VERSAND=/test/tool)");
    return 2;
  }
  const alle = saetze(liste);
  const running = await startKettendienst({ databaseUrl });
  await running.ready;
  const teile: string[] = [];
  let code: number;
  try {
    code = await alleSaetze(alle, running.url, databaseUrl, teile);
  } catch (error) {
    const ursache = (error as Error & { cause?: Error & { code?: string } }).cause;
    teile.push("", `Abbruch: ${(error as Error).message}${ursache ? ` (Ursache: ${ursache.code ?? ""} ${ursache.message})` : ""}`);
    console.error((error as Error).stack, ursache);
    code = 2;
  } finally {
    writeFileSync(protokoll, teile.join("\n") + "\n");
    await running.close();
  }
  return code;
}

main().then((code) => process.exit(code), (error: Error) => {
  console.error(`Probe abgebrochen: ${error.message}`);
  process.exit(2);
});
