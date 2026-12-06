// S4 Meditation: Stille-Abschnitte, Glocken, Abschnittstitel und Schlussgong (Issue #211): TDD RED.
// Spec: DOCS/specs/features/feature-211-meditation-stille-glocken.md, „Vertragsschärfung“ und Test Plan Punkt 9 (AC-10).
// Die Beispieldateien unter Contracts/deliveries/{valid,invalid}/breath-*.json prüft examples.test.ts; hier die Grenzwerte.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { validateDelivery } from '../src/index.ts';
import { breath, delivery, key } from './helpers.ts';

type Obj = Record<string, unknown>;

const FLAT = ['inhaleSeconds', 'holdInSeconds', 'exhaleSeconds', 'holdOutSeconds', 'rounds'];

/** Meditation mit Abschnitten (ohne flache Zeiten), Fassung /2. */
function med(sections: Obj[], over: Obj = {}): Obj {
  const b = breath({ itemId: 'claude.test-stille', sections, ...over });
  for (const f of FLAT) if (!(f in over)) delete b[f];
  return delivery([b], { format: 'hhhaven.delivery/2' });
}

const silence = (seconds: number, over: Obj = {}): Obj => ({ type: 'silence', seconds, ...over });
const sec = (inhale: number, exhale: number, over: Obj = {}): Obj => ({ inhaleSeconds: inhale, exhaleSeconds: exhale, ...over });

function errors(input: unknown) {
  const r = validateDelivery(input);
  assert.equal(r.valid, r.errors.length === 0, 'valid === (errors.length === 0)');
  return r.errors;
}
const keys = (input: unknown): string[] => errors(input).map(key).sort();
const only = (code: string, path: string): string[] => [`${code} @ ${path}`];

// ---------- gültige Formen ----------

/** Verhalten: Ein einzelner Stille-Abschnitt nur mit Dauer ist eine gültige Meditation. */
test('ein Stille-Abschnitt nur mit seconds ist gültig', () => {
  assert.deepEqual(keys(med([silence(600)])), []);
});

/** Verhalten: Zazen 25 (Stille mit Glocken und Titel, Schlussgong) ist gültig. */
test('Stille mit title, bell und endGong ist gültig', () => {
  const sections = [silence(1500, { title: 'Sitzen', bell: { atStart: true, everyMinutes: 5 } }), silence(120, { title: 'Ausklang', bell: { atStart: true } })];
  assert.deepEqual(keys(med(sections, { endGong: true })), []);
});

/** Verhalten: Ein leeres bell-Objekt bedeutet keine Glocke und ist erlaubt. */
test('leeres bell-Objekt ist gültig', () => {
  assert.deepEqual(keys(med([silence(60, { bell: {} })])), []);
});

/** Verhalten: type breath ausdrücklich gesetzt gleicht dem Standard ohne type. */
test('type breath im Atem-Abschnitt ist gültig', () => {
  assert.deepEqual(keys(med([sec(4, 6, { type: 'breath' })])), []);
});

/** Verhalten: Atem und Stille lassen sich mischen; Titel im Atem-Abschnitt ist erlaubt. */
test('Mischfolge aus Atem mit title und Stille ist gültig', () => {
  assert.deepEqual(keys(med([sec(4, 6, { rounds: 10, title: 'Ankommen' }), silence(1200, { bell: { atStart: true, everyMinutes: 10 } })])), []);
});

/** Verhalten: Eine Folge aus Halten bis Tippen und Stille hat einen Abschnitt mit Stille und ist gültig. */
test('Halten bis Tippen plus Stille ist gültig (kein Atem nötig)', () => {
  assert.deepEqual(keys(med([{ untilTap: true }, silence(60)])), []);
});

/** Verhalten: endGong false ist auch an einer flachen Atemübung erlaubt (Fassung /2). */
test('flache Atemübung mit endGong false in /2 ist gültig', () => {
  assert.deepEqual(keys(delivery([breath({ endGong: false })], { format: 'hhhaven.delivery/2' })), []);
});

// ---------- seconds: 1 und 3600 gültig, 0 und 3601 ungültig ----------

