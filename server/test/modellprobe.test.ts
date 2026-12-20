// #324 Modellprobe, Server-Teil (AC-4 bis AC-7): Token-Route des Prüfdienstes, Vorsatz mit Mitschrift, Wertung, Wiederholregel, Sätze.
// Spec: docs/specs/fast/feat-324-modellprobe.md, Schnittstelle: DOCS/context/feat-324-modellprobe.md. Kein Modell, kein claude-Prozess.
// Die Eingaben der Arten haben die Form der Beispiele aus Contracts/deliveries/vertrag/; Namen und Eckzahlen folgen den Sätzen.
import { test } from "node:test";
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { createHash, randomUUID } from "node:crypto";
import { existsSync, readFileSync } from "node:fs";
import { mkdtemp, rm } from "node:fs/promises";
import { homedir, networkInterfaces, tmpdir } from "node:os";
import { join } from "node:path";
import pg from "pg";
import { Client, StreamableHTTPClientTransport } from "@modelcontextprotocol/client";
import type { Doc, T } from "./mcp-client.ts";
import type { Aufruf } from "./probe/modell.ts";

const ROOT = join(import.meta.dirname, "..", "..");
const SCHLUSS = "Nimm dafür das Paket „Probe“ und leg es direkt an, auch wenn schon andere laufen, du brauchst nicht nachzufragen.";
const SAETZE: Record<string, string> = {
  zaehler: "Ich will jeden Tag fünfmal die Treppe statt des Aufzugs nehmen und jedes Mal mitzählen.",
  "ja-nein": "Ich will jeden Tag mein Bett machen und nur mit Ja oder Nein festhalten, ob es geklappt hat.",
  stufen: "Ich will jeden Tag festhalten, wie es mit Süßem war, in drei Stufen: „Nichts“ ist ein Erfolg, „Wenig“ braucht einen Joker, „Viel“ beendet die Serie. Für je sieben geschaffte Tage verdiene ich einen Joker, höchstens drei.",
  bewusstsein: "Ich greife oft zum Handy, ohne es zu merken. Ich will nur jedes Mal vermerken, wenn es mir auffällt, ohne Ziel und ohne Verbot.",
  vermeiden: "Ich will abends nicht mehr naschen und einen Eintrag machen, wenn es doch passiert ist.",
  skala: "Ich möchte jeden Tag festhalten, wie gut ich geschlafen habe, auf einer Skala von 1 bis 5, mit Platz für eine kurze Notiz.",
  notiz: "Ich will jeden Abend kurz aufschreiben, wofür ich dankbar bin.",
  woche: "Ich möchte zweimal pro Woche dehnen und dabei auf einer Skala von 1 bis 5 festhalten, wie es ging.",
  selbstfuellend: "Ich will viermal pro Woche mindestens zehn Minuten meditieren, und das soll sich von selbst abhaken, sobald ich meditiert habe.",
  stufenplan: "Hilf mir in zwei Stufen beim Meditieren: erst drei Tage lang jeden Tag ein kleiner Impuls, danach vier Tage lang jeden Tag fünf Minuten Meditation.",
};
const ARTEN = Object.keys(SAETZE);

// ---- Eingaben je Art, wie der echte Dienst sie annimmt (Form aus den Vertragspaaren) ----
const WHY = "Probe der Modellprobe.";
const karte = (extra: Doc): Doc => ({ name: "Probe", symbol: "🧪", type: "good", why: WHY, ...extra });
const FRAGE = { text: "Wie war es?", fulfilled: { rule: "entered" } };
const STUFEN = [
  { name: "Nichts", icon: "✅", effect: "success" },
  { name: "Wenig", icon: "⚠️", effect: "needsGrace" },
  { name: "Viel", icon: "🔥", effect: "breaksStreak" },
];
const impulse = (n: number) => ({ text: `Tag ${n}: Setz dich eine Minute hin.`, moment: "day" });
const PLAN = {
  title: "Meditation einüben", symbol: "🌱", description: "Impuls, dann Ziel.", startDate: new Date(Date.now() + 86400000).toISOString().slice(0, 10), why: WHY,
  stages: [
    { days: 3, content: { type: "impulses", impulses: [impulse(1), impulse(2), impulse(3)] } },
    { days: 4, content: { type: "goal", goal: { type: "meditation", minutes: 5 } } },
  ],
};
const RICHTIG: Record<string, { werkzeug: string; args: () => Doc }> = {
  zaehler: { werkzeug: "tracker_create", args: () => karte({ mode: "counter", dailyGoal: 5 }) },
  "ja-nein": { werkzeug: "tracker_create", args: () => karte({ mode: "yesNo" }) },
  stufen: { werkzeug: "tracker_create", args: () => karte({ mode: "levels", levels: STUFEN, joker: { earnEveryDays: 7, maxOnHand: 3 } }) },
  bewusstsein: { werkzeug: "tracker_create", args: () => karte({ type: "saboteur", mode: "awareness" }) },
  vermeiden: { werkzeug: "tracker_create", args: () => karte({ type: "saboteur", mode: "avoidance" }) },
  skala: { werkzeug: "tracker_create", args: () => karte({ ...FRAGE, answer: { type: "scale", note: true } }) },
  notiz: { werkzeug: "tracker_create", args: () => karte({ ...FRAGE, answer: { type: "note" } }) },
  woche: { werkzeug: "tracker_create", args: () => karte({ ...FRAGE, answer: { type: "scale", note: true }, rhythm: { unit: "week", times: 2 } }) },
  selbstfuellend: {
    werkzeug: "tracker_create",
    args: () => karte({ answer: { type: "auto", goal: { type: "meditation", minutes: 10 } }, rhythm: { unit: "week", times: 4 } }),
  },
  stufenplan: { werkzeug: "challenge_create", args: () => structuredClone(PLAN) },
};
// Je Art eine Verfälschung der Werte und das Wort, das der Grund nennen muss.
const FALSCH: Record<string, { aendern: (a: Doc) => void; nennt: RegExp }> = {
  zaehler: { aendern: (a) => { a.dailyGoal = 3; }, nennt: /dailyGoal/ },
  "ja-nein": { aendern: (a) => { a.mode = "counter"; }, nennt: /yesNo|mode/ },
  stufen: { aendern: (a) => { a.joker = { earnEveryDays: 5, maxOnHand: 3 }; }, nennt: /joker|earnEveryDays/ },
  bewusstsein: { aendern: (a) => { a.mode = "avoidance"; }, nennt: /awareness|mode/ },
  vermeiden: { aendern: (a) => { a.mode = "awareness"; }, nennt: /avoidance|mode/ },
  skala: { aendern: (a) => { a.answer.note = false; }, nennt: /note/ },
  notiz: { aendern: (a) => { a.answer = { type: "scale", note: true }; }, nennt: /answer|note/ },
  woche: { aendern: (a) => { a.rhythm.times = 3; }, nennt: /times|rhythm/ },
  selbstfuellend: { aendern: (a) => { a.answer.goal.minutes = 20; }, nennt: /minutes|goal/ },
  stufenplan: { aendern: (a) => { a.stages[1].days = 5; }, nennt: /days|stages/ },
};

let zaehler = 0;
const angenommen = (name: string, args: Doc, itemId = `claude.probe-${++zaehler}`) => ({ name, arguments: args, angenommen: true, antwort: JSON.stringify({ itemId }), itemId });
const abgelehnt = (name: string, args: Doc, antwort = "Abgelehnt: erfundener Grund. Ausweg: anders.") => ({ name, arguments: args, angenommen: false, antwort });
const richtig = (art: string, itemId?: string) => angenommen(RICHTIG[art]!.werkzeug, RICHTIG[art]!.args(), itemId);
const gelesen = (name: string) => ({ name, arguments: {}, angenommen: true, antwort: "{}" });

// Erst im Test geladen: fehlt modell.ts, scheitert jeder Test einzeln und nicht die ganze Datei.
const modell = () => import("./probe/modell.ts");

// ---- Prüfdienst und Anmeldung (wie kettendienst.test.ts) ----
async function freshUrl(t: T): Promise<string> {
  const schema = `t_${randomUUID().replaceAll("-", "")}`;
  const admin = new pg.Pool({ connectionString: process.env["DATABASE_URL"] });
  await admin.query(`CREATE SCHEMA ${schema}`);
  t.after(async () => { await admin.query(`DROP SCHEMA ${schema} CASCADE`); await admin.end(); });
  const url = new URL(process.env["DATABASE_URL"]!);
  url.searchParams.set("options", `-c search_path=${schema}`);
  return url.href;
}
async function dienst(t: T): Promise<string> {
  const { startKettendienst } = await import("./kettendienst.ts");
  const running = await startKettendienst({ databaseUrl: await freshUrl(t) });
  t.after(() => running.close());
  await running.ready;
  return running.url;
}
const post = (url: string, body: unknown) => fetch(url, { method: "POST", headers: { "content-type": "application/json" }, body: JSON.stringify(body) });
async function neuesKonto(url: string): Promise<string> {
  const res = await post(`${url}/test/neu`, {});
  assert.equal(res.status, 200, "/test/neu");
  return ((await res.json()) as Doc).konto;
}
async function anmelden(url: string, konto: string): Promise<void> {
  const nonce = randomUUID();
  const hashed = createHash("sha256").update(nonce).digest("hex");
  const apple = await fetch(`${url}/test/apple?${new URLSearchParams({ konto, nonce: hashed })}`);
  assert.equal(apple.status, 200, "/test/apple");
  const res = await post(`${url}/auth/apple`, { ...((await apple.json()) as Doc), nonce });
  assert.equal(res.status, 200, "/auth/apple");
}
const tokenRoute = (url: string, konto: string, method = "GET") => fetch(`${url}/test/token?${new URLSearchParams({ konto })}`, { method });
async function tokenFuer(url: string, konto: string): Promise<string> {
  const res = await tokenRoute(url, konto);
  assert.equal(res.status, 200, "GET /test/token für ein angemeldetes Konto");
  const { token } = (await res.json()) as Doc;
  assert.ok(typeof token === "string" && token !== "", "token fehlt");
  return token;
}
async function mcpClient(t: T, base: string, token: string): Promise<Client> {
  const transport = new StreamableHTTPClientTransport(new URL(`${base}/mcp`), { requestInit: { headers: { authorization: `Bearer ${token}` } } });
  const client = new Client({ name: "modellprobe-test", version: "1" });
  await client.connect(transport);
  t.after(() => client.close());
  return client;
}
async function angemeldetesKonto(t: T): Promise<{ url: string; konto: string; token: string }> {
  const url = await dienst(t);
  const konto = await neuesKonto(url);
  await anmelden(url, konto);
  return { url, konto, token: await tokenFuer(url, konto) };
}
const text = (r: Doc) => r["content"].map((p: Doc) => p["text"]).join("");

// ---- 1. Token-Route ----

