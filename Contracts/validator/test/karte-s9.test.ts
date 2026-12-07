// S9 Karte: einige Male pro Woche (Issue #177), Prüfer: TDD RED.
// Spec: DOCS/specs/features/feature-177-karte-woche.md, Tabelle „wirkt / wird abgelehnt“ (Spalte „Prüfer-Test“) und „Beispielinhalte“.
// Geprüft wird der Pfad des Fehlers (JSON-Pointer), nicht ein vorab geratener Fehlercode. Muster und Helfer wie karte-s6.test.ts.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { existsSync } from 'node:fs';
import { join } from 'node:path';
import { validateDelivery } from '../src/index.ts';
import { CONTRACTS_DIR, loadExamples } from './helpers.ts';
import { challenge, delivery, tracker } from './helpers.ts';

type Obj = Record<string, unknown>;
type Ctx = { knownTrackers?: string[] };

const errors = (item: unknown, ctx?: Ctx) => {
  const r = validateDelivery(delivery([item]), ctx);
  assert.equal(r.valid, r.errors.length === 0, 'valid === (errors.length === 0)');
  for (const e of r.errors) assert.ok(e.message.trim().length > 0 && e.hint.trim().length > 0, `Meldung oder Ausweg leer bei ${e.path}`);
  return r.errors;
};
const errorPaths = (item: unknown, ctx?: Ctx): string[] => errors(item, ctx).map((e) => e.path);
const ok = (item: unknown, ctx?: Ctx) => assert.deepEqual(errorPaths(item, ctx), []);
const rejects = (item: unknown, path: string, ctx?: Ctx) => assert.ok(errorPaths(item, ctx).includes(path), `Fehler bei ${path} erwartet, gefunden: ${errorPaths(item, ctx).join(', ') || 'keiner'}`);

const RHYTHM = { unit: 'week', times: 3 };
const GOAL = { type: 'workout', minutes: 15 };
const NOALC_CTX: Ctx = { knownTrackers: ['builtin.noalc', 'own.0a1b2c3d-4e5f-4a6b-8c7d-9e0f1a2b3c4d'] };

// Karte mit Skala und Wochenrhythmus (ohne mode, levels, dailyGoal, joker)
const scaleCard = (over: Obj = {}) => tracker({ mode: undefined, dailyGoal: undefined, text: 'Wie hat sich das Dehnen angefühlt?', answer: { type: 'scale', note: true }, fulfilled: { rule: 'entered' }, rhythm: { unit: 'week', times: 2 }, ...over });
// Karte, die sich selbst füllt: kein text, kein fulfilled
const autoCard = (over: Obj = {}) => tracker({ mode: undefined, dailyGoal: undefined, answer: { type: 'auto', goal: { ...GOAL } }, rhythm: { ...RHYTHM }, ...over });

// ---------- Beispieldateien dieses Schritts ----------

const VALID = ['tracker-kraft-dreimal-die-woche.json', 'tracker-wochenrueckblick-sonntag.json', 'tracker-dehnen-zweimal-die-woche.json'];
const INVALID = [
  'tracker-rhythm-times-0.json', 'tracker-rhythm-times-8.json', 'tracker-rhythm-unit-day.json', 'tracker-rhythm-without-answer.json',
  'tracker-auto-without-rhythm.json', 'tracker-auto-without-goal.json', 'tracker-auto-with-fulfilled.json',
  'tracker-auto-goal-type-unknown.json', 'tracker-auto-goal-minutes-0.json', 'tracker-atleast-daily.json',
];

/** Verhalten: Die drei Beispiele „Kraft dreimal die Woche“, „Wochenrückblick“ und „Dehnen zweimal die Woche“ gibt es und der Prüfer nimmt sie an. */
test('testS9ValidBeispieleSindDaUndGueltig', () => {
  for (const f of VALID) {
    assert.ok(existsSync(join(CONTRACTS_DIR, 'deliveries', 'valid', f)), `Beispiel fehlt: valid/${f}`);
    const ex = loadExamples('valid').find((e) => e.file === f);
    assert.ok(ex, f);
    assert.deepEqual(validateDelivery(ex.delivery, ex.context).errors, [], f);
  }
});

