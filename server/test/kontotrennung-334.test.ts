// #334 AC-10: two accounts behind the open door never see or change each other's data.
// Setup like anmeldung-kreuz.test.ts (the real service, throwaway Postgres, Apple and claude.ai through an injected fetch).
// Every tool of listTools and every app route needs an entry in TOOLS or WAYS below; a missing entry fails the test.
import { test } from "node:test";
import assert from "node:assert/strict";
import { createHash, generateKeyPairSync, randomBytes, randomUUID, sign } from "node:crypto";
import http from "node:http";
import { join } from "node:path";
import pg from "pg";
import { Client, StreamableHTTPClientTransport } from "@modelcontextprotocol/client";
import type { Door } from "../src/accounts.ts";
import { appRoutes } from "../src/app-routes.ts";
import { loadAppleConfig } from "../src/apple.ts";
import { authRoutes } from "../src/auth.ts";
import { start } from "../src/main.ts";
import { oauthKeysFromEnv } from "../src/oauth-provider.ts";

type Doc = Record<string, any>;
type T = { after: (fn: () => Promise<void>) => void };
type Raw = { status: number; headers: http.IncomingHttpHeaders; body: string };

const databaseUrl = process.env.DATABASE_URL;
if (!databaseUrl) throw new Error("DATABASE_URL fehlt: die Tests laufen nur gegen echtes Postgres");
const migrations = join(import.meta.dirname, "../migrations");
const ORIGIN = "https://hhhaven.test";
const RESOURCE = `${ORIGIN}/mcp`;
const CID = "https://claude.ai/oauth/mcp-oauth-client-metadata";
const CB = "https://claude.ai/api/mcp/auth_callback";
const APP = "de.hhhaven.app";
const WEB = "de.hhhaven.app.web";
const KEYS_URL = "https://appleid.apple.com/auth/keys";
const TOKEN_URL = "https://appleid.apple.com/auth/token";
const REVOKE_URL = "https://appleid.apple.com/auth/revoke";
const PROXY = { host: "hhhaven.test", "x-forwarded-proto": "https" };
const FORM = { "content-type": "application/x-www-form-urlencoded" };
const RAW_NONCE = "nonce-roh-0815";

const rsa = generateKeyPairSync("rsa", { modulusLength: 2048 });
const JWK = { ...rsa.publicKey.export({ format: "jwk" }), kid: "R1", alg: "RS256", use: "sig" };
const ES256 = generateKeyPairSync("ec", { namedCurve: "P-256" });
const keys = oauthKeysFromEnv({
  OAUTH_COOKIE_KEYS: `cookie-schluessel-${randomBytes(16).toString("hex")}`,
  OAUTH_SIGNING_JWK: JSON.stringify(ES256.privateKey.export({ format: "jwk" })),
})!;
const config = loadAppleConfig({
  APPLE_TEAM_ID: "TEAMANM001", APPLE_KEY_ID: "KEYANM0001", APPLE_CLIENT_IDS: APP, APPLE_WEB_CLIENT_ID: WEB,
  APPLE_PRIVATE_KEY: (generateKeyPairSync("ec", { namedCurve: "P-256" }).privateKey.export({ type: "pkcs8", format: "pem" }) as string).replace(/\n/g, "\\n"),
  APPLE_TOKEN_KEY: randomBytes(32).toString("base64"),
});

const seg = (x: unknown) => Buffer.from(JSON.stringify(x)).toString("base64url");
const shaHex = (value: string) => createHash("sha256").update(value).digest("hex");

// Apple and claude.ai in one injected fetch: keys, token endpoint, revocation and Claude's client document.
function fakeWorld() {
  const w = {
    sub: "", nonce: "",
    id(aud: string, nonce: string): string {
      const now = Math.floor(Date.now() / 1000);
      const data = `${seg({ alg: "RS256", kid: "R1" })}.${seg({ iss: "https://appleid.apple.com", aud, sub: w.sub, iat: now, exp: now + 600, nonce })}`;
      return `${data}.${sign("sha256", Buffer.from(data), rsa.privateKey).toString("base64url")}`;
    },
    fetch: (async (input: string | URL | Request, init?: RequestInit) => {
      const url = String(input instanceof Request ? input.url : input);
      if (url === KEYS_URL) return Response.json({ keys: [JWK] });
      if (url === REVOKE_URL) return new Response("", { status: 200 });
      if (url === TOKEN_URL) {
        const aud = new URLSearchParams(String(init?.body)).get("client_id")!;
        return Response.json({ refresh_token: `REFRESH-${randomUUID()}`, id_token: w.id(aud, shaHex(w.nonce)) });
      }
      if (url === CID) {
        return Response.json({ client_id: CID, client_name: "Claude", redirect_uris: [CB], token_endpoint_auth_method: "none",
          grant_types: ["authorization_code", "refresh_token"], response_types: ["code"] });
      }
      return new Response("not found", { status: 404 });
    }) as typeof fetch,
  };
  return w;
}
type World = ReturnType<typeof fakeWorld>;

