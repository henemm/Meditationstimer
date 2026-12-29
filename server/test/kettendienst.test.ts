// S13 Schnitt 1 (#259, Teil von #230): der Prüfdienst der Kettenprobe ohne App (AC-1, AC-7, AC-8, AC-26) und das Feld `note` in delivery_status
// (Spec Implementation Details 7). Spec: DOCS/specs/features/feature-259-kettenprobe-meditation.md.
// Eingaben stammen aus den Paaren unter Contracts/deliveries/, nie von Hand gebaut. Es gibt keinen Zugriff ins Netz: Apple ist die Attrappe des Prüfdienstes.
import { test } from "node:test";
import assert from "node:assert/strict";
import { spawn } from "node:child_process";
import { createHash, randomUUID } from "node:crypto";
import { readdirSync, readFileSync } from "node:fs";
import { networkInterfaces } from "node:os";
import { join } from "node:path";
import pg from "pg";
import { claimDelivery, reportResult } from "../src/deliveries.ts";
import { migrate } from "../src/migrate.ts";
import { freshPool } from "./db.ts";
import { call, connect, json, type Doc, type T } from "./mcp-client.ts";

const CONTRACTS = join(import.meta.dirname, "..", "..", "Contracts");
const PROGRAM = join(import.meta.dirname, "kettendienst.ts");
const read = (...parts: string[]): Doc => JSON.parse(readFileSync(join(CONTRACTS, ...parts), "utf8"));
const pair = (file: string): Doc => read("deliveries", "vertrag", file);
const ZAZEN = "s4-zazen-25.json";
const KOERPERREISE = "s5-koerperreise-am-abend.json";
const NOTE = "Braucht eine App, die Fassung 2 annimmt; eine ältere App bekommt diese Lieferung nicht.";

// Eigenes Schema je Test, als Adresse: der Prüfdienst baut seinen Pool selbst.
async function freshUrl(t: T): Promise<string> {
  const schema = `t_${randomUUID().replaceAll("-", "")}`;
  const admin = new pg.Pool({ connectionString: process.env.DATABASE_URL });
  await admin.query(`CREATE SCHEMA ${schema}`);
  t.after(async () => {
    await admin.query(`DROP SCHEMA ${schema} CASCADE`);
    await admin.end();
  });
  const url = new URL(process.env.DATABASE_URL!);
  url.searchParams.set("options", `-c search_path=${schema}`);
  return url.href;
}

// Geladen erst im Test: fehlt der Prüfdienst, scheitert jeder Test einzeln und nicht die ganze Datei.
async function service(t: T, options: { gegenprobe?: boolean } = {}): Promise<string> {
  const { startKettendienst } = await import("./kettendienst.ts");
  const running = await startKettendienst({ databaseUrl: await freshUrl(t), ...options });
  t.after(() => running.close());
  await running.ready;
  return running.url;
}

const post = (url: string, body: unknown, headers: Record<string, string> = {}) =>
  fetch(url, { method: "POST", headers: { "content-type": "application/json", ...headers }, body: JSON.stringify(body) });

async function newAccount(url: string): Promise<string> {
  const res = await post(`${url}/test/neu`, {});
  assert.equal(res.status, 200, "/test/neu");
  const { konto } = (await res.json()) as Doc;
  assert.ok(typeof konto === "string" && konto !== "", "Kennung des Kontos fehlt");
  return konto;
}

// Wie die App: der rohe Nonce bleibt hier, Apple bekommt seinen SHA-256 in Hex.
const hashed = (raw: string) => createHash("sha256").update(raw).digest("hex");
async function apple(url: string, konto: string, raw: string): Promise<{ identityToken: string; code: string }> {
  const res = await fetch(`${url}/test/apple?${new URLSearchParams({ konto, nonce: hashed(raw) })}`);
  assert.equal(res.status, 200, "/test/apple");
  return (await res.json()) as { identityToken: string; code: string };
}