/** Verhalten: Die zehn neuen ungültigen Beispiele gibt es, jedes nennt Code und Pfad, und der Prüfer lehnt jedes mit genau diesen Fehlern ab. */
test('testS9InvalidBeispieleSindDaUndAbgelehnt', () => {
  for (const f of INVALID) {
    assert.ok(existsSync(join(CONTRACTS_DIR, 'deliveries', 'invalid', f)), `Beispiel fehlt: invalid/${f}`);
    const ex = loadExamples('invalid').find((e) => e.file === f);
    assert.ok(ex, f);
    assert.ok((ex.expected.errors ?? []).length > 0, `${f}: expected.errors leer`);
    const got = validateDelivery(ex.delivery, ex.context).errors.map((e) => `${e.code} @ ${e.path}`).sort();
    assert.deepEqual(got, (ex.expected.errors ?? []).map((e) => `${e.code} @ ${e.path}`).sort(), f);
  }
});

// ---------- rhythm ----------

/** Verhalten: Nur die Einheit „week“ ist lieferbar; „day“, „month“ und eine Zahl werden am Pfad rhythm/unit abgelehnt. */
test('testRhythmUnitDayAndOtherRejected', () => {
  for (const unit of ['day', 'month', 3]) rejects(scaleCard({ rhythm: { unit, times: 2 } }), '/items/0/rhythm/unit');
  ok(scaleCard({ rhythm: { unit: 'week', times: 2 } }));
});

/** Verhalten: times ist eine ganze Zahl von 1 bis 7; 0, 8, 2.5, Text und fehlend werden am Pfad rhythm/times abgelehnt. */
test('testRhythmTimesOutOfRangeRejected', () => {
  for (const times of [0, 8, 2.5, '3']) rejects(scaleCard({ rhythm: { unit: 'week', times } }), '/items/0/rhythm/times');
  rejects(scaleCard({ rhythm: { unit: 'week' } }), '/items/0/rhythm/times');
  ok(scaleCard({ rhythm: { unit: 'week', times: 1 } }));
  ok(scaleCard({ rhythm: { unit: 'week', times: 7 } }));
});

/** Verhalten: Ein Rhythmus ohne Antwort hat keine Karte, an der er wirken könnte: abgelehnt am Pfad rhythm. */
test('testRhythmWithoutAnswerRejected', () => rejects(tracker({ rhythm: { ...RHYTHM } }), '/items/0/rhythm'));

/** Verhalten: An einer Challenge bleibt rhythm „nicht vorgesehen“. */
test('testRhythmAtChallengeIsNotProvided', () => {
  const e = errors(challenge({ rhythm: { ...RHYTHM } })).find((x) => x.path === '/items/0/rhythm');
  assert.ok(e, 'Fehler bei /items/0/rhythm erwartet');
  assert.match(e.message, /nicht vorgesehen/);
});

// ---------- answer.type = auto ----------

/** Verhalten: auto ohne Ziel wird am Pfad answer/goal abgelehnt. */
test('testAutoWithoutGoalRejected', () => rejects(autoCard({ answer: { type: 'auto' } }), '/items/0/answer/goal'));

/** Verhalten: auto ohne Rhythmus wird am Pfad rhythm abgelehnt; der Ausweg nennt den Rhythmus. */
test('testAutoWithoutRhythmRejected', () => {
  rejects(autoCard({ rhythm: undefined }), '/items/0/rhythm');
  const e = errors(autoCard({ rhythm: undefined })).find((x) => x.path === '/items/0/rhythm');
  assert.match(e?.hint ?? '', /rhythm/);
});

/** Verhalten: auto an einer Gewohnheit vom Typ saboteur wird am Pfad type abgelehnt. */
test('testAutoSaboteurRejected', () => rejects(autoCard({ type: 'saboteur' }), '/items/0/type'));

/** Verhalten: auto mit Ziel und Wochenrhythmus an einer Gewohnheit vom Typ good ist gültig, für Workout und Meditation. */
test('testAutoGoodWithGoalAndRhythmAccepted', () => {
  ok(autoCard());
  ok(autoCard({ answer: { type: 'auto', goal: { type: 'meditation', minutes: 10 } }, rhythm: { unit: 'week', times: 5 } }));
});

