// S4 Meditation: Stille-Abschnitte, Glocken, Abschnittstitel und Schlussgong (Issue #211): TDD RED.
// Spec: DOCS/specs/features/feature-211-meditation-stille-glocken.md, „Vertragsschärfung“ und Test Plan Punkt 9 (AC-10).
// Die Beispieldateien unter Contracts/deliveries/{valid,invalid}/breath-*.json prüft examples.test.ts; hier die Grenzwerte.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { validateDelivery } from '../src/index.ts';
import { breath, delivery, key, loadExamples } from './helpers.ts';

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

// ---------- bell.soft (S5, #212): Wahrheitswert, nur im Stille-Abschnitt ----------

for (const soft of [true, false]) {
  /** Verhalten (S5, #212): Die leise Glocke ist ein Wahrheitswert in bell. */
  test(`bell.soft ${soft} im Stille-Abschnitt gültig (S5)`, () => {
    assert.deepEqual(keys(med([silence(600, { bell: { atStart: true, everyMinutes: 5, soft } })])), []);
  });
}

test('bell.soft als Text ungültig -> FIELD_TYPE mit Pfad (S5)', () => {
  assert.deepEqual(keys(med([silence(600, { bell: { atStart: true, soft: 'ja' } })])), only('FIELD_TYPE', '/items/0/sections/0/bell/soft'));
});

test('bell.soft als Zahl ungültig -> FIELD_TYPE mit Pfad (S5)', () => {
  assert.deepEqual(keys(med([silence(600, { bell: { atStart: true, soft: 1 } })])), only('FIELD_TYPE', '/items/0/sections/0/bell/soft'));
});

/** Verhalten (S5, #212): Ein anderes unbekanntes Feld in bell bleibt „nicht vorgesehen“. */
test('bell.volume bleibt unbekannt', () => {
  const errs = errors(med([silence(600, { bell: { atStart: true, volume: 0.3 } })]));
  assert.deepEqual(errs.map(key), only('FIELD_UNKNOWN', '/items/0/sections/0/bell/volume'));
  assert.match(errs[0]!.message, /Feld „volume“ ist im Format nicht vorgesehen/);
});