/** Meldet ein Konto über das echte /auth/apple an und liefert das Sitzungstoken. */
async function signIn(url: string, konto: string): Promise<string> {
  const nonce = randomUUID();
  const res = await post(`${url}/auth/apple`, { ...(await apple(url, konto, nonce)), nonce });
  assert.equal(res.status, 200, "/auth/apple");
  const { sessionToken } = (await res.json()) as Doc;
  assert.ok(typeof sessionToken === "string" && sessionToken !== "", "Sitzungstoken fehlt");
  return sessionToken;
}

async function account(url: string, konto: string): Promise<Doc> {
  const res = await fetch(`${url}/test/konto?${new URLSearchParams({ konto })}`);
  assert.equal(res.status, 200, "/test/konto");
  return (await res.json()) as Doc;
}
const sessions = async (url: string, konto: string): Promise<number> => (await account(url, konto)).sitzungen;

async function tool(url: string, konto: string, name: string, args: Doc = {}): Promise<Doc> {
  const res = await post(`${url}/test/tool`, { konto, name, arguments: args });
  assert.equal(res.status, 200, `/test/tool ${name}`);
  return (await res.json()) as Doc;
}
async function data(url: string, konto: string, name: string, args: Doc = {}): Promise<Doc> {
  const answer = await tool(url, konto, name, args);
  assert.equal(answer.isError, false, answer.text);
  return answer.data;
}

const claim = (url: string, token: string, device: string, formats: string) =>
  post(`${url}/app/deliveries/claim`, {}, { authorization: `Bearer ${token}`, "x-device": device, "x-delivery-formats": formats });

/** Die Abschrift, wie sie die App nach dem Üben schickt: Beispiel aus dem Vertrag, dazu der gelieferte Inhalt und eine Einheit davon. */
function transcriptWith(itemId: string, name: string, startedAt: string, durationSeconds: number): Doc {
  const doc = read("transcript", "v2", "valid", "full.json").transcript;
  const sample = (doc.breaths as Doc[]).find((b) => b.origin === "claude");
  assert.ok(sample, "Beispiel einer gelieferten Atemübung fehlt");
  doc.generatedAt = new Date().toISOString();
  doc.breaths.push({ ...sample, id: itemId, name, state: "active" });
  doc.history = {
    sessions: [{ startedAt, kind: "breath", programId: itemId, durationSeconds, completed: true }],
    streaks: { meditation: { current: 1, longest: 1 }, workout: { current: 0, longest: 0 } },
  };
  return doc;
}

// --- AC-7/AC-16: delivery_status nennt den Grund einer wartenden Lieferung der Fassung 2 (Spec, Implementation Details 7)

async function stocked(t: T): Promise<{ pool: pg.Pool; status: () => Promise<Doc[]>; create: (input: Doc) => Promise<string> }> {
  const pool = await freshPool(t);
  await migrate(pool, join(import.meta.dirname, "..", "migrations"));
  const client = await connect(t, pool, "henning");
  return {
    pool,
    status: async () => (await json(client, "delivery_status")).deliveries,
    create: async (input) => {
      const { text, isError } = await call(client, "breath_create", input);
      assert.equal(isError, false, text);
      return JSON.parse(text).deliveryId;
    },
  };
}
function flatBreath(): Doc {
  const { delivery } = read("deliveries", "valid", "breath.json");
  assert.equal(delivery.format, "hhhaven.delivery/1");
  const { kind: _k, itemId: _i, revision: _r, ...input } = delivery.items[0];
  return { ...input, why: delivery.why };
}

test("note: wartende Lieferung der Fassung 2 nennt, dass eine ältere App sie nicht bekommt", async (t) => {
  const s = await stocked(t);
  await s.create(pair(KOERPERREISE).input);
  const [row] = await s.status();
  assert.equal(row!.state, "waiting");
  assert.equal(row!.note, NOTE);
});

test("note: von zwei wartenden Lieferungen trägt nur die der Fassung 2 den Hinweis", async (t) => {
  const s = await stocked(t);
  const one = await s.create(flatBreath());
  const two = await s.create(pair(KOERPERREISE).input);
  const rows = new Map((await s.status()).map((r) => [r.deliveryId, r]));
  assert.equal(rows.get(one)!.state, "waiting");
  assert.equal(Object.hasOwn(rows.get(one)!, "note"), false, "Fassung 1 trägt kein note");
  assert.equal(rows.get(two)!.note, NOTE);
});