/** Verhalten: Eine unbekannte Ziel-Art wird am Pfad answer/goal/type abgelehnt. */
test('testGoalTypeUnknownRejected', () => rejects(autoCard({ answer: { type: 'auto', goal: { type: 'steps', minutes: 15 } } }), '/items/0/answer/goal/type'));

/** Verhalten: Minuten 1 bis 180 ganzzahlig; 0, 181 und 1.5 werden am Pfad answer/goal/minutes abgelehnt. */
test('testGoalMinutesOutOfRangeRejected', () => {
  for (const minutes of [0, 181, 1.5]) rejects(autoCard({ answer: { type: 'auto', goal: { type: 'workout', minutes } } }), '/items/0/answer/goal/minutes');
  ok(autoCard({ answer: { type: 'auto', goal: { type: 'workout', minutes: 1 } } }));
  ok(autoCard({ answer: { type: 'auto', goal: { type: 'workout', minutes: 180 } } }));
});

/** Verhalten: Quelle Tracker ohne trackerId wird am Pfad answer/goal/trackerId abgelehnt. */
test('testGoalTrackerWithoutIdRejected', () => rejects(autoCard({ answer: { type: 'auto', goal: { type: 'tracker' } } }), '/items/0/answer/goal/trackerId', NOALC_CTX));

/** Verhalten: Quelle Tracker mit einem Tracker, den es nicht gibt (Kontext knownTrackers), wird am Pfad answer/goal/trackerId abgelehnt. */
test('testGoalTrackerUnknownIdRejected', () => {
  rejects(autoCard({ answer: { type: 'auto', goal: { type: 'tracker', trackerId: 'own.11111111-2222-4333-8444-555555555555' } } }), '/items/0/answer/goal/trackerId', NOALC_CTX);
});

/** Verhalten: minutes bei tracker und trackerId bei workout sind verboten (jeweils am eigenen Pfad). */
test('testGoalMixedFieldsRejected', () => {
  rejects(autoCard({ answer: { type: 'auto', goal: { type: 'tracker', trackerId: 'builtin.noalc', minutes: 15 } } }), '/items/0/answer/goal/minutes', NOALC_CTX);
  rejects(autoCard({ answer: { type: 'auto', goal: { type: 'workout', minutes: 15, trackerId: 'builtin.noalc' } } }), '/items/0/answer/goal/trackerId', NOALC_CTX);
});

/** Verhalten: goal an einer Skala wird am Pfad answer/goal abgelehnt. */
test('testGoalAtScaleRejected', () => rejects(scaleCard({ answer: { type: 'scale', goal: { ...GOAL } } }), '/items/0/answer/goal'));

/** Verhalten: goal an einer Notiz wird am Pfad answer/goal abgelehnt. */
test('testGoalAtNoteRejected', () => rejects(scaleCard({ answer: { type: 'note', goal: { ...GOAL } }, fulfilled: { rule: 'entered' } }), '/items/0/answer/goal'));

/** Verhalten: Der eingebaute NoAlc-Tracker ist ein gültiges Ziel der Karte. */
test('testGoalTrackerBuiltinNoAlcAccepted', () => ok(autoCard({ answer: { type: 'auto', goal: { type: 'tracker', trackerId: 'builtin.noalc' } } }), NOALC_CTX));

/** Verhalten: note, min und max haben bei auto keine Wirkung und werden an ihren drei Pfaden abgelehnt. */
test('testAutoWithNoteMinMaxRejected', () => {
  rejects(autoCard({ answer: { type: 'auto', goal: { ...GOAL }, note: true } }), '/items/0/answer/note');
  rejects(autoCard({ answer: { type: 'auto', goal: { ...GOAL }, min: 1 } }), '/items/0/answer/min');
  rejects(autoCard({ answer: { type: 'auto', goal: { ...GOAL }, max: 5 } }), '/items/0/answer/max');
});