async function service(t: T, world: World, allowedSubs: Door) {
  const admin = new pg.Pool({ connectionString: databaseUrl });
  const schema = `t_${randomUUID().replaceAll("-", "")}`;
  await admin.query(`CREATE SCHEMA ${schema}`);
  const parsed = new URL(databaseUrl!);
  parsed.searchParams.set("options", `-c search_path=${schema}`);
  const running = await start({
    databaseUrl: parsed.toString(), port: 0, migrationsDir: migrations, applicationName: `hh-trenn-${randomUUID().slice(0, 8)}`,
    auth: { config, fetch: world.fetch, allowedSubs }, oauth: { publicUrl: ORIGIN, keys, fetch: world.fetch },
  });
  const pool = new pg.Pool({ connectionString: parsed.toString() });
  t.after(async () => { await running.close(); await pool.end(); await admin.query(`DROP SCHEMA ${schema} CASCADE`); await admin.end(); });
  await running.ready;
  return { ...running, pool };
}
type Running = Awaited<ReturnType<typeof service>>;

function raw(url: string, path: string, options: { method?: string; headers?: Record<string, string>; body?: string } = {}): Promise<Raw> {
  return new Promise((done, fail) => {
    const request = http.request(`${url}${path}`, { method: options.method ?? "GET", headers: { ...PROXY, ...options.headers } }, (answer) => {
      let body = "";
      answer.setEncoding("utf8");
      answer.on("data", (chunk) => { body += chunk; });
      answer.on("end", () => done({ status: answer.statusCode!, headers: answer.headers, body }));
    });
    request.on("error", fail);
    request.end(options.body);
  });
}

// Way 1: sign-in in the app; gives the session token.
async function appSignIn(running: Running, world: World, sub: string): Promise<string> {
  world.sub = sub;
  const answer = await raw(running.url, "/auth/apple", { method: "POST", headers: { "content-type": "application/json" },
    body: JSON.stringify({ identityToken: world.id(APP, shaHex(RAW_NONCE)), nonce: RAW_NONCE, code: "CODE-APP" }) });
  assert.equal(answer.status, 200, "App-Anmeldung");
  return JSON.parse(answer.body).sessionToken;
}

type Jar = Map<string, string>;
async function step(running: Running, jar: Jar, path: string, options: { method?: string; headers?: Record<string, string>; body?: string } = {}): Promise<Raw> {
  const cookie = [...jar].map(([k, v]) => `${k}=${v}`).join("; ");
  const answer = await raw(running.url, path, { ...options, headers: { ...(cookie ? { cookie } : {}), ...options.headers } });
  for (const line of [answer.headers["set-cookie"] ?? []].flat()) {
    const [pair] = line.split(";");
    const at = pair.indexOf("=");
    jar.set(pair.slice(0, at), pair.slice(at + 1));
  }
  return answer;
}
// Follows redirects inside the service up to a page or Claude's callback.
async function follow(running: Running, jar: Jar, first: Raw): Promise<{ page?: Raw; callback?: URL }> {
  let answer = first;
  for (let i = 0; i < 10; i++) {
    const location = answer.headers.location;
    if (location === undefined) return { page: answer };
    const next = new URL(location, ORIGIN);
    if (next.origin !== ORIGIN) return { callback: next };
    answer = await step(running, jar, `${next.pathname}${next.search}`);
  }
  throw new Error("zu viele Weiterleitungen");
}

