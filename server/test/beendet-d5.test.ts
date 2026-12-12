// #267 D5 (AC-23): vorzeitig beendeter Stufenplan (`ended`) am Dienst: TDD RED.
// Spec: DOCS/specs/features/feature-267-rueckmeldung-gewohnheiten.md (AC-23, Implementation Details 7, Dienst).
// Reine Funktionen (checkTranscript, historyDoc), die Werkzeugliste und die von der App gebaute Goldendatei über die echte Route.
import { test } from "node:test";
import assert from "node:assert/strict";
import { createHash, randomUUID } from "node:crypto";
import { existsSync, readFileSync } from "node:fs";
import { join } from "node:path";
import pg from "pg";
import { historyDoc } from "../src/history.ts";
import { migrate } from "../src/migrate.ts";
import { checkTranscript } from "../src/transcripts.ts";
import { freshPool } from "./db.ts";
import { connect } from "./mcp-client.ts";

type Doc = Record<string, any>;
const STREAKS = { meditation: { current: 0, longest: 0 }, workout: { current: 0, longest: 0 } };
const base = (generatedAt: string, extra: Doc = {}): Doc =>
  ({ version: 2, generatedAt, exercises: [], programs: [], breaths: [], deliveries: [], history: { sessions: [], streaks: STREAKS }, ...extra });

type Stage = { days: number; goal?: boolean };
/** Ein Stufenplan ab `start`; `days` = gemeldete Tage (Datum, Status), `ended` optional. */
function plan(start: string, stages: Stage[], days: Doc[], ended?: string): Doc {
  return {
    id: "claude.ende-g5m1s6", title: "Ende", symbol: "🌙", startDate: start,
    stages: stages.map((s) => ({
      days: s.days,
      content: s.goal === true
        ? { type: "goal", goal: { type: "tracker", trackerId: "builtin.noalc" } }
        : { type: "impulses", impulses: Array.from({ length: s.days }, (_, i) => ({ text: `Tag ${i + 1}: Ein Schritt.`, moment: "day" })) },
    })),
    origin: "claude", revision: 1, state: "active", deliveredAt: "2026-11-01T10:00:00Z",
    progress: { days, extendedBy: 0 },
    ...(ended === undefined ? {} : { ended }),
  };
}
const done = (date: string, note?: string): Doc => ({ date, status: "done", ...(note === undefined ? {} : { note }) });
const open = (date: string): Doc => ({ date, status: "open" });
const FUENF: Stage[] = [{ days: 5 }];

/** Rückblick mit genau einem Stufenplan; liefert dessen Zeile. */
function row(generatedAt: string, p: Doc): Doc {
  const doc = base(generatedAt, { challenges: [p] });
  assert.equal(checkTranscript(doc), undefined, "Testaufbau muss gültig sein");
  const result = historyDoc(doc as any, {});
  assert.equal(typeof result, "object", `historyDoc lehnt ab: ${String(result)}`);
  return (result as Doc).challenges[0];
}

// ---------------------------------------------------------------------------------------------------------------------------------
// Prüfung

const gueltig = () => plan("2026-12-01", FUENF, [done("2026-12-01", "Eins"), open("2026-12-02")], "2026-12-02");

test("ended: Kontrolle, ein beendeter Plan mit gültigem ended wird angenommen", () => {
  assert.equal(checkTranscript(base("2026-12-10T12:00:00Z", { challenges: [gueltig()] })), undefined);
});

/** Lehnt der Dienst die Abschrift ab und nennt der Grund `ended` oder den Pfad? Vorher muss die Kontrolle (gültiges ended) durchgehen. */
function lehntAb(generatedAt: string, geaendert: Doc, grund: RegExp): void {
  const kontrolle = base(generatedAt, { challenges: [gueltig()] });
  assert.equal(checkTranscript(kontrolle), undefined, "Kontrolle mit gültigem ended wird noch nicht angenommen");
  const reason = checkTranscript(base(generatedAt, { challenges: [geaendert] }));
  assert.equal(typeof reason, "string", "Abschrift muss abgelehnt werden");
  assert.match(reason as string, grund);
}

