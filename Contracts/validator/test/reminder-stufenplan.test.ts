// #342 Runde 342-2: Stufenplan als Ziel einer Erinnerung (Prüfer und Schemata), TDD RED.
// Spec: DOCS/specs/features/feature-342-2-erinnerung-stufenplan.md, AC-4, AC-5.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { Ajv2020 } from 'ajv/dist/2020.js';
import { validateDelivery, type ValidationContext } from '../src/index.ts';
import { CONTRACTS_DIR, SCHEMA_PATH, challenge, delivery, reminder, tracker } from './helpers.ts';

type Obj = Record<string, unknown>;
// knownChallenges ist der neue Kontextschlüssel (Liste von Kennungen, wie knownTrackers).
type Ctx = ValidationContext & { knownChallenges?: string[] };

const PLAN = 'claude.bewusst-essen-w4k8s1';
const toChallenge = (itemId: unknown, extra: Obj = {}): Obj => ({ type: 'challenge', itemId, ...extra });
const rem = (target: unknown, over: Obj = {}): Obj => reminder({ target, ...over });
const run = (items: unknown[], ctx: Ctx = {}) => validateDelivery(delivery(items, { format: 'hhhaven.delivery/3' }), ctx as ValidationContext);
const keys = (items: unknown[], ctx: Ctx = {}) => run(items, ctx).errors.map((e) => `${e.code} @ ${e.path}`);

const deliverySchema = new Ajv2020({ allErrors: true, strict: false }).compile(JSON.parse(readFileSync(SCHEMA_PATH, 'utf8')));
const transcriptSchema = new Ajv2020({ allErrors: false, strict: true, strictRequired: false })
  .compile(JSON.parse(readFileSync(join(CONTRACTS_DIR, 'transcript', 'transcript-v2.schema.json'), 'utf8')));
const example = (...parts: string[]): any => JSON.parse(readFileSync(join(CONTRACTS_DIR, 'deliveries', ...parts), 'utf8'));

// ---------- AC-4: gültig ----------

/** Verhalten: Eine Erinnerung auf einen bekannten Stufenplan ist gültig. */
test('AC-4: Ziel challenge mit bekanntem Plan (knownChallenges) ist gültig', () => {
  assert.deepEqual(keys([rem(toChallenge(PLAN))], { knownChallenges: [PLAN] }), []);
});

/** Verhalten: Ein Plan aus derselben Lieferung gilt als bekannt, egal ob er vor oder nach der Erinnerung steht. */
test('AC-4: Plan in derselben Lieferung ist bekannt, vor und nach der Erinnerung', () => {
  const plan = challenge({ itemId: 'claude.fensterblick' });
  const r = rem(toChallenge('claude.fensterblick'));
  assert.deepEqual(keys([plan, r]), [], 'Plan vor der Erinnerung');
  assert.deepEqual(keys([r, plan]), [], 'Plan nach der Erinnerung');
});

/** Verhalten: Die mitgelieferten Beispiele (bekannter Plan, Plan in der Lieferung) werden vom Prüfer angenommen. */
test('AC-4: valid/reminder-challenge.json und vertrag/reminder-wirkung-ziel-stufenplan.json sind gültig', () => {
  const ex = example('valid', 'reminder-challenge.json');
  assert.equal(validateDelivery(ex.delivery, ex.context).valid, true, JSON.stringify(validateDelivery(ex.delivery, ex.context).errors));
  const pair = example('vertrag', 'reminder-wirkung-ziel-stufenplan.json');
  assert.equal(validateDelivery(pair.delivery, pair.context).valid, true, JSON.stringify(validateDelivery(pair.delivery, pair.context).errors));
});

/** Verhalten: Das Lieferschema nimmt das Ziel challenge mit itemId an. */
test('AC-4: Lieferschema nimmt Ziel challenge mit itemId an', () => {
  const d = delivery([rem(toChallenge(PLAN))], { format: 'hhhaven.delivery/3' });
  assert.equal(deliverySchema(d), true, JSON.stringify(deliverySchema.errors));
});

/** Verhalten: Das Abschriftschema (v2) nimmt eine Claude-Erinnerung mit Ziel challenge an. */
test('AC-4: Abschriftschema nimmt Ziel challenge mit itemId an', () => {
  const base = JSON.parse(readFileSync(join(CONTRACTS_DIR, 'transcript', 'v2', 'valid', 'with-reminders.json'), 'utf8')).transcript;
  const claude: Obj = { id: 'claude.erinnerung-bewusst-essen', title: 'Bewusst essen', message: 'Dein Impuls wartet.', time: '18:00',
    weekdays: ['monday'], enabled: true, origin: 'claude', revision: 1, state: 'active', lookbackHours: 12, target: toChallenge(PLAN) };
  assert.equal(transcriptSchema({ ...base, reminders: [claude] }), true, JSON.stringify(transcriptSchema.errors));
});

// ---------- AC-5: ungültig ----------