test("note: der Hinweis steht nur, solange die Lieferung wartet; abgeholt und angenommen fehlt er", async (t) => {
  const s = await stocked(t);
  const deliveryId = await s.create(pair(KOERPERREISE).input);
  const device = randomUUID();
  assert.equal((await s.status())[0]!.note, NOTE, "wartend");
  assert.equal((await claimDelivery(s.pool, "henning", device, new Date(), ["hhhaven.delivery/2"]))?.deliveryId, deliveryId);
  const claimed = (await s.status())[0]!;
  assert.equal(claimed.state, "in_app");
  assert.equal(Object.hasOwn(claimed, "note"), false, "abgeholt");
  assert.equal(await reportResult(s.pool, "henning", device, { deliveryId, outcome: "accepted" }), "ok");
  const accepted = (await s.status())[0]!;
  assert.equal(accepted.state, "accepted");
  assert.equal(Object.hasOwn(accepted, "note"), false, "angenommen");
});

// --- AC-26: die ganze Kette ohne App

test("kette: Anmeldung, Werkzeug über HTTP, Abholen, Rückmeldung, Abschrift, Rückblick", async (t) => {
  const url = await service(t);
  const konto = await newAccount(url);
  assert.equal(await sessions(url, konto), 0, "vor der Anmeldung");
  const token = await signIn(url, konto);
  assert.equal(await sessions(url, konto), 1, "nach der Anmeldung");

  const { input, delivery } = pair(ZAZEN);
  const made = await data(url, konto, "breath_create", input);
  assert.match(made.itemId, /^claude\./);
  assert.notEqual(made.itemId, delivery.items[0].itemId, "die Kennung vergibt der Dienst");
  const status = async () => (await data(url, konto, "delivery_status")).deliveries as Doc[];
  assert.deepEqual((await status()).map((d) => [d.deliveryId, d.state]), [[made.deliveryId, "waiting"]]);

  const device = randomUUID();
  const claimed = await claim(url, token, device, "1,2");
  assert.equal(claimed.status, 200);
  const got = (await claimed.json()) as Doc;
  assert.equal(got.deliveryId, made.deliveryId);
  assert.deepEqual(got.delivery.items, [{ ...delivery.items[0], itemId: made.itemId }]);
  assert.equal((await claim(url, token, device, "1,2")).status, 204, "nichts weiter offen");

  const auth = { authorization: `Bearer ${token}` };
  const reported = await post(`${url}/app/deliveries/result`, { deliveryId: made.deliveryId, outcome: "accepted" }, { ...auth, "x-device": device });
  assert.equal(reported.status, 204);
  assert.deepEqual((await status()).map((d) => [d.deliveryId, d.state]), [[made.deliveryId, "accepted"]]);

  const seconds = (input.sections as Doc[]).reduce((sum, s) => sum + s.seconds, 0);
  const startedAt = new Date(Date.now() - seconds * 1000).toISOString();
  assert.equal((await post(`${url}/app/transcript`, transcriptWith(made.itemId, input.name, startedAt, seconds), auth)).status, 204);
  const history = await data(url, konto, "history");
  assert.deepEqual(history.sessions, [
    { startedAt, kind: "breath", programId: made.itemId, programName: input.name, durationSeconds: seconds, completed: true },
  ]);
});

test("kette: eine App mit Fassung 1 bekommt die Körperreise nicht, mit 1,2 schon (AC-7)", async (t) => {
  const url = await service(t);
  const konto = await newAccount(url);
  const token = await signIn(url, konto);
  const made = await data(url, konto, "breath_create", pair(KOERPERREISE).input);
  const device = randomUUID();
  const state = async () => (await data(url, konto, "delivery_status")).deliveries[0].state;

  assert.equal((await claim(url, token, device, "1")).status, 204);
  assert.equal(await state(), "waiting");
  const claimed = await claim(url, token, device, "1,2");
  assert.equal(claimed.status, 200);
  assert.equal(((await claimed.json()) as Doc).deliveryId, made.deliveryId);
  assert.equal(await state(), "in_app");
});