test("ended vor startDate wird mit Pfad abgelehnt", () => {
  lehntAb("2026-12-10T12:00:00Z", plan("2026-12-03", FUENF, [], "2026-12-02"), /ended/);
});

test("ended nach UTC-Tag von generatedAt + 1 wird mit Pfad abgelehnt; genau + 1 und der Starttag selbst sind gültig", () => {
  lehntAb("2026-12-10T12:00:00Z", plan("2026-12-01", FUENF, [done("2026-12-01")], "2026-12-12"), /ended/);
  assert.equal(checkTranscript(base("2026-12-10T12:00:00Z", { challenges: [plan("2026-12-01", FUENF, [done("2026-12-01")], "2026-12-11")] })), undefined, "UTC-Tag + 1");
  assert.equal(checkTranscript(base("2026-12-10T12:00:00Z", { challenges: [plan("2026-12-01", FUENF, [open("2026-12-01")], "2026-12-01")] })), undefined, "ended = startDate");
});

test("Tage nach ended werden mit Pfad abgelehnt", () => {
  lehntAb("2026-12-10T12:00:00Z", plan("2026-12-01", FUENF, [done("2026-12-01"), done("2026-12-02"), open("2026-12-03")], "2026-12-02"), /ended|progress|days/);
});

test("ended, das kein Datum JJJJ-MM-TT ist, wird abgelehnt", () => {
  lehntAb("2026-12-10T12:00:00Z", plan("2026-12-01", FUENF, [done("2026-12-01")], "02.12.2026"), /ended/);
});

test("Alte Abschriften ohne ended bleiben gültig (Gegenprobe)", () => {
  assert.equal(checkTranscript(base("2026-12-10T12:00:00Z", { challenges: [plan("2026-12-01", FUENF, [done("2026-12-01")])] })), undefined);
});

// ---------------------------------------------------------------------------------------------------------------------------------
// Rückblick

test("history: ended wird unverändert gezeigt, completed ist falsch und day rechnet mit ended statt mit heute", () => {
  const r = row("2026-12-10T12:00:00Z", plan("2026-12-01", FUENF, [done("2026-12-01", "Eins"), done("2026-12-02", "Zwei"), open("2026-12-03")], "2026-12-03"));
  assert.equal(r.ended, "2026-12-03");
  assert.equal(r.completed, false, "heute wäre der Plan längst vorbei, am Tag des Beendens war er es nicht");
  assert.equal(r.day, 3, "day rechnet mit min(heute, ended)");
});

test("history: Gegenprobe, derselbe Plan ohne ended ist heute abgeschlossen und trägt kein ended", () => {
  const r = row("2026-12-10T12:00:00Z", plan("2026-12-01", FUENF, [done("2026-12-01"), done("2026-12-02"), open("2026-12-03")]));
  assert.equal(r.completed, true);
  assert.equal("ended" in r, false, "ended fehlt, wenn die Abschrift keins trägt");
});

test("history: war der Plan am Tag des Beendens schon abgeschlossen (letzter Tag erledigt), bleibt completed wahr", () => {
  const tage = ["01", "02", "03", "04", "05"].map((t) => done(`2026-12-${t}`));
  const r = row("2026-12-10T12:00:00Z", plan("2026-12-01", FUENF, tage, "2026-12-05"));
  assert.equal(r.ended, "2026-12-05");
  assert.equal(r.completed, true);
});