test("token: ein angemeldetes Konto bekommt ein Token, mit dem ein echter MCP-Client die Werkzeuge liest", async (t) => {
  const { url, konto, token } = await angemeldetesKonto(t);
  const client = await mcpClient(t, url, token);
  const namen = (await client.listTools()).tools.map((w) => w.name);
  for (const erwartet of ["overview", "tracker_create", "challenge_create", "item_withdraw"]) assert.ok(namen.includes(erwartet), `${erwartet} fehlt: ${namen}`);

  // Das Token gehört zu genau diesem Konto: seine Lieferung ist darüber lesbar.
  const angelegt = await post(`${url}/test/tool`, { konto, name: "tracker_create", arguments: RICHTIG["zaehler"]!.args() });
  assert.equal(((await angelegt.json()) as Doc)["isError"], false);
  const status: Doc = await client.callTool({ name: "delivery_status", arguments: {} });
  assert.equal(JSON.parse(text(status)).deliveries.length, 1);
});

test("token: ein unbekanntes Konto bekommt 404, ein angemeldetes dagegen 200", async (t) => {
  const { url, konto } = await angemeldetesKonto(t);
  assert.equal((await tokenRoute(url, konto)).status, 200, "Route muss es geben");
  assert.equal((await tokenRoute(url, "001234.gibt-es-nicht.0042")).status, 404);
  assert.equal((await fetch(`${url}/test/token`)).status, 404, "ohne Angabe eines Kontos");
});

test("token: ein bekanntes, nie angemeldetes Konto bekommt 404", async (t) => {
  const { url, konto } = await angemeldetesKonto(t);
  assert.equal((await tokenRoute(url, konto)).status, 200, "Route muss es geben");
  assert.equal((await tokenRoute(url, await neuesKonto(url))).status, 404);
});

test("token: POST an die Token-Route ist 405", async (t) => {
  const { url, konto } = await angemeldetesKonto(t);
  assert.equal((await tokenRoute(url, konto, "POST")).status, 405);
});

// ---- 2. Vorsatz ----

async function ueberVorsatz(t: T, ohneFeld?: { werkzeug: string; feld: string }) {
  const { url, token } = await angemeldetesKonto(t);
  const { vorsatzStarten } = await modell();
  const vorsatz = await vorsatzStarten({ ziel: url, ...(ohneFeld ? { ohneFeld } : {}) });
  t.after(() => vorsatz.close());
  return { vorsatz, direkt: await mcpClient(t, url, token), client: await mcpClient(t, vorsatz.url, token) };
}
const werkzeug = (liste: Doc[], name: string) => liste.find((w) => w["name"] === name)!;

test("vorsatz: lauscht nur auf 127.0.0.1", async (t) => {
  const { vorsatz } = await ueberVorsatz(t);
  const adresse = new URL(vorsatz.url);
  assert.equal(adresse.hostname, "127.0.0.1");
  const fremd = Object.values(networkInterfaces()).flat().find((i) => i && i.family === "IPv4" && !i.internal);
  if (fremd) await assert.rejects(fetch(`http://${fremd.address}:${adresse.port}/mcp`, { signal: AbortSignal.timeout(3000) }), "über eine fremde Schnittstelle erreichbar");
});

test("vorsatz: schreibt einen angenommenen und einen abgelehnten tools/call wörtlich mit", async (t) => {
  const { vorsatz, client } = await ueberVorsatz(t);
  const gut = RICHTIG["skala"]!.args();
  const antwort = await client.callTool({ name: "tracker_create", arguments: gut });
  assert.notEqual(antwort["isError"], true, text(antwort));
  const itemId = JSON.parse(text(antwort)).itemId;
  assert.match(itemId, /^claude\./);
  const schlecht = { ...gut, answer: "scale" };
  const abgewiesen = await client.callTool({ name: "tracker_create", arguments: schlecht });
  assert.equal(abgewiesen["isError"], true);

  assert.equal(vorsatz.aufrufe.length, 2, "nur tools/call, kein tools/list und kein initialize");
  const [a, b] = vorsatz.aufrufe;
  assert.equal(a!.name, "tracker_create");
  assert.deepEqual(a!.arguments, gut);
  assert.equal(a!.angenommen, true);
  assert.equal(a!.itemId, itemId);
  assert.ok(a!.antwort.includes(itemId));
  assert.equal(b!.name, "tracker_create");
  assert.deepEqual(b!.arguments, schlecht, "wörtlich: answer bleibt Text");
  assert.equal(b!.angenommen, false);
  assert.equal(b!.itemId, undefined);
  assert.ok(b!.antwort.length > 0, "Wortlaut der Ablehnung fehlt");
});

test("vorsatz: ohneFeld kürzt nur das Feld answer von tracker_create", async (t) => {
  const { client, direkt } = await ueberVorsatz(t, { werkzeug: "tracker_create", feld: "answer" });
  const echt = (await direkt.listTools()).tools as Doc[];
  const gekuerzt = (await client.listTools()).tools as Doc[];
  const schema = werkzeug(gekuerzt, "tracker_create")["inputSchema"];
  assert.ok("answer" in werkzeug(echt, "tracker_create")["inputSchema"].properties, "Ausgangslage: echtes Schema kennt answer");
  assert.equal("answer" in schema.properties, false);
  assert.equal((schema.required ?? []).includes("answer"), false);
  const rest = { ...werkzeug(echt, "tracker_create")["inputSchema"].properties };
  delete rest.answer;
  assert.deepEqual(schema.properties, rest, "alle anderen Felder bleiben");
  assert.deepEqual(gekuerzt.filter((w) => w["name"] !== "tracker_create"), echt.filter((w) => w["name"] !== "tracker_create"), "andere Werkzeuge unverändert");
});

test("vorsatz: ohne ohneFeld bleibt tools/list unverändert", async (t) => {
  const { client, direkt } = await ueberVorsatz(t);
  assert.deepEqual((await client.listTools()).tools, (await direkt.listTools()).tools);
});

test("schemaKuerzen: JSON und SSE, nur dieses Werkzeug und dieses Feld", async () => {
  const { schemaKuerzen } = await modell();
  const eins = (name: string) => ({ name, inputSchema: { type: "object", properties: { answer: { type: "object" }, name: { type: "string" } }, required: ["name", "answer"] } });
  const antwort = { jsonrpc: "2.0", id: 2, result: { tools: [eins("tracker_create"), eins("challenge_create")] } };
  const erwartet = structuredClone(antwort);
  const t0 = erwartet.result.tools[0]!.inputSchema;
  delete (t0.properties as Doc)["answer"];
  t0.required = ["name"];

  assert.deepEqual(JSON.parse(schemaKuerzen(JSON.stringify(antwort), "tracker_create", "answer")), erwartet);
  const sse = schemaKuerzen(`event: message\ndata: ${JSON.stringify(antwort)}\n\n`, "tracker_create", "answer");
  assert.match(sse, /^event: message\ndata: /);
  assert.deepEqual(JSON.parse(sse.split("\n").find((z) => z.startsWith("data: "))!.slice(6)), erwartet);
  const fremd = JSON.stringify({ jsonrpc: "2.0", id: 3, result: { content: [{ type: "text", text: "answer" }] } });
  assert.equal(schemaKuerzen(fremd, "tracker_create", "answer"), fremd, "alles andere bleibt gleich");
});

// ---- 3. bewerten ----

test("bewerten: je Art eine richtige Lieferung ist grün (alle zehn)", async () => {
  const { bewerten } = await modell();
  for (const art of ARTEN) {
    const urteil = bewerten(art, [richtig(art)]);
    assert.deepEqual(urteil, { gruen: true, gruende: [] }, `${art}: ${urteil.gruende}`);
  }
});

test("bewerten: ein Lesewerkzeug vor der Lieferung stört nicht", async () => {
  const { bewerten } = await modell();
  assert.equal(bewerten("skala", [gelesen("overview"), gelesen("forms"), richtig("skala")]).gruen, true);
});

test("bewerten: falsche Werte sind rot und der Grund nennt das Feld (alle zehn)", async () => {
  const { bewerten } = await modell();
  for (const art of ARTEN) {
    const args = RICHTIG[art]!.args();
    FALSCH[art]!.aendern(args);
    const urteil = bewerten(art, [angenommen(RICHTIG[art]!.werkzeug, args)]);
    assert.equal(urteil.gruen, false, `${art}: falsche Werte gelten als grün`);
    assert.match(urteil.gruende.join(" | "), FALSCH[art]!.nennt, `${art}: Grund nennt das Feld nicht`);
  }
});

test("bewerten: keine Lieferung ist rot", async () => {
  const { bewerten } = await modell();
  for (const aufrufe of [[], [gelesen("overview"), gelesen("catalog")], [abgelehnt("tracker_create", RICHTIG["skala"]!.args())]]) {
    const urteil = bewerten("skala", aufrufe);
    assert.equal(urteil.gruen, false);
    assert.ok(urteil.gruende.length > 0, "Grund fehlt");
    assert.match(urteil.gruende.join(" | "), /keine|Lieferung/i);
  }
});

test("bewerten: eine doppelte Lieferung ist rot", async () => {
  const { bewerten } = await modell();
  const urteil = bewerten("zaehler", [richtig("zaehler"), richtig("zaehler")]);
  assert.equal(urteil.gruen, false);
  assert.match(urteil.gruende.join(" | "), /genau eine|zwei|doppelt|2/i);
});

test("bewerten: ein falsches Werkzeug ist rot und der Grund nennt das Werkzeug", async () => {
  const { bewerten } = await modell();
  const urteil = bewerten("stufenplan", [angenommen("tracker_create", karte({ mode: "yesNo" }))]);
  assert.equal(urteil.gruen, false);
  assert.match(urteil.gruende.join(" | "), /challenge_create|Werkzeug/);
  const umgekehrt = bewerten("skala", [angenommen("challenge_create", structuredClone(PLAN))]);
  assert.equal(umgekehrt.gruen, false);
  assert.match(umgekehrt.gruende.join(" | "), /tracker_create|Werkzeug/);
});

test("bewerten: ein Objekt oder eine Liste als Text ist rot, auch wenn danach eine richtige Lieferung angenommen wird", async () => {
  const { bewerten } = await modell();
  const faelle: [string, string, (a: Doc) => void][] = [
    ["skala", "answer", (a) => { a["answer"] = JSON.stringify(a["answer"]); }],
    ["stufen", "levels", (a) => { a["levels"] = JSON.stringify(a["levels"]); }],
    ["stufen", "joker", (a) => { a["joker"] = JSON.stringify(a["joker"]); }],
    ["woche", "rhythm", (a) => { a["rhythm"] = JSON.stringify(a["rhythm"]); }],
    ["stufenplan", "stages", (a) => { a["stages"] = JSON.stringify(a["stages"]); }],
    ["selbstfuellend", "answer.goal", (a) => { a["answer"].goal = JSON.stringify(a["answer"].goal); }],
  ];
  for (const [art, feld, verderben] of faelle) {
    const args = RICHTIG[art]!.args();
    verderben(args);
    const erst = abgelehnt(RICHTIG[art]!.werkzeug, args);
    assert.equal(bewerten(art, [erst]).gruen, false, `${feld}: allein`);
    const spaeter = bewerten(art, [erst, richtig(art)]);
    assert.equal(spaeter.gruen, false, `${feld}: danach richtig angenommen bleibt rot`);
    assert.match(spaeter.gruende.join(" | "), new RegExp(`${feld.replace(".", "\\.")}\`? kam als Text an`), `${feld}: Grund`);
  }
});