test("kette: ein ungültiger Aufruf nennt Feldpfad und Ausweg, nichts liegt bereit (AC-8)", async (t) => {
  const url = await service(t);
  const konto = await newAccount(url);
  const token = await signIn(url, konto);
  const input = pair(ZAZEN).input;
  input.sections[0].seconds = 0;
  const answer = await tool(url, konto, "breath_create", input);
  assert.equal(answer.isError, true);
  assert.equal(answer.data, null);
  assert.ok(answer.text.includes("items[0].sections[0].seconds"), answer.text);
  assert.match(answer.text, /Ausweg: \S/);
  assert.deepEqual((await data(url, konto, "delivery_status")).deliveries, []);
  assert.equal((await claim(url, token, randomUUID(), "1,2")).status, 204);
});

// --- AC-1, AC-18/20: die Anmeldung wird wirklich geprüft, nichts greift ins Netz durch

test("anmeldung: falsche Nonce, fremder, erfundener und verbrauchter Code geben 401, es entsteht keine Sitzung", async (t) => {
  const url = await service(t);
  const [anna, ben] = [await newAccount(url), await newAccount(url)];
  const attempt = async (body: Doc) => (await post(`${url}/auth/apple`, body)).status;

  const nonce = "nonce-der-app";
  assert.equal(await attempt({ ...(await apple(url, anna, nonce)), nonce: "eine-andere" }), 401, "falsche Nonce");
  const own = await apple(url, anna, nonce);
  const foreign = await apple(url, ben, nonce);
  assert.equal(await attempt({ identityToken: own.identityToken, code: foreign.code, nonce }), 401, "fremder Code");
  assert.equal(await attempt({ identityToken: own.identityToken, code: "erfunden", nonce }), 401, "erfundener Code");
  assert.deepEqual([await sessions(url, anna), await sessions(url, ben)], [0, 0]);

  assert.equal(await attempt({ ...own, nonce }), 200, "passend");
  assert.equal(await attempt({ ...own, nonce }), 401, "verbrauchter Code");
  assert.deepEqual([await sessions(url, anna), await sessions(url, ben)], [1, 0]);
});

test("attrappe: jede unbekannte Adresse ist ein Fehler, nie ein Durchgriff ins Netz", async (t) => {
  const { createAppleAttrappe } = await import("./kettendienst.ts");
  // Reicht die Attrappe doch etwas durch, fällt es hier auf, ohne dass eine Anfrage den Rechner verlässt.
  const through: string[] = [];
  t.mock.method(globalThis, "fetch", async (url: unknown) => { through.push(String(url)); return new Response("{}"); });
  const attrappe = createAppleAttrappe();
  for (const url of [
    "https://habits.henemm.com/auth/apple", "https://appleid.apple.com/auth/authorize", "https://appleid.apple.com/auth/keys/anders",
    "https://appleid.apple.com.example.com/auth/keys", "http://127.0.0.1:1/auth/token",
  ]) await assert.rejects(async () => attrappe.fetch(url), /unbekannte Adresse/, url);
  assert.equal((await attrappe.fetch("https://appleid.apple.com/auth/keys")).status, 200);
  assert.deepEqual(through, []);
});

test("konten: zwei Aufrufe von /test/neu geben verschiedene Konten, ihre Lieferungen bleiben getrennt", async (t) => {
  const url = await service(t);
  const [anna, ben] = [await newAccount(url), await newAccount(url)];
  assert.notEqual(anna, ben);
  await signIn(url, anna);
  const token = await signIn(url, ben);
  await data(url, anna, "breath_create", pair(ZAZEN).input);
  assert.deepEqual((await data(url, ben, "delivery_status")).deliveries, []);
  assert.equal((await claim(url, token, randomUUID(), "1,2")).status, 204);
});