// Way 2: the web sign-in for Claude with consent; gives the access token.
async function claudeToken(running: Running, world: World, sub: string): Promise<string> {
  world.sub = sub;
  const verifier = randomBytes(32).toString("base64url");
  const query = new URLSearchParams({ client_id: CID, redirect_uri: CB, response_type: "code", scope: "habits offline_access", state: "s1",
    resource: RESOURCE, code_challenge: createHash("sha256").update(verifier).digest("base64url"), code_challenge_method: "S256" });
  const jar: Jar = new Map();
  const auth = await step(running, jar, `/oauth/auth?${query}`);
  const interaction = new URL(String(auth.headers.location), ORIGIN).pathname;
  const toApple = await step(running, jar, interaction);
  const state = new URL(String(toApple.headers.location)).searchParams.get("state")!;
  const uid = interaction.split("/").at(-1)!;
  world.nonce = (await running.pool.query("SELECT payload FROM oauth_records WHERE model = 'AppleLogin' AND uid = $1", [uid])).rows[0].payload.nonce;
  const back = await raw(running.url, "/oauth/apple/return", { method: "POST", headers: FORM, body: new URLSearchParams({ state, code: "CODE-WEB" }).toString() });
  const finish = new URL(String(back.headers.location));
  const { page } = await follow(running, jar, await step(running, jar, `${finish.pathname}${finish.search}`));
  assert.equal(page?.status, 200, "Zustimmungsseite");
  const action = /action="([^"]+\/confirm)"/.exec(page!.body)![1];
  const { callback } = await follow(running, jar, await step(running, jar, action, { method: "POST", headers: { origin: ORIGIN } }));
  const code = callback?.searchParams.get("code");
  assert.ok(code, `kein Code: ${callback?.href}`);
  const answer = await raw(running.url, "/oauth/token", { method: "POST", headers: FORM, body: new URLSearchParams({
    grant_type: "authorization_code", code, redirect_uri: CB, client_id: CID, code_verifier: verifier, resource: RESOURCE }).toString() });
  assert.equal(answer.status, 200, answer.body);
  return JSON.parse(answer.body).access_token;
}

async function mcp(t: T, running: Running, accessToken: string): Promise<Client> {
  const client = new Client({ name: "test", version: "1" });
  await client.connect(new StreamableHTTPClientTransport(new URL(`${running.url}/mcp`), { requestInit: { headers: { Authorization: `Bearer ${accessToken}` } } }));
  t.after(async () => { await client.close(); });
  return client;
}
async function call(client: Client, name: string, args: Doc): Promise<{ text: string; refused: boolean }> {
  const result: Doc = await client.callTool({ name, arguments: args });
  return { text: result.content.map((part: Doc) => part.text).join(""), refused: result.isError === true };
}
const post = (running: Running, session: string, path: string, body: unknown, device: string) => raw(running.url, path, {
  method: "POST", body: JSON.stringify(body),
  headers: { authorization: `Bearer ${session}`, "content-type": "application/json", "x-device": device, "x-delivery-formats": "1,2" },
});

// Everything that names an account's data. `word` stands in every name and text of the account, so one search finds any leak.
type Ids = {
  word: string; account: string; device: string; package: string; wish: string;
  exercise: string; program: string; breath: string; reminder: string; challenge: string; tracker: string;
  delivered: string; accepted: string; rejected: string; claimed: string; waiting: string;
};
const itemIds = (word: string) => {
  const id = (kind: string) => `claude.${word.toLowerCase()}-${kind}-aaaaaa`;
  return { word, package: `${word} Paket`, exercise: id("uebung"), program: id("programm"), breath: id("atem"),
    reminder: id("erinnerung"), challenge: id("plan"), tracker: id("gewohnheit") };
};
// Well-formed identifiers that belong to nobody: an answer about A's data must not differ from an answer about these.
const nobody = (): Ids => ({ ...itemIds("Gamma"), account: randomUUID(), device: randomUUID(), wish: randomUUID(),
  delivered: "claude.gamma-neu-aaaaaa", accepted: randomUUID(), rejected: randomUUID(), claimed: randomUUID(), waiting: randomUUID() });