/** Verhalten: text hat bei auto keine Wirkung (die Karte trägt den Namen) und wird am Pfad text abgelehnt. */
test('testAutoWithTextRejected', () => rejects(autoCard({ text: 'Hast du trainiert?' }), '/items/0/text'));

// ---------- fulfilled ----------

/** Verhalten: entered ist an täglicher und an wöchentlicher Karte gültig (Bestand bleibt gültig). */
test('testEnteredAcceptedAtDailyAndWeeklyCard', () => {
  ok(scaleCard({ rhythm: undefined, fulfilled: { rule: 'entered' } }));
  ok(scaleCard({ fulfilled: { rule: 'entered' } }));
  ok(scaleCard({ answer: { type: 'note' }, fulfilled: { rule: 'entered' } }));
});

/** Verhalten: fulfilled hat bei auto keine Wirkung (das Ziel bestimmt den Tag) und wird am Pfad fulfilled abgelehnt. */
test('testAutoWithFulfilledRejected', () => rejects(autoCard({ fulfilled: { rule: 'entered' } }), '/items/0/fulfilled'));

/** Verhalten: atLeast und atMost mit Wert 1 bis 5 sind bei Skala und Wochenrhythmus gültig (umgestellter S6-Fall). */
test('testAtLeastAtMostWithScaleAndRhythmAccepted', () => {
  ok(scaleCard({ rhythm: { unit: 'week', times: 3 }, fulfilled: { rule: 'atLeast', value: 4 } }));
  ok(scaleCard({ rhythm: { unit: 'week', times: 3 }, fulfilled: { rule: 'atMost', value: 2 } }));
  ok(scaleCard({ rhythm: { unit: 'week', times: 3 }, fulfilled: { rule: 'atLeast', value: 1 } }));
  ok(scaleCard({ rhythm: { unit: 'week', times: 3 }, fulfilled: { rule: 'atMost', value: 5 } }));
});

/** Verhalten: atLeast und atMost an einer täglichen Karte hätten keine Wirkung und werden am Pfad fulfilled/rule abgelehnt. */
test('testAtLeastAtMostWithoutRhythmRejected', () => {
  rejects(scaleCard({ rhythm: undefined, fulfilled: { rule: 'atLeast', value: 4 } }), '/items/0/fulfilled/rule');
  rejects(scaleCard({ rhythm: undefined, fulfilled: { rule: 'atMost', value: 2 } }), '/items/0/fulfilled/rule');
});

/** Verhalten: atLeast bei Antwort note wird abgelehnt, auch mit Wochenrhythmus (Pfad fulfilled, fulfilled/rule oder fulfilled/value). */
test('testAtLeastAtMostWithNoteRejected', () => {
  const paths = errorPaths(scaleCard({ answer: { type: 'note' }, fulfilled: { rule: 'atLeast', value: 3 } }));
  assert.ok(paths.some((p) => ['/items/0/fulfilled', '/items/0/fulfilled/rule', '/items/0/fulfilled/value'].includes(p)), `gefunden: ${paths.join(', ') || 'keiner'}`);
});

/** Verhalten: atLeast bei auto wird am Pfad fulfilled abgelehnt. */
test('testAutoWithAtLeastRejected', () => rejects(autoCard({ fulfilled: { rule: 'atLeast', value: 3 } }), '/items/0/fulfilled'));

// ---------- Antwortarten, die es noch nicht gibt ----------

/** Verhalten: check, count und levels bleiben „gibt es noch nicht“; die Meldung nennt jetzt die lieferbaren Arten scale, note und auto. */
test('testAnswerTypeCheckCountLevelsRejectedAndNamesDeliverableTypes', () => {
  for (const type of ['check', 'count', 'levels']) {
    const e = errors(scaleCard({ rhythm: undefined, answer: { type } })).find((x) => x.path === '/items/0/answer/type');
    assert.ok(e, `Fehler bei /items/0/answer/type erwartet für ${type}`);
    const text = `${e.message} ${e.hint}`;
    for (const name of ['scale', 'note', 'auto']) assert.ok(text.includes(name), `${type}: Text nennt „${name}“ nicht: ${text}`);
  }
});
