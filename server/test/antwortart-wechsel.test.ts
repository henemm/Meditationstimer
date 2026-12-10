// S12 Wirkungsnachweis, Schnitt 0 (Issue #229): Der Dienst lehnt den Wechsel der Antwortart einer Gewohnheit ab (AC-7d), TDD RED.
// Spec: DOCS/specs/features/feature-229-0-ketten-geruest-nebenbefunde.md, Entscheidung 3 und S0-7.
// Echter Weg über die Dienst-Werkzeuge: tracker_create, dann item_update. Absichtlich ohne ./kette.ts (die Datei entsteht erst in der Umsetzung).
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { join } from "node:path";
import type pg from "pg";
import { migrate } from "../src/migrate.ts";
import { listDeliveries } from "../src/deliveries.ts";
import { putTranscript } from "../src/transcripts.ts";
import { freshPool } from "./db.ts";
import { call, connect, type Doc, type T } from "./mcp-client.ts";

const root = join(import.meta.dirname, "..", "..");
const migrations = join(import.meta.dirname, "..", "migrations");
const HENNING = "henning";

const input = (file: string): Doc => JSON.parse(readFileSync(join(root, "Contracts", "deliveries", "vertrag", file), "utf8")).input;
/** Gewohnheit mit Skala (Schlaf-Check) und mit Notiz (Dankbarkeit), beide aus den Paaren des Vertrags. */
const scaleInput = (): Doc => input("s6-schlaf-check.json");
const noteInput = (): Doc => input("zusatz-s6-dankbarkeit.json");
/** Eingabe ohne Antwort: ein einfacher Zähler. */
const counterInput = (): Doc => ({ name: "Wasser", symbol: "💧", type: "good", mode: "counter", dailyGoal: 6, why: "Mehr trinken." });
const fieldsOf = (doc: Doc): Doc => { const { why: _w, ...rest } = doc; return rest; };

async function migrated(t: T): Promise<pg.Pool> {
  const pool = await freshPool(t);
  await migrate(pool, migrations);
  return pool;
}
const count = async (pool: pg.Pool) => (await listDeliveries(pool, HENNING)).length;

/** Legt die erste Fassung an und schickt dann `fields` als Aktualisierung (Revision 1 -> 2). */
async function createThenUpdate(t: T, first: Doc, fields: Doc) {
  const pool = await migrated(t);
  const client = await connect(t, pool, HENNING);
  const created = await call(client, "tracker_create", first);
  assert.equal(created.isError, false, `Ausgangslieferung abgelehnt: ${created.text}`);
  const before = await count(pool);
  const result = await call(client, "item_update", { itemId: JSON.parse(created.text).itemId, basedOnRevision: 1, why: "Anders.", fields });
  return { pool, before, ...result };
}

async function assertRefused(r: Awaited<ReturnType<typeof createThenUpdate>>, grund: string) {
  assert.equal(r.isError, true, `wurde angenommen: ${r.text}`);
  assert.match(r.text, /Die Lieferung wurde abgelehnt, nichts wurde gespeichert/);
  assert.ok(r.text.includes("/items/0/answer/type"), `Pfad fehlt in: ${r.text}`);
  assert.ok(r.text.includes(grund), `Grund „${grund}“ fehlt in: ${r.text}`);
  assert.match(r.text, /Ausweg:/);
  assert.equal(await count(r.pool), r.before, "nichts gespeichert");
}

test("testWechselSkalaZuNotizWirdAbgelehntMitFeldpfadGrundUndAusweg", async (t) => {
  const fields = { ...fieldsOf(scaleInput()), answer: { type: "note" } };
  const r = await createThenUpdate(t, scaleInput(), fields);
  await assertRefused(r, "Die Antwortart einer Gewohnheit lässt sich nicht ändern (bisher „scale“, jetzt „note“).");
  assert.ok(
    r.text.includes("Ausweg: Behalte „scale“ in der Aktualisierung, oder ziehe die Gewohnheit mit item_withdraw zurück und liefere sie mit neuer itemId neu."),
    `Ausweg fehlt in: ${r.text}`,
  );
});

test("testWechselNotizZuSkalaWirdAbgelehnt", async (t) => {
  const fields = { ...fieldsOf(noteInput()), answer: { type: "scale" } };
  const r = await createThenUpdate(t, noteInput(), fields);
  await assertRefused(r, "(bisher „note“, jetzt „scale“)");
  assert.ok(r.text.includes("Behalte „note“ in der Aktualisierung"), `Ausweg nennt die bisherige Antwortart nicht: ${r.text}`);
});

test("testAntwortEntferntWirdAbgelehnt: vorher eine Antwort, jetzt keine", async (t) => {
  const r = await createThenUpdate(t, scaleInput(), fieldsOf(counterInput()));
  await assertRefused(r, "(bisher „scale“, jetzt ohne Antwort)");
});

test("testAntwortNeuHinzugekommenWirdAbgelehnt: vorher keine Antwort, jetzt eine", async (t) => {
  const fields = { ...fieldsOf(scaleInput()) };
  const r = await createThenUpdate(t, counterInput(), fields);
  await assertRefused(r, "(bisher ohne Antwort, jetzt „scale“)");
});