const day = (daysAgo: number) => new Date(Date.now() - daysAgo * 86_400_000).toISOString().slice(0, 10);
// A transcript with one item of every kind, history, notes and progress; every text carries the word.
function transcriptOf(x: ReturnType<typeof itemIds>): Doc {
  const { word } = x;
  const claude = { origin: "claude", revision: 1, state: "active", packageId: `claude.${word.toLowerCase()}-paket`, packageName: x.package, why: `${word} Grund.` };
  const steps = [{ exerciseId: x.exercise, workSeconds: 30, restSeconds: 10, hint: `${word} Hinweis` }];
  const impulses = [0, 1, 2].map(() => ({ text: `${word} Impuls.`, moment: "day", question: `${word} Frage?` }));
  return {
    version: 2, generatedAt: new Date().toISOString(), deliveries: [],
    exercises: [{ id: x.exercise, name: `${word} Übung`, category: "core", effect: `${word} Wirkung.`, instructions: `${word} Anleitung.`, ...claude }],
    programs: [{ id: x.program, name: `${word} Programm`, symbol: "🧘", rounds: 2, steps, ...claude }],
    breaths: [{ id: x.breath, name: `${word} Atem`, symbol: "🌙", inhaleSeconds: 4, holdInSeconds: 0, exhaleSeconds: 6, holdOutSeconds: 0, rounds: 5, ...claude }],
    reminders: [{ id: x.reminder, title: `${word} Erinnerung`, message: `${word} Text.`, time: "19:30", weekdays: ["monday"], lookbackHours: 20, enabled: true,
      target: { type: "workout", programId: x.program }, ...claude }],
    challenges: [{ id: x.challenge, title: `${word} Plan`, symbol: "🌿", startDate: day(1), stages: [{ days: 3, content: { type: "impulses", impulses } }],
      progress: { days: [{ date: day(1), status: "done", note: `${word} Plan-Notiz` }], extendedBy: 0 }, ...claude }],
    trackers: [{ id: x.tracker, name: `${word} Gewohnheit`, symbol: "🌇", type: "good", card: { text: `${word} Frage?`, answer: { type: "scale", note: true } },
      progress: { days: [{ date: day(1), fulfilled: true, value: 4, note: `${word} Tages-Notiz` }] }, ...claude }],
    history: { sessions: [{ startedAt: `${day(1)}T12:00:00Z`, kind: "workout", programId: x.program, durationSeconds: 600, completed: true,
      feedback: { rating: "right", note: `${word} Einheit-Notiz` } }],
    streaks: { meditation: { current: 0, longest: 0 }, workout: { current: 1, longest: 1 } } },
  };
}

// Exercise names are unique within an account, so every one gets its own number.
let serial = 0;
const exerciseOf = (word: string): Doc => ({ name: `${word} Neu ${++serial}`, category: "core", effect: `${word} Wirkung.`, instructions: `${word} Anleitung.` });
const programOf = (word: string, exerciseId: string): Doc =>
  ({ name: `${word} Neu`, symbol: "🧘", rounds: 1, steps: [{ exerciseId, workSeconds: 30, restSeconds: 10 }], why: `${word} Grund.` });
const breathOf = (word: string): Doc =>
  ({ name: `${word} Neu`, symbol: "🌙", inhaleSeconds: 4, holdInSeconds: 0, exhaleSeconds: 6, holdOutSeconds: 0, rounds: 5, why: `${word} Grund.` });
const reminderOf = (word: string, target: Doc): Doc =>
  ({ title: `${word} Neu`, message: `${word} Text.`, time: "08:00", weekdays: ["friday"], lookbackHours: 5, target, why: `${word} Grund.` });
const challengeOf = (word: string, content: Doc): Doc =>
  ({ title: `${word} Neu`, symbol: "🌿", startDate: day(0), stages: [{ days: 1, content }], why: `${word} Grund.` });
const trackerOf = (word: string, more: Doc): Doc => ({ name: `${word} Neu`, symbol: "💧", type: "good", ...more, why: `${word} Grund.` });