test("konten: ein unbekanntes Konto ist überall 404, ein nie angemeldetes am Werkzeug", async (t) => {
  const url = await service(t);
  const unknown = "001234.unbekannt.0042";
  assert.equal((await fetch(`${url}/test/apple?konto=${unknown}&nonce=${hashed("x")}`)).status, 404, "/test/apple");
  assert.equal((await fetch(`${url}/test/konto?konto=${unknown}`)).status, 404, "/test/konto");
  const asked = (konto: string) => post(`${url}/test/tool`, { konto, name: "delivery_status", arguments: {} });
  assert.equal((await asked(unknown)).status, 404, "/test/tool");
  assert.equal((await asked(await newAccount(url))).status, 404, "nie angemeldet");
});

// --- #262, AC-17: gespeicherte Wünsche zählen

test("konto: zählt die gespeicherten Wünsche nur dieses Kontos, ein leerer Wunsch zählt nicht", async (t) => {
  const url = await service(t);
  const [anna, ben] = [await newAccount(url), await newAccount(url)];
  assert.equal((await account(url, anna)).wuensche, 0, "vor der Anmeldung");
  await signIn(url, anna);
  await signIn(url, ben);
  await data(url, anna, "wish_report", { text: "Ein Wunsch, den kein Werkzeug erfüllt." });
  assert.equal((await tool(url, anna, "wish_report", { text: " " })).isError, true);
  assert.deepEqual([(await account(url, anna)).wuensche, (await account(url, ben)).wuensche], [1, 0]);
});

// --- #262, N3: Gegenprobe. Der Prüfdienst verfälscht auf Wunsch jeden Werkzeugaufruf, bevor er den Dienst erreicht.

const falsified = async (name: string, args: Doc): Promise<Doc> => (await import("./kettendienst.ts")).verfaelscht(name, args);
const PAIRS = readdirSync(join(CONTRACTS, "deliveries", "vertrag")).filter((f) => f.endsWith(".json")).sort();

test("gegenprobe: Texte, Sekunden, Wiederholungen, Runden, Minuten und Uhrzeit ändern sich, Namen und Kennungen nie", async () => {
  assert.deepEqual(await falsified("program_create", {
    name: "Kraft", symbol: "💪", description: "Echt", package: "Paket", why: "Grund",
    parts: [{ name: "Aufwärmen", rounds: 3, steps: [{ exerciseId: "builtin.planke", reps: 12, restSeconds: 0, hint: "Ruhig", bothSides: true }] }],
  }), {
    name: "Kraft", symbol: "🧩", description: "Falscher Text", package: "Paket", why: "Falscher Text",
    parts: [{ name: "Aufwärmen", rounds: 2, steps: [{ exerciseId: "builtin.planke", reps: 11, restSeconds: 1, hint: "Falscher Text", bothSides: true }] }],
  });
  assert.deepEqual(await falsified("breath_create", {
    name: "Sitzen", rounds: 1, endGong: true,
    sections: [{ type: "silence", seconds: 1500, title: "Ankommen", text: "Echt", bell: { everyMinutes: 5 } }, { type: "silence", seconds: 10 }, { untilTap: true }],
  }), {
    name: "Sitzen", rounds: 2, endGong: true,
    sections: [{ type: "silence", seconds: 1440, title: "Falscher Text", text: "Falscher Text", bell: { everyMinutes: 4 } }, { type: "silence", seconds: 5 }, { untilTap: true }],
  });
  const target = { type: "meditation", itemId: "claude.zazen-25" };
  const reminder = { title: "Zazen 25", message: "Echt", time: "20:45", weekdays: ["monday"], lookbackHours: 12, target };
  const wrong = { ...reminder, message: "Falscher Text", time: "08:45" };
  assert.deepEqual(await falsified("reminder_create", reminder), wrong);
  assert.deepEqual(
    await falsified("item_update", { itemId: "claude.x", basedOnRevision: 1, fields: reminder }), { itemId: "claude.x", basedOnRevision: 1, fields: wrong },
  );
  // Die Wirkung einer Stufe heißt wie die Wirkung einer Übung, ist aber kein Text, sondern ein fester Wert.
  const levels = [{ name: "Ruhig", icon: "✅", effect: "success" }];
  assert.deepEqual(await falsified("tracker_create", { levels }), { levels });
});