/** Verhalten: Eine unbekannte Plankennung wird mit TARGET_UNKNOWN am Pfad itemId abgelehnt, die Meldung nennt den Stufenplan. */
test('AC-5: unbekannte Plankennung: TARGET_UNKNOWN @ /items/0/target/itemId, Meldung nennt Stufenplan', () => {
  const r = run([rem(toChallenge('claude.gibt-es-nicht'))], { knownChallenges: [PLAN] });
  assert.deepEqual(r.errors.map((e) => `${e.code} @ ${e.path}`), ['TARGET_UNKNOWN @ /items/0/target/itemId']);
  assert.match(`${r.errors[0]!.message} ${r.errors[0]!.hint}`, /Stufenplan/i);
});

/** Verhalten: Das Beispiel invalid/reminder-challenge-unknown.json wird mit dem erwarteten Fehler abgelehnt. */
test('AC-5: invalid/reminder-challenge-unknown.json liefert den erwarteten Fehler', () => {
  const ex = example('invalid', 'reminder-challenge-unknown.json');
  assert.deepEqual(validateDelivery(ex.delivery, ex.context).errors.map((e) => `${e.code} @ ${e.path}`), ['TARGET_UNKNOWN @ /items/0/target/itemId']);
});

/** Verhalten: Ohne Kontext ist jeder Plan unbekannt (kein stilles Durchwinken). */
test('AC-5: ohne knownChallenges ist ein Plan unbekannt', () => {
  assert.deepEqual(keys([rem(toChallenge(PLAN))]), ['TARGET_UNKNOWN @ /items/0/target/itemId']);
});

/** Verhalten: Ohne itemId wird das Ziel challenge abgelehnt. */
test('AC-5: Ziel challenge ohne itemId ungültig', () => {
  const k = keys([rem({ type: 'challenge' })], { knownChallenges: [PLAN] });
  assert.ok(k.length > 0, 'muss abgelehnt werden');
  assert.ok(!k.some((e) => e.endsWith('/target/type')), `die Art challenge muss bekannt sein, Fehler gehört an itemId: ${k}`);
});

/** Verhalten: Ein fremdes Feld im Ziel challenge wird abgelehnt. */
test('AC-5: Ziel challenge mit fremdem Feld ungültig', () => {
  const k = keys([rem(toChallenge(PLAN, { programId: 'claude.x' }))], { knownChallenges: [PLAN] });
  assert.ok(k.length > 0, 'muss abgelehnt werden');
  assert.ok(!k.some((e) => e.endsWith('/target/type')), `die Art challenge muss bekannt sein, Fehler gehört an programId: ${k}`);
});

/** Verhalten: Die Kennung einer Karte ist kein Stufenplan. */
test('AC-5: Ziel challenge mit der Kennung einer Karte ungültig', () => {
  const card = 'claude.wasser-n5r7t2';
  const r = run([rem(toChallenge(card))], { knownChallenges: [PLAN], knownTrackers: [card], knownCards: [card] });
  assert.deepEqual(r.errors.map((e) => `${e.code} @ ${e.path}`), ['TARGET_UNKNOWN @ /items/0/target/itemId']);
  const inDelivery = keys([tracker({ itemId: card, mode: undefined, dailyGoal: undefined, text: 'Wie geht es dir?', answer: { type: 'note' }, fulfilled: { rule: 'entered' } }), rem(toChallenge(card))]);
  assert.deepEqual(inDelivery, ['TARGET_UNKNOWN @ /items/1/target/itemId']);
});

/** Verhalten: Die Kennung eines Stufenplans als Ziel card bleibt ungültig (Bestand, schon heute grün). */
test('AC-5: Bestand: Stufenplan als Ziel card bleibt ungültig', () => {
  const r = run([rem({ type: 'card', itemId: PLAN })], { knownChallenges: [PLAN], knownTrackers: [] });
  assert.deepEqual(r.errors.map((e) => `${e.code} @ ${e.path}`), ['TARGET_UNKNOWN @ /items/0/target/itemId']);
});

/** Verhalten: Das Lieferschema lehnt Ziel challenge ohne itemId ab (und nimmt es mit itemId an, siehe AC-4). */
test('AC-5: Lieferschema lehnt Ziel challenge ohne itemId ab, aber nimmt es mit itemId an', () => {
  assert.equal(deliverySchema(delivery([rem(toChallenge(PLAN))], { format: 'hhhaven.delivery/3' })), true, 'mit itemId muss gelten');
  assert.equal(deliverySchema(delivery([rem({ type: 'challenge' })], { format: 'hhhaven.delivery/3' })), false);
});

/** Verhalten: Das Abschriftschema lehnt Ziel challenge ohne itemId ab (und nimmt es mit itemId an). */
test('AC-5: Abschriftschema lehnt Ziel challenge ohne itemId ab, aber nimmt es mit itemId an', () => {
  const base = JSON.parse(readFileSync(join(CONTRACTS_DIR, 'transcript', 'v2', 'valid', 'with-reminders.json'), 'utf8')).transcript;
  const claude: Obj = { id: 'claude.erinnerung-bewusst-essen', title: 'Bewusst essen', message: 'Dein Impuls wartet.', time: '18:00',
    weekdays: ['monday'], enabled: true, origin: 'claude', revision: 1, state: 'active', lookbackHours: 12 };
  assert.equal(transcriptSchema({ ...base, reminders: [{ ...claude, target: toChallenge(PLAN) }] }), true, 'mit itemId muss gelten');
  assert.equal(transcriptSchema({ ...base, reminders: [{ ...claude, target: { type: 'challenge' } }] }), false);
});
