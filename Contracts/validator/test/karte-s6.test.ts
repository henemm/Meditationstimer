// S6 Karte: Frage und Skala 1 bis 5 mit Notiz (Issue #173): TDD RED, Feldregeln des Prüfers.
// Spec: DOCS/specs/features/feature-173-checkin.md, Entscheidungen 1, 3, 4 und „Vertrag“. Geprüft wird der Pfad des Fehlers
// (JSON-Pointer, z. B. /items/0/answer/max), nicht ein vorab geratener Fehlercode.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { validateDelivery } from '../src/index.ts';
import { challenge, delivery, impulse, loadExamples, stage, tracker } from './helpers.ts';

type Obj = Record<string, unknown>;

const errorPaths = (item: unknown): string[] => {
  const r = validateDelivery(delivery([item]));
  assert.equal(r.valid, r.errors.length === 0, 'valid === (errors.length === 0)');
  for (const e of r.errors) assert.ok(e.message.trim().length > 0 && e.hint.trim().length > 0, `Meldung oder Ausweg leer bei ${e.path}`);
  return r.errors.map((e) => e.path);
};
const ok = (item: unknown) => assert.deepEqual(errorPaths(item), []);
const rejects = (item: unknown, path: string) => assert.ok(errorPaths(item).includes(path), `Fehler bei ${path} erwartet, gefunden: ${errorPaths(item).join(', ') || 'keiner'}`);

// Tracker mit Antwort: ohne mode, levels, dailyGoal, joker
const card = (over: Obj = {}) => tracker({ mode: undefined, dailyGoal: undefined, text: 'Wie erholt bist du aufgewacht?', answer: { type: 'scale', note: true }, fulfilled: { rule: 'entered' }, ...over });

// ---------- Typ und Antwort passen zusammen (F001) ----------

/** Verhalten: Eine Gewohnheit vom Typ saboteur mit Antwort Notiz kann die App nicht lesen (Notiz ist Ja/Nein, saboteur kennt das nicht): abgelehnt am Antwort-Typ. */
test('saboteur mit Antwort note wird abgelehnt', () => rejects(card({ type: 'saboteur', answer: { type: 'note' }, fulfilled: { rule: 'entered' } }), '/items/0/answer/type'));

/** Verhalten: Eine Gewohnheit vom Typ saboteur mit Skala wird abgelehnt (E1, #233): die App zeigt für saboteur keine Skala-Karte. Pfad ist der Typ, der Ausweg: good setzen oder answer weglassen. Die Datei unter invalid/ belegt es. */
test('saboteur mit Skala wird abgelehnt', () => {
  rejects(card({ type: 'saboteur' }), '/items/0/type');
  const ex = loadExamples('invalid').find((e) => e.file === 'tracker-saboteur-scale.json');
  assert.ok(ex, 'Contracts/deliveries/invalid/tracker-saboteur-scale.json fehlt');
  const got = validateDelivery(ex.delivery, ex.context).errors.map((e) => e.path);
  assert.ok(got.includes('/items/0/type'), `Fehler bei /items/0/type erwartet, gefunden: ${got.join(', ') || 'keiner'}`);
  assert.ok(validateDelivery(ex.delivery, ex.context).errors.some((e) => /good/.test(e.hint) && /answer/.test(e.hint)), 'Ausweg nennt good und answer');
});

/** Verhalten: good mit Skala oder Notiz bleiben gültig. */
test('good mit Skala oder Notiz sind gültig', () => {
  ok(card({ type: 'good' }));
  ok(card({ type: 'good', answer: { type: 'note' }, fulfilled: { rule: 'entered' } }));
});

// ---------- Gültige Formen ----------

/** Verhalten: Skala 1 bis 5 mit Notiz und Erfüllt-Regel „entered“ ist eine gültige Lieferung, mode ist nicht Pflicht. */
test('Skala mit Notiz ohne mode ist gültig', () => ok(card()));

/** Verhalten: Skala mit ausdrücklich min 1 und max 5 ist gültig. */
test('Skala min 1 max 5 ist gültig', () => ok(card({ answer: { type: 'scale', min: 1, max: 5 } })));