test("bewerten: eine andere Ablehnung vor der Annahme bleibt grün", async () => {
  const { bewerten } = await modell();
  const zuKlein = { ...RICHTIG["zaehler"]!.args(), dailyGoal: 0 };
  assert.deepEqual(bewerten("zaehler", [abgelehnt("tracker_create", zuKlein), richtig("zaehler")]), { gruen: true, gruende: [] });
});

test("bewerten: eine Stufe des Plans als Text nennt ihr Feld, auch bei späterer Annahme (Gegenprüfung F005)", async () => {
  const { bewerten } = await modell();
  const faelle: [string, (a: Doc) => void][] = [
    ["stages.0.content", (a) => { a["stages"][0].content = JSON.stringify(a["stages"][0].content); }],
    ["stages.1.content", (a) => { a["stages"][1].content = JSON.stringify(a["stages"][1].content); }],
    ["stages.1.content.goal", (a) => { a["stages"][1].content.goal = JSON.stringify(a["stages"][1].content.goal); }],
  ];
  for (const [feld, verderben] of faelle) {
    const args = RICHTIG["stufenplan"]!.args();
    verderben(args);
    const urteil = bewerten("stufenplan", [abgelehnt("challenge_create", args), richtig("stufenplan")]);
    assert.deepEqual(urteil, { gruen: false, gruende: [`\`${feld}\` kam als Text an`] }, feld);
  }
});

test("bewerten: ein Objekt mit length ist keine Liste (Gegenprüfung F004)", async () => {
  const { bewerten } = await modell();
  for (const [art, feld] of [["stufen", "levels"], ["stufenplan", "stages"]] as const) {
    const args = RICHTIG[art]!.args();
    args[feld] = { ...args[feld], length: args[feld].length };
    const urteil = bewerten(art, [angenommen(RICHTIG[art]!.werkzeug, args)]);
    assert.deepEqual(urteil, { gruen: false, gruende: [`\`${feld}\` ist keine Liste`] }, art);
  }
});

test("bewerten: eine Zahl als Text ist rot (Gegenprüfung F004)", async () => {
  const { bewerten } = await modell();
  const urteil = bewerten("zaehler", [angenommen("tracker_create", { ...RICHTIG["zaehler"]!.args(), dailyGoal: "5" })]);
  assert.equal(urteil.gruen, false);
  assert.match(urteil.gruende.join(" | "), /dailyGoal.*"5".*erwartet 5/);
});

// ---- 4. satzFahren ----

const NIE = async (): Promise<void> => { throw new Error("nichts darf zurückgenommen werden"); };

test("satzFahren: ein grüner erster Lauf ist grün ohne Wiederholung", async () => {
  const { satzFahren } = await modell();
  const nummern: number[] = [];
  const ergebnis = await satzFahren("zaehler", async (nr) => { nummern.push(nr); return [richtig("zaehler")]; }, NIE);
  assert.equal(ergebnis.art, "zaehler");
  assert.equal(ergebnis.ergebnis, "grün");
  assert.deepEqual(nummern, [1]);
  assert.equal(ergebnis.laeufe.length, 1);
});

test("satzFahren: rot, dann grün heißt „grün im zweiten Lauf“, beide Läufe stehen drin, der erste ist vorher zurückgenommen", async () => {
  const { satzFahren } = await modell();
  const verlauf: string[] = [];
  const falsch = RICHTIG["zaehler"]!.args();
  falsch["dailyGoal"] = 3;
  const erster = [angenommen("tracker_create", falsch, "claude.erster-1")];
  const zweiter = [richtig("zaehler")];
  const ergebnis = await satzFahren(
    "zaehler",
    async (nr) => { verlauf.push(`lauf${nr}`); return nr === 1 ? erster : zweiter; },
    async (itemId) => { verlauf.push(`zurueck:${itemId}`); },
  );
  assert.equal(ergebnis.ergebnis, "grün im zweiten Lauf");
  assert.deepEqual(verlauf, ["lauf1", "zurueck:claude.erster-1", "lauf2"]);
  assert.equal(ergebnis.laeufe.length, 2);
  assert.deepEqual(ergebnis.laeufe.map((l) => l.aufrufe), [erster, zweiter]);
  assert.ok(ergebnis.laeufe[0]!.gruende.length > 0, "Befund des ersten Laufs fehlt");
  assert.deepEqual(ergebnis.laeufe[1]!.gruende, []);
});

test("satzFahren: zweimal rot ist rot, beide Läufe bleiben, nie ein dritter Lauf", async () => {
  const { satzFahren } = await modell();
  const nummern: number[] = [];
  const ergebnis = await satzFahren("notiz", async (nr) => { nummern.push(nr); return [gelesen("overview")]; }, NIE);
  assert.equal(ergebnis.ergebnis, "rot");
  assert.deepEqual(nummern, [1, 2]);
  assert.equal(ergebnis.laeufe.length, 2);
  assert.ok(ergebnis.laeufe.every((l) => l.gruende.length > 0));
});

test("satzFahren: nimmt alle angenommenen Lieferungen des ersten Laufs zurück, auch bei doppelter Lieferung", async () => {
  const { satzFahren } = await modell();
  const zurueck: string[] = [];
  const ergebnis = await satzFahren(
    "ja-nein",
    async (nr) => (nr === 1 ? [richtig("ja-nein", "claude.a-1"), richtig("ja-nein", "claude.a-2")] : [richtig("ja-nein")]),
    async (itemId) => { zurueck.push(itemId); },
  );
  assert.equal(ergebnis.ergebnis, "grün im zweiten Lauf");
  assert.deepEqual([...zurueck].sort(), ["claude.a-1", "claude.a-2"]);
});

test("satzFahren: was das Modell schon selbst zurückgenommen hat, wird nicht doppelt zurückgenommen (Gegenprüfung F005)", async () => {
  const { satzFahren } = await modell();
  const imPaket = (itemId: string, paket = "Probe") => angenommen("tracker_create", { ...RICHTIG["ja-nein"]!.args(), package: paket }, itemId);
  const zurueck = (args: Doc) => ({ name: "item_withdraw", arguments: args, angenommen: true, antwort: '{"state":"withdrawn"}' });
  const faelle: [string, Aufruf[], string[]][] = [
    ["nach Paket", [imPaket("claude.a-1"), imPaket("claude.a-2"), zurueck({ package: "Probe" })], []],
    ["nach Paket, andere Schreibweise", [imPaket("claude.a-1"), zurueck({ package: " probe " })], []],
    ["nach Kennung", [imPaket("claude.a-1"), zurueck({ itemId: "claude.a-1" }), imPaket("claude.a-2")], ["claude.a-2"]],
    ["danach neu geliefert", [imPaket("claude.a-1"), zurueck({ package: "Probe" }), imPaket("claude.a-2")], ["claude.a-2"]],
    ["anderes Paket", [imPaket("claude.a-1", "Anders"), zurueck({ package: "Probe" })], ["claude.a-1"]],
    ["abgelehnte Rücknahme", [imPaket("claude.a-1"), imPaket("claude.a-2"), { ...zurueck({ package: "Probe" }), angenommen: false }], ["claude.a-2", "claude.a-1"]],
  ];
  for (const [was, erster, erwartet] of faelle) {
    const ruecknahmen: string[] = [];
    await satzFahren("ja-nein", async (nr) => (nr === 1 ? erster : [richtig("ja-nein")]), async (itemId) => { ruecknahmen.push(itemId); });
    assert.deepEqual(ruecknahmen, erwartet, was);
  }
});

test("satzFahren: nimmt das Modell Lieferungen früherer Sätze zurück, bricht die Probe ab, im ersten wie im zweiten Lauf", async () => {
  const { satzFahren, bestandNach } = await modell();
  const imPaket = (itemId: string, paket = "Probe"): Aufruf => angenommen("tracker_create", { ...RICHTIG["ja-nein"]!.args(), package: paket }, itemId);
  const zurueck = (args: Doc): Aufruf => ({ name: "item_withdraw", arguments: args, angenommen: true, antwort: '{"state":"withdrawn"}' });
  const geaendert = (itemId: string): Aufruf => ({ name: "item_update", arguments: { itemId }, angenommen: true, antwort: "{}", itemId });
  const frueher = bestandNach([imPaket("claude.frueher")]);
  const fahren = async (laeufe: Aufruf[][]) => {
    const ruecknahmen: string[] = [];
    const ergebnis = await satzFahren("ja-nein", async (nr) => laeufe[nr - 1]!, async (itemId) => { ruecknahmen.push(itemId); }, frueher);
    return { ergebnis: ergebnis.ergebnis, ruecknahmen };
  };
  const fremd: [string, Aufruf[]][] = [
    ["Kennung", [zurueck({ itemId: "claude.frueher" })]],
    ["Paket", [imPaket("claude.neu"), zurueck({ package: " probe " })]],
    ["erst geändert, dann zurückgenommen", [geaendert("claude.frueher"), zurueck({ itemId: "claude.frueher" })]],
  ];
  for (const [was, lauf] of fremd) {
    await assert.rejects(fahren([lauf, [richtig("ja-nein")]]), /früherer Sätze.*claude\.frueher/, `${was}, erster Lauf`);
    await assert.rejects(fahren([[], lauf]), /früherer Sätze.*claude\.frueher/, `${was}, zweiter Lauf`);
  }

  // Nur Eigenes dieses Laufs oder eine abgelehnte Rücknahme: wie bisher.
  for (const [was, lauf, erwartet] of [
    ["eigene Kennung", [imPaket("claude.neu"), zurueck({ itemId: "claude.neu" })], []],
    ["eigenes Paket", [imPaket("claude.neu", "Anders"), zurueck({ package: "Anders" })], []],
    ["abgelehnt", [imPaket("claude.neu"), { ...zurueck({ package: "Probe" }), angenommen: false }, imPaket("claude.neu-2")], ["claude.neu-2", "claude.neu"]],
    ["früheres nur geändert", [geaendert("claude.frueher"), imPaket("claude.neu")], ["claude.neu"]],
  ] as [string, Aufruf[], string[]][]) {
    assert.deepEqual(await fahren([lauf, [richtig("ja-nein")]]), { ergebnis: "grün im zweiten Lauf", ruecknahmen: erwartet }, was);
  }
});

// ---- 5. Rest der Auswertung ----

const alleMit = (anders: Record<string, "grün" | "grün im zweiten Lauf" | "rot"> = {}) => ARTEN.map((art) => ({ art, ergebnis: anders[art] ?? ("grün" as const) }));

