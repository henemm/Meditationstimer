// S12 Wirkungsnachweis, Schnitt 0 (Issue #229): Gerüst der Kette, TDD RED.
// Spec: DOCS/specs/features/feature-229-0-ketten-geruest-nebenbefunde.md, Entscheidung 1 und S0-1.
import { test } from "node:test";
import assert from "node:assert/strict";
import { existsSync } from "node:fs";
import { join } from "node:path";
import { day, normalized, withStartDates } from "./kette.ts";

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
