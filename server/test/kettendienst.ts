// Prüfdienst der Kettenprobe (S13 Schnitt 1, #259): der echte Dienst aus main.ts mit Apple-Attrappe und Zusatzrouten unter /test/.
// Nur Prüfwerkzeug: liegt unter test/ und kommt nie ins Image. Hört nur auf 127.0.0.1; nichts hier spricht mit Apple oder dem Betrieb.
// Schnittstelle: DOCS/context/s13-kettenprobe-230.md, „Schnittstelle des Prüfdienstes“. Aufruf: scripts/test-local.sh node test/kettendienst.ts
import { generateKeyPairSync, randomBytes, randomUUID, sign } from "node:crypto";
import http, { type IncomingMessage, type ServerResponse } from "node:http";
import type { AddressInfo } from "node:net";
import { join } from "node:path";
import { Client, StreamableHTTPClientTransport } from "@modelcontextprotocol/client";
import { type AuthInfo, OAuthError, OAuthErrorCode, type OAuthTokenVerifier } from "@modelcontextprotocol/server";
import type pg from "pg";
import type { AppleConfig } from "../src/apple.ts";
import { type Route, type Running, start } from "../src/main.ts";
import { resourceFor } from "../src/oauth-resource.ts";

type Doc = Record<string, any>;

const CLIENT_ID = "henemm.Meditationstimer-iOS";
const ACCOUNTS = 200;
const APPLE = "https://appleid.apple.com";
// Feste Adresse der Ressource /mcp: der Port steht erst nach dem Start fest und spielt für das Prüf-Token keine Rolle.
const PUBLIC_URL = "http://127.0.0.1";
const HOUR = 3600;

export type AppleAttrappe = {
  config: AppleConfig;
  fetch: typeof fetch;
  /** Was Apples Anmeldefenster liefern würde. Der Code gehört zu diesem Konto und gilt einmal; nonce ist der SHA-256 in Hex. */
  issue: (konto: string, nonce: string) => { identityToken: string; code: string };
};

const segment = (value: unknown) => Buffer.from(JSON.stringify(value)).toString("base64url");

/** Beantwortet genau Schlüsselabruf und Code-Einlösung; jede andere Adresse ist ein Fehler, nie ein Durchgriff ins Netz. */
export function createAppleAttrappe(options: { now?: () => number } = {}): AppleAttrappe {
  const now = options.now ?? Date.now;
  const rsa = generateKeyPairSync("rsa", { modulusLength: 2048 });
  const kid = randomUUID();
  const jwks = { keys: [{ ...rsa.publicKey.export({ format: "jwk" }), kid, alg: "RS256", use: "sig" }] };
  const codes = new Map<string, string>();

  const token = (sub: string, claims: Doc = {}): string => {
    const iat = Math.floor(now() / 1000);
    const data = `${segment({ alg: "RS256", kid })}.${segment({ iss: APPLE, aud: CLIENT_ID, sub, iat, exp: iat + HOUR, ...claims })}`;
    return `${data}.${sign("sha256", Buffer.from(data), rsa.privateKey).toString("base64url")}`;
  };
  const redeem = (form: URLSearchParams): Response => {
    const code = form.get("code") ?? "";
    const konto = codes.get(code);
    codes.delete(code);
    if (konto === undefined || form.get("grant_type") !== "authorization_code" || form.get("client_id") !== CLIENT_ID) {
      return Response.json({ error: "invalid_grant" }, { status: 400 });
    }
    return Response.json({ refresh_token: randomUUID(), id_token: token(konto) });
  };

  return {
    config: {
      teamId: "PRUEFTEAM1", keyId: "PRUEFKEY01", clientIds: [CLIENT_ID],
      privateKey: generateKeyPairSync("ec", { namedCurve: "P-256" }).privateKey, tokenKey: randomBytes(32),
    },
    fetch: async (url, init) => {
      const address = String(url);
      if (address === `${APPLE}/auth/keys`) return Response.json(jwks);
      if (address === `${APPLE}/auth/token` && init?.method === "POST") return redeem(new URLSearchParams(String(init.body)));
      throw new Error(`Apple-Attrappe: unbekannte Adresse ${address}`);
    },
    issue: (konto, nonce) => {
      const code = randomUUID();
      codes.set(code, konto);
      return { identityToken: token(konto, { nonce }), code };
    },
  };
}