for (const s of [1, 3600]) {
  test(`seconds ${s} gültig`, () => {
    assert.deepEqual(keys(med([silence(s)])), []);
  });
}
for (const s of [0, 3601]) {
  test(`seconds ${s} ungültig -> OUT_OF_RANGE mit Pfad`, () => {
    assert.deepEqual(keys(med([silence(s)])), only('OUT_OF_RANGE', '/items/0/sections/0/seconds'));
  });
}

test('Stille ohne seconds -> FIELD_MISSING', () => {
  assert.deepEqual(keys(med([{ type: 'silence' }])), only('FIELD_MISSING', '/items/0/sections/0/seconds'));
});

// ---------- bell.everyMinutes: 1 und 60 gültig, 0 und 61 ungültig ----------

for (const m of [1, 60]) {
  test(`everyMinutes ${m} gültig`, () => {
    assert.deepEqual(keys(med([silence(600, { bell: { everyMinutes: m } })])), []);
  });
}
for (const m of [0, 61]) {
  test(`everyMinutes ${m} ungültig -> OUT_OF_RANGE mit Pfad`, () => {
    assert.deepEqual(keys(med([silence(600, { bell: { everyMinutes: m } })])), only('OUT_OF_RANGE', '/items/0/sections/0/bell/everyMinutes'));
  });
}

test('atStart als Text -> FIELD_TYPE', () => {
  assert.deepEqual(keys(med([silence(600, { bell: { atStart: 'ja' } })])), only('FIELD_TYPE', '/items/0/sections/0/bell/atStart'));
});

test('bell.soft ist unbekannt (S5)', () => {
  const errs = errors(med([silence(600, { bell: { atStart: true, soft: true } })]));
  assert.deepEqual(errs.map(key), only('FIELD_UNKNOWN', '/items/0/sections/0/bell/soft'));
  assert.match(errs[0]!.message, /Feld „soft“ ist im Format nicht vorgesehen/);
});

// ---------- title: 40 gültig, 41 und leer ungültig ----------

test('title mit 40 Zeichen im Stille-Abschnitt gültig', () => {
  assert.deepEqual(keys(med([silence(60, { title: 'A'.repeat(40) })])), []);
});
test('title mit 40 Zeichen im Atem-Abschnitt gültig', () => {
  assert.deepEqual(keys(med([sec(4, 6, { title: 'A'.repeat(40) })])), []);
});
test('title mit 41 Zeichen ungültig -> TEXT_TOO_LONG', () => {
  assert.deepEqual(keys(med([silence(60, { title: 'A'.repeat(41) })])), only('TEXT_TOO_LONG', '/items/0/sections/0/title'));
});
test('title leer ungültig -> TEXT_EMPTY', () => {
  assert.deepEqual(keys(med([silence(60, { title: '' })])), only('TEXT_EMPTY', '/items/0/sections/0/title'));
});
test('title im Abschnitt Halten bis Tippen bleibt ungültig', () => {
  assert.deepEqual(keys(med([sec(4, 6), { untilTap: true, title: 'Halten' }])), only('FIELD_UNKNOWN', '/items/0/sections/1'));
});

// ---------- endGong ----------

test('endGong als Text -> FIELD_TYPE', () => {
  assert.deepEqual(keys(med([silence(60)], { endGong: 'ja' })), only('FIELD_TYPE', '/items/0/endGong'));
});

// ---------- Form des Stille-Abschnitts ----------

test('type unbekannt -> VALUE_NOT_ALLOWED, Meldung nennt breath und silence', () => {
  const errs = errors(med([silence(60, { type: 'walking' })]));
  assert.deepEqual(errs.map(key), only('VALUE_NOT_ALLOWED', '/items/0/sections/0/type'));
  assert.match(errs[0]!.message, /„type“ darf nur „breath“ oder „silence“ sein/);
});

test('Stille mit Atemzeiten ungültig, Pfad des Abschnitts, Meldung nennt das Feld', () => {
  const errs = errors(med([silence(60, { inhaleSeconds: 4 })]));
  assert.deepEqual(errs.map(key), only('FIELD_UNKNOWN', '/items/0/sections/0'));
  assert.match(errs[0]!.message, /Ein Stille-Abschnitt hat keine Atemzeiten \(„inhaleSeconds“\)/);
});