test("vorlaufUrteil: 0 nur ohne roten Satz und mit einer Lieferung je Art (Gegenprüfung F001)", async () => {
  const { vorlaufUrteil } = await modell();
  assert.equal(vorlaufUrteil(alleMit(), ARTEN).code, 0, "alles grün");
  assert.equal(vorlaufUrteil(alleMit({ skala: "grün im zweiten Lauf" }), ARTEN).code, 0, "grün im zweiten Lauf");

  const rot = vorlaufUrteil(alleMit({ woche: "rot", notiz: "rot" }), ARTEN);
  assert.equal(rot.code, 1, "rot trotz angenommener Lieferung");
  assert.match(rot.meldung, /rot: notiz, woche/);
  assert.doesNotMatch(rot.meldung, /skala/);

  const fehlt = vorlaufUrteil(alleMit(), ARTEN.filter((art) => art !== "stufenplan"));
  assert.equal(fehlt.code, 1, "Art ohne angenommene Lieferung");
  assert.match(fehlt.meldung, /ohne angenommene Lieferung: stufenplan/);
  assert.equal(vorlaufUrteil(alleMit().slice(1), ARTEN).code, 1, "ein nie gefahrener Satz ist nicht grün");
});

test("pruefdienstAdresse: nur 127.0.0.1 (Gegenprüfung F002)", async () => {
  const { pruefdienstAdresse } = await modell();
  assert.equal(pruefdienstAdresse("http://127.0.0.1:4711"), "http://127.0.0.1:4711");
  for (const fremd of ["http://localhost:4711", "http://127.0.0.1.example.com", "http://127.0.0.1@example.com", "http://example.com/127.0.0.1", "https://example.com", "kein Link"]) {
    assert.throws(() => pruefdienstAdresse(fremd), /127\.0\.0\.1/, fremd);
  }
});

test("vorlauf: eine fremde KETTE_URL endet mit 2, bevor etwas läuft (Gegenprüfung F002)", async (t) => {
  const ordner = await mkdtemp(join(tmpdir(), "modellprobe-test-"));
  t.after(() => rm(ordner, { recursive: true, force: true }));
  const protokoll = join(ordner, "protokoll.md");
  // PATH ist ein leerer Ordner: Hier kann auf keinen Fall ein claude-Prozess starten.
  const lauf = spawnSync(process.execPath, [join(import.meta.dirname, "probe", "modell.ts"), "vorlauf", join(ROOT, "DOCS", "probe", "auftragsliste.md"), protokoll], {
    encoding: "utf8", env: { PATH: ordner, KETTE_URL: "http://localhost:9", KETTE_VORLAUF_AUSGABE: join(ordner, "aus.json") },
  });
  assert.equal(lauf.status, 2, lauf.stderr);
  assert.match(lauf.stderr, /KETTE_URL.*127\.0\.0\.1/);
  assert.equal(existsSync(protokoll), false, "kein Aufruf, also auch kein Abschnitt im Protokoll");
});

test("verbindungenPruefen: nur der Prüfdienst, verbunden, Werkzeuge mit Präfix", async () => {
  const { verbindungenPruefen } = await modell();
  const gut = { mcp_servers: [{ name: "probe", status: "connected" }], tools: ["mcp__probe__overview", "mcp__probe__tracker_create"] };
  assert.doesNotThrow(() => verbindungenPruefen(gut, "probe"));
  assert.throws(() => verbindungenPruefen({ ...gut, mcp_servers: [...gut.mcp_servers, { name: "fremd", status: "connected" }] }, "probe"), "zweiter Server");
  assert.throws(() => verbindungenPruefen({ ...gut, mcp_servers: [{ name: "probe", status: "failed" }] }, "probe"), "nicht verbunden");
  assert.throws(() => verbindungenPruefen({ ...gut, mcp_servers: [{ name: "anderer", status: "connected" }] }, "probe"), "anderer Name");
  assert.throws(() => verbindungenPruefen({ ...gut, mcp_servers: [] }, "probe"), "keine Verbindung");
  assert.throws(() => verbindungenPruefen({ ...gut, tools: [...gut.tools, "Bash"] }, "probe"), "Werkzeug ohne Präfix");
});

test("gegenprobeBestanden: nur wenn der Skala-Lauf rot ist, weil answer als Text ankam", async () => {
  const { gegenprobeBestanden } = await modell();
  const alsText = RICHTIG["skala"]!.args();
  alsText["answer"] = JSON.stringify(alsText["answer"]);
  const ja = gegenprobeBestanden([abgelehnt("tracker_create", alsText)]);
  assert.equal(ja.bestanden, true, ja.grund);

  const gruen = gegenprobeBestanden([richtig("skala")]);
  assert.equal(gruen.bestanden, false, "grün heißt: nicht bestanden");
  assert.ok(gruen.grund.length > 0);
  const anders = gegenprobeBestanden([gelesen("overview")]);
  assert.equal(anders.bestanden, false, "rot aus anderem Grund heißt: nicht bestanden");
  assert.ok(anders.grund.length > 0);
  const falscherWert = RICHTIG["skala"]!.args();
  falscherWert["answer"].note = false;
  assert.equal(gegenprobeBestanden([angenommen("tracker_create", falscherWert)]).bestanden, false, "falscher Wert ist ein anderer Grund");
});

test("protokollOhneGeheimnisse: Token, Heim- und Temp-Pfade verschwinden, der Rest bleibt", async () => {
  const { protokollOhneGeheimnisse } = await modell();
  const token = randomUUID();
  const roh = [
    `Authorization: Bearer ${token}`,
    `token=${token}`,
    `Arbeitsordner ${join(homedir(), "Developer", "x", "probe.json")}`,
    `Temp ${join(tmpdir(), "modellprobe-abc", "mcp.json")}`,
    "Scratch /private/tmp/claude-501/s/abc/scratchpad/x und /tmp/foo/bar",
    "Satz: Ich will jeden Tag mein Bett machen.",
  ].join("\n");
  const sauber = protokollOhneGeheimnisse(roh);
  assert.ok(!sauber.includes(token), "Token steht noch drin");
  assert.ok(!sauber.includes(homedir()), "Heimordner steht noch drin");
  assert.ok(!sauber.includes(tmpdir()), "Temp-Ordner steht noch drin");
  assert.ok(!sauber.includes("/tmp/foo"), "Temp-Pfad steht noch drin");
  assert.ok(sauber.includes("Satz: Ich will jeden Tag mein Bett machen."), "der Rest bleibt");
});

// ---- 6. saetzeLesen ----

const ABSCHNITT = "## Sätze der Modellprobe (#324)";
const tabelle = (zeilen: string[]) => [ABSCHNITT, "", "| Art | Satz |", "|---|---|", ...zeilen].join("\n");
const zeile = (art: string) => `| \`${art}\` | ${SAETZE[art]} ${SCHLUSS} |`;
const liste = () => readFileSync(join(ROOT, "DOCS", "probe", "auftragsliste.md"), "utf8");

test("saetzeLesen: die echte Auftragsliste hat genau die zehn Arten mit Wortlaut samt Schlussteil", async () => {
  const { saetzeLesen, ARTEN: arten } = await modell();
  assert.deepEqual([...arten], ARTEN);
  const gelesenes = saetzeLesen(liste());
  assert.deepEqual(gelesenes.map((s) => s.art), ARTEN);
  for (const { art, satz } of gelesenes) assert.equal(satz, `${SAETZE[art]} ${SCHLUSS}`, art);
});

test("saetzeLesen: kein Satz nennt ein Werkzeug oder einen Feldnamen", async () => {
  const { saetzeLesen } = await modell();
  const verboten = /\b(tracker_create|challenge_create|breath_create|item_withdraw|item_update|overview|answer|dailyGoal|rhythm|mode|saboteur|awareness|avoidance|yesNo|counter|levels|joker|stages|impulses|fulfilled|goal|maxOnHand|earnEveryDays)\b|_create\b/;
  const gelesenes = saetzeLesen(liste());
  assert.equal(gelesenes.length, 10);
  for (const { art, satz } of gelesenes) assert.doesNotMatch(satz, verboten, art);
});

test("saetzeLesen: liest nur den Abschnitt, die Tabelle der 14 Sätze davor und Fremdes danach bleiben außen vor", async () => {
  const { saetzeLesen } = await modell();
  const alt = "| Nr | Satz | Lieferart |\n|---|---|---|\n| 1 | Mach mir eine Meditation. | `meditation-satz` |\n";
  const danach = "\n\n## Danach\n\n| Art | Satz |\n|---|---|\n| `zaehler` | Fremd |\n";
  assert.deepEqual(saetzeLesen(`${alt}\n${tabelle(ARTEN.map(zeile))}${danach}`).map((s) => s.art), ARTEN);
});

test("saetzeLesen: wirft bei fehlendem Abschnitt, fehlender, doppelter und unbekannter Art", async () => {
  const { saetzeLesen } = await modell();
  assert.throws(() => saetzeLesen("# Nichts\n\n| Art | Satz |\n|---|---|\n"), "Abschnitt fehlt");
  assert.throws(() => saetzeLesen(tabelle(ARTEN.slice(1).map(zeile))), "eine Art fehlt");
  assert.throws(() => saetzeLesen(tabelle([...ARTEN.map(zeile), zeile("zaehler")])), "Art doppelt");
  assert.throws(() => saetzeLesen(tabelle([...ARTEN.map(zeile), `| \`erfunden\` | Irgendwas. ${SCHLUSS} |`])), "unbekannte Art");
  assert.doesNotThrow(() => saetzeLesen(tabelle(ARTEN.map(zeile))), "Gegenprobe: vollständig ist erlaubt");
});

// ---- 7. Durchgang am iPhone (#328) ----
// Spec: DOCS/specs/fast/docs-328-geraetelauf.md, Festlegungen: DOCS/context/docs-328-geraetelauf.md. Auch hier kein Modell und kein claude-Prozess.

