// S10 Erinnerung an jedem Inhalt (Issue #178): gemeinsamer Bestand für reminder-s10.test.ts und vertrag.test.ts.
// Der Inhalt einer Vertrags-delivery (Zazen 25, Kraft zu Hause, Schlaf-Check, Eine Minute atmen) liegt als App-Abschrift
// vor, damit reminder_create mit target.itemId ein bekanntes Ziel findet (Spec feature-178-erinnerung.md, Entscheidung 4).
import assert from "node:assert/strict";
import { readdirSync, readFileSync } from "node:fs";
import { join } from "node:path";
import type pg from "pg";
import { randomUUID } from "node:crypto";
import { putDelivery } from "../src/deliveries.ts";
import { putTranscript } from "../src/transcripts.ts";

export type Doc = Record<string, any>;
const root = join(import.meta.dirname, "..", "..");

const fullV2 = (): Doc => JSON.parse(readFileSync(join(root, "Contracts", "transcript", "v2", "valid", "full.json"), "utf8")).transcript;
const claude = { origin: "claude", revision: 1, state: "active" };

/** #234 (Spec Abschnitt 10): Übungen der Übungs-Paare unter vertrag/ (tool exercise_define), Basis und Varianten, je Kennung. */
function pairExercises(): Map<string, Doc> {
  const dir = join(root, "Contracts", "deliveries", "vertrag");
  const out = new Map<string, Doc>();
  for (const f of readdirSync(dir).filter((x) => x.endsWith(".json")).sort()) {
    const d: Doc = JSON.parse(readFileSync(join(dir, f), "utf8"));
    if (d.tool !== "exercise_define") continue;
    for (const delivery of [d.delivery, ...((d.variants ?? []) as Doc[]).map((v) => v.delivery)]) {
      for (const i of ((delivery?.items ?? []) as Doc[]).filter((x) => x.kind === "exercise")) out.set(i.itemId, i);
    }
  }
  return out;
}
function exerciseIds(value: unknown, out: Set<string> = new Set()): Set<string> {
  if (Array.isArray(value)) for (const v of value) exerciseIds(v, out);
  else if (value !== null && typeof value === "object") {
    for (const [k, v] of Object.entries(value)) { if (k === "exerciseId" && typeof v === "string") out.add(v); else exerciseIds(v, out); }
  }
  return out;
}
/** Übungen der Übungs-Paare, auf die ein Schritt dieser Lieferung zeigt. Ohne solchen Bezug: leer. */
function referencedPairExercises(delivery: Doc | undefined): Doc[] {
  const refs = exerciseIds(delivery?.items);
  if (refs.size === 0) return [];
  const known = pairExercises();
  return [...refs].filter((id) => known.has(id)).map((id) => known.get(id) as Doc);
}
/** Prüfkontext (bekannte Übungen) für eine Paar-Lieferung, deren Schritt auf eine Übung der Übungs-Paare zeigt; sonst undefined
 *  (dann prüft der Prüfer wie bisher ohne Kontext). */
export function pairExerciseContext(delivery: Doc | undefined): { knownExercises: { id: string; name: string }[] } | undefined {
  const found = referencedPairExercises(delivery);
  return found.length === 0 ? undefined : { knownExercises: found.map((e) => ({ id: e.itemId, name: e.name })) };
}

/** Abschrift-Einträge (Schema transcript v2) mit den Kennungen der Inhalte einer Lieferung; Erinnerungen bleiben außen vor. */
function stockEntries(items: Doc[]): { breaths: Doc[]; programs: Doc[]; trackers: Doc[]; challenges: Doc[] } {
  const challenges: Doc[] = [];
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
    } else if (i.kind === "challenge") {
      // Stufenplan (#342): Abschrift-Eintrag mit Stufen und Fortschritt, wie ihn die App schreibt.
      challenges.push({
        id: i.itemId, title: i.title, symbol: i.symbol, startDate: i.startDate, stages: i.stages,
        ...(i.description === undefined ? {} : { description: i.description }), ...claude, progress: { days: [], extendedBy: 0 },
      });
    }
  }
  return { breaths, programs, trackers, challenges };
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
  doc.challenges = [...(doc.challenges ?? []), ...stock.challenges];
  doc.exercises = [...(doc.exercises ?? []), ...referencedPairExercises(delivery).map((e) => ({ id: e.itemId, name: e.name, category: e.category, effect: e.effect, instructions: e.instructions, ...claude }))];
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