test('Stille mit rounds ungültig', () => {
  assert.deepEqual(keys(med([silence(60, { rounds: 2 })])), only('FIELD_UNKNOWN', '/items/0/sections/0'));
});

test('Stille mit untilTap ungültig', () => {
  assert.deepEqual(keys(med([silence(60, { untilTap: true })])), only('FIELD_UNKNOWN', '/items/0/sections/0'));
});

test('bell im Atem-Abschnitt ungültig, Meldung nennt bell', () => {
  const errs = errors(med([sec(4, 6, { bell: { atStart: true } })]));
  assert.deepEqual(errs.map(key), only('FIELD_UNKNOWN', '/items/0/sections/0/bell'));
  assert.match(errs[0]!.message, /„bell“ gilt nur im Stille-Abschnitt/);
});

test('seconds im Atem-Abschnitt ungültig, Meldung nennt seconds', () => {
  const errs = errors(med([sec(4, 6, { seconds: 60 })]));
  assert.deepEqual(errs.map(key), only('FIELD_UNKNOWN', '/items/0/sections/0/seconds'));
  assert.match(errs[0]!.message, /„seconds“ gilt nur im Stille-Abschnitt/);
});

test('text im Abschnitt bleibt unbekannt (S5)', () => {
  assert.deepEqual(keys(med([silence(60, { text: 'Atme ruhig.' })])), only('FIELD_UNKNOWN', '/items/0/sections/0/text'));
});

// ---------- Folge ----------

test('sections leer: Meldung „0 Abschnitte“ und Ausweg', () => {
  const errs = errors(med([]));
  assert.deepEqual(errs.map(key), only('LIST_SIZE', '/items/0/sections'));
  assert.match(errs[0]!.message, /Die Folge hat 0 Abschnitte, erlaubt sind 1 bis 5\./);
  assert.match(errs[0]!.hint, /Füge mindestens einen Abschnitt mit Stille oder Atem hinzu/);
});

test('Folge nur aus Halten bis Tippen: neue Meldung „Atem oder Stille“', () => {
  const errs = errors(med([{ untilTap: true }]));
  assert.deepEqual(errs.map(key), only('FIELD_MISSING', '/items/0/sections'));
  assert.match(errs[0]!.message, /keinen Abschnitt mit Atem oder Stille/);
  assert.match(errs[0]!.hint, /„type“: „silence“ und „seconds“/);
});

test('5 Stille-Abschnitte gültig, 6 ungültig', () => {
  assert.deepEqual(keys(med(Array.from({ length: 5 }, () => silence(60)))), []);
  assert.deepEqual(keys(med(Array.from({ length: 6 }, () => silence(60)))), only('LIST_SIZE', '/items/0/sections'));
});

// ---------- Gesamtzeit: Stille zählt seconds ----------

test('Gesamtzeit 3600 s gültig (Stille 1800 + Atem (30 + 30) × 30)', () => {
  assert.deepEqual(keys(med([silence(1800), sec(30, 30, { rounds: 30 })])), []);
});

test('Gesamtzeit 3602 s ungültig (Stille 3600 + Atem 1 + 1), Pfad /items/0, Meldung nennt 3602', () => {
  const errs = errors(med([silence(3600), sec(1, 1)]));
  assert.deepEqual(errs.map(key), only('TOTAL_TOO_LONG', '/items/0'));
  assert.match(errs[0]!.message, /3602/);
});

test('Gesamtzeit 3600 s gültig: Stille 3600 allein', () => {
  assert.deepEqual(keys(med([silence(3600)])), []);
});

test('Gesamtzeit mal Runden der Folge: Stille 1800 × 2 = 3600 gültig, × 3 ungültig', () => {
  assert.deepEqual(keys(med([silence(1800)], { rounds: 2 })), []);
  assert.deepEqual(keys(med([silence(1800)], { rounds: 3 })), only('TOTAL_TOO_LONG', '/items/0'));
});