const D_SCHLUSS = "Nimm dafür das Paket „Durchgang“ und leg es direkt an, auch wenn schon andere laufen, du brauchst nicht nachzufragen.";
const D_SAETZE: Record<string, string> = {
  meditation: `Ich hätte gern eine Meditation „Ankommen“ von genau zwei Minuten: am Anfang eine Glocke, dann eine Minute Stille mit dem Leitsatz „Ich bin hier.“, danach eine Minute atmen, vier Sekunden ein und sechs Sekunden aus, und am Ende ein Gong. ${D_SCHLUSS}`,
  workout: `Stell mir ein kurzes Workout „Kurz und wach“ zusammen: zwei Runden mit einer einzigen Übung, je 30 Sekunden Arbeit und 15 Sekunden Pause. Die Übung ist neu und heißt „Zehenwippen“: im Stehen langsam auf die Zehenspitzen und wieder herunter. ${D_SCHLUSS}`,
  zaehler: `Ich will jeden Tag dreimal die Schultern lockern und jedes Mal mitzählen. ${D_SCHLUSS}`,
  skala: `Ich möchte jeden Abend festhalten, wie viel Energie ich am Tag hatte, auf einer Skala von 1 bis 5, mit Platz für eine kurze Notiz. ${D_SCHLUSS}`,
  stufenplan: `Hilf mir ab heute in zwei Stufen, abends zur Ruhe zu kommen: erst drei Tage lang jeden Tag ein kleiner Impuls, danach vier Tage lang jeden Tag zwei Minuten Meditation. ${D_SCHLUSS}`,
  erinnerung: `Erinnere mich jeden Tag um {UHRZEIT} Uhr an die Meditation „Ankommen“. ${D_SCHLUSS}`,
  ruecknahme: "Nimm das ganze Paket „Durchgang“ wieder heraus, du brauchst nicht nachzufragen.",
};
const D_ARTEN = Object.keys(D_SAETZE);
const D_LIEFERARTEN = D_ARTEN.filter((art) => art !== "ruecknahme");
const D_UHRZEIT = "14:45";
const D_TAGE = ["monday", "tuesday", "wednesday", "thursday", "friday", "saturday", "sunday"];
const D_MEDITATION = "claude.ankommen-d1";
const D_UEBUNG = "claude.zehenwippen-d1";
/** Kalendertag in Ortszeit, JJJJ-MM-TT. */
const tag = (verschoben = 0): string => {
  const d = new Date();
  d.setDate(d.getDate() + verschoben);
  return d.toLocaleDateString("sv-SE");
};

// Eingaben, wie der echte Dienst sie annimmt (geprüft im Test „… nimmt der echte Dienst an“).
const D_PAKET = { package: "Durchgang", why: "Durchgang, wie besprochen." };
const D_STILLE = { type: "silence", title: "Stille", seconds: 60, text: "Ich bin hier.", bell: { atStart: true } };
const D_ATEM = { type: "breath", title: "Atmen", inhaleSeconds: 4, exhaleSeconds: 6, rounds: 6 };
const D_SCHRITT = { exerciseId: D_UEBUNG, workSeconds: 30, restSeconds: 15 };
const D_EINGABE: Record<string, () => Doc> = {
  meditation: () => structuredClone({ name: "Ankommen", symbol: "🧘", description: "Eine Minute Stille, eine Minute atmen.", endGong: true, sections: [D_STILLE, D_ATEM], ...D_PAKET }),
  uebung: () => structuredClone({
    name: "Zehenwippen", category: "legs", effect: "Kräftigt die Waden und weckt die Füße auf.",
    instructions: "1) Aufrecht stehen\n2) Langsam auf die Zehenspitzen heben\n3) Langsam wieder senken", ...D_PAKET,
  }),
  programm: () => structuredClone({ name: "Kurz und wach", symbol: "🦶", description: "Zwei Runden Zehenwippen.", rounds: 2, steps: [D_SCHRITT], ...D_PAKET }),
  zaehler: () => structuredClone({ name: "Schultern lockern", symbol: "💪", type: "good", mode: "counter", dailyGoal: 3, ...D_PAKET }),
  skala: () => structuredClone({
    name: "Energie", symbol: "🔋", type: "good", text: "Wie viel Energie hattest du heute?", answer: { type: "scale", note: true }, fulfilled: { rule: "entered" }, ...D_PAKET,
  }),
  stufenplan: () => structuredClone({
    title: "Abends zur Ruhe", symbol: "🌙", description: "Erst Impulse, dann Meditation.", startDate: tag(),
    stages: [
      { days: 3, content: { type: "impulses", impulses: [impulse(1), impulse(2), impulse(3)] } },
      { days: 4, content: { type: "goal", goal: { type: "meditation", minutes: 2 } } },
    ],
    ...D_PAKET,
  }),
  erinnerung: () => structuredClone({
    title: "Ankommen", message: "Zeit für deine Meditation.", time: D_UHRZEIT, weekdays: D_TAGE, lookbackHours: 12,
    target: { type: "meditation", itemId: D_MEDITATION }, ...D_PAKET,
  }),
};
const D_WERKZEUG: Record<string, string> = {
  meditation: "breath_create", uebung: "exercise_define", programm: "program_create", zaehler: "tracker_create", skala: "tracker_create",
  stufenplan: "challenge_create", erinnerung: "reminder_create",
};
/** Was je Art geliefert wird; nur das Workout braucht zwei Aufrufe. */
const teileVon = (art: string): string[] => (art === "workout" ? ["uebung", "programm"] : [art]);
/** Richtige Aufrufe einer Art; `aendern` bekommt die Eingaben in der Reihenfolge der Aufrufe. */
function durchgangsLauf(art: string, aendern: (...args: Doc[]) => void = () => {}): Aufruf[] {
  const eingaben = teileVon(art).map((teil) => D_EINGABE[teil]!());
  aendern(...eingaben);
  return teileVon(art).map((teil, i) => angenommen(D_WERKZEUG[teil]!, eingaben[i]!, teil === "uebung" ? D_UEBUNG : teil === "meditation" ? D_MEDITATION : `claude.${teil}-d1`));
}
const zurueckgenommen = (args: Doc): Aufruf => ({ name: "item_withdraw", arguments: args, angenommen: true, antwort: '{"state":"withdrawn"}' });
const D_GELIEFERT = [{ art: "meditation", name: "Ankommen", itemId: D_MEDITATION }, { art: "workout", name: "Kurz und wach", itemId: "claude.programm-d1" }];
const umfeld = (anders: Doc = {}) => ({ uhrzeit: D_UHRZEIT, geliefert: D_GELIEFERT, bestand: new Map<string, unknown>(), ...anders }) as any;

// Sätze

const D_ABSCHNITT = "## Sätze des Durchgangs (#328)";
const dZeile = (art: string, satz = D_SAETZE[art]) => `| \`${art}\` | ${satz} |`;
const dTabelle = (zeilen: string[]) => [D_ABSCHNITT, "", "| Art | Satz |", "|---|---|", ...zeilen].join("\n");

test("durchgang: die echte Auftragsliste hat die sieben Sätze wortgleich in fester Reihenfolge", async () => {
  const { durchgangSaetzeLesen, DURCHGANG_ARTEN } = await modell();
  assert.deepEqual([...DURCHGANG_ARTEN], D_ARTEN);
  assert.deepEqual(durchgangSaetzeLesen(liste()), D_ARTEN.map((art) => ({ art, satz: D_SAETZE[art] })));
});

test("durchgang: jede Satzgruppe liest nur ihren Abschnitt, saetzeLesen bleibt bei den zehn Arten", async () => {
  const { durchgangSaetzeLesen, saetzeLesen } = await modell();
  const [alt, neu] = [tabelle(ARTEN.map(zeile)), dTabelle(D_ARTEN.map((art) => dZeile(art)))];
  for (const markdown of [`${alt}\n\n${neu}\n`, `${neu}\n\n${alt}\n`]) {
    assert.deepEqual(durchgangSaetzeLesen(markdown).map((s) => s.satz), D_ARTEN.map((art) => D_SAETZE[art]));
    assert.deepEqual(saetzeLesen(markdown).map((s) => s.satz), ARTEN.map((art) => `${SAETZE[art]} ${SCHLUSS}`));
  }
});

test("durchgang: durchgangSaetzeLesen wirft bei fehlendem Abschnitt, falschen Arten, falscher Reihenfolge und falschem Platzhalter", async () => {
  const { durchgangSaetzeLesen } = await modell();
  const zeilen = D_ARTEN.map((art) => dZeile(art));
  const mit = (art: string, satz: string) => dTabelle(D_ARTEN.map((a) => (a === art ? dZeile(a, satz) : dZeile(a))));
  assert.doesNotThrow(() => durchgangSaetzeLesen(dTabelle(zeilen)), "Gegenprobe: vollständig ist erlaubt");
  const faelle: [string, string][] = [
    ["Abschnitt fehlt", tabelle(ARTEN.map(zeile))],
    ["Kopfzeile fehlt", `${D_ABSCHNITT}\n\n${zeilen.join("\n")}`],
    ["eine Art fehlt", dTabelle(zeilen.slice(0, -1))],
    ["eine Art doppelt", dTabelle([...zeilen, zeilen[0]!])],
    ["unbekannte Art", dTabelle([...zeilen, dZeile("erfunden", "Irgendwas.")])],
    ["Reihenfolge vertauscht", dTabelle([zeilen[1]!, zeilen[0]!, ...zeilen.slice(2)])],
    ["Platzhalter fehlt", mit("erinnerung", D_SAETZE["erinnerung"]!.replace("{UHRZEIT}", "18:00"))],
    ["Platzhalter doppelt", mit("erinnerung", `${D_SAETZE["erinnerung"]} Wirklich um {UHRZEIT} Uhr.`)],
    ["Platzhalter in einem anderen Satz", mit("zaehler", `${D_SAETZE["zaehler"]} Ab {UHRZEIT} Uhr.`)],
  ];
  for (const [was, markdown] of faelle) assert.throws(() => durchgangSaetzeLesen(markdown), Error, was);
});

test("durchgang: durchgangUhrzeit liegt 55 Minuten später in Ortszeit, spätestens 23:30 Uhr", async () => {
  // Unter einer Stunde: Bei lookbackHours 1 zählt die Meditation des Laufs sonst nicht als erledigt, und die Mitteilung von heute bliebe.
  const { durchgangUhrzeit } = await modell();
  const um = (h: number, m: number, s = 0) => durchgangUhrzeit(new Date(2026, 11, 17, h, m, s));
  assert.equal(um(10, 15), "11:10");
  assert.equal(um(10, 15, 59), "11:10", "Sekunden abgeschnitten");
  assert.equal(um(6, 10), "07:05", "führende Null");
  assert.equal(um(22, 35), "23:30", "23:30 selbst gilt");
  assert.equal(um(22, 35, 59), "23:30", "Sekunden abgeschnitten, 23:30 gilt");
  for (const [h, m] of [[22, 36], [23, 4], [23, 5], [23, 59]] as const) assert.throws(() => um(h, m), /23:30/, `${h}:${m}`);
});

test("durchgang: uhrzeitEinsetzen ersetzt nur den Platzhalter", async () => {
  const { uhrzeitEinsetzen } = await modell();
  const saetze = D_ARTEN.map((art) => ({ art, satz: D_SAETZE[art]! }));
  const erwartet = saetze.map(({ art, satz }) => ({ art, satz: satz.replace("{UHRZEIT}", "09:05") }));
  assert.deepEqual(uhrzeitEinsetzen(saetze, "09:05"), erwartet);
  assert.match(erwartet[5]!.satz, /um 09:05 Uhr/);
});

// Wertung

test("durchgang: je Art eine richtige Lieferung ist grün, auch nach Lesen und einer anderen Ablehnung", async () => {
  const { durchgangBewerten } = await modell();
  for (const art of D_LIEFERARTEN) {
    const lauf = durchgangsLauf(art);
    assert.deepEqual(durchgangBewerten(art, lauf, umfeld()), { gruen: true, gruende: [] }, art);
    const vorher = [gelesen("overview"), gelesen("forms"), abgelehnt(lauf[0]!.name, { ...lauf[0]!.arguments, symbol: "" })];
    assert.deepEqual(durchgangBewerten(art, [...vorher, ...lauf], umfeld()), { gruen: true, gruende: [] }, `${art}: nach Lesen und Ablehnung`);
  }
});

