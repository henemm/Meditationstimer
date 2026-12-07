// S10 Erinnerung an jedem Inhalt (Issue #178): TDD RED, Zielregeln des Prüfers.
// Spec: DOCS/specs/features/feature-178-erinnerung.md, Entscheidungen 1 und 3 (target.itemId bei meditation, breath, workout,
// card; card gegen knownCards und Karten der Lieferung; Doppelangabe ist ein Fehler; TARGET_UNKNOWN mit Pfad target.itemId).
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { validateDelivery } from '../src/index.ts';
import { breath, delivery, program, reminder, tracker } from './helpers.ts';

type Obj = Record<string, unknown>;

const CONTEXT = {
  knownBreaths: ['claude.zazen-25', 'claude.abendatem-p0x8rt'],
  knownPrograms: ['claude.kraft-zu-hause', 'builtin.tabata'],
  knownTrackers: ['claude.schlaf-check', 'claude.wasser-n5r7t2'],
  knownCards: ['claude.schlaf-check'],
};

const errors = (items: unknown[], context: Obj = CONTEXT) => {
  const r = validateDelivery(delivery(items, { format: 'hhhaven.delivery/2' }), context as never);
  assert.equal(r.valid, r.errors.length === 0, 'valid === (errors.length === 0)');
  for (const e of r.errors) assert.ok(e.message.trim().length > 0 && e.hint.trim().length > 0, `Meldung oder Ausweg leer bei ${e.path}`);
  return r.errors;
};
const keys = (items: unknown[], context?: Obj) => errors(items, context).map((e) => `${e.code} @ ${e.path}`);
const withTarget = (target: Obj) => reminder({ target });

// ---------- Gültige Ziele mit itemId ----------

/** Verhalten: Eine Erinnerung an eine benannte Meditation aus dem Bestand (Zazen 25) ist gültig. */
test('meditation mit itemId aus knownBreaths ist gültig', () => {
  assert.deepEqual(keys([withTarget({ type: 'meditation', itemId: 'claude.zazen-25' })]), []);
});

/** Verhalten: Atemübung und Workout-Programm lassen sich ebenso über itemId ansprechen. */
test('breath und workout mit itemId aus dem Bestand sind gültig', () => {
  assert.deepEqual(keys([withTarget({ type: 'breath', itemId: 'claude.abendatem-p0x8rt' })]), []);
  assert.deepEqual(keys([withTarget({ type: 'workout', itemId: 'claude.kraft-zu-hause' })]), []);
});

/** Verhalten: Eine Erinnerung an eine Karte aus knownCards ist gültig. */
test('card mit itemId aus knownCards ist gültig', () => {
  assert.deepEqual(keys([withTarget({ type: 'card', itemId: 'claude.schlaf-check' })]), []);
});

/** Verhalten: Inhalt in derselben Lieferung zählt als Ziel (Meditation, Programm, Karte), auch ohne Prüfkontext. */
test('Inhalt in derselben Lieferung ist ein gültiges Ziel', () => {
  const zazen = breath({ itemId: 'claude.zazen-neu' });
  assert.deepEqual(keys([zazen, withTarget({ type: 'meditation', itemId: 'claude.zazen-neu' })], {}), []);
  const prog = program({ itemId: 'claude.kraft-neu' });
  assert.deepEqual(keys([prog, withTarget({ type: 'workout', itemId: 'claude.kraft-neu' })], {}), []);
  const card = tracker({ itemId: 'claude.karte-neu', mode: undefined, dailyGoal: undefined, text: 'Wie erholt bist du aufgewacht?', answer: { type: 'scale', note: true }, fulfilled: { rule: 'entered' } });
  assert.deepEqual(keys([card, withTarget({ type: 'card', itemId: 'claude.karte-neu' })], {}), []);
});

/** Verhalten: Bestandsformate bleiben gültig. */
test('Bestandsziele ohne itemId bleiben gültig', () => {
  assert.deepEqual(keys([withTarget({ type: 'meditation' })]), []);
  assert.deepEqual(keys([withTarget({ type: 'noalc' })]), []);
  assert.deepEqual(keys([withTarget({ type: 'breath', breathId: 'claude.abendatem-p0x8rt' })]), []);
  assert.deepEqual(keys([withTarget({ type: 'workout', programId: 'builtin.tabata' })]), []);
});

// ---------- Ablehnungen ----------

/** Verhalten: Ziel ohne Inhalt: TARGET_UNKNOWN am Pfad target.itemId, Ausweg nennt Liefern des Inhalts. */
test('meditation mit unbekannter itemId: TARGET_UNKNOWN @ target/itemId', () => {
  const errs = errors([withTarget({ type: 'meditation', itemId: 'claude.gibt-es-nicht' })], {});
  assert.deepEqual(errs.map((e) => `${e.code} @ ${e.path}`), ['TARGET_UNKNOWN @ /items/0/target/itemId']);
  assert.match(errs[0]!.message, /claude\.gibt-es-nicht/);
  assert.match(errs[0]!.hint, /liefern/);
});

/** Verhalten: Eine Karte, die es nicht gibt, wird abgelehnt. */
test('card mit unbekannter itemId: TARGET_UNKNOWN @ target/itemId', () => {
  assert.deepEqual(keys([withTarget({ type: 'card', itemId: 'claude.gibt-es-nicht' })]), ['TARGET_UNKNOWN @ /items/0/target/itemId']);
});

/** Verhalten: Ein Tracker ohne Karte (nur knownTrackers, nicht knownCards) ist kein Kartenziel. */
test('card auf Tracker ohne Karte: TARGET_UNKNOWN @ target/itemId', () => {
  assert.deepEqual(keys([withTarget({ type: 'card', itemId: 'claude.wasser-n5r7t2' })]), ['TARGET_UNKNOWN @ /items/0/target/itemId']);
});

/** Verhalten: card braucht itemId. */
test('card ohne itemId: FIELD_MISSING @ target/itemId', () => {
  assert.deepEqual(keys([withTarget({ type: 'card' })]), ['FIELD_MISSING @ /items/0/target/itemId']);
});

/** Verhalten: itemId folgt dem Kennungsmuster. */
test('itemId mit falschem Muster: INVALID_ID @ target/itemId', () => {
  assert.deepEqual(keys([withTarget({ type: 'meditation', itemId: 'Zazen 25' })]), ['INVALID_ID @ /items/0/target/itemId']);
});

/** Verhalten: noalc hat kein itemId. */
test('noalc mit itemId: FIELD_UNKNOWN @ target/itemId', () => {
  assert.deepEqual(keys([withTarget({ type: 'noalc', itemId: 'claude.zazen-25' })]), ['FIELD_UNKNOWN @ /items/0/target/itemId']);
});

/** Verhalten: itemId zusammen mit dem Bestandsfeld ist eine Doppelangabe. */
test('Doppelangabe itemId plus breathId oder programId: VALUE_NOT_ALLOWED @ target', () => {
  assert.deepEqual(keys([withTarget({ type: 'breath', itemId: 'claude.abendatem-p0x8rt', breathId: 'claude.abendatem-p0x8rt' })]), ['VALUE_NOT_ALLOWED @ /items/0/target']);
  assert.deepEqual(keys([withTarget({ type: 'workout', itemId: 'claude.kraft-zu-hause', programId: 'claude.kraft-zu-hause' })]), ['VALUE_NOT_ALLOWED @ /items/0/target']);
});