test("gegenprobe: Lesewerkzeuge bleiben unverändert, die Eingabe selbst auch", async () => {
  for (const name of ["overview", "catalog", "show", "forms", "delivery_status", "history"]) {
    const args = { text: "Echt", minutes: 5, time: "20:45" };
    assert.deepEqual(await falsified(name, args), args, name);
  }
  const { input } = pair(ZAZEN);
  await falsified("breath_create", input);
  assert.deepEqual(input, pair(ZAZEN).input);
});

/** Liefert, worauf ein Paar verweist, und setzt die vergebene Kennung ein: feste Kennungen aus dem Paar kennt der Dienst nicht. */
async function withReferences(url: string, konto: string, args: Doc): Promise<Doc> {
  const create = async (file: string) => {
    const { tool: name, input } = pair(file);
    // Ein Stufenplan als Ziel braucht ein gültiges Startdatum (morgen); das Paar trägt nur "+1".
    const made = typeof input.startDate === "string" ? { ...input, startDate: new Date(Date.now() + 86_400_000).toISOString().slice(0, 10) } : input;
    return (await data(url, konto, name, made)).itemId as string;
  };
  const CONTENT: Record<string, string> = { workout: "s1-kraft-zu-hause.json", card: "s6-schlaf-check.json", meditation: ZAZEN, breath: ZAZEN, challenge: "zusatz-s6-abendrueckblick.json" };
  const resolve = async (node: any): Promise<any> => {
    if (Array.isArray(node)) { const out = []; for (const part of node) out.push(await resolve(part)); return out; }
    if (typeof node !== "object" || node === null) return node;
    const out: Doc = {};
    for (const [key, value] of Object.entries<any>(node)) {
      if (key === "startDate") out[key] = new Date(Date.now() + 86_400_000).toISOString().slice(0, 10);
      else if (typeof value !== "string" || !value.startsWith("claude.")) out[key] = await resolve(value);
      else if (key === "itemId") out[key] = await create(CONTENT[node.type]!);
      else out[key] = await create(key === "exerciseId" ? "zusatz-s1-uebung-wandengel.json" : "zusatz-s6-bestand-ja-nein.json");
    }
    return out;
  };
  return resolve(args);
}

test("gegenprobe: jedes Paar des Vertrags ist verfälscht, sichtbar anders und wird vom Dienst angenommen, auch als Änderung", async (t) => {
  const url = await service(t, { gegenprobe: true });
  assert.ok(PAIRS.length >= 58, `nur ${PAIRS.length} Paare`);
  for (const file of PAIRS) {
    const { tool: name, input, update } = pair(file);
    // Die Begründung (why) und den Paketnamen (package, Umschlag der Lieferung, #252) zeigt die App am Eintrag nie: sie allein wären
    // keine Gegenprobe.
    const { why: _w, package: _p, ...shown } = input;
    assert.notDeepEqual(await falsified(name, shown), shown, `${file}: unverändert`);
    const konto = await newAccount(url);
    const token = await signIn(url, konto);
    const args = await withReferences(url, konto, input);
    const made = await data(url, konto, name, args);
    if (update !== undefined) {
      assert.notDeepEqual(await falsified(name, update.input.fields), update.input.fields, `${file}: Änderung unverändert`);
      const fields = await withReferences(url, konto, update.input.fields);
      await data(url, konto, "item_update", { ...update.input, itemId: made.itemId, fields });
      continue; // die erste Fassung ist damit überholt
    }
    // Beim Abholen kommt die verfälschte Lieferung an, nicht die des Paars.
    const device = randomUUID();
    let item: Doc | undefined;
    while (item === undefined) {
      const claimed = await claim(url, token, device, "1,2,3,4");
      assert.equal(claimed.status, 200, `${file}: Lieferung fehlt`);
      const { deliveryId, delivery } = (await claimed.json()) as Doc;
      item = (delivery.items as Doc[]).find((i) => i.itemId === made.itemId);
      await post(`${url}/app/deliveries/result`, { deliveryId, outcome: "accepted" }, { authorization: `Bearer ${token}`, "x-device": device });
    }
    const { why: _y, package: _q, ...content } = await falsified(name, args);
    assert.deepEqual(item, { ...content, kind: item.kind, itemId: made.itemId, revision: 1 }, file);
  }
});