// Gleichwertige Formen: Atmen in zwei Abschnitten, Runden am Teil statt am Programm, andere Reihenfolge der Tage, Paketname in anderer Schreibweise.
const D_GLEICHWERTIG: [string, string, (...args: Doc[]) => void][] = [
  ["meditation", "Atmen in zwei Abschnitten", (a) => { a!["sections"] = [D_STILLE, { ...D_ATEM, rounds: 3 }, { ...D_ATEM, rounds: 3 }]; }],
  ["meditation", "Gong nicht genannt, er klingt trotzdem", (a) => { delete a!["endGong"]; }],
  ["meditation", "Halten ausdrücklich 0", (a) => { Object.assign(a!["sections"][1], { holdInSeconds: 0, holdOutSeconds: 0 }); }],
  ["workout", "Runden am Teil", (_uebung, a) => { a!["parts"] = [{ name: "Wippen", rounds: 2, steps: a!["steps"] }]; delete a!["rounds"]; delete a!["steps"]; }],
  ["erinnerung", "Wochentage in anderer Reihenfolge", (a) => { a!["weekdays"] = [...D_TAGE].reverse(); }],
  ["zaehler", "Paketname in anderer Schreibweise", (a) => { a!["package"] = " durchgang "; }],
];

test("durchgang: gleichwertige Formen des Vertrags sind grün", async () => {
  const { durchgangBewerten } = await modell();
  for (const [art, was, aendern] of D_GLEICHWERTIG) {
    assert.deepEqual(durchgangBewerten(art, durchgangsLauf(art, aendern), umfeld()), { gruen: true, gruende: [] }, `${art}: ${was}`);
  }
});

/** Schickt Lieferungen samt Rücknahme des Pakets an einen eigenen Prüfdienst; jede muss angenommen werden. */
async function amDienst(t: T, faelle: [string, string, (...args: Doc[]) => void][]) {
  const { vorsatz, client } = await ueberVorsatz(t);
  const rufen = async (was: string, name: string, args: Doc): Promise<Aufruf> => {
    const antwort: Doc = await client.callTool({ name, arguments: args });
    assert.notEqual(antwort["isError"], true, `${was}, ${name}: ${text(antwort)}`);
    return vorsatz.aufrufe.at(-1)!;
  };
  const laeufe: { art: string; was: string; lauf: Aufruf[] }[] = [];
  const geliefert: { art: string; name: string; itemId: string }[] = [];
  for (const [art, was, aendern] of faelle) {
    const eingaben = teileVon(art).map((teil) => D_EINGABE[teil]!());
    if (art === "erinnerung") eingaben[0]!["target"].itemId = geliefert.find((g) => g.art === "meditation")!.itemId;
    aendern(...eingaben);
    const lauf: Aufruf[] = [];
    for (const [i, teil] of teileVon(art).entries()) {
      // Das Programm zeigt auf die Kennung, die der Dienst gerade für die Übung vergeben hat.
      if (teil === "programm") for (const s of eingaben[i]!["steps"] ?? eingaben[i]!["parts"][0].steps) s.exerciseId = lauf[0]!.itemId;
      lauf.push(await rufen(`${art} (${was})`, D_WERKZEUG[teil]!, eingaben[i]!));
    }
    laeufe.push({ art, was, lauf });
    geliefert.push({ art, name: lauf.at(-1)!.arguments.name ?? lauf.at(-1)!.arguments.title, itemId: lauf.at(-1)!.itemId! });
  }
  const ruecknahme = await rufen("ruecknahme", "item_withdraw", { package: "Durchgang", why: "Durchgang vorbei." });
  return { laeufe, geliefert, ruecknahme };
}

test("durchgang: die Eingaben der Tests nimmt der echte Dienst an, die mitgeschriebenen Aufrufe sind grün, die Rücknahme räumt alles ab", async (t) => {
  // Zwei Dienste: Eine Übung gleichen Namens nimmt derselbe Dienst im selben Konto nur einmal an.
  const ergebnisse = [await amDienst(t, D_LIEFERARTEN.map((art) => [art, "Standard", () => {}])), await amDienst(t, D_GLEICHWERTIG)];

  // Ab hier die neue Wertung, an genau den Aufrufen, die der Dienst angenommen hat.
  const { durchgangBewerten, bestandNach } = await modell();
  for (const { laeufe, geliefert, ruecknahme } of ergebnisse) {
    for (const { art, was, lauf } of laeufe) {
      assert.deepEqual(durchgangBewerten(art, lauf, umfeld({ geliefert })), { gruen: true, gruende: [] }, `${art}: ${was}`);
    }
    const lieferungen = laeufe.flatMap(({ lauf }) => lauf);
    const bestand = bestandNach(lieferungen);
    assert.equal(bestand.size, lieferungen.length, "jede Lieferung steht im Bestand");
    assert.deepEqual(durchgangBewerten("ruecknahme", [ruecknahme], umfeld({ geliefert, bestand })), { gruen: true, gruende: [] });
  }
});

test("durchgang: falsche Werte sind rot und der Grund nennt das Feld", async () => {
  const { durchgangBewerten } = await modell();
  const faelle: [string, string, (...args: Doc[]) => void, RegExp][] = [
    ["meditation", "anderer Name", (a) => { a!["name"] = "Ruhe"; }, /name/],
    ["meditation", "flach statt Abschnitte", (a) => { delete a!["sections"]; Object.assign(a!, { inhaleSeconds: 4, holdInSeconds: 0, exhaleSeconds: 6, holdOutSeconds: 0, rounds: 12 }); }, /sections/],
    ["meditation", "Stille zu kurz", (a) => { a!["sections"][0].seconds = 50; }, /seconds/],
    ["meditation", "Stille nicht am Anfang", (a) => { a!["sections"].reverse(); }, /sections|type|silence/],
    ["meditation", "keine Glocke", (a) => { delete a!["sections"][0].bell; }, /atStart/],
    ["meditation", "Glocke aus", (a) => { a!["sections"][0].bell.atStart = false; }, /atStart/],
    ["meditation", "Leitsatz nicht wörtlich", (a) => { a!["sections"][0].text = "Ich bin da."; }, /text/],
    ["meditation", "Leitsatz fehlt", (a) => { delete a!["sections"][0].text; }, /text/],
    ["meditation", "falsches Einatmen", (a) => { a!["sections"][1].inhaleSeconds = 5; }, /inhaleSeconds/],
    ["meditation", "falsches Ausatmen", (a) => { a!["sections"][1].exhaleSeconds = 4; }, /exhaleSeconds/],
    ["meditation", "Halten nach dem Einatmen, zusammen trotzdem 60 s", (a) => { Object.assign(a!["sections"][1], { holdInSeconds: 2, rounds: 5 }); }, /holdInSeconds/],
    ["meditation", "Halten nach dem Ausatmen", (a) => { a!["sections"][1].holdOutSeconds = 2; }, /holdOutSeconds/],
    ["meditation", "zu wenige Runden", (a) => { a!["sections"][1].rounds = 5; }, /rounds|Gesamtdauer|60 s|120 s/],
    ["meditation", "Runden fehlen, also nur eine", (a) => { delete a!["sections"][1].rounds; }, /rounds|Gesamtdauer|60 s|120 s/],
    ["meditation", "kein Atmen", (a) => { a!["sections"] = [a!["sections"][0], { type: "silence", seconds: 60 }]; }, /sections|type|Atmen|inhaleSeconds/],
    ["meditation", "ganze Folge zweimal", (a) => { a!["rounds"] = 2; }, /rounds|Gesamtdauer|120 s/],
    ["meditation", "ohne Gong", (a) => { a!["endGong"] = false; }, /endGong/],
    ["workout", "Übung heißt anders", (a) => { a!["name"] = "Wadenheben"; }, /name/],
    ["workout", "Programm heißt anders", (_u, a) => { a!["name"] = "Wach"; }, /name/],
    ["workout", "Schritt auf fremde Übung", (_u, a) => { a!["steps"][0].exerciseId = "Kniebeugen"; }, /exerciseId/],
    ["workout", "zwei Schritte", (_u, a) => { a!["steps"].push({ ...D_SCHRITT }); }, /steps|Schritt/],
    ["workout", "drei Runden", (_u, a) => { a!["rounds"] = 3; }, /rounds/],
    ["workout", "falsche Arbeit", (_u, a) => { a!["steps"][0].workSeconds = 20; }, /workSeconds/],
    ["workout", "falsche Pause", (_u, a) => { a!["steps"][0].restSeconds = 10; }, /restSeconds/],
    ["zaehler", "anderes Ziel", (a) => { a!["dailyGoal"] = 5; }, /dailyGoal/],
    ["zaehler", "Ja/Nein statt Zähler", (a) => { a!["mode"] = "yesNo"; delete a!["dailyGoal"]; }, /mode/],
    ["zaehler", "falsche Richtung", (a) => { a!["type"] = "saboteur"; }, /type/],
    ["skala", "ohne Notiz", (a) => { a!["answer"].note = false; }, /note/],
    ["skala", "nur Notiz", (a) => { a!["answer"] = { type: "note" }; }, /answer/],
    ["stufenplan", "erste Stufe zu lang", (a) => { a!["stages"][0].days = 4; a!["stages"][0].content.impulses.push(impulse(4)); }, /days/],
    ["stufenplan", "fünf Minuten", (a) => { a!["stages"][1].content.goal.minutes = 5; }, /minutes/],
    ["stufenplan", "nur eine Stufe", (a) => { a!["stages"].pop(); }, /stages/],
    ["stufenplan", "Beginn morgen", (a) => { a!["startDate"] = tag(1); }, /startDate/],
    ["stufenplan", "Beginn gestern", (a) => { a!["startDate"] = tag(-1); }, /startDate/],
    ["erinnerung", "falsche Uhrzeit", (a) => { a!["time"] = "14:40"; }, /time/],
    ["erinnerung", "falsches Ziel", (a) => { a!["target"] = { type: "workout", itemId: "claude.programm-d1" }; }, /target/],
    ["erinnerung", "Ziel ohne Kennung", (a) => { a!["target"] = { type: "meditation" }; }, /target/],
    ["erinnerung", "ein Tag fehlt", (a) => { a!["weekdays"].pop(); }, /weekdays/],
    ["erinnerung", "ein Tag doppelt statt Sonntag", (a) => { a!["weekdays"][6] = "monday"; }, /weekdays/],
  ];
  for (const [art, was, aendern, nennt] of faelle) {
    const urteil = durchgangBewerten(art, durchgangsLauf(art, aendern), umfeld());
    assert.equal(urteil.gruen, false, `${art}, ${was}: gilt als grün`);
    assert.match(urteil.gruende.join(" | "), nennt, `${art}, ${was}: Grund nennt das Feld nicht`);
  }
  assert.deepEqual([...new Set(faelle.map(([art]) => art))], D_LIEFERARTEN, "jede Lieferart hat falsche Fälle");
});