/** Verhalten: Antwort Notiz ist gültig. */
test('Antwort note ist gültig', () => ok(card({ text: 'Wofür bist du heute dankbar?', answer: { type: 'note' }, fulfilled: { rule: 'entered' } })));

/** Verhalten: Erfüllt-Regel atLeast und atMost mit Wert 1 bis 5 bei Skala ist mit Wochenrhythmus gültig (S9: ohne Rhythmus hätten sie keine Wirkung und werden abgelehnt). */
test('fulfilled atLeast 4 und atMost 2 bei Skala sind gültig', () => {
  const weekly = { rhythm: { unit: 'week', times: 3 } };
  ok(card({ ...weekly, fulfilled: { rule: 'atLeast', value: 4 } }));
  ok(card({ ...weekly, fulfilled: { rule: 'atMost', value: 2 } }));
  ok(card({ ...weekly, fulfilled: { rule: 'atLeast', value: 1 } }));
  ok(card({ ...weekly, fulfilled: { rule: 'atMost', value: 5 } }));
  rejects(card({ fulfilled: { rule: 'atLeast', value: 4 } }), '/items/0/fulfilled/rule');
  rejects(card({ fulfilled: { rule: 'atMost', value: 2 } }), '/items/0/fulfilled/rule');
});

/** Verhalten: fulfilled ist freiwillig. */
test('Antwort ohne fulfilled ist gültig', () => ok(card({ fulfilled: undefined })));

/** Verhalten: Ein Tracker ohne answer bleibt wie bisher (mode Pflicht, kein text). */
test('Tracker ohne answer unverändert gültig', () => {
  ok(tracker());
  rejects(tracker({ mode: undefined }), '/items/0/mode');
});

// ---------- answer ----------

/** Verhalten: Skala bis 7 wird abgelehnt, Pfad answer/max. */
test('answer.max 7 wird abgelehnt', () => rejects(card({ answer: { type: 'scale', min: 1, max: 7 } }), '/items/0/answer/max'));
test('answer.max 4 wird abgelehnt', () => rejects(card({ answer: { type: 'scale', max: 4 } }), '/items/0/answer/max'));
test('answer.min 0 wird abgelehnt', () => rejects(card({ answer: { type: 'scale', min: 0, max: 5 } }), '/items/0/answer/min'));
test('answer.min 2 wird abgelehnt', () => rejects(card({ answer: { type: 'scale', min: 2, max: 5 } }), '/items/0/answer/min'));

/** Verhalten: Unbekannte Antwortart wird abgelehnt. */
test('answer.type slider wird abgelehnt', () => rejects(card({ answer: { type: 'slider' } }), '/items/0/answer/type'));
test('answer ohne type wird abgelehnt', () => rejects(card({ answer: {} }), '/items/0/answer/type'));
test('answer als Text wird abgelehnt', () => rejects(card({ answer: 'scale' }), '/items/0/answer'));

/** Verhalten: note (Notiz freiwillig) gilt nur bei Skala, min und max nur bei Skala. */
test('answer.note bei Antwort note wird abgelehnt', () => rejects(card({ answer: { type: 'note', note: true } }), '/items/0/answer/note'));
test('answer.max bei Antwort note wird abgelehnt', () => rejects(card({ answer: { type: 'note', max: 5 } }), '/items/0/answer/max'));
test('answer.note als Text wird abgelehnt', () => rejects(card({ answer: { type: 'scale', note: 'ja' } }), '/items/0/answer/note'));
test('unbekanntes Feld in answer wird abgelehnt', () => rejects(card({ answer: { type: 'scale', step: 1 } }), '/items/0/answer/step'));

// ---------- fulfilled ----------

/** Verhalten: Unbekannte Regel wird abgelehnt. */
test('fulfilled.rule unbekannt wird abgelehnt', () => rejects(card({ fulfilled: { rule: 'always' } }), '/items/0/fulfilled/rule'));
test('fulfilled ohne rule wird abgelehnt', () => rejects(card({ fulfilled: {} }), '/items/0/fulfilled/rule'));

