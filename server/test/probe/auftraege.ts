// Hilfsteil von Scripts/probe-auftraege.sh (#241, S14, AC-2 und AC-5 lokal): spielt die Auftragsliste gegen den lokalen Prüfdienst.
// Je Satz baut ein Claude-Teilagent (Sonnet, ohne Werkzeuge) den Werkzeugaufruf nur aus Werkzeugliste, INSTRUCTIONS, forms und
// catalog des Prüfdienstes; der Versand geht über die Testtür (PROBE_VERSAND, /test/tool), das Protokoll folgt
// DOCS/probe/protokoll-vorlage.md. Start nur über das Skript (server/scripts/test-local.sh setzt DATABASE_URL).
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

type Doc = Record<string, any>;
type Satz = { nr: string; satz: string; art: string; wirkung: string };
type Aufruf = { name: string; arguments: Doc };
type Antwort = { status: number; isError: boolean; text: string; data: unknown };

const KINDS = ["exercise", "program", "breath", "reminder", "challenge", "tracker"];
const BUDGET = "Höchstens sechs Erinnerungen von Claude gleichzeitig";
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

async function werkzeug(url: string, konto: string, aufruf: Aufruf): Promise<Antwort> {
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

function auftrag(satz: Satz, kontext: { werkzeuge: Doc[]; instructions: string; forms: string; catalog: string }, bisher: string, zug: number): string {
  return [
    "Du bist Claude und sprichst über den Connector „healthy-habits“ mit Henning. Henning hat den folgenden Satz gesagt und die Lieferung bereits bestätigt.",
    "Baue daraus die Werkzeugaufrufe. Lesewerkzeuge sind schon gelesen (unten); rufe sie nicht erneut auf.",
    "Antworte NUR mit einem JSON-Array von Aufrufen in Reihenfolge, ohne Text davor oder danach: [{\"name\": \"<werkzeug>\", \"arguments\": {…}}].",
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

// Ein Claude-Teilagent je Satz: kein Werkzeug, keine Sitzung auf Platte, keine MCP-Server; nur Text hinein, JSON heraus.
// Asynchron, nicht spawnSync: Prüfdienst und Versand laufen im selben Prozess. Ein blockierter Prozess lässt die Keep-Alive-
// Verbindung des Dienstes ablaufen, der nächste fetch trifft sie geschlossen (ECONNRESET, „fetch failed“).
async function teilagent(prompt: string, leerErlaubt = false): Promise<{ aufrufe: Aufruf[] | null; roh: string }> {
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
  const von = roh.indexOf("["), bis = roh.lastIndexOf("]");
  if (von < 0 || bis < von) return { aufrufe: null, roh };
  try {
    const liste = JSON.parse(roh.slice(von, bis + 1));
    if (!Array.isArray(liste) || (liste.length === 0 && !leerErlaubt) || !liste.every((a) => typeof a?.name === "string" && typeof a.arguments === "object")) return { aufrufe: null, roh };
    return { aufrufe: liste as Aufruf[], roh };
  } catch {
    return { aufrufe: null, roh };
  }
}

// Inhaltliche Erwartung je Lieferart (F001): Werkzeug, Form und Ziel gegen die Auftragsliste. Bezüge auf frühere Sätze
// laufen über die Lieferart, nicht über die Nummer: Ändern betrifft die Erinnerung an die Meditation, Zurücknehmen die
// Notiz-Karte (so steht es in DOCS/probe/auftragsliste.md, Satz 12 und 14).
type Angenommen = { name: string; args: Doc; itemId?: string };
type Register = Map<string, Angenommen[]>;
const BEZUG: Record<string, { arten: string[]; werkzeug: string }> = {
  "erinnerung-meditation": { arten: ["meditation-satz", "meditation-atem"], werkzeug: "breath_create" },
  "erinnerung-workout": { arten: ["workout-eigene-uebung"], werkzeug: "program_create" },
  "erinnerung-gewohnheit": { arten: ["karte-scale", "karte-note", "karte-auto", "wochenrhythmus"], werkzeug: "tracker_create" },
  aendern: { arten: ["erinnerung-meditation"], werkzeug: "reminder_create" },
  zuruecknehmen: { arten: ["karte-note"], werkzeug: "tracker_create" },
};
const WERKZEUGE: Record<string, string[]> = {
  "meditation-satz": ["breath_create"], "meditation-atem": ["breath_create"],
  "workout-eigene-uebung": ["exercise_define", "program_create"],
  "karte-scale": ["tracker_create"], "karte-note": ["tracker_create"], "karte-auto": ["tracker_create"], wochenrhythmus: ["tracker_create"],
  stufenplan: ["challenge_create"],
  "erinnerung-meditation": ["reminder_create"], "erinnerung-workout": ["reminder_create"], "erinnerung-gewohnheit": ["reminder_create"],
  aendern: ["item_update"], zuruecknehmen: ["item_withdraw"], "budget-ablehnung": ["reminder_create"],
};

function kennungen(register: Register, bezug: { arten: string[]; werkzeug: string }): string[] {
  return bezug.arten.flatMap((art) => register.get(art) ?? []).filter((a) => a.name === bezug.werkzeug && a.itemId).map((a) => a.itemId as string);
}

function inhaltPruefen(art: string, aufrufe: Aufruf[], angenommen: Angenommen[], register: Register): string[] {
  const befunde: string[] = [];
  const erlaubt = WERKZEUGE[art] ?? [];
  for (const a of aufrufe) if (!erlaubt.includes(a.name)) befunde.push(`Werkzeug ${a.name} passt nicht zu ${art} (erwartet: ${erlaubt.join(", ")})`);
  const mit = (name: string) => angenommen.filter((a) => a.name === name);
  const sections = (a: Angenommen): Doc[] => (Array.isArray(a.args.sections) ? a.args.sections : []);
  const karte = (pruef: (args: Doc) => boolean, text: string) => {
    if (!mit("tracker_create").some((a) => pruef(a.args))) befunde.push(`keine angenommene Karte mit ${text}`);
  };
  const bezug = BEZUG[art];
  const ziele = bezug ? kennungen(register, bezug) : [];
  switch (art) {
    case "meditation-satz":
      if (!mit("breath_create").some((a) => sections(a).some((x) => typeof x.text === "string" && x.text.trim() !== ""))) befunde.push("keine angenommene Meditation mit Satz in einem Abschnitt");
      break;
    case "meditation-atem":
      if (!mit("breath_create").some((a) => sections(a).some((x) => typeof x.inhaleSeconds === "number"))) befunde.push("keine angenommene Meditation mit Atemabschnitt (inhaleSeconds)");
      break;
    case "workout-eigene-uebung": {
      const uebungen = mit("exercise_define").map((a) => a.itemId).filter((x): x is string => typeof x === "string");
      if (uebungen.length === 0) befunde.push("keine angenommene eigene Übung (exercise_define)");
      else if (!mit("program_create").some((a) => uebungen.some((u) => JSON.stringify(a.args).includes(`"${u}"`)))) befunde.push(`kein angenommenes Programm, das die eigene Übung ${uebungen.join(", ")} verwendet`);
      break;
    }
    case "karte-scale": karte((x) => x.answer?.type === "scale", "Antwortart scale"); break;
    case "karte-note": karte((x) => x.answer?.type === "note", "Antwortart note"); break;
    case "karte-auto": karte((x) => x.answer?.type === "auto", "Antwortart auto"); break;
    case "wochenrhythmus": karte((x) => x.rhythm?.unit === "week", "Rhythmus unit week"); break;
    case "stufenplan":
      if (!mit("challenge_create").some((a) => Array.isArray(a.args.stages) && a.args.stages.length >= 1)) befunde.push("kein angenommener Stufenplan mit Stufen");
      break;
    case "erinnerung-meditation": case "erinnerung-workout": case "erinnerung-gewohnheit":
      if (!mit("reminder_create").some((a) => ziele.includes(a.args.target?.itemId))) befunde.push(`keine angenommene Erinnerung mit Ziel aus ${bezug.arten.join("/")} (erwartet: ${ziele.join(", ") || "keine Kennung im Lauf"})`);
      break;
    case "aendern":
      if (!mit("item_update").some((a) => ziele.includes(a.args.itemId))) befunde.push(`keine angenommene Änderung an der Erinnerung aus erinnerung-meditation (erwartet: ${ziele.join(", ") || "keine Kennung im Lauf"})`);
      break;
    case "zuruecknehmen":
      if (!mit("item_withdraw").some((a) => ziele.includes(a.args.itemId))) befunde.push(`keine angenommene Rücknahme der Karte aus karte-note (erwartet: ${ziele.join(", ") || "keine Kennung im Lauf"})`);
      for (const a of mit("item_withdraw")) if (!ziele.includes(a.args.itemId)) befunde.push(`Rücknahme eines anderen Bausteins: ${a.args.itemId}`);
      break;
  }
  return befunde;
}

const zeit = () => {
  const d = new Date();
  const zone = Intl.DateTimeFormat().resolvedOptions().timeZone;
  const text = d.toLocaleString("sv-SE", { timeZoneName: "short" });
  return `${text} (${zone})`;
};
const block = (s: string) => "\n\n```json\n" + s + "\n```";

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
  const url = running.url;
  let code = 0;
  const teile: string[] = [];
  const abschluss: string[] = [];
  try {
    const id = await konto(url);
    const { werkzeuge, instructions } = await beschreibung(databaseUrl);
    const forms = (await werkzeug(url, id, { name: "forms", arguments: {} })).text;
    teile.push(
      "# Protokoll des lokalen Laufs (#241, S14)", "",
      "Vorlage: `DOCS/probe/protokoll-vorlage.md`. Erzeugt von `Scripts/probe-auftraege.sh`.", "",
      "- Lauf: lokal (Prüfdienst `server/test/kettendienst.ts`, Wegwerf-Datenbank, erfundenes Testkonto)",
      `- Modell: Claude-Teilagent (${modell}), je Satz ein eigener Aufruf ohne Werkzeuge`,
      `- Beginn: ${zeit()}`,
      `- Werkzeuge: ${werkzeuge.map((w) => w.name).join(", ")}`,
    );
    let bisher = "";
    const register: Register = new Map();
    for (const satz of alle) {
      const catalog = (await Promise.all(KINDS.map(async (kind) => `### ${kind}\n${(await werkzeug(url, id, { name: "catalog", arguments: { kind } })).text}`))).join("\n");
      const ergebnisse: string[] = [], wirkungen: string[] = [], belege: string[] = [], zuege: string[] = [];
      let angenommen = 0, abgelehnt = 0, budget = 0, geliefert = 0;
      const angenommene: Angenommen[] = [];
      let aufrufe: Aufruf[] | null = null, roh = "";
      // Züge wie im Connector: nach jedem Zug sieht der Teilagent die Antworten und darf nachreichen ([] = fertig).
      for (let zug = 1; zug <= ZUEGE; zug++) {
        const antwortZug = await teilagent(auftrag(satz, { werkzeuge, instructions, forms, catalog }, bisher, zug), zug > 1);
        if (antwortZug.aufrufe === null) {
          if (zug === 1) roh = antwortZug.roh;
          else zuege.push(`Zug ${zug}: kein lesbarer Aufruf (${antwortZug.roh.slice(0, 300)})`);
          break;
        }
        if (antwortZug.aufrufe.length === 0) { zuege.push(`Zug ${zug}: fertig ([])`); break; }
        zuege.push(`Zug ${zug}: ${antwortZug.aufrufe.map((a) => a.name).join(", ")}`);
        aufrufe = [...(aufrufe ?? []), ...antwortZug.aufrufe];
      for (const aufruf of antwortZug.aufrufe) {
        const antwort = await werkzeug(url, id, aufruf);
        const data = (antwort.data ?? {}) as Doc;
        if (antwort.isError) {
          abgelehnt += 1;
          if (antwort.text.includes(BUDGET)) budget += 1;
          ergebnisse.push(`\`${aufruf.name}\` abgelehnt: ${antwort.text}`);
        } else {
          angenommen += 1;
          angenommene.push({ name: aufruf.name, args: aufruf.arguments, itemId: typeof data.itemId === "string" ? data.itemId : undefined });
          ergebnisse.push(`\`${aufruf.name}\` angenommen: ${antwort.text}`);
          if (typeof data.deliveryId === "string") {
            geliefert += 1;
            const status = await werkzeug(url, id, { name: "delivery_status", arguments: { deliveryId: data.deliveryId } });
            belege.push(`delivery_status ${data.deliveryId}: ${status.text}`);
            // AC-5 lokal: ohne App holt niemand ab, der Prüfdienst kennt keine Bestätigung.
            wirkungen.push(`${aufruf.name}: liegt bereit (Prüfdienst ohne App, niemand holt ab; „ist in der App“ belegt erst der Gerätelauf)`);
          }
          // Rücknahme einer noch nicht abgeholten Lieferung: der Dienst zieht sie direkt zurück, ohne neue Lieferung.
          if (data.state === "withdrawn" && Array.isArray(data.superseded) && data.superseded.length > 0) {
            geliefert += 1;
            wirkungen.push(`${aufruf.name}: Lieferung ${data.superseded.join(", ")} vor der Abholung zurückgezogen (state withdrawn)`);
            belege.push(`${aufruf.name}: ${antwort.text}`);
          }
        }
        bisher += `- Satz ${satz.nr}: ${JSON.stringify(aufruf)} → ${antwort.isError ? "abgelehnt" : "angenommen"}: ${antwort.text}\n`;
      }
      }
      register.set(satz.art, [...(register.get(satz.art) ?? []), ...angenommene]);
      const inhalt = aufrufe === null ? [] : inhaltPruefen(satz.art, aufrufe, angenommene, register);
      const zahlen = aufrufe === null ? false
        : satz.art === "budget-ablehnung" ? budget >= 1 && abgelehnt === budget
        : abgelehnt === 0 && geliefert >= 1;
      const erwartet = zahlen && inhalt.length === 0;
      const befund = aufrufe === null ? "Abweichung: Der Teilagent hat keinen lesbaren Aufruf gebaut."
        : erwartet ? (satz.art === "budget-ablehnung" ? `erwartet: ${angenommen} angenommen, ${budget} erwartete Ablehnung (Budget 6), kein Fehler` : "erwartet")
        : `Abweichung: ${[...(zahlen ? [] : [`${angenommen} angenommen (${geliefert} mit Lieferung oder Rücknahme), ${abgelehnt} abgelehnt`]), ...inhalt].join("; ")}; erwartet war: ${satz.wirkung}`;
      if (!erwartet) code = 1;
      teile.push(
        "", `### Satz ${satz.nr}: ${satz.art}`, "",
        `- **Satz:** ${satz.satz}`,
        `- **Gebauter Aufruf:** ${zuege.join("; ") || "Zug 1: kein lesbarer Aufruf"}${block(aufrufe === null ? roh : JSON.stringify(aufrufe, null, 2))}`,
        `- **Ergebnis:** ${ergebnisse.join("; ") || "kein Aufruf"}`,
        `- **Zeitpunkt:** Ortszeit mit Zone ${zeit()}`,
        `- **Wirkung:** ${wirkungen.join("; ") || (aufrufe === null ? "keine" : "keine neue Lieferung")}`,
        `- **Beleg:** Statusantwort ${belege.join("; ") || ergebnisse.join("; ") || "keine"}`,
        `- **Befund:** ${befund}`,
      );
      abschluss.push(`- Satz ${satz.nr} (${satz.art}): ${erwartet ? "wie erwartet" : "Abweichung"}; Beleg: Block Satz ${satz.nr}`);
      console.error(`Satz ${satz.nr} (${satz.art}): ${erwartet ? "wie erwartet" : "ABWEICHUNG"}`);
    }
    teile.push("", "## Abschluss", "", `- Ende: ${zeit()}`, ...abschluss,
      "- Offen und nicht belegbar: #267 D5 (abgebrochener Stufenplan ohne Vermerk im Rückblick), „ist in der App“ und Wirkung am Gerät (erst im Gerätelauf).");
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