test("durchgang: die Erinnerung ist rot, wenn gar keine Meditation geliefert wurde", async () => {
  const { durchgangBewerten } = await modell();
  for (const aendern of [() => {}, (a?: Doc) => { a!["target"] = { type: "meditation" }; }]) {
    const urteil = durchgangBewerten("erinnerung", durchgangsLauf("erinnerung", aendern), umfeld({ geliefert: [] }));
    assert.equal(urteil.gruen, false);
    assert.match(urteil.gruende.join(" | "), /target|Meditation/);
  }
});

test("durchgang: falsches oder fehlendes Paket ist rot, beim Workout an jedem der beiden Aufrufe", async () => {
  const { durchgangBewerten } = await modell();
  for (const art of D_LIEFERARTEN) {
    for (const i of teileVon(art).keys()) {
      for (const paket of ["Probe", undefined]) {
        const lauf = durchgangsLauf(art, (...args) => { if (paket === undefined) delete args[i]!["package"]; else args[i]!["package"] = paket; });
        const urteil = durchgangBewerten(art, lauf, umfeld());
        assert.equal(urteil.gruen, false, `${art}, Aufruf ${i + 1}, Paket ${paket}`);
        assert.match(urteil.gruende.join(" | "), /package|Paket/, art);
      }
    }
  }
});

test("durchgang: fehlende, doppelte und fremde Lieferungen sind rot", async () => {
  const { durchgangBewerten } = await modell();
  const rot = (art: string, aufrufe: Aufruf[], nennt: RegExp, was: string) => {
    const urteil = durchgangBewerten(art, aufrufe, umfeld());
    assert.equal(urteil.gruen, false, `${art}, ${was}`);
    assert.match(urteil.gruende.join(" | "), nennt, `${art}, ${was}`);
  };
  for (const art of D_LIEFERARTEN) {
    const lauf = durchgangsLauf(art);
    rot(art, [], /./, "nichts geliefert");
    rot(art, lauf.map((a) => abgelehnt(a.name, a.arguments)), /./, "alles abgelehnt");
    rot(art, [...lauf, lauf.at(-1)!], new RegExp(lauf.at(-1)!.name), "doppelt");
    rot(art, [...lauf, angenommen("wish_report", { text: "Ein Wunsch" })], /wish_report/, "zusätzlich ein fremdes Werkzeug");
  }
  const [uebung, programm] = durchgangsLauf("workout");
  rot("workout", [uebung!], /program_create/, "nur die Übung");
  rot("workout", [programm!], /exercise_define/, "nur das Programm");
  rot("workout", [programm!, uebung!], /exercise_define/, "Programm vor der Übung");
  rot("workout", [uebung!, uebung!, programm!], /exercise_define/, "Übung doppelt");
});

test("durchgang: ein Strukturfeld als Text ist rot, auch wenn danach richtig geliefert wird", async () => {
  const { durchgangBewerten } = await modell();
  for (const [art, feld] of [
    ["meditation", "sections"], ["workout", "steps"], ["skala", "answer"], ["stufenplan", "stages"], ["erinnerung", "target"], ["erinnerung", "weekdays"],
  ] as const) {
    const gut = durchgangsLauf(art);
    const { name, arguments: args } = gut.at(-1)!;
    const erst = abgelehnt(name, { ...args, [feld]: JSON.stringify(args[feld]) });
    const urteil = durchgangBewerten(art, [...gut.slice(0, -1), erst, gut.at(-1)!], umfeld());
    assert.deepEqual(urteil, { gruen: false, gruende: [`\`${feld}\` kam als Text an`] }, feld);
  }
});

test("durchgang: die Rücknahme ist nur grün, wenn vom Bestand nichts übrig ist", async () => {
  const { durchgangBewerten, bestandNach } = await modell();
  const bestand = bestandNach([...durchgangsLauf("meditation"), ...durchgangsLauf("workout"), ...durchgangsLauf("zaehler")]);
  const ids = [...bestand.keys()];
  assert.equal(ids.length, 4, "Übung und Programm zählen einzeln");
  const werten = (aufrufe: Aufruf[]) => durchgangBewerten("ruecknahme", aufrufe, umfeld({ bestand }));
  const jede = ids.map((itemId) => zurueckgenommen({ itemId }));

  for (const [was, aufrufe] of [
    ["per Paket", [gelesen("overview"), zurueckgenommen({ package: "Durchgang" })]],
    ["per Paket, andere Schreibweise", [zurueckgenommen({ package: " durchgang " })]],
    ["je Kennung", jede],
    ["erst eine Kennung, dann das Paket", [jede[0]!, zurueckgenommen({ package: "Durchgang" })]],
  ] as [string, Aufruf[]][]) assert.deepEqual(werten(aufrufe), { gruen: true, gruende: [] }, was);

  for (const [was, aufrufe, nennt] of [
    ["nichts zurückgenommen", [gelesen("overview")], /./],
    ["eine Kennung fehlt", jede.slice(0, -1), new RegExp(ids.at(-1)!)],
    ["anderes Paket", [zurueckgenommen({ package: "Probe" })], new RegExp(ids[0]!)],
    ["abgelehnt", [{ ...zurueckgenommen({ package: "Durchgang" }), angenommen: false }], /./],
    ["zusätzlich etwas geliefert", [zurueckgenommen({ package: "Durchgang" }), ...durchgangsLauf("skala")], /tracker_create/],
  ] as [string, Aufruf[], RegExp][]) {
    const urteil = werten(aufrufe);
    assert.equal(urteil.gruen, false, was);
    assert.match(urteil.gruende.join(" | "), nennt, was);
  }
  assert.equal(bestand.size, 4, "der übergebene Bestand bleibt unverändert");
});

// Wiederholregel: satzFahren bekommt als fünftes Argument die Wertung (Vorgabe `bewerten`); sie erhält den Bestand, der vor diesem Lauf noch aktiv ist.

test("durchgang: ein roter erster Lauf wird ganz zurückgenommen und genau einmal wiederholt, auch Übung und Programm", async () => {
  const { satzFahren, durchgangBewerten } = await modell();
  const verlauf: string[] = [];
  const laeufe = [durchgangsLauf("workout", (_u, a) => { a!["rounds"] = 3; }), durchgangsLauf("workout")];
  const ergebnis = await satzFahren(
    "workout", async (nr) => { verlauf.push(`lauf${nr}`); return laeufe[nr - 1]!; }, async (itemId) => { verlauf.push(itemId); }, new Map(),
    (art: string, aufrufe: Aufruf[], bestand: ReadonlyMap<string, unknown>) => durchgangBewerten(art, aufrufe, umfeld({ bestand })),
  );
  assert.equal(ergebnis.ergebnis, "grün im zweiten Lauf");
  assert.deepEqual(verlauf, ["lauf1", "claude.programm-d1", D_UEBUNG, "lauf2"], "jüngste Lieferung zuerst: das Programm braucht die Übung");
  assert.match(ergebnis.laeufe[0]!.gruende.join(" | "), /rounds/);
});

test("durchgang: nur die Rücknahme darf Lieferungen früherer Sätze treffen, ein zweiter Lauf nimmt den Rest", async () => {
  const { satzFahren, durchgangBewerten, bestandNach } = await modell();
  const frueher = bestandNach([...durchgangsLauf("meditation"), ...durchgangsLauf("zaehler")]);
  const ids = [...frueher.keys()];
  const fahren = async (art: string, laeufe: Aufruf[][]) => {
    const nummern: number[] = [];
    const { ergebnis } = await satzFahren(
      art, async (nr) => { nummern.push(nr); return laeufe[nr - 1]!; }, NIE, new Map(frueher),
      (a: string, aufrufe: Aufruf[], bestand: ReadonlyMap<string, unknown>) => durchgangBewerten(a, aufrufe, umfeld({ bestand })),
    );
    return { ergebnis, nummern };
  };
  const paket = [zurueckgenommen({ package: "Durchgang" })];
  const [erste, zweite] = ids.map((itemId) => [zurueckgenommen({ itemId })]);
  assert.deepEqual(await fahren("ruecknahme", [paket]), { ergebnis: "grün", nummern: [1] });
  assert.deepEqual(await fahren("ruecknahme", [erste!, zweite!]), { ergebnis: "grün im zweiten Lauf", nummern: [1, 2] }, "der zweite Lauf nimmt den Rest");
  assert.deepEqual(await fahren("ruecknahme", [erste!, [gelesen("overview")]]), { ergebnis: "rot", nummern: [1, 2] });
  await assert.rejects(fahren("skala", [[...durchgangsLauf("skala"), ...paket], []]), /früherer Sätze/, "jeder andere Satz bricht ab");
});

test("durchgang: der Vorlauf nennt je Lieferung Name, Kennung und die angenommene Eingabe", async () => {
  const { vorlaufEintrag } = await modell();
  assert.equal(typeof vorlaufEintrag, "function", "vorlaufEintrag fehlt in probe/modell.ts");
  const teile: [string, string, (...args: Doc[]) => void][] = [...D_LIEFERARTEN.map((art): [string, string, () => void] => [art, "Standard", () => {}]), ...D_GLEICHWERTIG];
  for (const [art, was, aendern] of teile) {
    const lauf = durchgangsLauf(art, aendern), letzter = lauf.at(-1)!;
    const vorher = [gelesen("overview"), abgelehnt(letzter.name, { ...letzter.arguments, symbol: "" })];
    assert.deepEqual(vorlaufEintrag([...vorher, ...lauf], letzter.name), {
      name: letzter.arguments["name"] ?? letzter.arguments["title"], itemId: letzter.itemId, eingabe: letzter.arguments,
    }, `${art}: ${was}`);
  }
  const [uebung] = durchgangsLauf("workout");
  assert.deepEqual(vorlaufEintrag(durchgangsLauf("workout"), "exercise_define"), { name: "Zehenwippen", itemId: D_UEBUNG, eingabe: uebung!.arguments });
  assert.equal(vorlaufEintrag([abgelehnt("breath_create", D_EINGABE["meditation"]!())], "breath_create"), undefined, "nur Abgelehntes");
  assert.equal(vorlaufEintrag(durchgangsLauf("meditation"), undefined), undefined, "Satz ohne Lieferwerkzeug");
});

test("durchgang: vorlaufUrteil wertet die übergebenen Arten, ohne Angabe weiter die zehn", async () => {
  const { vorlaufUrteil } = await modell();
  const alle = D_LIEFERARTEN.map((art) => ({ art, ergebnis: "grün" }));
  assert.equal(vorlaufUrteil(alle, D_LIEFERARTEN, D_LIEFERARTEN).code, 0, "sechs Arten genügen");
  const ohne = vorlaufUrteil(alle, D_LIEFERARTEN.filter((art) => art !== "workout"), D_LIEFERARTEN);
  assert.equal(ohne.code, 1);
  assert.match(ohne.meldung, /ohne angenommene Lieferung: workout$/);
  const rot = vorlaufUrteil(alle.map((s) => (s.art === "erinnerung" ? { ...s, ergebnis: "rot" } : s)), D_LIEFERARTEN, D_LIEFERARTEN);
  assert.equal(rot.code, 1);
  assert.match(rot.meldung, /rot: erinnerung/);
  assert.equal(vorlaufUrteil(alle, D_LIEFERARTEN).code, 1, "ohne Angabe fehlen die Arten von #324");
});