/** Verhalten (S5, #212): bell mit soft im Atem-Abschnitt bleibt bei der S4-Meldung. */
test('bell.soft im Atem-Abschnitt ungültig, Meldung nennt bell', () => {
  const errs = errors(med([sec(4, 6, { bell: { atStart: true, soft: true } })]));
  assert.deepEqual(errs.map(key), only('FIELD_UNKNOWN', '/items/0/sections/0/bell'));
  assert.match(errs[0]!.message, /„bell“ gilt nur im Stille-Abschnitt/);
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

test('Stille mit untilTap ungültig, Meldung erklärt feste Dauer und nennt den Ausweg', () => {
  const input = med([silence(60, { untilTap: true })]);
  assert.deepEqual(keys(input), only('FIELD_UNKNOWN', '/items/0/sections/0'));
  const [err] = errors(input);
  assert.match(err!.message, /Stille gibt es nur mit fester Dauer \(„seconds“\)/);
  assert.match(err!.message, /„Stille bis Tippen“ gibt es nicht/);
  assert.doesNotMatch(err!.message, /keine Atemzeiten/, 'die irreführende Meldung über Atemzeiten ist weg');
  assert.match(err!.hint, /Gib „seconds“ an/);
  assert.match(err!.hint, /„untilTap“: true/);
  assert.doesNotMatch(err!.hint, /„type“: „breath“/, 'der irreführende Ausweg ist weg');
});

/** Verhalten: Die Datei unter invalid/ belegt die Abweisung mit Code, Pfad und der neuen Meldung. */
test('invalid/breath-untiltap-in-silence.json: Datei vorhanden, abgelehnt mit FIELD_UNKNOWN am Abschnitt', () => {
  const ex = loadExamples('invalid').find((e) => e.file === 'breath-untiltap-in-silence.json');
  assert.ok(ex, 'Contracts/deliveries/invalid/breath-untiltap-in-silence.json fehlt');
  assert.deepEqual(ex.expected.errors, [{ code: 'FIELD_UNKNOWN', path: '/items/0/sections/0' }]);
  assert.equal(typeof ex.expected.schemaRejects, 'boolean', 'schemaRejects muss true oder false sein');
  const errs = errors(ex.delivery);
  assert.deepEqual(errs.map(key), only('FIELD_UNKNOWN', '/items/0/sections/0'));
  assert.match(errs[0]!.message, /Stille gibt es nur mit fester Dauer/);
  assert.match(ex.expected.reason ?? '', /Stille/);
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

// ---------- text im Stille-Abschnitt (S5, #212): 1 bis 300 Zeichen ----------

/** Verhalten (S5, #212): Ein Stille-Abschnitt darf einen Satz tragen. */
test('text im Stille-Abschnitt ist gültig (S5)', () => {
  assert.deepEqual(keys(med([silence(60, { title: 'Füße', text: 'Spüre deine Füße auf dem Boden.' })])), []);
});

for (const n of [1, 300]) {
  test(`text mit ${n} Zeichen im Stille-Abschnitt gültig (S5)`, () => {
    assert.deepEqual(keys(med([silence(60, { text: 'A'.repeat(n) })])), []);
  });
}

test('text mit 301 Zeichen im Stille-Abschnitt ungültig -> TEXT_TOO_LONG (S5)', () => {
  assert.deepEqual(keys(med([silence(60, { text: 'A'.repeat(301) })])), only('TEXT_TOO_LONG', '/items/0/sections/0/text'));
});

test('text leer im Stille-Abschnitt ungültig -> TEXT_EMPTY (S5)', () => {
  assert.deepEqual(keys(med([silence(60, { text: '' })])), only('TEXT_EMPTY', '/items/0/sections/0/text'));
});

test('text nur aus Leerzeichen im Stille-Abschnitt ungültig -> TEXT_EMPTY (S5)', () => {
  assert.deepEqual(keys(med([silence(60, { text: '   ' })])), only('TEXT_EMPTY', '/items/0/sections/0/text'));
});

test('text als Zahl im Stille-Abschnitt ungültig -> FIELD_TYPE (S5)', () => {
  assert.deepEqual(keys(med([silence(60, { text: 42 })])), only('FIELD_TYPE', '/items/0/sections/0/text'));
});

/** Verhalten (S5, #212): Ein anderes unbekanntes Feld im Stille-Abschnitt bleibt „nicht vorgesehen“. */
test('voice im Stille-Abschnitt bleibt unbekannt', () => {
  const errs = errors(med([silence(60, { voice: 'Anna' })]));
  assert.deepEqual(errs.map(key), only('FIELD_UNKNOWN', '/items/0/sections/0/voice'));
  assert.match(errs[0]!.message, /Feld „voice“ ist im Format nicht vorgesehen/);
});

// ---------- Folge ----------

test('sections leer: Meldung „0 Abschnitte“ und Ausweg', () => {
  const errs = errors(med([]));
  assert.deepEqual(errs.map(key), only('LIST_SIZE', '/items/0/sections'));
  assert.match(errs[0]!.message, /Die Folge hat 0 Abschnitte, erlaubt sind 1 bis 30\./);
  assert.match(errs[0]!.hint, /Füge mindestens einen Abschnitt mit Stille oder Atem hinzu/);
});

test('Folge nur aus Halten bis Tippen: neue Meldung „Atem oder Stille“', () => {
  const errs = errors(med([{ untilTap: true }]));
  assert.deepEqual(errs.map(key), only('FIELD_MISSING', '/items/0/sections'));
  assert.match(errs[0]!.message, /keinen Abschnitt mit Atem oder Stille/);
  assert.match(errs[0]!.hint, /„type“: „silence“ und „seconds“/);
});

/** Verhalten (S5, #212): Die Folge darf bis zu 30 Abschnitte haben. */
test('5, 6 und 30 Stille-Abschnitte gültig, 31 ungültig (S5)', () => {
  assert.deepEqual(keys(med(Array.from({ length: 5 }, () => silence(60)))), []);
  assert.deepEqual(keys(med(Array.from({ length: 6 }, () => silence(60)))), []);
  assert.deepEqual(keys(med(Array.from({ length: 30 }, () => silence(60)))), []);
  const errs = errors(med(Array.from({ length: 31 }, () => silence(60))));
  assert.deepEqual(errs.map(key), only('LIST_SIZE', '/items/0/sections'));
  assert.match(errs[0]!.message, /Die Folge hat 31 Abschnitte, erlaubt sind 1 bis 30\./);
  assert.match(errs[0]!.hint, /Kürze die Folge oder fasse Abschnitte zusammen/);
});

/** Verhalten (S5, #212): 30 Abschnitte × 120 s = 3600 s ist die volle Stunde und gültig. */
test('30 Stille-Abschnitte mit zusammen 3600 s gültig (S5)', () => {
  assert.deepEqual(keys(med(Array.from({ length: 30 }, () => silence(120)))), []);
});

/** Verhalten (S5, #212): 30 Abschnitte mit zusammen 3601 s überschreiten die Gesamtzeit. */
test('30 Stille-Abschnitte mit zusammen 3601 s ungültig -> TOTAL_TOO_LONG (S5)', () => {
  const sections = [...Array.from({ length: 29 }, () => silence(120)), silence(121)];
  const errs = errors(med(sections));
  assert.deepEqual(errs.map(key), only('TOTAL_TOO_LONG', '/items/0'));
  assert.match(errs[0]!.message, /3601/);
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

test('Gesamtzeit 3601 s ungültig (Stille 3600 + Stille 1), Meldung nennt 3601', () => {
  const errs = errors(med([silence(3600), silence(1)]));
  assert.deepEqual(errs.map(key), only('TOTAL_TOO_LONG', '/items/0'));
  assert.match(errs[0]!.message, /3601/);
});

test('Gesamtzeit 3600 s gültig: Stille 3600 allein', () => {
  assert.deepEqual(keys(med([silence(3600)])), []);
});

test('Gesamtzeit mal Runden der Folge: Stille 1800 × 2 = 3600 gültig, × 3 ungültig', () => {
  assert.deepEqual(keys(med([silence(1800)], { rounds: 2 })), []);
  assert.deepEqual(keys(med([silence(1800)], { rounds: 3 })), only('TOTAL_TOO_LONG', '/items/0'));
});
