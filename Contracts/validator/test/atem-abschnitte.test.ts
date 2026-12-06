// S2 Meditation: Atem mit Abschnitten, Halten bis Tippen, Kreis und Runden der Folge (Issue #180): TDD RED.
// Spec: DOCS/specs/features/feature-180-atem-abschnitte.md, „Vertragsschärfung“ und Test Plan Punkt 5 (AC-9).
// Die Beispieldateien unter Contracts/deliveries/{valid,invalid}/breath-*.json prüft examples.test.ts; hier die Grenzwerte.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { validateDelivery } from '../src/index.ts';
import { breath, delivery, key } from './helpers.ts';

type Obj = Record<string, unknown>;

const FLAT = ['inhaleSeconds', 'holdInSeconds', 'exhaleSeconds', 'holdOutSeconds', 'rounds'];

/** Atemübung mit Abschnitten (ohne flache Zeiten), Fassung /2. */
function withSections(sections: Obj[], over: Obj = {}): Obj {
  const b = breath({ itemId: 'claude.test-abschnitte', sections, ...over });
  for (const f of FLAT) if (!(f in over)) delete b[f];
  return delivery([b], { format: 'hhhaven.delivery/2' });
}

const sec = (inhale: number, exhale: number, over: Obj = {}): Obj => ({ inhaleSeconds: inhale, exhaleSeconds: exhale, ...over });
const HOLD: Obj = { untilTap: true };

function errors(input: unknown) {
  const r = validateDelivery(input);
  assert.equal(r.valid, r.errors.length === 0, 'valid === (errors.length === 0)');
  return r.errors;
}
function keys(input: unknown): string[] {
  return errors(input).map(key).sort();
}
const only = (code: string, path: string): string[] => [`${code} @ ${path}`];

// ---------- gültige Formen ----------

/** Verhalten: Eine Folge aus Atem-Abschnitten mit Halten bis Tippen und Kreis ist gültig. */
test('Folge mit Abschnitten, untilTap, display circle und Folgerunden ist gültig', () => {
  assert.deepEqual(keys(withSections([sec(2, 2, { rounds: 30 }), HOLD, sec(5, 1, { holdInSeconds: 15 })], { rounds: 3, display: 'circle' })), []);
});

/** Verhalten: Pflicht im Atem-Abschnitt sind nur Ein- und Ausatmen; Halten und Runden dürfen fehlen. */
test('Abschnitt nur mit inhaleSeconds und exhaleSeconds ist gültig', () => {
  assert.deepEqual(keys(withSections([sec(4, 6)])), []);
});

/** Verhalten: Eine flache Atemübung darf die Darstellung Kreis tragen. */
test('flache Atemübung mit display circle ist gültig', () => {
  assert.deepEqual(keys(delivery([breath({ display: 'circle' })], { format: 'hhhaven.delivery/2' })), []);
});

/** Verhalten (Bestand): Die flache Atemübung im Format /1 bleibt gültig. */
test('flache Atemübung /1 bleibt gültig', () => {
  assert.deepEqual(keys(delivery([breath()])), []);
});

// ---------- Anzahl Abschnitte: 30 gültig, 31 ungültig (seit S5, #212; vorher 5/6) ----------

test('5 Abschnitte gültig', () => {
  assert.deepEqual(keys(withSections(Array.from({ length: 5 }, () => sec(4, 6)))), []);
});

/** Verhalten (S5, #212): Sechs Abschnitte sind jetzt erlaubt (Grenze 30). */
test('6 Abschnitte gültig (S5)', () => {
  assert.deepEqual(keys(withSections(Array.from({ length: 6 }, () => sec(4, 6)))), []);
});

/** Verhalten (S5, #212): 30 Abschnitte innerhalb der Gesamtzeit sind gültig (30 × 10 s = 300 s). */
test('30 Abschnitte gültig (S5)', () => {
  assert.deepEqual(keys(withSections(Array.from({ length: 30 }, () => sec(4, 6)))), []);
});

/** Verhalten (S5, #212): 31 Abschnitte werden mit Pfad sections und der Meldung der Spec abgelehnt. */
test('31 Abschnitte ungültig, Meldung und Ausweg wie in der Spec (S5)', () => {
  const errs = errors(withSections(Array.from({ length: 31 }, () => sec(4, 6))));
  assert.deepEqual(errs.map(key), only('LIST_SIZE', '/items/0/sections'));
  assert.match(errs[0]!.message, /Die Folge hat 31 Abschnitte, erlaubt sind 1 bis 30\./);
  assert.match(errs[0]!.hint, /Kürze die Folge oder fasse Abschnitte zusammen/);
});

test('0 Abschnitte ungültig (sections leer)', () => {
  assert.deepEqual(keys(withSections([])), only('LIST_SIZE', '/items/0/sections'));
});