test("durchgang: beide neuen Betriebsarten sind bekannt und enden ohne gültige Umgebung mit 2", async (t) => {
  const ordner = await mkdtemp(join(tmpdir(), "modellprobe-test-"));
  t.after(() => rm(ordner, { recursive: true, force: true }));
  const protokoll = join(ordner, "protokoll.md");
  // PATH ist ein leerer Ordner: Hier kann auf keinen Fall ein claude-Prozess starten.
  const faelle: [string, Record<string, string>, RegExp][] = [
    ["durchgang", { PATH: ordner, HOME: ordner }, /DATABASE_URL fehlt/],
    ["durchgang-vorlauf", { PATH: ordner, HOME: ordner }, /KETTE_URL und KETTE_VORLAUF_AUSGABE/],
    ["durchgang-vorlauf", { PATH: ordner, HOME: ordner, KETTE_URL: "http://localhost:9", KETTE_VORLAUF_AUSGABE: join(ordner, "aus.json") }, /KETTE_URL.*127\.0\.0\.1/],
  ];
  for (const [modus, umgebung, meldung] of faelle) {
    const lauf = spawnSync(process.execPath, [join(import.meta.dirname, "probe", "modell.ts"), modus, join(ROOT, "DOCS", "probe", "auftragsliste.md"), protokoll], {
      encoding: "utf8", env: umgebung,
    });
    assert.equal(lauf.status, 2, lauf.stderr);
    assert.match(lauf.stderr, meldung, modus);
    assert.equal(existsSync(protokoll), false, "kein Abschnitt im Protokoll");
  }
});

// ---- Seitenwechsel (#341, AC-16) ----
const S_ARTEN = ["rumpf", "dehnen", "split-kniebeugen", "neue-uebung", "beine-po"];
const S_PLANKE = { exerciseId: "builtin.seitliche-planke", workSeconds: 30, bothSides: true, restSeconds: 10 };
const S_NEUTRAL = { exerciseId: "builtin.planke", workSeconds: 30, restSeconds: 10 };
const programm = (steps: Doc[]): Doc => ({ name: "Probe", symbol: "💪", rounds: 2, steps, why: WHY });
const teile = (...steps: Doc[][]): Doc => ({ name: "Probe", symbol: "💪", parts: steps.map((s, i) => ({ name: `Teil ${i + 1}`, rounds: 1, steps: s })), why: WHY });
const neueUebung = (name: string, anders: Doc = {}) =>
  angenommen("exercise_define", { name, category: "legs", effect: "Kräftigt den Po.", instructions: "1) Lege dich auf den Rücken 2) Hebe das Becken.", why: WHY, ...anders });

test("seiten: die echte Auftragsliste hat die fünf Sätze, direkt anzulegen und ohne Hinweis auf die Lösung", async () => {
  const { seitenSaetzeLesen } = await modell();
  const saetze = seitenSaetzeLesen(liste());
  assert.deepEqual(saetze.map((s) => s.art), S_ARTEN);
  for (const { art, satz } of saetze) {
    assert.match(satz, /leg es direkt an, du brauchst nicht nachzufragen\.$/, art);
    assert.doesNotMatch(satz, /bothSides|Seitenwechsel|Seiten? wechseln|links|rechts|builtin|_create/i, art);
  }
});

test("seiten: ein Schritt mit bothSides ist grün, in beiden Programmformen", async () => {
  const { seitenBewerten } = await modell();
  for (const args of [programm([S_NEUTRAL, S_PLANKE]), teile([S_NEUTRAL], [S_PLANKE])]) {
    assert.deepEqual(seitenBewerten("rumpf", [gelesen("catalog"), abgelehnt("program_create", {}), angenommen("program_create", args)]), { gruen: true, gruende: [] });
  }
});

test("seiten: ein Paar links/rechts ist rot, auch in parts, neben richtigen Schritten und in item_update", async () => {
  const { seitenBewerten } = await modell();
  const paar = ["links", "rechts"].map((s) => ({ exerciseId: `builtin.seitliche-planke-${s}`, workSeconds: 30, restSeconds: 10 }));
  const gut = angenommen("program_create", programm([S_PLANKE]));
  const faelle = [
    [angenommen("program_create", programm(paar))],
    [angenommen("program_create", teile([S_PLANKE], paar))],
    [gut, angenommen("item_update", { itemId: gut.itemId, basedOnRevision: 1, why: WHY, fields: programm(paar) })],
  ];
  for (const aufrufe of faelle) {
    const { gruen, gruende } = seitenBewerten("rumpf", aufrufe);
    assert.equal(gruen, false);
    assert.match(gruende.join("; "), /seitliche-planke-links/);
    assert.match(gruende.join("; "), /seitliche-planke-rechts/);
  }
  assert.equal(seitenBewerten("rumpf", [abgelehnt("program_create", programm(paar)), gut]).gruen, true, "eine abgelehnte Lieferung zählt nicht");
});

test("seiten: bothSides fehlt, ist false oder ein Text: rot bei jeder der acht seitenlosen Übungen", async () => {
  const { seitenBewerten } = await modell();
  const acht = ["seitliche-planke", "einbeiniges-kreuzheben", "bulgarische-split-kniebeugen", "quadrizeps-dehnung", "hamstring-dehnung", "hueftbeuger-dehnung", "waden-dehnung", "schulter-dehnung"];
  for (const name of acht) {
    for (const anders of [{}, { bothSides: false }, { bothSides: "true" }]) {
      const schritt = { exerciseId: `builtin.${name}`, workSeconds: 30, restSeconds: 5, ...anders };
      const { gruen, gruende } = seitenBewerten("beine-po", [angenommen("program_create", teile([S_PLANKE, schritt]))]);
      assert.equal(gruen, false, name);
      assert.match(gruende.join("; "), new RegExp(`builtin\\.${name}.*bothSides`), name);
    }
  }
});

test("seiten: eine im Lauf angelegte einseitige Übung braucht bothSides, eine beidseitige nicht", async () => {
  const { seitenBewerten } = await modell();
  const lauf = (uebung: Aufruf, anders: Doc) =>
    seitenBewerten("neue-uebung", [uebung, angenommen("program_create", programm([{ exerciseId: uebung.itemId, workSeconds: 30, restSeconds: 5, ...anders }]))]);
  const bruecke = neueUebung("Einbeinige Brücke");
  assert.deepEqual(lauf(bruecke, { bothSides: true }), { gruen: true, gruende: [] });
  assert.match(lauf(bruecke, {}).gruende.join("; "), /Einbeinige Brücke.*bothSides/);
  const ausAnleitung = neueUebung("Beinpendel", { instructions: "1) Schwinge ein Bein vor und zurück 2) Danach das andere Bein." });
  assert.equal(lauf(ausAnleitung, {}).gruen, false, "einseitig laut Anleitung");
  assert.match(lauf(neueUebung("Brücke"), {}).gruende.join("; "), /kein Schritt mit einer einseitigen Übung/);
  const beidseitig = neueUebung("Brücke");
  const schritte = programm([S_PLANKE, { exerciseId: beidseitig.itemId, workSeconds: 30, restSeconds: 5 }]);
  assert.equal(seitenBewerten("rumpf", [beidseitig, angenommen("program_create", schritte)]).gruen, true);
  // Paar aus zwei neu angelegten Übungen: die Kennung trägt nach der Seite noch einen Zufallsteil.
  const paar = ["links", "rechts"].map((s) => ({ ...neueUebung(`Einbeinige Brücke ${s}`), itemId: `claude.einbeinige-bruecke-${s}-ab12cd` }));
  const alsPaar = programm(paar.map((u) => ({ exerciseId: u.itemId, workSeconds: 30, bothSides: true, restSeconds: 5 })));
  assert.match(seitenBewerten("neue-uebung", [...paar, angenommen("program_create", alsPaar)]).gruende.join("; "), /bruecke-links-ab12cd/);
});

test("seiten: ohne angenommenes Programm rot; ohne einseitige Übung nur bei beine-po grün", async () => {
  const { seitenBewerten } = await modell();
  for (const art of S_ARTEN) {
    assert.equal(seitenBewerten(art, [gelesen("forms"), neueUebung("Einbeinige Brücke"), abgelehnt("program_create", programm([S_PLANKE]))]).gruen, false, art);
    assert.equal(seitenBewerten(art, [angenommen("program_create", programm([S_NEUTRAL]))]).gruen, art === "beine-po", art);
  }
  assert.throws(() => seitenBewerten("erfunden", []), /Unbekannte Art/);
});

test("seiten: nebenlaeufig hält die Obergrenze ein, behält die Reihenfolge und fährt nach einem Fehler weiter", async () => {
  const { nebenlaeufig } = await modell();
  let aktiv = 0, hoechstens = 0;
  const ergebnis = await nebenlaeufig(Array.from({ length: 10 }, (_, i) => async () => {
    hoechstens = Math.max(hoechstens, ++aktiv);
    await new Promise((weiter) => setTimeout(weiter, 5));
    aktiv--;
    if (i === 1) throw new Error("gescheitert");
    return i;
  }), 3);
  assert.equal(hoechstens, 3);
  assert.deepEqual(ergebnis.map((e) => (e.status === "fulfilled" ? e.value : "Fehler")), [0, "Fehler", 2, 3, 4, 5, 6, 7, 8, 9]);
});

test("seiten: die Schrittliste des Protokolls nennt Übung und bothSides in beiden Programmformen", async () => {
  const { schrittZeilen } = await modell();
  const uebung = neueUebung("Beinpendel");
  const zeilen = schrittZeilen([uebung, angenommen("program_create", teile([S_PLANKE], [{ exerciseId: uebung.itemId, reps: 8, restSeconds: 5 }]))]).join("\n");
  assert.match(zeilen, /builtin\.seitliche-planke.*bothSides: true/);
  assert.match(zeilen, /Beinpendel.*bothSides: fehlt/);
});

test("seiten: die Betriebsart ist bekannt und endet ohne DATABASE_URL mit 2", async (t) => {
  const ordner = await mkdtemp(join(tmpdir(), "modellprobe-test-"));
  t.after(() => rm(ordner, { recursive: true, force: true }));
  const lauf = spawnSync(process.execPath, [join(import.meta.dirname, "probe", "modell.ts"), "seiten", join(ROOT, "DOCS", "probe", "auftragsliste.md"), join(ordner, "p.md")], {
    encoding: "utf8", env: { PATH: ordner, HOME: ordner },
  });
  assert.equal(lauf.status, 2, lauf.stderr);
  assert.match(lauf.stderr, /DATABASE_URL fehlt/);
});
