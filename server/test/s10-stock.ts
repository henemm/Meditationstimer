// S10 Erinnerung an jedem Inhalt (Issue #178): gemeinsamer Bestand für reminder-s10.test.ts und vertrag.test.ts.
// Der Inhalt einer Vertrags-delivery (Zazen 25, Kraft zu Hause, Schlaf-Check, Eine Minute atmen) liegt als App-Abschrift
// vor, damit reminder_create mit target.itemId ein bekanntes Ziel findet (Spec feature-178-erinnerung.md, Entscheidung 4).
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { join } from "node:path";
import type pg from "pg";
import { randomUUID } from "node:crypto";
import { putDelivery } from "../src/deliveries.ts";
import { putTranscript } from "../src/transcripts.ts";

export type Doc = Record<string, any>;
const root = join(import.meta.dirname, "..", "..");

const fullV2 = (): Doc => JSON.parse(readFileSync(join(root, "Contracts", "transcript", "v2", "valid", "full.json"), "utf8")).transcript;
const claude = { origin: "claude", revision: 1, state: "active" };

/** Abschrift-Einträge (Schema transcript v2) mit den Kennungen der Inhalte einer Lieferung; Erinnerungen bleiben außen vor. */
function stockEntries(items: Doc[]): { breaths: Doc[]; programs: Doc[]; trackers: Doc[] } {
  const breaths: Doc[] = [];
  const programs: Doc[] = [];
  const trackers: Doc[] = [];
  for (const i of items) {
    if (i.kind === "breath") {
      breaths.push({ id: i.itemId, name: i.name, symbol: i.symbol, inhaleSeconds: 4, holdInSeconds: 0, exhaleSeconds: 6, holdOutSeconds: 0, rounds: 6, ...claude });
    } else if (i.kind === "program") {
      programs.push({ id: i.itemId, name: i.name, symbol: i.symbol, rounds: 1, steps: [{ exerciseId: "builtin.planke", workSeconds: 30, restSeconds: 10 }], ...claude });
    } else if (i.kind === "tracker") {
      trackers.push({ id: i.itemId, name: i.name, symbol: i.symbol, type: i.type ?? "good", mode: "yesNo", ...claude });
    }
  }
  return { breaths, programs, trackers };
}

/** Wie im Betrieb stammt ein Claude-Tracker mit Heute-Karte aus einer angenommenen Lieferung: die Tracker mit Karte (`text`)
 *  liegen als eigene Lieferung im Zustand accepted vor (Kartenwissen des Dienstes, F005). Ohne solche Tracker: nichts. */
async function withCardDelivery(pool: pg.Pool, account: string, delivery: Doc | undefined): Promise<void> {
  const cards = ((delivery?.items ?? []) as Doc[]).filter((i) => i.kind === "tracker" && typeof i.text === "string");
  if (cards.length === 0) return;
  const doc = { format: "hhhaven.delivery/2", deliveryId: randomUUID(), source: "claude", createdAt: new Date().toISOString(), items: cards };
  await putDelivery(pool, account, doc);
  await pool.query("UPDATE deliveries SET state = 'accepted', claimed_by = 'stock-device', claimed_at = now(), decided_at = now(), result = '{}'::jsonb WHERE id = $1", [doc.deliveryId]);
}

/** Legt die Abschrift des Kontos mit dem Inhalt der Lieferung (und optional weiteren Erinnerungen) ab;
 *  Tracker mit Karte zusätzlich als angenommene Lieferung. */
export async function withStock(pool: pg.Pool, account: string, delivery: Doc | undefined, reminders: Doc[] = []): Promise<void> {
  const doc = fullV2();
  doc.generatedAt = new Date().toISOString();
  const stock = stockEntries((delivery?.items ?? []) as Doc[]);
  doc.breaths = [...(doc.breaths ?? []), ...stock.breaths];
  doc.programs = [...(doc.programs ?? []), ...stock.programs];
  doc.trackers = [...(doc.trackers ?? []), ...stock.trackers];
  doc.reminders = reminders;
  assert.equal(await putTranscript(pool, account, doc), "stored", "Abschrift mit Bestand wurde nicht angenommen");
  await withCardDelivery(pool, account, delivery);
}

/** Der Erinnerungs-Eintrag einer Lieferung (genau einer). */
export function reminderItem(delivery: Doc): Doc {
  const found = (delivery.items as Doc[]).filter((i) => i.kind === "reminder");
  assert.equal(found.length, 1, "Lieferung hat nicht genau eine Erinnerung");
  return found[0] as Doc;
}