// ---------- Runden der Folge: 1 und 10 gültig, 0 und 11 ungültig ----------

for (const rounds of [1, 10]) {
  test(`Folgerunden ${rounds} gültig`, () => {
    assert.deepEqual(keys(withSections([sec(2, 2), HOLD], { rounds })), []);
  });
}
for (const rounds of [0, 11]) {
  test(`Folgerunden ${rounds} ungültig`, () => {
    assert.deepEqual(keys(withSections([sec(2, 2), HOLD], { rounds })), only('OUT_OF_RANGE', '/items/0/rounds'));
  });
}

// ---------- ausgerollt: 30 gültig, über 30 ungültig ----------
// Abschnitte × Folgerunden höchstens 30 (unverändert durch S5).

test('ausgerollt 30 Abschnitte (3 × 10) gültig', () => {
  assert.deepEqual(keys(withSections([sec(1, 1), HOLD, sec(1, 1)], { rounds: 10 })), []);
});

test('ausgerollt 32 Abschnitte (4 × 8) ungültig, Meldung nennt 32 und 30', () => {
  const errs = errors(withSections([sec(1, 1), HOLD, sec(1, 1), HOLD], { rounds: 8 }));
  assert.deepEqual(errs.map(key), only('LIST_SIZE', '/items/0/sections'));
  assert.match(errs[0]!.message, /ausgerollt 32 Abschnitte, erlaubt sind 30/);
  assert.match(errs[0]!.hint, /Weniger Runden der Folge oder weniger Abschnitte/);
});

// ---------- Gesamtzeit: 3600 gültig, 3720 ungültig; untilTap zählt 0 ----------

test('Gesamtzeit 3600 s gültig ((30 + 30) × 30 × 2, Halten zählt 0)', () => {
  assert.deepEqual(keys(withSections([sec(30, 30, { rounds: 30 }), HOLD], { rounds: 2 })), []);
});

test('Gesamtzeit 3720 s ungültig ((31 + 31) × 30 × 2), Pfad /items/0, Meldung nennt 3720', () => {
  const errs = errors(withSections([sec(31, 31, { rounds: 30 }), HOLD], { rounds: 2 }));
  assert.deepEqual(errs.map(key), only('TOTAL_TOO_LONG', '/items/0'));
  assert.match(errs[0]!.message, /3720/);
});

test('Gesamtzeit zählt Halten und Runden je Abschnitt: (4 + 2 + 6 + 3) × 4 × 10 = 600 s gültig', () => {
  assert.deepEqual(keys(withSections([sec(4, 6, { holdInSeconds: 2, holdOutSeconds: 3, rounds: 4 })], { rounds: 10 })), []);
});

// ---------- Form der Abschnitte ----------

test('sections und flache Zeiten zugleich ungültig, Pfad /items/0', () => {
  const errs = errors(withSections([sec(4, 6)], { inhaleSeconds: 4, exhaleSeconds: 4 }));
  assert.deepEqual(errs.map(key), only('VALUE_NOT_ALLOWED', '/items/0'));
  assert.match(errs[0]!.message, /„sections“ und die Atemzeiten/);
  assert.match(errs[0]!.hint, /Nimm entweder „sections“ oder die flachen Atemzeiten/);
});

test('untilTap mit weiterem Feld ungültig, Pfad des Abschnitts, Meldung nennt das Feld', () => {
  const errs = errors(withSections([sec(4, 6), { untilTap: true, inhaleSeconds: 4 }]));
  assert.deepEqual(errs.map(key), only('FIELD_UNKNOWN', '/items/0/sections/1'));
  assert.match(errs[0]!.message, /„untilTap“ darf kein weiteres Feld haben \(„inhaleSeconds“\)/);
});

test('untilTap false ungültig', () => {
  const errs = errors(withSections([sec(4, 6), { untilTap: false }]));
  assert.deepEqual(errs.map(key), only('VALUE_NOT_ALLOWED', '/items/0/sections/1/untilTap'));
  assert.match(errs[0]!.message, /„untilTap“ darf nur „true“ sein/);
});

test('Folge ohne Atem-Abschnitt ungültig', () => {
  const errs = errors(withSections([HOLD]));
  assert.deepEqual(errs.map(key), only('FIELD_MISSING', '/items/0/sections'));
  assert.match(errs[0]!.message, /keinen Abschnitt mit Atem oder Stille/);
});

test('display rings ungültig, nur circle erlaubt', () => {
  const errs = errors(withSections([sec(4, 6)], { display: 'rings' }));
  assert.deepEqual(errs.map(key), only('VALUE_NOT_ALLOWED', '/items/0/display'));
  assert.match(errs[0]!.message, /„display“ darf nur „circle“ sein/);
});