/** Prüf-Token für /mcp: je Konto-ID eines, nur in diesem Prozess gültig. */
function createTokens(): { issue: (account: string) => string; verifier: OAuthTokenVerifier } {
  const accounts = new Map<string, string>();
  return {
    issue: (account) => {
      const token = randomUUID();
      accounts.set(token, account);
      return token;
    },
    verifier: {
      verifyAccessToken: async (token): Promise<AuthInfo> => {
        const account = accounts.get(token);
        if (account === undefined) throw new OAuthError(OAuthErrorCode.InvalidToken, "invalid token");
        const expiresAt = Math.floor(Date.now() / 1000) + HOUR;
        return { token, clientId: "kettenprobe", scopes: [], expiresAt, resource: resourceFor(PUBLIC_URL), extra: { account } };
      },
    },
  };
}

/** Ein Werkzeugaufruf, wie Claude ihn macht: echter MCP-Client über HTTP an /mcp. */
async function callTool(base: string, token: string, name: string, args: Doc): Promise<Doc> {
  const client = new Client({ name: "kettenprobe", version: "1" });
  await client.connect(new StreamableHTTPClientTransport(new URL("/mcp", base), { requestInit: { headers: { authorization: `Bearer ${token}` } } }));
  try {
    const result: Doc = await client.callTool({ name, arguments: args });
    const text: string = result.content.map((part: Doc) => part.text).join("");
    let data: unknown = null;
    try { data = JSON.parse(text); } catch { /* Ablehnungen sind Text */ }
    return { isError: result.isError === true, text, data };
  } finally {
    await client.close();
  }
}

// --- Gegenprobe (#262, N3): Mit KETTE_GEGENPROBE=1 verändert der Prüfdienst jeden Aufruf eines schreibenden Werkzeugs, bevor er den Dienst
// erreicht. Eine Probe, die den gelieferten Inhalt wirklich prüft, muss dann rot sein. Namen, Kennungen und feste Werte bleiben, damit die
// Probe den Inhalt findet; jeder Wert bleibt in den Grenzen des Lieferformats und wird eher kleiner, damit keine Gesamtdauer reißt.
const READ_TOOLS = new Set(["overview", "catalog", "show", "forms", "delivery_status", "history"]);
const TEXTS = new Set(["description", "hint", "text", "message", "effect", "instructions", "notes", "why", "context"]);
const NUMBERS = new Set([
  "inhaleSeconds", "holdInSeconds", "exhaleSeconds", "holdOutSeconds", "workSeconds", "restSeconds", "rounds", "reps", "minutes", "everyMinutes",
  "times", "dailyGoal",
]);

/** Ein Wert; `parent` ist das Feld, in dem sein Objekt steht (bei Listen das Feld der Liste). */
function falsifyValue(key: string, value: unknown, parent: string): unknown {
  if (typeof value === "object" && value !== null) return falsifyNode(value, key);
  if (typeof value === "string") {
    const [hour, minute] = value.split(":");
    if (key === "time" && minute !== undefined) return `${String((Number(hour) + 12) % 24).padStart(2, "0")}:${minute}`;
    if (key === "symbol") return value === "🧩" ? "🎲" : "🧩";
    // `effect` einer Stufe ist ein fester Wert, `title` nur am Abschnitt ein Text (an Erinnerung und Stufenplan der Name).
    if ((TEXTS.has(key) && parent !== "levels") || (key === "title" && parent === "sections")) return "Falscher Text";
  }
  if (typeof value === "number") {
    if (key === "seconds") return value > 60 ? value - 60 : value > 1 ? Math.floor(value / 2) : value + 1;
    if (NUMBERS.has(key)) return value > 1 ? value - 1 : value + 1;
  }
  return value;
}
function falsifyNode(node: object, parent: string): unknown {
  if (Array.isArray(node)) return node.map((part) => falsifyValue(parent, part, parent));
  return Object.fromEntries(Object.entries(node).map(([key, value]) => [key, falsifyValue(key, value, parent)]));
}

