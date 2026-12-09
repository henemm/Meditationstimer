// S12 Wirkungsnachweis, Schnitt 0 (Issue #229): Gerüst der Kette, TDD RED.
// Spec: DOCS/specs/features/feature-229-0-ketten-geruest-nebenbefunde.md, Entscheidung 1 und S0-1.
import { test } from "node:test";
import assert from "node:assert/strict";
import { existsSync } from "node:fs";
import { join } from "node:path";
import { chainWithTracker, day, normalized, pair, withStartDates } from "./kette.ts";

const kette = join(import.meta.dirname, "kette.ts");

/** Verhalten: Das Gerüst liegt als Hilfsdatei neben den Tests, wird nicht selbst als Test geladen und bietet alles, was die Paar-Tests brauchen. */
test("testKetteTsEnthaeltKeinenTest", async () => {
  assert.ok(existsSync(kette), "server/test/kette.ts fehlt");
  assert.ok(!/\.test\.ts$/.test(kette), "kette.ts darf nicht auf .test.ts enden (sonst lädt node --test 'test/*.test.ts' sie als Test)");
  const mod = (await import("./kette.ts")) as Record<string, unknown>;
  for (const name of ["chainOf", "pair", "applyChange", "normalized", "trackerInputFrom", "challengeInputFrom"]) {
    assert.equal(typeof mod[name], "function", `kette.ts exportiert ${name} nicht als Funktion`);
  }
  // chainOf(t, tool, file): drei Parameter
  assert.equal((mod.chainOf as (...a: unknown[]) => unknown).length, 3, "chainOf hat die Signatur (t, tool, file)");
});

// ---------- Schnitt 1 (#233, AC-G2): Startdatum als Versatz zu createdAt ----------

const lieferung = (startDate: string): Record<string, any> => ({
  format: "hhhaven.delivery/2", deliveryId: "d1", source: "claude", createdAt: "2026-12-07T10:00:00.000Z", why: "x",
  items: [{ kind: "challenge", itemId: "claude.x-abc123", revision: 1, title: "T", startDate, stages: [{ days: 1, content: { type: "impulses", impulses: [{ text: "a", moment: "day" }] } }] }],
});

/** Verhalten: Das Startdatum einer Lieferung wird als Versatz „+N“ zum Tag von createdAt verglichen (0, 1 und 30 Tage), nicht als festes Datum. */
test("testNormalizedSetztStartdatumAlsVersatz", () => {
  assert.equal(normalized(lieferung("2026-12-07")).items[0].startDate, "+0");
  assert.equal(normalized(lieferung("2026-12-08")).items[0].startDate, "+1");
  assert.equal(normalized(lieferung("2027-01-06")).items[0].startDate, "+30");
  assert.equal(normalized(lieferung("2026-12-08")).createdAt, "NOW", "createdAt wird weiter überschrieben");
});

/** Verhalten: Ein Tracker ohne Startdatum bleibt bis auf Kennungen und Zeitstempel, wie er ist. */
test("testNormalizedLaesstTrackerOhneStartdatumUnveraendert", () => {
  const doc = { ...lieferung("2026-12-07"), items: [{ kind: "tracker", itemId: "claude.y-abc123", revision: 1, name: "N", symbol: "x", type: "good" }] };
  assert.deepEqual(normalized(doc).items, [{ kind: "tracker", itemId: "ITEM", revision: 1, name: "N", symbol: "x", type: "good" }]);
  assert.ok(!("startDate" in normalized(doc).items[0]));
});

/** Verhalten: withStartDates ersetzt nur Platzhalter „+N“ unter startDate (auch tief im Aufruf, z. B. update.input.fields); ein festes Datum ist ein Fehler. */
test("testWithStartDatesErsetztNurPlatzhalter", () => {
  const out = withStartDates({ title: "T +3", startDate: "+1", fields: { startDate: "+2", text: "+4" } });
  assert.equal(out.startDate, day(1));
  assert.equal(out.fields.startDate, day(2));
  assert.equal(out.title, "T +3");
  assert.equal(out.fields.text, "+4");
  assert.throws(() => withStartDates({ startDate: "2026-12-07" }), "festes Datum im input ist ein Fehler");
});

// ---------- Schnitt 1, zweite rote Phase (#233, AC-G-34, AC-G-39, O23): Ziel-Stufe auf einen von Claude gelieferten Tracker ----------

const zielStufe = (trackerId: string): Record<string, any> => ({ days: 7, content: { type: "goal", goal: { type: "tracker", trackerId } } });

/** Verhalten: Die Kennung eines von Claude gelieferten Trackers in einer Ziel-Stufe wird beim Vergleich zu TRACKER (der Dienst vergibt sie zufällig); eingebaute und eigene Tracker und andere Ziele bleiben, wie sie sind. */
test("testNormalizedErsetztClaudeTrackerReferenz", () => {
  const doc = lieferung("2026-12-08");
  doc.items[0].stages = [
    zielStufe("claude.gemuese-zum-abendessen-k3p9x2"),
    zielStufe("claude.gemuese-zum-abendessen-zz11aa"),
    zielStufe("builtin.noalc"),
    zielStufe("own.0a1b2c3d-4e5f-4a6b-8c7d-9e0f1a2b3c4d"),
    { days: 7, content: { type: "goal", goal: { type: "meditation", minutes: 10 } } },
  ];
  const stages = normalized(doc).items[0].stages;
  assert.equal(stages[0].content.goal.trackerId, "TRACKER", "claude.… in goal.trackerId wird zu TRACKER");
  assert.equal(stages[1].content.goal.trackerId, "TRACKER", "jede claude.…-Kennung wird zu TRACKER (Datei-Kennung und Dienst-Kennung vergleichen sich gleich)");
  assert.equal(stages[2].content.goal.trackerId, "builtin.noalc", "builtin.noalc bleibt");
  assert.equal(stages[3].content.goal.trackerId, "own.0a1b2c3d-4e5f-4a6b-8c7d-9e0f1a2b3c4d", "own.… bleibt");
  assert.deepEqual(stages[4].content.goal, { type: "meditation", minutes: 10 }, "Ziel ohne Tracker bleibt");
  assert.equal(doc.items[0].stages[0].content.goal.trackerId, "claude.gemuese-zum-abendessen-k3p9x2", "die Eingabe wird nicht verändert");
});

/** Verhalten: Die Kette über zwei Aufrufe liefert erst den Tracker, dann die Challenge; die Ziel-Stufe trägt die Kennung, die der Dienst dem Tracker gegeben hat, nicht die aus der Datei. */
test("testChainWithTrackerErsetztDieKennungDesTrackers", async (t) => {
  const TRACKER_FILE = "zusatz-s6-bestand-ja-nein.json";
  const CHALLENGE_FILE = "zusatz-s8-tracker-claude.json";
  const { tracker, challenge } = await chainWithTracker(t, TRACKER_FILE, CHALLENGE_FILE);
  const fileId = pair(TRACKER_FILE).delivery.items[0].itemId as string;
  assert.equal(pair(CHALLENGE_FILE).input.stages[0].content.goal.trackerId, fileId, "die Challenge-Datei nennt die Kennung der Tracker-Datei");
  const given = tracker.items[0].itemId as string;
  assert.equal(tracker.items[0].kind, "tracker");
  assert.match(given, /^claude\./);
  assert.notEqual(given, fileId, "der Dienst vergibt eine eigene Kennung");
  assert.equal(challenge.items[0].kind, "challenge");
  assert.equal(challenge.items[0].stages[0].content.goal.trackerId, given, "die Ziel-Stufe zeigt auf den gelieferten Tracker");
});