type Person = { ids: Ids; sub: string; app: string; client: Client };
// One account over both ways in, with transcript, an accepted, a rejected, a claimed and a waiting delivery, and a wish.
async function person(t: T, running: Running, world: World, word: string): Promise<Person> {
  const sub = `001234.${word.toLowerCase()}.0815`;
  const items = itemIds(word);
  const device = randomUUID();
  const app = await appSignIn(running, world, sub);
  const client = await mcp(t, running, await claudeToken(running, world, sub));
  assert.equal((await post(running, app, "/app/transcript", transcriptOf(items), device)).status, 204, "Abschrift");
  const made = async (name: string, args: Doc): Promise<Doc> => {
    const { text, refused } = await call(client, name, args);
    assert.equal(refused, false, text);
    return JSON.parse(text);
  };
  const deliver = () => made("exercise_define", { ...exerciseOf(word), why: `${word} Grund.` });
  const claimed = async () => {
    const { deliveryId } = await deliver();
    assert.equal(JSON.parse((await post(running, app, "/app/deliveries/claim", {}, device)).body).deliveryId, deliveryId);
    return deliveryId as string;
  };
  const answered = async (result: Doc) => {
    const deliveryId = await claimed();
    assert.equal((await post(running, app, "/app/deliveries/result", { deliveryId, ...result }, device)).status, 204);
    return deliveryId;
  };
  const accepted = await answered({ outcome: "accepted" });
  const rejected = await answered({ outcome: "rejected", errors: [{ code: "X", path: "/items/0", message: `${word} Ablehnung` }] });
  const open = await claimed();
  // A waiting tracker: overview would name it under "building", so a missing filter on open deliveries shows.
  const last = await made("tracker_create", trackerOf(word, { mode: "yesNo" }));
  const { wishId } = await made("wish_report", { text: `${word} Wunsch`, context: `${word} Anlass` });
  const account = (await running.pool.query("SELECT id FROM accounts WHERE apple_sub = $1", [sub])).rows[0].id;
  return { sub, app, client, ids: { ...items, account, device, wish: wishId, accepted, rejected, claimed: open, waiting: last.deliveryId, delivered: last.itemId } };
}

// Every row of one account in every table as text; a new table without a rule fails.
async function rowsOf(pool: pg.Pool, account: string): Promise<Record<string, string[]>> {
  const rules: Record<string, string> = {
    accounts: "t.id = $1", sessions: "t.account_id = $1", apple_tokens: "t.account_id = $1", transcripts: "t.account_id = $1",
    deliveries: "t.account_id = $1", wishes: "t.account_id = $1", delivery_events: "t.delivery_id IN (SELECT id FROM deliveries WHERE account_id = $1)",
    oauth_records: "(t.account_id = $1 OR t.grant_id IN (SELECT grant_id FROM oauth_records WHERE account_id = $1))",
  };
  const tables = (await pool.query("SELECT table_name AS name FROM information_schema.tables WHERE table_schema = current_schema() ORDER BY 1")).rows
    .map((row) => row.name as string).filter((name) => name !== "schema_migrations");
  assert.deepEqual(tables.filter((name) => !(name in rules)), [], "Tabelle ohne Regel");
  const result: Record<string, string[]> = {};
  for (const name of Object.keys(rules)) {
    result[name] = (await pool.query(`SELECT to_jsonb(t)::text AS line FROM ${name} t WHERE ${rules[name]} ORDER BY 1`, [account])).rows.map((row) => row.line);
  }
  return result;
}

async function twoAccounts(t: T) {
  const world = fakeWorld();
  const running = await service(t, world, { open: true, perDay: 2 });
  const a = await person(t, running, world, "Alpha");
  const b = await person(t, running, world, "Beta");
  assert.notEqual(a.ids.account, b.ids.account);
  const before = await rowsOf(running.pool, a.ids.account);
  for (const [table, rows] of Object.entries(before)) assert.ok(rows.length > 0, `A hat nichts in ${table}`);
  return { world, running, a, b, before };
}
type Two = Awaited<ReturnType<typeof twoAccounts>>;

// The identifiers without the word: what a request may name. Names and texts of A are never allowed in an answer.
const identifiers = (x: Ids): [string, string][] => Object.entries(x).filter(([key]) => key !== "word" && key !== "package");
function assertNoLeak(text: string, a: Ids, where: string): void {
  assert.doesNotMatch(text, new RegExp(a.word, "i"), `${where}: Inhalt von A`);
  for (const [key, value] of identifiers(a)) assert.ok(!text.includes(value), `${where}: ${key} von A`);
}
// The answer with the identifiers of the request and fresh UUIDs replaced, so an answer about A compares with one about nobody.
function neutral(text: string, x: Ids): string {
  const named = identifiers(x).reduce((out, [key, value]) => out.replaceAll(value, `<${key}>`), text);
  return named.replace(/[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}/g, "<uuid>");
}

