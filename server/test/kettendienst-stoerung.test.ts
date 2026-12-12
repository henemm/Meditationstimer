// #267 D5 (AC-20 in der Kette): Störschalter des Prüfdienstes. Nur Prüfwerkzeug, nie im Betrieb.
// Schnittstelle: POST /test/stoerung {"an": true|false} -> 200 {"an", "abgelehnt"}; GET /test/stoerung -> 200 {"an", "abgelehnt"}.
// Solange der Schalter an ist, bekommt jeder POST auf /app/transcript 503 und zählt in `abgelehnt`; alles andere läuft weiter.
import { test } from "node:test";
import assert from "node:assert/strict";
import { createHash, randomUUID } from "node:crypto";
import { readFileSync } from "node:fs";
import { join } from "node:path";
import pg from "pg";
import type { T } from "./mcp-client.ts";

type Doc = Record<string, any>;
const EMPTY: Doc = JSON.parse(readFileSync(join(import.meta.dirname, "..", "..", "Contracts", "transcript", "app-generated", "empty.json"), "utf8"));

async function freshUrl(t: T): Promise<string> {
  const baseUrl = process.env["DATABASE_URL"];
  assert.ok(baseUrl, "DATABASE_URL fehlt");
  const schema = `t_${randomUUID().replaceAll("-", "")}`;
  const admin = new pg.Pool({ connectionString: baseUrl });
  await admin.query(`CREATE SCHEMA ${schema}`);
  t.after(async () => { await admin.query(`DROP SCHEMA ${schema} CASCADE`); await admin.end(); });
  const url = new URL(baseUrl);
  url.searchParams.set("options", `-c search_path=${schema}`);
  return url.href;
}
async function service(t: T): Promise<string> {
  const { startKettendienst } = await import("./kettendienst.ts");
  const running = await startKettendienst({ databaseUrl: await freshUrl(t) });
  t.after(() => running.close());
  await running.ready;
  return running.url;
}
const post = (url: string, body: unknown, headers: Record<string, string> = {}) =>
  fetch(url, { method: "POST", headers: { "content-type": "application/json", ...headers }, body: JSON.stringify(body) });

async function signIn(url: string): Promise<{ konto: string; token: string }> {
  const konto = ((await (await post(`${url}/test/neu`, {})).json()) as Doc).konto as string;
  const nonce = randomUUID();
  const apple = (await (await fetch(`${url}/test/apple?${new URLSearchParams({ konto, nonce: createHash("sha256").update(nonce).digest("hex") })}`)).json()) as Doc;
  const res = await post(`${url}/auth/apple`, { ...apple, nonce });
  assert.equal(res.status, 200, "/auth/apple");
  return { konto, token: ((await res.json()) as Doc).sessionToken };
}
const stoerung = async (url: string, an: boolean): Promise<Doc> => {
  const res = await post(`${url}/test/stoerung`, { an });
  assert.equal(res.status, 200, "POST /test/stoerung");
  return (await res.json()) as Doc;
};
const abschrift = (url: string, token: string, generatedAt: string) =>
  post(`${url}/app/transcript`, { ...EMPTY, generatedAt }, { authorization: `Bearer ${token}`, "x-device": "stoerung-test" });

/// Verhalten: Mit Störung an bekommt die Abschrift 503 und wird nicht gespeichert; nach dem Ausschalten wird dieselbe Abschrift angenommen.
test("Störschalter: an = Abschriften bekommen 503 und werden gezählt, aus = angenommen", async (t) => {
  const url = await service(t);
  const { token } = await signIn(url);
  assert.deepEqual(await (await fetch(`${url}/test/stoerung`)).json(), { an: false, abgelehnt: 0 }, "Anfangszustand: aus, nichts abgelehnt");
  assert.deepEqual(await stoerung(url, true), { an: true, abgelehnt: 0 });
  assert.equal((await abschrift(url, token, "2026-12-09T19:00:00Z")).status, 503, "mit Störung an");
  assert.equal((await abschrift(url, token, "2026-12-09T19:00:01Z")).status, 503, "mit Störung an, zweite");
  assert.deepEqual(await (await fetch(`${url}/test/stoerung`)).json(), { an: true, abgelehnt: 2 });
  assert.deepEqual(await stoerung(url, false), { an: false, abgelehnt: 2 });
  assert.equal((await abschrift(url, token, "2026-12-09T19:00:02Z")).status, 204, "nach dem Ausschalten wird angenommen");
});

/// Verhalten: Die Störung trifft nur Abschriften; Anmeldung und Rückblick laufen weiter, und andere Methoden werden abgewiesen.
test("Störschalter: betrifft nur Abschriften, nicht /health, nicht den Rückblick; falsche Methode und falscher Inhalt werden abgewiesen", async (t) => {
  const url = await service(t);
  const { konto, token } = await signIn(url);
  assert.equal((await abschrift(url, token, "2026-12-09T19:00:00Z")).status, 204, "Vorbereitung: eine Abschrift liegt am Dienst");
  await stoerung(url, true);
  assert.equal((await fetch(`${url}/health`)).status, 200, "/health bleibt erreichbar");
  const answer = (await (await post(`${url}/test/tool`, { konto, name: "history", arguments: {} })).json()) as Doc;
  assert.equal(answer.isError, false, "history bleibt erreichbar");
  assert.equal((await fetch(`${url}/test/stoerung`, { method: "PUT" })).status, 405, "nur GET und POST");
  assert.equal((await post(`${url}/test/stoerung`, { an: "ja" })).status, 400, "an muss ein Wahrheitswert sein");
});
