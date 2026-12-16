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