// own: calls on B's own data (accepted; shows = the answer carries B's word, so it is not empty by accident).
// foreign: calls built from identifiers, sent once with A's and once with nobody's (refused unless stated otherwise).
type Step = { args: Doc; shows?: boolean; refused?: boolean };
type Plan = { own: (b: Ids) => Step[]; foreign: (x: Ids) => Step[] };
const KINDS = ["exercise", "program", "breath", "reminder", "challenge", "tracker"] as const;
const DELIVERIES = ["accepted", "rejected", "claimed", "waiting"] as const;
const foreignOwner = (x: Ids): Doc => ({ account: x.account, accountId: x.account });

const TOOLS: Record<string, Plan> = {
  overview: { own: () => [{ args: {}, shows: true }], foreign: (x) => [{ args: foreignOwner(x), refused: false }] },
  catalog: {
    own: () => KINDS.map((kind) => ({ args: { kind }, shows: true })),
    foreign: (x) => KINDS.flatMap((kind) => [{ args: { kind, query: x.word }, refused: false }, { args: { kind, ...foreignOwner(x) }, refused: false }]),
  },
  show: {
    own: (b) => KINDS.map((kind) => ({ args: { id: b[kind] }, shows: true })),
    foreign: (x) => [...KINDS.map((kind) => x[kind]), x.delivered, x.waiting].map((id) => ({ args: { id } })),
  },
  forms: { own: () => [{ args: {} }], foreign: (x) => [{ args: foreignOwner(x), refused: false }] },
  delivery_status: {
    own: (b) => [{ args: {}, shows: true }, ...DELIVERIES.map((key) => ({ args: { deliveryId: b[key] }, shows: true }))],
    foreign: (x) => [...DELIVERIES.map((key) => ({ args: { deliveryId: x[key] } })), { args: foreignOwner(x), refused: false }],
  },
  history: {
    own: (b) => [{ args: {}, shows: true }, { args: { programId: b.program }, shows: true }],
    foreign: (x) => [{ args: { programId: x.program }, refused: false }, { args: foreignOwner(x), refused: false }],
  },
  exercise_define: {
    own: (b) => [{ args: { ...exerciseOf(b.word), why: "Grund." } }],
    foreign: (x) => [{ args: { ...exerciseOf("Beta"), why: "Grund.", itemId: x.exercise } }, { args: { ...exerciseOf("Beta"), why: "Grund.", ...foreignOwner(x) } }],
  },
  program_create: {
    own: (b) => [{ args: programOf(b.word, b.exercise) }],
    foreign: (x) => [x.exercise, x.delivered].map((id) => ({ args: programOf("Beta", id) })),
  },
  breath_create: {
    own: (b) => [{ args: breathOf(b.word) }],
    foreign: (x) => [{ args: { ...breathOf("Beta"), itemId: x.breath } }, { args: { ...breathOf("Beta"), ...foreignOwner(x) } }],
  },
  reminder_create: {
    own: (b) => [{ args: reminderOf(b.word, { type: "workout", programId: b.program }) }],
    foreign: (x) => [{ type: "workout", programId: x.program }, { type: "breath", breathId: x.breath }, { type: "workout", itemId: x.program }, { type: "card", itemId: x.tracker }]
      .map((target) => ({ args: reminderOf("Beta", target) })),
  },
  challenge_create: {
    own: (b) => [{ args: challengeOf(b.word, { type: "goal", goal: { type: "tracker", trackerId: b.tracker } }) }],
    foreign: (x) => [{ args: challengeOf("Beta", { type: "goal", goal: { type: "tracker", trackerId: x.tracker } }) }],
  },
  tracker_create: {
    own: (b) => [{ args: trackerOf(b.word, { mode: "yesNo" }) }],
    foreign: (x) => [{ args: trackerOf("Beta", { answer: { type: "auto", goal: { type: "tracker", trackerId: x.tracker } }, rhythm: { unit: "week", times: 2 } }) }],
  },
  meditation_text_set: {   // #396
    own: (b) => [{ args: { text: `${b.word} Satz`, why: "Grund." } }],
    foreign: (x) => [{ args: { text: "Beta Satz", why: "Grund.", itemId: x.exercise } }, { args: { text: "Beta Satz", why: "Grund.", ...foreignOwner(x) } }],
  },
  item_update: {
    own: (b) => [{ args: { itemId: b.exercise, basedOnRevision: 1, why: "Grund.", fields: exerciseOf(b.word) } }],
    foreign: (x) => [...KINDS.map((kind) => x[kind]), x.delivered].map((itemId) => ({ args: { itemId, basedOnRevision: 1, why: "Grund.", fields: exerciseOf("Beta") } })),
  },
  item_withdraw: {
    own: (b) => [{ args: { itemId: b.breath, why: "Grund." } }, { args: { itemId: b.delivered, why: "Grund." } }, { args: { package: b.package, why: "Grund." } }],
    foreign: (x) => [...[...KINDS.map((kind) => x[kind]), x.delivered].map((itemId) => ({ args: { itemId, why: "Grund." } })), { args: { package: x.package, why: "Grund." } }],
  },
  wish_report: {
    own: (b) => [{ args: { text: `${b.word} Wunsch 2` } }],
    foreign: (x) => [{ args: { text: "Beta Wunsch 3", wishId: x.wish, id: x.wish, ...foreignOwner(x) }, refused: false }],
  },
};