/** Die verfälschte Eingabe eines Werkzeugaufrufs; Lesewerkzeuge bleiben unverändert. */
export const verfaelscht = (name: string, args: Doc): Doc => (READ_TOOLS.has(name) ? args : (falsifyNode(args, "") as Doc));

// --- Gegenprobe Rückweg (#302, AC-11): Mit KETTE_GEGENPROBE=rueckweg verfälscht der Vorsatz den Body jeder Abschrift der App
// (POST /app/transcript): Tage, Werte, Notizen, Antworten, Ziele, completed, Sitzungen. generatedAt, Kennungen und Namen bleiben,
// Schreibwerkzeuge laufen echt. Die Werte bleiben möglichst in den Regeln des Dienstes, damit er die Abschrift annimmt.
const anders = (n: number) => (n > 1 ? n - 1 : n + 1);
const tagFrueher = (date: string) => new Date(Date.parse(`${date}T00:00:00Z`) - 86_400_000).toISOString().slice(0, 10);
const stundeFrueher = (at: string) => new Date(Date.parse(at) - 3_600_000).toISOString().replace(/\.\d{3}Z$/, "Z");
const FALSCH = "Falscher Text";

function verfaelschteGewohnheit(t: Doc): void {
  if (typeof t.dailyGoal === "number") t.dailyGoal = anders(t.dailyGoal);
  if (typeof t.card?.answer?.goal?.minutes === "number") t.card.answer.goal.minutes = anders(t.card.answer.goal.minutes);
  if (typeof t.card?.fulfilled?.value === "number") t.card.fulfilled.value = anders(t.card.fulfilled.value);
  const levels: string[] = (t.levels ?? []).map((l: Doc) => l.name);
  for (const d of t.progress?.days ?? []) {
    d.date = tagFrueher(d.date);
    if (typeof d.value === "number") d.value = anders(d.value);
    if (typeof d.note === "string") d.note = FALSCH;
    if (typeof d.level === "string") d.level = levels.find((name) => name !== d.level) ?? d.level;
  }
  const week = t.progress?.week;
  if (week !== undefined) week.met = week.met > 0 ? week.met - 1 : Math.min(week.of, week.met + 1);
}

function verfaelschterPlan(c: Doc): void {
  for (const d of c.progress?.days ?? []) {
    if (d.status === "done" || d.status === "made_up") d.status = d.status === "done" ? "made_up" : "done";
    if (typeof d.note === "string") d.note = FALSCH;
  }
  for (const g of c.progress?.goals ?? []) g.met = g.met > 0 ? g.met - 1 : Math.min(g.of, g.met + 1);
}

/** Die verfälschte Kopie einer Abschrift; die Eingabe bleibt unverändert. */
export function verfaelschteAbschrift(body: Doc): Doc {
  const copy: Doc = structuredClone(body);
  for (const s of copy.history?.sessions ?? []) {
    s.startedAt = stundeFrueher(s.startedAt);
    s.durationSeconds = s.durationSeconds > 60 ? s.durationSeconds - 60 : s.durationSeconds + 1;
    s.completed = !s.completed;
    if (typeof s.feedback?.note === "string") s.feedback.note = FALSCH;
  }
  (copy.trackers ?? []).forEach(verfaelschteGewohnheit);
  (copy.challenges ?? []).forEach(verfaelschterPlan);
  return copy;
}

const failure = (status: number, text: string) => new Response(text, { status });

type Deps = { pool: pg.Pool; attrappe: AppleAttrappe; subs: ReadonlySet<string>; tokenFor: (account: string) => string; base: () => string; gegenprobe: boolean };