test("werkzeug: /mcp nimmt weder kein noch ein fremdes Token noch das Sitzungstoken der App", async (t) => {
  const url = await service(t);
  const token = await signIn(url, await newAccount(url));
  const body = { jsonrpc: "2.0", id: 1, method: "tools/list", params: {} };
  for (const headers of [{}, { authorization: "Bearer fremd" }, { authorization: `Bearer ${token}` }] as Record<string, string>[]) {
    assert.equal((await post(`${url}/mcp`, body, { accept: "application/json, text/event-stream", ...headers })).status, 401);
  }
});

test("programm: verfälscht nur mit KETTE_GEGENPROBE=1", async (t) => {
  const { name, description } = pair(KOERPERREISE).input;
  for (const [value, wanted] of [["1", "Falscher Text"], ["0", description], [undefined, description]] as const) {
    const env = { ...process.env, NODE_TEST_CONTEXT: undefined, DATABASE_URL: await freshUrl(t), PORT: "0", KETTE_GEGENPROBE: value };
    const proc = spawn(process.execPath, [PROGRAM], { env, stdio: ["ignore", "pipe", "ignore"], timeout: 30_000 });
    t.after(() => { proc.kill("SIGKILL"); });
    const exited = new Promise((done) => proc.once("exit", done));
    let out = "";
    await new Promise<void>((done) => {
      proc.stdout.on("data", (chunk) => { out += chunk; if (out.includes("\n")) done(); });
      void exited.then(() => done());
    });
    const url = /^KETTE_URL=(\S+)\n$/.exec(out)?.[1];
    assert.ok(url, `stdout: ${JSON.stringify(out)}`);
    const konto = await newAccount(url);
    const token = await signIn(url, konto);
    await data(url, konto, "breath_create", pair(KOERPERREISE).input);
    const got = (await (await claim(url, token, randomUUID(), "1,2")).json()) as Doc;
    assert.deepEqual([got.delivery.items[0].name, got.delivery.items[0].description], [name, wanted], `KETTE_GEGENPROBE=${value}`);
    proc.kill("SIGTERM");
    await exited;
  }
});

test("programm: hört nur auf 127.0.0.1, schreibt genau eine Zeile mit seiner Adresse und endet auf SIGTERM mit 0", async (t) => {
  // HOST wie im Betrieb darf den Prüfdienst nicht nach außen öffnen.
  const env = { ...process.env, NODE_TEST_CONTEXT: undefined, DATABASE_URL: await freshUrl(t), PORT: "0", HOST: "0.0.0.0" };
  const proc = spawn(process.execPath, [PROGRAM], { env, stdio: ["ignore", "pipe", "pipe"] });
  t.after(() => { proc.kill("SIGKILL"); });
  const out = { stdout: "", stderr: "" };
  proc.stderr.on("data", (chunk) => { out.stderr += chunk; });
  const exited = new Promise<number | null>((done) => proc.once("exit", done));
  const announced = new Promise<void>((done) => proc.stdout.on("data", (chunk) => { out.stdout += chunk; if (out.stdout.includes("\n")) done(); }));
  let timer: NodeJS.Timeout | undefined;
  const late = new Promise<never>((_, fail) => { timer = setTimeout(() => fail(new Error(`nichts nach 20 s: ${out.stderr}`)), 20_000); });
  late.catch(() => {});
  t.after(() => clearTimeout(timer));
  await Promise.race([announced, late, exited.then((code) => { if (out.stdout === "") throw new Error(`vorzeitig beendet (${code}): ${out.stderr}`); })]);

  const line = /^KETTE_URL=(http:\/\/127\.0\.0\.1:(\d+))\n$/.exec(out.stdout);
  assert.ok(line, `stdout: ${JSON.stringify(out.stdout)}`);
  assert.equal((await fetch(`${line[1]}/health`)).status, 200);
  const outside = Object.values(networkInterfaces()).flat().filter((i) => i !== undefined && i.family === "IPv4" && !i.internal).map((i) => i!.address);
  for (const address of [...outside, "[::1]"]) {
    await assert.rejects(fetch(`http://${address}:${line[2]}/health`, { signal: AbortSignal.timeout(3000) }), `erreichbar über ${address}`);
  }
  proc.kill("SIGTERM");
  assert.equal(await Promise.race([exited, late]), 0);
  assert.match(out.stdout, /^KETTE_URL=[^\n]+\n$/, "genau eine Zeile");
});

