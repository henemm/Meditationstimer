// S6 Karte (Issue #173): die drei S6-Beispiele im Vertrag sind heute lieferbar.
import { test } from "node:test";
import assert from "node:assert/strict";
import { existsSync, readFileSync } from "node:fs";
import { join } from "node:path";

const vertrag = join(import.meta.dirname, "..", "..", "Contracts", "deliveries", "vertrag");

test("S6 Karte: deliverableToday der drei S6-Beispiele ist true", () => {
  const files = ["s6-schlaf-check.json", "zusatz-s6-abendrueckblick.json", "zusatz-s6-dankbarkeit.json"];
  for (const file of files) {
    const path = join(vertrag, file);
    assert.ok(existsSync(path), `${file} fehlt unter Contracts/deliveries/vertrag/`);
    const data = JSON.parse(readFileSync(path, "utf8"));
    assert.equal(data.deliverableToday, true, `${file}: deliverableToday ist nicht true`);
  }
});