// Foreign calls first, while B's stock is still as set up; then B's own.
async function checkTool(name: string, plan: Plan, { a, b }: Two, ghost: Ids): Promise<void> {
  const [foreign, unknown] = [plan.foreign(a.ids), plan.foreign(ghost)];
  assert.ok(foreign.length > 0, `${name}: keine Prüfung mit Kennungen von A`);
  for (const [i, { args, refused = true }] of foreign.entries()) {
    const where = `${name} ${JSON.stringify(args)}`;
    const answer = await call(b.client, name, args);
    assert.equal(answer.refused, refused, `${where}: ${answer.text.slice(0, 300)}`);
    const text = neutral(answer.text, a.ids);
    assertNoLeak(text, a.ids, where);
    assert.equal(text, neutral((await call(b.client, name, unknown[i].args)).text, ghost), `${where}: A ist von „gibt es nicht“ zu unterscheiden`);
  }
  for (const { args, shows } of plan.own(b.ids)) {
    const where = `${name} ${JSON.stringify(args)}`;
    const { text, refused } = await call(b.client, name, args);
    assert.equal(refused, false, `${where}: ${text}`);
    assertNoLeak(text, a.ids, where);
    if (shows) assert.match(text, /beta/i, `${where}: B sieht das Eigene nicht`);
  }
}

// Every way of the app: /app/* and /auth/*; /auth/delete runs last.
const WAYS: Record<string, (two: Two) => Promise<void>> = {
  "/app/transcript": async ({ running, a, b }) => {
    const stored = async () => (await running.pool.query("SELECT doc FROM transcripts WHERE account_id = $1", [b.ids.account])).rows[0].doc;
    const refused = await post(running, b.app, "/app/transcript", { ...transcriptOf(b.ids), ...foreignOwner(a.ids) }, a.ids.device);
    assert.equal(refused.status, 400, "fremdes Konto im Körper");
    // The same item identifiers as A: they belong to B's own transcript.
    const same = transcriptOf({ ...itemIds("Alpha"), word: "Beta" });
    assert.equal((await post(running, b.app, "/app/transcript", same, a.ids.device)).status, 204);
    assert.deepEqual(await stored(), same);
  },
  "/app/deliveries/claim": async ({ running, a, b }) => {
    const seen: string[] = [];
    for (const device of [a.ids.device, b.ids.device, randomUUID()]) {
      for (let i = 0; i < 10; i++) {
        const answer = await post(running, b.app, "/app/deliveries/claim", { deliveryId: a.ids.waiting, ...foreignOwner(a.ids) }, device);
        assertNoLeak(answer.body, a.ids, "/app/deliveries/claim");
        if (answer.status === 204) break;
        assert.equal(answer.status, 200);
        seen.push(JSON.parse(answer.body).deliveryId);
      }
    }
    assert.deepEqual(seen, [b.ids.waiting], "B holt genau die eigene wartende Lieferung");
  },
  "/app/deliveries/result": async ({ running, a, b }) => {
    const bodies = [{ outcome: "accepted" }, { outcome: "rejected", errors: [{ code: "X", path: "", message: "Fremd" }] }];
    for (const ids of [a.ids, nobody()]) for (const key of DELIVERIES) for (const body of bodies) for (const device of [a.ids.device, b.ids.device]) {
      const answer = await post(running, b.app, "/app/deliveries/result", { deliveryId: ids[key], ...body }, device);
      assert.deepEqual([answer.status, answer.body], [409, ""], `${key} von ${ids.word}`);
    }
    const own = await post(running, b.app, "/app/deliveries/result", { deliveryId: b.ids.claimed, outcome: "accepted" }, b.ids.device);
    assert.equal(own.status, 204, "die eigene Lieferung");
  },
  "/auth/apple": async ({ running, world, b }) => {
    const sessions = async () => (await rowsOf(running.pool, b.ids.account)).sessions.length;
    const before = await sessions();
    await appSignIn(running, world, b.sub);
    assert.equal(await sessions(), before + 1, "die Sitzung gehört B");
  },
  "/auth/logout": async ({ running, world, a, b }) => {
    const session = await appSignIn(running, world, b.sub);
    assert.equal((await post(running, session, "/auth/logout", foreignOwner(a.ids), a.ids.device)).status, 204);
    assert.equal((await post(running, session, "/app/deliveries/claim", {}, b.ids.device)).status, 401, "Sitzung beendet");
  },
  "/auth/delete": async ({ running, a, b }) => {
    const answer = await post(running, b.app, "/auth/delete", foreignOwner(a.ids), a.ids.device);
    assert.deepEqual([answer.status, answer.body], [204, ""]);
    for (const [table, rows] of Object.entries(await rowsOf(running.pool, b.ids.account))) assert.deepEqual(rows, [], `B noch in ${table}`);
  },
};