// ---------- text im Atem-Abschnitt (S5, #212): 1 bis 300 Zeichen ----------

/** Verhalten (S5, #212): Ein Atem-Abschnitt darf einen Satz tragen. */
test('text im Atem-Abschnitt ist gültig (S5)', () => {
  assert.deepEqual(keys(withSections([sec(4, 6, { text: 'Atme ruhig.' })])), []);
});

for (const n of [1, 300]) {
  test(`text mit ${n} Zeichen im Atem-Abschnitt gültig (S5)`, () => {
    assert.deepEqual(keys(withSections([sec(4, 6, { text: 'A'.repeat(n) })])), []);
  });
}

/** Verhalten (S5, #212): Ein Satz über 300 Zeichen wird mit TEXT_TOO_LONG und Pfad abgelehnt. */
test('text mit 301 Zeichen im Atem-Abschnitt ungültig -> TEXT_TOO_LONG (S5)', () => {
  const errs = errors(withSections([sec(4, 6, { text: 'A'.repeat(301) })]));
  assert.deepEqual(errs.map(key), only('TEXT_TOO_LONG', '/items/0/sections/0/text'));
  assert.ok(errs[0]!.message.trim().length > 0 && errs[0]!.hint.trim().length > 0, 'Meldung und Ausweg');
});

test('text leer im Atem-Abschnitt ungültig -> TEXT_EMPTY (S5)', () => {
  assert.deepEqual(keys(withSections([sec(4, 6, { text: '' })])), only('TEXT_EMPTY', '/items/0/sections/0/text'));
});

test('text als Zahl im Atem-Abschnitt ungültig -> FIELD_TYPE (S5)', () => {
  assert.deepEqual(keys(withSections([sec(4, 6, { text: 42 })])), only('FIELD_TYPE', '/items/0/sections/0/text'));
});

/** Verhalten (S5, #212): Halten bis Tippen trägt weiterhin nur untilTap, auch keinen Satz. */
test('text im Abschnitt Halten bis Tippen bleibt ungültig, Meldung nennt text', () => {
  const errs = errors(withSections([sec(4, 6), { untilTap: true, text: 'Halte die Luft an.' }]));
  assert.deepEqual(errs.map(key), only('FIELD_UNKNOWN', '/items/0/sections/1'));
  assert.match(errs[0]!.message, /„text“/);
});

/** Verhalten (S5, #212): Ein anderes unbekanntes Feld im Atem-Abschnitt bleibt „nicht vorgesehen“. */
test('voice im Atem-Abschnitt bleibt unbekannt', () => {
  const errs = errors(withSections([sec(4, 6, { voice: 'Anna' })]));
  assert.deepEqual(errs.map(key), only('FIELD_UNKNOWN', '/items/0/sections/0/voice'));
  assert.match(errs[0]!.message, /Feld „voice“ ist im Format nicht vorgesehen/);
});

// ---------- Bereiche und Pflichtfelder im Abschnitt ----------

const ranges: [string, Obj, string][] = [
  ['inhaleSeconds 0', sec(0, 6), 'inhaleSeconds'],
  ['inhaleSeconds 61', sec(61, 6), 'inhaleSeconds'],
  ['exhaleSeconds 0', sec(4, 0), 'exhaleSeconds'],
  ['exhaleSeconds 61', sec(4, 61), 'exhaleSeconds'],
  ['holdInSeconds -1', sec(4, 6, { holdInSeconds: -1 }), 'holdInSeconds'],
  ['holdInSeconds 61', sec(4, 6, { holdInSeconds: 61 }), 'holdInSeconds'],
  ['holdOutSeconds 61', sec(4, 6, { holdOutSeconds: 61 }), 'holdOutSeconds'],
  ['rounds 0', sec(4, 6, { rounds: 0 }), 'rounds'],
  ['rounds 100', sec(1, 1, { rounds: 100 }), 'rounds'],
];
for (const [label, section, field] of ranges) {
  test(`Abschnitt ${label} -> OUT_OF_RANGE mit Pfad des Abschnitts`, () => {
    assert.deepEqual(keys(withSections([section])), only('OUT_OF_RANGE', `/items/0/sections/0/${field}`));
  });
}

test('Abschnitt ohne exhaleSeconds -> FIELD_MISSING', () => {
  assert.deepEqual(keys(withSections([{ inhaleSeconds: 4 }])), only('FIELD_MISSING', '/items/0/sections/0/exhaleSeconds'));
});

test('Abschnitt mit inhaleSeconds als Text -> FIELD_TYPE', () => {
  assert.deepEqual(keys(withSections([sec(4, 6, { inhaleSeconds: 'vier' })])), only('FIELD_TYPE', '/items/0/sections/0/inhaleSeconds'));
});
