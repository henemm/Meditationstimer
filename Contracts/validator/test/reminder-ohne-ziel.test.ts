// #342 Runde 342-1: Erinnerung von Claude ohne Ziel, Lieferformat-Fassung 3 (Prüfer und Schemata).
// Spec: DOCS/specs/features/feature-342-1-erinnerung-ohne-ziel.md, AC-3, AC-4, AC-5.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { Ajv2020 } from 'ajv/dist/2020.js';
import { validateDelivery } from '../src/index.ts';
import { CONTRACTS_DIR, SCHEMA_PATH, delivery, reminder } from './helpers.ts';

type Obj = Record<string, unknown>;

/** Erinnerung ohne Ziel und ohne Rückblick (Felder wirklich weglassen). */
function ohneZiel(over: Obj = {}): Obj {
  const { target: _t, lookbackHours: _l, ...rest } = reminder();
  return { ...rest, ...over };
}
const run = (items: unknown[], format = 'hhhaven.delivery/3') => validateDelivery(delivery(items, { format }), {});
const keys = (items: unknown[], format?: string) => run(items, format).errors.map((e) => `${e.code} @ ${e.path}`);

const deliverySchema = new Ajv2020({ allErrors: true, strict: false }).compile(JSON.parse(readFileSync(SCHEMA_PATH, 'utf8')));
const transcriptSchema = new Ajv2020({ allErrors: false, strict: true, strictRequired: false })
  .compile(JSON.parse(readFileSync(join(CONTRACTS_DIR, 'transcript', 'transcript-v2.schema.json'), 'utf8')));

// ---------- AC-3 ----------

/** Verhalten: Eine Erinnerung ohne Ziel und ohne Rückblick ist gültig. */
test('AC-3: Erinnerung ohne target und ohne lookbackHours ist gültig', () => {
  assert.deepEqual(keys([ohneZiel()]), []);
  assert.equal(run([ohneZiel()]).valid, true);
});

/** Verhalten: Ohne Ziel wird ein überflüssiger Rückblick ohne Fehler ignoriert. */
test('AC-3: ohne target mit lookbackHours 99 gültig', () => {
  assert.deepEqual(keys([ohneZiel({ lookbackHours: 99 })]), []);
});

/** Verhalten: Mit Ziel bleibt der Rückblick Pflicht und begrenzt (1 bis 24). */
test('AC-3: mit target bleibt lookbackHours Pflicht und begrenzt', () => {
  const { lookbackHours: _l, ...ohneLookback } = reminder();
  const missing = keys([ohneLookback], 'hhhaven.delivery/3');
  assert.ok(missing.some((k) => k.startsWith('FIELD_MISSING') && k.endsWith('/lookbackHours')), JSON.stringify(missing));
  assert.ok(keys([reminder({ lookbackHours: 0 })], 'hhhaven.delivery/3').length > 0, '0 muss abgelehnt werden');
  assert.ok(keys([reminder({ lookbackHours: 25 })], 'hhhaven.delivery/3').length > 0, '25 muss abgelehnt werden');
});

/** Verhalten: Das Beispiel valid/reminder-ohne-ziel.json trägt die vereinbarten Werte. */
test('AC-3: Beispiel reminder-ohne-ziel hat die vereinbarten Werte', () => {
  const ex = JSON.parse(readFileSync(join(CONTRACTS_DIR, 'deliveries', 'valid', 'reminder-ohne-ziel.json'), 'utf8'));
  const item = ex.delivery.items[0];
  assert.equal(ex.delivery.format, 'hhhaven.delivery/3');
  assert.equal(item.itemId, 'claude.erinnerung-ohne-ziel');
  assert.equal(item.title, 'Kurz innehalten');
  assert.equal(item.message, 'Einmal tief durchatmen.');
  assert.equal(item.time, '09:30');
  assert.equal(item.weekdays.length, 7);
  assert.ok(!('target' in item) && !('lookbackHours' in item));
});

// ---------- AC-4 ----------

