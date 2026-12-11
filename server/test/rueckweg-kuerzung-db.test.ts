// #267 D3 Vermerk bei Kürzung (`shortened`) in der Datenbank: Abschrift speichern, Rückblick, Datenschutzgrenze (Migration 010).
// Spec: DOCS/specs/features/feature-267-rueckmeldung-gewohnheiten.md (AC-19), Schnittstelle: DOCS/context/feat-267-schnittstelle-d3.md
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import { join } from "node:path";
import type pg from "pg";
import { migrate } from "../src/migrate.ts";
import { appRoutes } from "../src/app-routes.ts";
import { getTranscript } from "../src/transcripts.ts";
import { freshPool } from "./db.ts";
import { connect, json as toolJson, type Doc, type T } from "./mcp-client.ts";

const root = join(import.meta.dirname, "..", "..");
const migrations = join(import.meta.dirname, "..", "migrations");
const ACC = "konto-a";
const FROM = "shortened-from-and-challenges";
const OMITTED = "shortened-omitted-trackers-and-challenges";

async function example(name: string): Promise<Doc> {
  return JSON.parse(await readFile(join(root, "Contracts", "transcript", "v2", "valid", `${name}.json`), "utf8")).transcript;
}

async function setup(t: T): Promise<{ pool: pg.Pool; routes: ReturnType<typeof appRoutes> }> {
  const pool = await freshPool(t);
  await migrate(pool, migrations);
  return { pool, routes: appRoutes({ pool, appAccount: async () => ACC }) };
}

async function send(routes: ReturnType<typeof appRoutes>, doc: Doc): Promise<number> {
  const req = new Request("http://localhost/app/transcript", {
    method: "POST",
    headers: { "X-Device": "geraet-1", "Content-Type": "application/json" },
    body: JSON.stringify(doc),
  });
  return (await routes["/app/transcript"](req)).status;
}

for (const name of [FROM, OMITTED]) {
  /// Verhalten: Eine gekürzte Abschrift wird gespeichert, und der Rückblick nennt die Kürzung unverändert.
  test(`gekürzte Abschrift (${name}): gespeichert, history liefert shortened unverändert`, async (t) => {
    const { pool, routes } = await setup(t);
    const doc = await example(name);
    assert.ok(doc.shortened, "Beispiel trägt shortened");
    assert.equal(await send(routes, doc), 204);
    assert.deepEqual(await getTranscript(pool, ACC) as unknown, doc);
    const history = await toolJson(await connect(t, pool, ACC), "history");
    assert.deepEqual(history.shortened, doc.shortened);
  });
}

/// Verhalten: Fassung 1 darf keinen Vermerk tragen; die Datenbank selbst lehnt ab.
test("Datenschutz DB: shortened in Fassung 1 wird von der Datenbank abgelehnt (23514)", async (t) => {
  const { pool } = await setup(t);
  const at = "2026-11-13T10:00:00Z";
  const v1 = { version: 1, generatedAt: at, exercises: [], programs: [], breaths: [], deliveries: [], shortened: { omitted: ["challenges"] } };
  await assert.rejects(
    pool.query("INSERT INTO transcripts (account_id, doc, generated_at, received_at) VALUES ($1, $2::jsonb, $3, now())", ["konto-v1", JSON.stringify(v1), at]),
    (error: unknown) => (error as { code?: string }).code === "23514",
  );
});

/// Verhalten: Eine spätere ungekürzte Abschrift ersetzt die gekürzte; der Rückblick nennt dann keine Kürzung mehr.
test("ungekürzte Abschrift ersetzt die gekürzte: shortened fehlt in history", async (t) => {
  const { pool, routes } = await setup(t);
  const kurz = await example(FROM);
  assert.equal(await send(routes, kurz), 204);
  const voll: Doc = { ...kurz, generatedAt: "2026-11-13T11:00:00Z" };
  delete voll.shortened;
  assert.equal(await send(routes, voll), 204);
  assert.equal("shortened" in ((await getTranscript(pool, ACC)) as Doc), false);
  const history = await toolJson(await connect(t, pool, ACC), "history");
  assert.equal("shortened" in history, false);
});
