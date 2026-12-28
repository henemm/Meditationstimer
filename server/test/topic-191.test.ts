// #191 AC-9: Thema (`topic`) an Meditations-Sitzungen der Abschrift: TDD RED.
// Spec: docs/specs/fast/feat-191-mantra.md (AC-9)
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import { join } from "node:path";
import type pg from "pg";
import { migrate } from "../src/migrate.ts";
import { putTranscript } from "../src/transcripts.ts";
import { freshPool } from "./db.ts";
import { connect, json, type Doc, type T } from "./mcp-client.ts";

const root = join(import.meta.dirname, "..", "..");
const migrations = join(import.meta.dirname, "..", "migrations");
const DAY = 24 * 3_600_000;
const NOW = Date.now();
const at = (daysAgo: number, time = "12:00:00") => `${new Date(NOW - daysAgo * DAY).toISOString().slice(0, 10)}T${time}Z`;
const STREAKS = { meditation: { current: 1, longest: 1 }, workout: { current: 0, longest: 1 } };

async function doc(sessions: Doc[]): Promise<Doc> {
  const d = JSON.parse(await readFile(join(root, "Contracts", "transcript", "v2", "valid", "full.json"), "utf8")).transcript;
  d.generatedAt = new Date(NOW).toISOString();
  d.history = { sessions, streaks: STREAKS };
  return d;
}

async function migrated(t: T): Promise<pg.Pool> {
  const pool = await freshPool(t);
  await migrate(pool, migrations);
  return pool;
}

const meditation = (startedAt: string, extra: Doc = {}): Doc => ({ startedAt, kind: "meditation", durationSeconds: 600, completed: true, ...extra });
const workout = (startedAt: string, extra: Doc = {}): Doc =>
  ({ startedAt, kind: "workout", programId: "builtin.tabata", durationSeconds: 240, completed: true, ...extra });

test("Abschrift mit topic an einer Meditation wird angenommen und erscheint im Verlauf", async (t) => {
  const pool = await migrated(t);
  const result = await putTranscript(pool, "henning", await doc([meditation(at(1), { topic: "Dankbarkeit" }), meditation(at(2))]));
  assert.equal(result, "stored");
  const history = await json(await connect(t, pool, "henning"), "history");
  const withTopic = history.sessions.find((s: Doc) => s.startedAt === at(1));
  const without = history.sessions.find((s: Doc) => s.startedAt === at(2));
  assert.equal(withTopic?.topic, "Dankbarkeit");
  assert.equal(without?.topic, undefined);
});

test("topic an einem Workout wird mit Schemafehler abgelehnt", async (t) => {
  const pool = await migrated(t);
  // Gegenprobe: dieselbe Abschrift mit topic an einer Meditation ist gültig, nur das Workout darf kein topic tragen.
  assert.equal(await putTranscript(pool, "henning", await doc([meditation(at(1), { topic: "Thema" })])), "stored");
  assert.equal(await putTranscript(pool, "henning", await doc([workout(at(1), { topic: "Thema" })])), "invalid");
});

test("topic über 200 Zeichen wird mit Schemafehler abgelehnt, genau 200 sind erlaubt", async (t) => {
  const pool = await migrated(t);
  assert.equal(await putTranscript(pool, "henning", await doc([meditation(at(1), { topic: "x".repeat(200) })])), "stored");
  assert.equal(await putTranscript(pool, "henning", await doc([meditation(at(1), { topic: "x".repeat(201) })])), "invalid");
});

test("leeres topic wird abgelehnt (mindestens 1 Zeichen)", async (t) => {
  const pool = await migrated(t);
  assert.equal(await putTranscript(pool, "henning", await doc([meditation(at(1), { topic: "a" })])), "stored");
  assert.equal(await putTranscript(pool, "henning", await doc([meditation(at(1), { topic: "" })])), "invalid");
});