function testRoutes({ pool, attrappe, subs, tokenFor, base, gegenprobe }: Deps): Record<string, Route> {
  const free = [...subs];
  const only = (method: string, route: Route): Route =>
    async (request) => (request.method === method ? route(request) : new Response(null, { status: 405, headers: { allow: method } }));
  const query = (request: Request, name: string) => new URL(request.url).searchParams.get(name) ?? "";

  return {
    "/test/neu": only("POST", async () => {
      const konto = free.shift();
      return konto === undefined ? failure(409, `alle ${subs.size} Konten vergeben; Prüfdienst neu starten`) : Response.json({ konto });
    }),
    "/test/apple": only("GET", async (request) => {
      const [konto, nonce] = [query(request, "konto"), query(request, "nonce")];
      if (!subs.has(konto)) return failure(404, "unbekanntes Konto");
      if (!/^[0-9a-f]{64}$/.test(nonce)) return failure(400, "nonce: erwartet SHA-256 in Hex");
      return Response.json(attrappe.issue(konto, nonce));
    }),
    "/test/konto": only("GET", async (request) => {
      const konto = query(request, "konto");
      if (!subs.has(konto)) return failure(404, "unbekanntes Konto");
      const found = await pool.query(
        "SELECT count(*)::int AS n FROM sessions s JOIN accounts a ON a.id = s.account_id WHERE a.apple_sub = $1", [konto],
      );
      // Kein Werkzeug liest Wünsche zurück: der Beleg, dass wish_report gespeichert hat, kommt aus der Tabelle (#262, AC-17).
      const wishes = await pool.query(
        "SELECT count(*)::int AS n FROM wishes w JOIN accounts a ON a.id = w.account_id WHERE a.apple_sub = $1", [konto],
      );
      return Response.json({ sitzungen: found.rows[0].n, wuensche: wishes.rows[0].n });
    }),
    // Prüf-Token für einen echten Client an /mcp (#324, Modellprobe); nur für ein angemeldetes Konto.
    "/test/token": only("GET", async (request) => {
      const found = await pool.query("SELECT id FROM accounts WHERE apple_sub = $1", [query(request, "konto")]);
      if (found.rowCount !== 1) return failure(404, "unbekanntes oder nie angemeldetes Konto");
      return Response.json({ token: tokenFor(found.rows[0].id) });
    }),
    "/test/tool": only("POST", async (request) => {
      const body = (await request.json().catch(() => null)) as Doc | null;
      if (typeof body?.konto !== "string" || typeof body.name !== "string") return failure(400, "erwartet {konto, name, arguments}");
      const found = await pool.query("SELECT id FROM accounts WHERE apple_sub = $1", [body.konto]);
      if (found.rowCount !== 1) return failure(404, "unbekanntes oder nie angemeldetes Konto");
      const args = body.arguments ?? {};
      try {
        return Response.json(await callTool(base(), tokenFor(found.rows[0].id), body.name, gegenprobe ? verfaelscht(body.name, args) : args));
      } catch (error) {
        // Keine Ablehnung des Werkzeugs, sondern ein Fehler der Verbindung oder ein unbekanntes Werkzeug: der Test soll laut scheitern.
        return failure(502, `MCP-Aufruf gescheitert: ${(error as Error).message}`);
      }
    }),
  };
}