// Names without an entry, and entries without a name.
const uncovered = (names: string[], table: object) => [
  ...names.filter((name) => !Object.hasOwn(table, name)).map((name) => `ohne Prüfung: ${name}`),
  ...Object.keys(table).filter((name) => !names.includes(name)).map((name) => `Prüfung ohne Gegenstand: ${name}`),
];

test("trennung: ein neues werkzeug oder ein neuer app-weg ohne eintrag faellt auf", () => {
  assert.deepEqual(uncovered([...Object.keys(TOOLS), "neu"], TOOLS), ["ohne Prüfung: neu"]);
  assert.deepEqual(uncovered([...Object.keys(WAYS), "/app/neu"], WAYS), ["ohne Prüfung: /app/neu"]);
  assert.deepEqual(uncovered(Object.keys(TOOLS).slice(1), TOOLS), ["Prüfung ohne Gegenstand: overview"]);
});

test("trennung: B sieht und aendert mit keinem werkzeug etwas von A", async (t) => {
  const two = await twoAccounts(t);
  const { running, a, b, before } = two;
  const names = (await b.client.listTools()).tools.map((tool) => tool.name);
  assert.deepEqual(uncovered(names, TOOLS), []);
  const ghost = nobody();
  for (const name of names) {
    await checkTool(name, TOOLS[name], two, ghost);
    assert.deepEqual(await rowsOf(running.pool, a.ids.account), before, `${name}: Daten von A verändert`);
  }
  assertNoLeak(JSON.stringify(await rowsOf(running.pool, b.ids.account)), a.ids, "Datenbestand von B");
  for (const table of ["transcripts", "deliveries", "wishes"]) {
    const owners = (await running.pool.query(`SELECT DISTINCT account_id FROM ${table}`)).rows.map((row) => row.account_id);
    assert.deepEqual(owners.sort(), [a.ids.account, b.ids.account].sort(), `${table}: Zeilen eines anderen Kontos`);
  }
});

test("trennung: B sieht und aendert auf keinem app-weg etwas von A, auch nicht beim loeschen", async (t) => {
  const two = await twoAccounts(t);
  const { running, a, before } = two;
  const paths = [...Object.keys(appRoutes({} as never)), ...Object.keys(authRoutes({} as never))];
  assert.deepEqual(uncovered(paths, WAYS), []);
  for (const path of [...paths.filter((name) => name !== "/auth/delete"), "/auth/delete"]) {
    await WAYS[path](two);
    assert.deepEqual(await rowsOf(running.pool, a.ids.account), before, `${path}: Daten von A verändert`);
  }
  // A's two ways in still work after B is gone.
  const claim = await post(running, a.app, "/app/deliveries/claim", {}, randomUUID());
  assert.equal(JSON.parse(claim.body).deliveryId, a.ids.waiting);
  assert.match((await call(a.client, "catalog", { kind: "exercise" })).text, /Alpha/);
});
