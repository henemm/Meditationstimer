// #267 D4 (AC-25): gekürzte Abschriften der App am Dienst: TDD RED, bis die App-Seite die Goldendateien liefert.
// Spec: DOCS/specs/features/feature-267-rueckmeldung-gewohnheiten.md (AC-25), Schnittstelle: DOCS/context/feat-267-schnittstelle-d4.md
// Die Dateien baut die App (TranscriptBuilder, Byte-Vergleich im App-Test); hier werden sie über die echte Route mit Anmeldung gesendet.
import { test } from "node:test";
import assert from "node:assert/strict";
import { createHash, randomUUID } from "node:crypto";
import { existsSync, readFileSync } from "node:fs";
import { join } from "node:path";
import pg from "pg";
import type { Doc, T } from "./mcp-client.ts";

const GOLDEN_DIR = join(import.meta.dirname, "..", "..", "Contracts", "transcript", "app-generated");
const read = (name: string): Doc => {
  const file = join(GOLDEN_DIR, name);
  assert.ok(existsSync(file), `${name} fehlt in Contracts/transcript/app-generated/ (die App erzeugt sie)`);
  return JSON.parse(readFileSync(file, "utf8"));
};

// Eigenes Schema je Test, als Adresse: der Prüfdienst baut seinen Pool selbst (wie kettendienst.test.ts).
async function freshUrl(t: T): Promise<string> {
  const base = process.env["DATABASE_URL"];
  assert.ok(base, "DATABASE_URL fehlt");
  const schema = `t_${randomUUID().replaceAll("-", "")}`;
  const admin = new pg.Pool({ connectionString: base });
  await admin.query(`CREATE SCHEMA ${schema}`);
  t.after(async () => { await admin.query(`DROP SCHEMA ${schema} CASCADE`); await admin.end(); });
  const url = new URL(base);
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
const hashed = (raw: string) => createHash("sha256").update(raw).digest("hex");

async function signedIn(url: string): Promise<{ konto: string; token: string }> {
  const konto = ((await (await post(`${url}/test/neu`, {})).json()) as Doc).konto as string;
  const nonce = randomUUID();
  const apple = (await (await fetch(`${url}/test/apple?${new URLSearchParams({ konto, nonce: hashed(nonce) })}`)).json()) as Doc;
  const res = await post(`${url}/auth/apple`, { ...apple, nonce });
  assert.equal(res.status, 200, "/auth/apple");
  return { konto, token: ((await res.json()) as Doc).sessionToken };
}
async function historyOf(url: string, konto: string): Promise<Doc> {
  const answer = (await (await post(`${url}/test/tool`, { konto, name: "history", arguments: {} })).json()) as Doc;
  assert.equal(answer.isError, false, answer.text);
  return answer.data;
}

type Case = { file: string; check: (doc: Doc) => void };
const CASES: Case[] = [
  { file: "habits-gekuerzt-ab-tag.json", check: (doc) => {
    assert.match(String(doc.shortened?.trackersFrom), /^\d{4}-\d{2}-\d{2}$/, "Datei trägt shortened.trackersFrom nicht");
  } },
  { file: "habits-gekuerzt-ohne-tage.json", check: (doc) => {
    assert.ok((doc.shortened?.omitted ?? []).includes("trackerDays"), "Datei trägt shortened.omitted mit trackerDays nicht");
  } },
];

for (const { file, check } of CASES) {
  /// Verhalten: Die von der App gebaute, gekürzte Abschrift wird über die echte Route angenommen, und der Rückblick nennt die Kürzung unverändert.
  test(`gekürzte Abschrift ${file}: über die echte Route angenommen, history zeigt shortened unverändert`, async (t) => {
    const doc = read(file);
    assert.equal(doc.version, 2, `${file}: Fassung 2 erwartet`);
    check(doc); // der Test beweist nur etwas, wenn die Datei den Vermerk wirklich trägt
    const url = await service(t);
    const { konto, token } = await signedIn(url);
    const sent = await post(`${url}/app/transcript`, doc, { authorization: `Bearer ${token}`, "x-device": randomUUID() });
    assert.equal(sent.status, 204, `${file}: Dienst nimmt die Abschrift an`);
    const history = await historyOf(url, konto);
    assert.deepEqual(history.shortened, doc.shortened, `${file}: Vermerk im Rückblick unverändert`);
    // Gegenprobe: ohne Anmeldung wird dieselbe Abschrift nicht angenommen
    const anon = await post(`${url}/app/transcript`, doc, { "x-device": randomUUID() });
    assert.equal(anon.status, 401, "ohne Anmeldung abgelehnt");
  });
}