/** Verhalten: Wert 1 bis 5, nur bei atLeast/atMost. */
test('fulfilled.value 0 und 6 werden abgelehnt', () => {
  rejects(card({ fulfilled: { rule: 'atLeast', value: 0 } }), '/items/0/fulfilled/value');
  rejects(card({ fulfilled: { rule: 'atMost', value: 6 } }), '/items/0/fulfilled/value');
});
test('fulfilled atLeast ohne value wird abgelehnt', () => rejects(card({ fulfilled: { rule: 'atLeast' } }), '/items/0/fulfilled/value'));
test('fulfilled entered mit value wird abgelehnt', () => rejects(card({ fulfilled: { rule: 'entered', value: 3 } }), '/items/0/fulfilled/value'));
test('fulfilled value bei Antwort note wird abgelehnt', () => {
  rejects(card({ answer: { type: 'note' }, fulfilled: { rule: 'atLeast', value: 3 } }), '/items/0/fulfilled/value');
});

// ---------- text ----------

/** Verhalten: text ist bei answer Pflicht, 1 bis 300 Zeichen, sonst verboten. */
test('answer ohne text wird abgelehnt', () => rejects(card({ text: undefined }), '/items/0/text'));
test('text leer wird abgelehnt', () => rejects(card({ text: '' }), '/items/0/text'));
test('text mit 300 Zeichen ist gültig, mit 301 nicht', () => {
  ok(card({ text: 'a'.repeat(300) }));
  rejects(card({ text: 'a'.repeat(301) }), '/items/0/text');
});
test('text ohne answer wird abgelehnt', () => rejects(tracker({ text: 'Wie war dein Tag?' }), '/items/0/text'));
test('fulfilled ohne answer wird abgelehnt', () => rejects(tracker({ fulfilled: { rule: 'entered' } }), '/items/0/fulfilled'));

// ---------- Verbote mit answer ----------

/** Verhalten: Mit answer bestimmt die Antwort den Modus; mode, levels, dailyGoal, joker sind verboten. */
test('answer mit mode wird abgelehnt', () => rejects(card({ mode: 'yesNo' }), '/items/0/mode'));
test('answer mit dailyGoal wird abgelehnt', () => rejects(card({ dailyGoal: 6 }), '/items/0/dailyGoal'));
test('answer mit levels wird abgelehnt', () => {
  rejects(card({ levels: [{ name: 'A', icon: '💧', effect: 'success' }, { name: 'B', icon: '⚡', effect: 'breaksStreak' }] }), '/items/0/levels');
});
test('answer mit joker wird abgelehnt', () => rejects(card({ joker: { count: 3, periodDays: 7 } }), '/items/0/joker'));

// ---------- Impuls kind ----------

const withImpulse = (over: Obj) => challenge({ stages: [stage(7, { content: { type: 'impulses', impulses: Array.from({ length: 7 }, (_, i) => (i === 0 ? clean(impulse(1, over)) : impulse(i + 1))) } })] });
const question = (over: Obj = {}): Obj => ({ text: 'Was hat dich heute zum Lächeln gebracht?', moment: 'evening', kind: 'question', question: undefined, ...over });
const clean = (o: Obj): Obj => { for (const k of Object.keys(o)) if (o[k] === undefined) delete o[k]; return o; };

/** Verhalten: Ein Impuls mit kind question und text ist gültig, ohne question-Feld. */
test('Impuls kind question ohne question-Feld ist gültig', () => ok(withImpulse(question())));
test('Impuls kind impulse ist gültig', () => ok(withImpulse({ kind: 'impulse' })));
test('Impuls ohne kind bleibt gültig (Bestand)', () => ok(challenge()));

/** Verhalten: Bei kind question ist das Feld question verboten. */
test('Impuls kind question mit question-Feld wird abgelehnt', () => {
  rejects(withImpulse(question({ question: 'Was ist dir aufgefallen?' })), '/items/0/stages/0/content/impulses/0/question');
});
test('Impuls kind unbekannt wird abgelehnt', () => rejects(withImpulse(clean(question({ kind: 'poll' }))), '/items/0/stages/0/content/impulses/0/kind'));
test('Impuls kind question mit leerem text oder über 300 Zeichen wird abgelehnt', () => {
  rejects(withImpulse(clean(question({ text: '' }))), '/items/0/stages/0/content/impulses/0/text');
  rejects(withImpulse(clean(question({ text: 'a'.repeat(301) }))), '/items/0/stages/0/content/impulses/0/text');
});