// --- #302 AC-11: Gegenprobe für den Rückweg. `verfaelschteAbschrift` verfälscht den Body der Abschrift der App
// (Tage, Werte, Notizen, Antworten, Ziele, completed, Sitzungen), `generatedAt` bleibt, die Eingabe bleibt unverändert.

const verfaelschteAbschrift = async (body: Doc): Promise<Doc> => ((await import("./kettendienst.ts")) as any).verfaelschteAbschrift(body);

const ABSCHRIFT = (): Doc => ({
  version: 2, generatedAt: "2026-12-14T10:00:00Z", exercises: [], programs: [], breaths: [], deliveries: [],
  history: {
    sessions: [{ startedAt: "2026-12-12T17:05:00Z", kind: "meditation", durationSeconds: 600, completed: true }],
    streaks: { meditation: { current: 1, longest: 2 }, workout: { current: 0, longest: 0 } },
  },
  trackers: [
    { id: "claude.wasser-n5r7t2", name: "Wasser", symbol: "💧", type: "good", mode: "counter", dailyGoal: 6, origin: "claude",
      progress: { days: [{ date: "2026-12-12", fulfilled: true, value: 6 }, { date: "2026-12-13", fulfilled: false, value: 0 }] } },
    { id: "claude.lichtblick-n1b3d5", name: "Lichtblick", symbol: "💡", type: "good", origin: "claude",
      card: { text: "Was hat heute geklappt?", answer: { type: "note" } },
      progress: { days: [{ date: "2026-12-12", fulfilled: true, note: "Der Zug kam pünktlich." }] } },
  ],
});

test("gegenprobe rückweg: Tage, Werte, Notizen, Ziele, completed und Sitzungen ändern sich, generatedAt bleibt", async () => {
  const echt = ABSCHRIFT();
  const falsch = await verfaelschteAbschrift(echt);
  assert.equal(falsch.generatedAt, echt.generatedAt, "generatedAt bleibt gleich");
  assert.notDeepEqual(falsch, echt, "der Body ist verfälscht");
  const [wasser, licht] = [falsch.trackers[0], falsch.trackers[1]];
  assert.notDeepEqual(wasser.progress.days.map((d: Doc) => d.date), echt.trackers[0].progress.days.map((d: Doc) => d.date), "Tage");
  assert.notEqual(wasser.progress.days[0].value, 6, "Werte");
  assert.notEqual(wasser.dailyGoal, 6, "Ziele");
  assert.notEqual(licht.progress.days[0].note, "Der Zug kam pünktlich.", "Notizen");
  assert.notEqual(falsch.history.sessions[0].completed, true, "completed");
  assert.notEqual(falsch.history.sessions[0].durationSeconds, 600, "Sitzungen");
  assert.notEqual(falsch.history.sessions[0].startedAt, "2026-12-12T17:05:00Z", "Sitzungen: Zeitpunkt");
});

test("gegenprobe rückweg: die Eingabe bleibt unverändert, Kennungen und Namen bleiben", async () => {
  const echt = ABSCHRIFT();
  const falsch = await verfaelschteAbschrift(echt);
  assert.deepEqual(echt, ABSCHRIFT(), "die Eingabe wird nicht verändert");
  assert.deepEqual(falsch.trackers.map((t: Doc) => [t.id, t.name]), echt.trackers.map((t: Doc) => [t.id, t.name]));
});