/** Verhalten: Ein Ziel ohne Art bleibt ungültig, auch in Fassung 3. */
test('AC-4: target ohne type ungültig', () => {
  assert.ok(keys([reminder({ target: {} })], 'hhhaven.delivery/3').length > 0);
});

/** Verhalten: Eine unbekannte Art bleibt ungültig, challenge ist eine andere Runde. */
test('AC-4: unbekannte Art stufenplan-x ungültig mit VALUE_NOT_ALLOWED', () => {
  assert.deepEqual(keys([reminder({ target: { type: 'stufenplan-x' } })], 'hhhaven.delivery/3'), ['VALUE_NOT_ALLOWED @ /items/0/target/type']);
  const ex = JSON.parse(readFileSync(join(CONTRACTS_DIR, 'deliveries', 'invalid', 'reminder-target-type-unknown.json'), 'utf8'));
  assert.equal(ex.delivery.items[0].target.type, 'stufenplan-x');
});

// ---------- AC-5 ----------

/** Verhalten: Fassung 3 wird als Format angenommen. */
test('AC-5: Format hhhaven.delivery/3 wird angenommen', () => {
  assert.ok(!keys([ohneZiel()], 'hhhaven.delivery/3').some((k) => k.startsWith('FORMAT_UNKNOWN')));
});

/** Verhalten: Fassung 5 ist unbekannt, der Text nennt alle bekannten Fassungen (#396: /4 ist bekannt). */
test('AC-5: Format /5 meldet FORMAT_UNKNOWN mit Text zu /1 bis /4', () => {
  const errs = run([ohneZiel()], 'hhhaven.delivery/5').errors.filter((e) => e.code === 'FORMAT_UNKNOWN');
  assert.equal(errs.length, 1);
  const text = `${errs[0]!.message} ${errs[0]!.hint}`;
  for (const n of ['/1', '/2', '/3', '/4']) assert.ok(text.includes(n), `Text nennt ${n} nicht: ${text}`);
});

/** Verhalten: Schema-Gleichlauf, das Lieferschema nimmt die Erinnerung ohne Ziel an und lehnt /5 ab. */
test('AC-5: Lieferschema nimmt Erinnerung ohne target in /3 an, /5 nicht', () => {
  const ok = delivery([ohneZiel()], { format: 'hhhaven.delivery/3' });
  assert.equal(deliverySchema(ok), true, JSON.stringify(deliverySchema.errors));
  assert.equal(deliverySchema(delivery([ohneZiel()], { format: 'hhhaven.delivery/5' })), false);
  assert.equal(deliverySchema(delivery([reminder({ target: {} })], { format: 'hhhaven.delivery/3' })), false, 'target ohne type');
});

/** Verhalten: Schema-Gleichlauf, das Abschrift-Schema nimmt eine Claude-Erinnerung ohne target und lookbackHours an. */
test('AC-5: Abschriftschema nimmt Erinnerung ohne target an, target ohne type nicht', () => {
  const base = JSON.parse(readFileSync(join(CONTRACTS_DIR, 'transcript', 'v2', 'valid', 'with-reminders.json'), 'utf8')).transcript;
  assert.equal(transcriptSchema(base), true, 'Ausgangsdatei muss gültig sein');
  const mk = (r: Obj) => ({ ...base, reminders: [r] });
  const claude: Obj = { id: 'claude.erinnerung-ohne-ziel', title: 'Kurz innehalten', message: 'Einmal tief durchatmen.', time: '09:30',
    weekdays: ['monday'], enabled: true, origin: 'claude', revision: 1, state: 'active' };
  assert.equal(transcriptSchema(mk(claude)), true, JSON.stringify(transcriptSchema.errors));
  assert.equal(transcriptSchema(mk({ ...claude, lookbackHours: 12 })), true, JSON.stringify(transcriptSchema.errors));
  assert.equal(transcriptSchema(mk({ ...claude, target: {} })), false, 'target ohne type');
});