test("history: goalsMissing rechnet mit min(heute, ended): vor dem Beenden nicht begonnene Ziel-Stufe ist notStarted, nicht unknown", () => {
  const stufen: Stage[] = [{ days: 3 }, { days: 5, goal: true }];   // Ziel-Stufe ab 2026-12-04
  const mit = row("2026-12-10T12:00:00Z", plan("2026-12-01", stufen, [done("2026-12-01"), open("2026-12-02")], "2026-12-02"));
  assert.deepEqual(mit.goalsMissing, [{ stage: 1, reason: "notStarted" }]);
  const ohne = row("2026-12-10T12:00:00Z", plan("2026-12-01", stufen, [done("2026-12-01"), open("2026-12-02")]));
  assert.deepEqual(ohne.goalsMissing, [{ stage: 1, reason: "unknown" }], "Gegenprobe: ohne ended rechnet der Dienst mit heute");
});

// ---------------------------------------------------------------------------------------------------------------------------------
// Beschreibung des Werkzeugs

test("Beschreibung von history nennt ended und was es für Claude heißt", async (t) => {
  const pool = await freshPool(t);
  await migrate(pool, join(import.meta.dirname, "..", "migrations"));
  const client = await connect(t, pool, "konto-a");
  const description = (await client.listTools()).tools.find((x) => x.name === "history")?.description ?? "";
  assert.ok(description.includes("`ended`"), "Beschreibung von history nennt `ended` nicht");
  assert.match(description, /ended[^.]*(beendet|vorzeitig)|(beendet|vorzeitig)[^.]*ended/i, "Beschreibung erklärt nicht, dass ended das vorzeitige Beenden meint");
});

// ---------------------------------------------------------------------------------------------------------------------------------
// Goldendatei der App über die echte Route

const GOLDEN = join(import.meta.dirname, "..", "..", "Contracts", "transcript", "app-generated", "habits-beendet.json");

async function freshUrl(t: Parameters<typeof freshPool>[0]): Promise<string> {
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
const post = (url: string, body: unknown, headers: Record<string, string> = {}) =>
  fetch(url, { method: "POST", headers: { "content-type": "application/json", ...headers }, body: JSON.stringify(body) });

test("habits-beendet.json: über die echte Route angenommen, history zeigt den beendeten Plan mit ended, completed falsch und eingefrorenem Stand", async (t) => {
  assert.ok(existsSync(GOLDEN), "habits-beendet.json fehlt in Contracts/transcript/app-generated/ (die App erzeugt sie)");
  const doc: Doc = JSON.parse(readFileSync(GOLDEN, "utf8"));
  assert.equal(doc.challenges.find((c: Doc) => c.id === "claude.plan-gold-c")?.ended, "2026-12-07", "Datei trägt ended nicht");
  const { startKettendienst } = await import("./kettendienst.ts");
  const running = await startKettendienst({ databaseUrl: await freshUrl(t) });
  t.after(() => running.close());
  await running.ready;
  const url = running.url;
  const konto = ((await (await post(`${url}/test/neu`, {})).json()) as Doc).konto as string;
  const nonce = randomUUID();
  const apple = (await (await fetch(`${url}/test/apple?${new URLSearchParams({ konto, nonce: createHash("sha256").update(nonce).digest("hex") })}`)).json()) as Doc;
  const signIn = await post(`${url}/auth/apple`, { ...apple, nonce });
  assert.equal(signIn.status, 200);
  const token = ((await signIn.json()) as Doc).sessionToken;
  const sent = await post(`${url}/app/transcript`, doc, { authorization: `Bearer ${token}`, "x-device": randomUUID() });
  assert.equal(sent.status, 204, "Dienst nimmt die Abschrift mit ended an");
  const answer = (await (await post(`${url}/test/tool`, { konto, name: "history", arguments: {} })).json()) as Doc;
  assert.equal(answer.isError, false, answer.text);
  const rows: Doc[] = answer.data.challenges;
  const c = rows.find((r) => r.id === "claude.plan-gold-c");
  assert.ok(c, "beendeter Plan fehlt im Rückblick");
  assert.equal(c.ended, "2026-12-07");
  assert.equal(c.completed, false);
  assert.equal(c.day, 3);
  assert.equal("ended" in (rows.find((r) => r.id === "claude.plan-gold-d") ?? { ended: 1 }), false, "laufender Plan trägt kein ended");
});
