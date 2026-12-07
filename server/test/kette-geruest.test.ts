// S12 Wirkungsnachweis, Schnitt 0 (Issue #229): Gerüst der Kette, TDD RED.
// Spec: DOCS/specs/features/feature-229-0-ketten-geruest-nebenbefunde.md, Entscheidung 1 und S0-1.
import { test } from "node:test";
import assert from "node:assert/strict";
import { existsSync } from "node:fs";
import { join } from "node:path";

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