test("testGleicheAntwortartWirdAngenommen: dieselbe Antwortart bleibt änderbar (Revision 2)", async (t) => {
  const fields = { ...fieldsOf(scaleInput()), text: "Wie erholt bist du heute aufgewacht?" };
  const r = await createThenUpdate(t, scaleInput(), fields);
  assert.equal(r.isError, false, r.text);
  assert.equal(JSON.parse(r.text).revision, 2);
  assert.equal(await count(r.pool), r.before + 1);
});

test("testAbgelehnterWechselSpeichertNichts: Anzahl und Inhalt der Lieferungen bleiben unverändert", async (t) => {
  const r = await createThenUpdate(t, scaleInput(), { ...fieldsOf(scaleInput()), answer: { type: "note" } });
  assert.equal(r.isError, true, `wurde angenommen: ${r.text}`);
  const rows = await listDeliveries(r.pool, HENNING);
  assert.equal(rows.length, r.before);
  assert.equal(rows.length, 1);
  assert.equal(((rows[0]!.delivery as Doc).items as Doc[])[0]!.revision, 1, "es gibt keine Revision 2");
});

// ---------- #233, zweite rote Phase (AC-G50): Nebenbefunde F004 und F006 ----------

/** Verhalten: Ist die Antwortart kein Text (hier die Zahl 5), meldet der Dienst den Grund des Prüfers am Feld der Antwortart und behauptet nicht, die Antwort sei entfernt worden. */
test("testNichtTextAntwortartMeldetPrueferGrund", async (t) => {
  const fields = { ...fieldsOf(scaleInput()), answer: { type: 5 } };
  const r = await createThenUpdate(t, scaleInput(), fields);
  assert.equal(r.isError, true, `wurde angenommen: ${r.text}`);
  assert.ok(r.text.split("\n").some((line) => line.startsWith("/items/0/answer/type (")), `Feldpfad /items/0/answer/type erwartet, Antwort: ${r.text}`);
  assert.ok(!r.text.includes("ohne Antwort"), `falscher Grund „ohne Antwort“ in: ${r.text}`);
  assert.ok(!r.text.includes("lässt sich nicht ändern"), `Antwortart-Wechsel gemeldet statt Prüfer-Grund: ${r.text}`);
  assert.match(r.text, /Ausweg:/);
  assert.equal(await count(r.pool), r.before, "nichts gespeichert");
});

/** Verhalten (#229 Runde 3, AC-15; F008 aus #233): Ist `answer` in der Aktualisierung vorhanden, aber kein Objekt, nennt die Ablehnung den Formfehler an `answer`, nicht einen Wechsel der Antwortart. */
for (const [name, answer] of [["Zahl", 5], ["Null", null], ["Text", "scale"]] as [string, unknown][]) {
  test(`testAnswerAls${name}MeldetFormfehler`, async (t) => {
    const r = await createThenUpdate(t, scaleInput(), { ...fieldsOf(scaleInput()), answer });
    assert.equal(r.isError, true, `wurde angenommen: ${r.text}`);
    assert.ok(!r.text.includes("lässt sich nicht ändern"), `Antwortart-Wechsel gemeldet statt Formfehler: ${r.text}`);
    assert.ok(r.text.split("\n").some((line) => line.startsWith("/items/0/answer (")), `Feldpfad /items/0/answer erwartet, Antwort: ${r.text}`);
    assert.equal(await count(r.pool), r.before, "nichts gespeichert");
  });
}

/** Verhalten: Kennt der Dienst die höchste Fassung nur aus der Abschrift der App (keine eigene Lieferung), vergleicht er die Antwortart nicht und nimmt die Aktualisierung an; die App entscheidet beim Anwenden. */
test("testAbschriftNurUebergehtDenVergleich", async (t) => {
  const pool = await migrated(t);
  const TRACKER_ID = "claude.wasser-n5r7t2";
  const transcript = JSON.parse(readFileSync(join(root, "Contracts", "transcript", "v2", "valid", "full.json"), "utf8")).transcript;
  transcript.generatedAt = new Date().toISOString();
  // Zähler ohne Antwort, von Claude geliefert und in der App aktiv; im Dienst liegt dazu keine Lieferung.
  transcript.trackers = [{
    id: TRACKER_ID, name: "Wasser", symbol: "💧", type: "good", mode: "counter", dailyGoal: 6, origin: "claude", revision: 1, state: "active",
    deliveredAt: new Date(Date.now() - 3 * 24 * 3_600_000).toISOString(),
  }];
  transcript.challenges = [];
  assert.equal(await putTranscript(pool, HENNING, transcript), "stored");
  assert.equal(await count(pool), 0, "höchste Fassung steht nur in der Abschrift");
  const client = await connect(t, pool, HENNING);
  // Die neue Fassung trägt eine Antwort (Skala). Gegen eine eigene Lieferung ohne Antwort wäre das ein Wechsel (testAntwortNeuHinzugekommenWirdAbgelehnt).
  const { text, isError } = await call(client, "item_update", { itemId: TRACKER_ID, basedOnRevision: 1, why: "Anders.", fields: fieldsOf(scaleInput()) });
  assert.equal(isError, false, `ohne eigene Lieferung gibt es keinen Vergleich der Antwortart: ${text}`);
  assert.equal(JSON.parse(text).revision, 2);
  assert.equal(await count(pool), 1);
});