/** Störschalter (D5, AC-20 in der Kette): ein dünner Vorsatz vor dem echten Dienst. An: POST /app/transcript bekommt 503 und wird gezählt. */
/** #302: Mit `rueckweg` geht der Body von POST /app/transcript verfälscht an den Dienst (`verfaelschteAbschrift`). */
function stoerungVorsatz(inner: Running, port: number, rueckweg = false): Promise<Running> {
  const target = new URL(inner.url);
  let an = false;
  let abgelehnt = 0;
  const state = (res: ServerResponse) => { res.writeHead(200, { "content-type": "application/json" }); res.end(JSON.stringify({ an, abgelehnt })); };
  const answer = (res: ServerResponse, status: number, text: string, headers: Record<string, string> = {}) => { res.writeHead(status, headers); res.end(text); };
  const schalter = async (req: IncomingMessage, res: ServerResponse) => {
    if (req.method === "GET") return state(res);
    if (req.method !== "POST") return answer(res, 405, "", { allow: "GET, POST" });
    const chunks: Buffer[] = [];
    for await (const chunk of req) chunks.push(chunk as Buffer);
    let body: Doc | null = null;
    try { body = JSON.parse(Buffer.concat(chunks).toString("utf8")); } catch { /* 400 unten */ }
    if (typeof body?.an !== "boolean") return answer(res, 400, "erwartet {an: true|false}");
    an = body.an;
    return state(res);
  };
  const server = http.createServer((req, res) => {
    const path = (req.url ?? "/").split("?")[0];
    if (path === "/test/stoerung") return void schalter(req, res);
    if (an && path === "/app/transcript" && req.method === "POST") {
      abgelehnt += 1;
      req.resume();
      return answer(res, 503, "Prüfdienst: Störung an");
    }
    const forward = (headers: http.IncomingHttpHeaders, body?: Buffer) => {
      const upstream = http.request({ host: target.hostname, port: target.port, path: req.url, method: req.method, headers }, (back) => {
        res.writeHead(back.statusCode ?? 502, back.headers);
        back.pipe(res);
      });
      upstream.on("error", () => answer(res, 502, "Prüfdienst: innerer Dienst nicht erreichbar"));
      if (body === undefined) req.pipe(upstream); else upstream.end(body);
    };
    if (!(rueckweg && path === "/app/transcript" && req.method === "POST")) return forward(req.headers);
    void (async () => {
      const chunks: Buffer[] = [];
      for await (const chunk of req) chunks.push(chunk as Buffer);
      let body = Buffer.concat(chunks);
      try { body = Buffer.from(JSON.stringify(verfaelschteAbschrift(JSON.parse(body.toString("utf8"))))); } catch { /* unverändert weiter */ }
      const { "transfer-encoding": _chunked, ...headers } = req.headers;
      forward({ ...headers, "content-length": String(body.length) }, body);
    })();
  });
  return new Promise((done, fail) => {
    server.once("error", fail);
    server.listen(port, "127.0.0.1", () => done({
      url: `http://127.0.0.1:${(server.address() as AddressInfo).port}`,
      ready: inner.ready,
      close: async () => { server.closeAllConnections(); await new Promise<void>((closed) => server.close(() => closed())); await inner.close(); },
    }));
  });
}

type Options = { databaseUrl: string; port?: number; now?: () => number; gegenprobe?: boolean; rueckweg?: boolean };

export async function startKettendienst(options: Options): Promise<Running> {
  const { databaseUrl, port = 0, now, gegenprobe = false, rueckweg = false } = options;
  const attrappe = createAppleAttrappe({ now });
  const tokens = createTokens();
  const subs = new Set(Array.from({ length: ACCOUNTS }, () => `001234.${randomBytes(16).toString("hex")}.0042`));
  let base = "";
  const running = await start({
    databaseUrl, port: 0, host: "127.0.0.1", now, migrationsDir: join(import.meta.dirname, "../migrations"),
    retryMs: 500, maxAttempts: 20, applicationName: "kettenprobe",
    auth: { config: attrappe.config, fetch: attrappe.fetch, allowedSubs: subs },
    oauth: { publicUrl: PUBLIC_URL, verifier: tokens.verifier, fetch: attrappe.fetch },
    extraRoutes: (pool) => testRoutes({ pool, attrappe, subs, tokenFor: tokens.issue, base: () => base, gegenprobe }),
  });
  base = running.url;
  return stoerungVorsatz(running, port, rueckweg);
}

async function main(): Promise<void> {
  // stdout trägt nur die eine Zeile mit der Adresse; die Ereignisse des Dienstes gehen nach stderr.
  console.log = console.error;
  const databaseUrl = process.env.DATABASE_URL;
  if (!databaseUrl) throw new Error("DATABASE_URL fehlt");
  const gegenprobe = process.env.KETTE_GEGENPROBE === "1";
  if (gegenprobe) console.error("Gegenprobe: Der Prüfdienst verfälscht jeden Aufruf eines schreibenden Werkzeugs.");
  const rueckweg = process.env.KETTE_GEGENPROBE === "rueckweg";
  if (rueckweg) console.error("Gegenprobe Rückweg: Der Prüfdienst verfälscht jede Abschrift der App (POST /app/transcript).");
  const running = await startKettendienst({ databaseUrl, port: Number(process.env.PORT || 0), gegenprobe, rueckweg });
  const stop = () => void running.close().then(() => process.exit(0));
  process.once("SIGTERM", stop);
  process.once("SIGINT", stop);
  await running.ready;
  process.stdout.write(`KETTE_URL=${running.url}\n`);
}

if (import.meta.main) {
  main().catch((error: Error) => {
    console.error(`Prüfdienst beendet: ${error.message}`);
    process.exit(1);
  });
}
