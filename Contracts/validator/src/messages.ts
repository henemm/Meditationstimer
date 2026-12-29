// Fehlertypen und deutsche Meldungen (message = was falsch ist, hint = Ausweg).
// Spec: openspec/specs/integrations/claude-lieferformat.md, Abschnitt 5.

export const ERROR_CODES = [
  'FORMAT_UNKNOWN', 'FIELD_MISSING', 'FIELD_UNKNOWN', 'FIELD_TYPE', 'TEXT_EMPTY',
  'TEXT_TOO_LONG', 'TEXT_FORBIDDEN_CHAR', 'INVALID_SYMBOL', 'OUT_OF_RANGE', 'LIST_SIZE',
  'TOTAL_TOO_LONG', 'INVALID_ID', 'INVALID_DATE', 'VALUE_NOT_ALLOWED', 'KIND_UNKNOWN',
  'CATEGORY_UNKNOWN', 'EXERCISE_UNKNOWN', 'NAME_TAKEN', 'DUPLICATE_ID', 'WITHDRAWAL_TARGET',
  'INVALID_TIME', 'DUPLICATE_VALUE', 'TARGET_UNKNOWN', 'REMINDER_LIMIT', 'START_IN_PAST', 'IMPULSE_COUNT', 'LEVELS_NO_SUCCESS',
] as const;

export type ErrorCode = (typeof ERROR_CODES)[number];
export type DeliveryError = { code: ErrorCode; path: string; message: string; hint: string };
export type ValidationResult = { valid: boolean; errors: DeliveryError[] };

/** Verbotene Zeichen (Spec Abschnitt 4), inklusive einzelner Surrogate; U+000A nur in mehrzeiligen Feldern erlaubt. */
export function isForbidden(cp: number, multiline: boolean): boolean {
  if (cp === 0x0a) return !multiline;
  return cp <= 0x1f || (cp >= 0x7f && cp <= 0x9f) || cp === 0x2028 || cp === 0x2029
    || (cp >= 0x202a && cp <= 0x202e) || (cp >= 0x2066 && cp <= 0x2069) || (cp >= 0xd800 && cp <= 0xdfff);
}

/** Fremdtext für Meldungen: verbotene Zeichen (auch Zeilenumbruch) werden zu U+FFFD, höchstens 40 Code Points. */
function clean(value: string): string {
  const cps = Array.from(value, (c) => c.codePointAt(0) as number);
  const text = (list: number[]): string => list.map((cp) => String.fromCodePoint(isForbidden(cp, false) ? 0xfffd : cp)).join('');
  return cps.length > 40 ? `${text(cps.slice(0, 39))}…` : text(cps);
}

/** Letztes Pfadsegment (JSON Pointer entschlüsselt) als Feldname; `index` = Segment ist ein Listenindex. */
function label(path: string, index = false): string {
  if (path === '') return 'Die Lieferung';
  const parts = path.split('/');
  const last = (parts[parts.length - 1] ?? '').replaceAll('~1', '/').replaceAll('~0', '~');
  return index ? `Eintrag ${clean(last)}` : `Feld „${clean(last)}“`;
}

/** Kürzt und bereinigt Fremdtext für die Anzeige in Meldungen. */
function show(value: string): string {
  return `„${clean(value)}“`;
}

function e(code: ErrorCode, path: string, message: string, hint: string): DeliveryError {
  return { code, path, message, hint };
}

/** #342: Stufenplan als Ziel einer Erinnerung; der Dienst führt beendete und zurückgenommene Pläne als unbekannt. */
const challengeTargetUnknown = (path: string, id: string): DeliveryError =>
  e('TARGET_UNKNOWN', path, `${label(path)} zeigt auf ${show(id)}, dieser Stufenplan ist nicht bekannt und nicht Teil dieser Lieferung.`,
    'Kennung prüfen oder zuerst den Stufenplan (kind „challenge“) liefern, in derselben Lieferung oder vorher; ein beendeter oder zurückgenommener Stufenplan ist kein Ziel mehr.');

export const M = {
  formatUnknown: (path: string) =>
    e('FORMAT_UNKNOWN', path, 'Das Format ist weder „hhhaven.delivery/1“ noch „hhhaven.delivery/2“ noch „hhhaven.delivery/3“ noch „hhhaven.delivery/4“.', 'format muss „hhhaven.delivery/1“, „hhhaven.delivery/2“, „hhhaven.delivery/3“ oder „hhhaven.delivery/4“ lauten.'),
  missing: (path: string) =>
    e('FIELD_MISSING', path, `${label(path)} fehlt, ist aber Pflicht.`, `${label(path)} ergänzen.`),
  unknown: (path: string) =>
    e('FIELD_UNKNOWN', path, `${label(path)} ist im Format nicht vorgesehen.`, `${label(path)} entfernen; es sind nur die im Format beschriebenen Felder erlaubt.`),
  type: (path: string, expected: string, index = false) =>
    e('FIELD_TYPE', path, `${label(path, index)} hat den falschen Typ.`, `${label(path, index)} muss ${expected} sein.`),
  textEmpty: (path: string) =>
    e('TEXT_EMPTY', path, `${label(path)} ist leer oder besteht nur aus Leerzeichen.`, `${label(path)} mit echtem Text füllen (mindestens 1 sichtbares Zeichen).`),
  tooLong: (path: string, len: number, max: number) =>
    e('TEXT_TOO_LONG', path, `${label(path)} hat ${len} Zeichen und ist damit länger als ${max}.`, `${label(path)} auf höchstens ${max} Zeichen kürzen.`),
  forbidden: (path: string, cp: number, multiline: boolean) =>
    e('TEXT_FORBIDDEN_CHAR', path, `${label(path)} enthält das unzulässige Zeichen U+${cp.toString(16).toUpperCase().padStart(4, '0')}.`,
      multiline ? 'Steuerzeichen entfernen; nur Zeilenumbruch (U+000A) ist erlaubt.' : 'Steuerzeichen und Zeilenumbrüche entfernen; dieses Feld ist einzeilig.'),
  symbol: (path: string, why: string) =>
    e('INVALID_SYMBOL', path, `${label(path)} ist kein gültiges Symbol: ${why}.`,
      'Ein bis 16 Zeichen, z. B. ein Emoji; keine Leerzeichen, keine Buchstaben A–Z oder Ziffern 0–9.'),
  range: (path: string, value: number, min: number, max: number) =>
    e('OUT_OF_RANGE', path, `${label(path)} ist ${Number.isFinite(value) ? value : 'unendlich'} und liegt ${value < min ? 'unter' : 'über'} dem erlaubten Bereich ${min} bis ${max}.`,
      `${label(path)} muss zwischen ${min} und ${max} liegen.`),
  meditationTextCount: (path: string, len: number) =>
    e('LIST_SIZE', path, `Die Lieferung enthält ${len} Sätze für die Meditation; erlaubt ist einer.`,
      'Nur einen Eintrag meditationText je Lieferung senden.'),
  listSize: (path: string, len: number, min: number, max: number) =>
    e('LIST_SIZE', path, `${label(path)} hat ${len} Einträge; erlaubt sind ${min} bis ${max}.`,
      `Die Liste auf ${min} bis ${max} Einträge bringen${len > max ? '; Überzähliges in eine weitere Lieferung auslagern' : ''}.`),
  total: (path: string, total: number, max: number) =>
    e('TOTAL_TOO_LONG', path, `Die Gesamtdauer beträgt ${total} s und liegt über ${max} s.`,
      'Runden, Zeiten oder Schritte verringern, bis die Gesamtdauer höchstens ' + `${max} s (${max / 3600} h) beträgt.`),
  invalidId: (path: string, form: string) =>
    e('INVALID_ID', path, `${label(path)} hat nicht das vorgeschriebene Kennungs-Muster.`, form),
  invalidDate: (path: string) =>
    e('INVALID_DATE', path, `${label(path)} ist kein gültiger UTC-Zeitpunkt.`,
      'Format JJJJ-MM-TTThh:mm:ssZ (optional mit 1–3 Nachkommastellen), echtes Kalenderdatum, z. B. 2026-11-13T10:15:00Z.'),
  notAllowed: (path: string, allowed: string) =>
    e('VALUE_NOT_ALLOWED', path, `${label(path)} hat einen nicht erlaubten Wert.`, `Erlaubt ist nur ${allowed}.`),
  kindUnknown: (path: string, kind: string) =>
    e('KIND_UNKNOWN', path, `Die Art ${show(kind)} ist unbekannt.`, 'kind muss „exercise“, „program“, „breath“, „reminder“, „challenge“, „tracker“ oder „withdrawal“ sein.'),
  categoryUnknown: (path: string, value: string) =>
    e('CATEGORY_UNKNOWN', path, `Die Kategorie ${show(value)} ist unbekannt.`,
      'Erlaubt: strength, stretching, core, cardio, legs, upperBody, fullBody, warmup, cooldown.'),
  exerciseUnknown: (path: string, id: string) =>
    e('EXERCISE_UNKNOWN', path, `Die Übung ${show(id)} ist weder eingebaut, noch bekannt, noch Teil dieser Lieferung.`,
      'Eine vorhandene Übungskennung verwenden oder die Übung (kind „exercise“) in derselben Lieferung mitliefern; Programme und Atemübungen sind keine Übungen.'),
  nameTaken: (path: string, name: string) =>
    e('NAME_TAKEN', path, `Es gibt schon eine Übung namens ${show(name)} (Groß-/Kleinschreibung und Leerzeichen zählen nicht).`,
      'Einen anderen Namen wählen oder die vorhandene Übung verwenden.'),
  duplicateId: (path: string, id: string) =>
    e('DUPLICATE_ID', path, `Die Kennung ${show(id)} kommt in dieser Lieferung schon vor.`,
      'Jede itemId nur einmal je Lieferung verwenden; Änderung und Rücknahme desselben Bausteins gehören in getrennte Lieferungen.'),
  withdrawalTarget: (path: string) =>
    e('WITHDRAWAL_TARGET', path, 'Eine Rücknahme braucht genau eines von itemId und packageId; hier sind beide oder keines angegeben.',
      'Entweder itemId (ein Baustein) oder packageId (ein Paket) angeben, nicht beides.'),
  invalidTime: (path: string) =>
    e('INVALID_TIME', path, `${label(path)} ist keine gültige Uhrzeit.`,
      `${label(path)} als hh:mm angeben, zweistellig, von 00:00 bis 23:59 (Ortszeit des Geräts), z. B. 18:00.`),
  duplicateValue: (path: string, value: string) =>
    e('DUPLICATE_VALUE', path, `Der Wert ${show(value)} kommt in dieser Liste schon vor.`,
      'Jeden Wert höchstens einmal nennen; die doppelte Angabe entfernen.'),
  targetUnknown: (path: string, id: string, what: string) =>
    e('TARGET_UNKNOWN', path, `${label(path)} zeigt auf ${show(id)}, das ist ${what === 'Programm' ? 'kein bekanntes Programm' : 'keine bekannte Atemübung'} und nicht Teil dieser Lieferung.`,
      `Die Kennung eines vorhandenen ${what}s verwenden oder das ${what} (kind „${what === 'Programm' ? 'program' : 'breath'}“) in derselben Lieferung mitliefern; Übungen, Programme und Atemübungen sind verschiedene Dinge.`),
  itemTargetUnknown: (path: string, id: string, type: string) =>
    type === 'challenge' ? challengeTargetUnknown(path, id) : e('TARGET_UNKNOWN', path, type === 'card'
      ? `${label(path)} zeigt auf ${show(id)}, das ist keine bekannte Karte und nicht Teil dieser Lieferung.`
      : `${label(path)} zeigt auf ${show(id)}, das ist ${type === 'workout' ? 'kein bekanntes Programm' : 'keine bekannte Meditation oder Atemübung'} und nicht Teil dieser Lieferung.`,
      type === 'card' ? 'Kennung prüfen oder zuerst den Tracker mit Karte (kind „tracker“ mit „text“) liefern.'
        : 'Kennung prüfen oder zuerst den Inhalt liefern (in derselben Lieferung oder vorher).'),
  doubleTarget: (path: string, other: string) =>
    e('VALUE_NOT_ALLOWED', path, `${label(path)} nennt „itemId“ und „${other}“ zugleich.`, `Nimm entweder „itemId“ oder „${other}“.`),
  trackerUnknown: (path: string, id: string) =>
    e('TARGET_UNKNOWN', path, `${label(path)} zeigt auf ${show(id)}, das ist kein bekannter Tracker und nicht Teil dieser Lieferung.`,
      'Die Kennung eines vorhandenen Trackers (z. B. builtin.noalc) verwenden oder den Tracker (kind „tracker“) in derselben Lieferung mitliefern.'),
  reminderLimit: (path: string, count: number, max: number) =>
    e('REMINDER_LIMIT', path, `Die Lieferung enthält ${count} Erinnerungen; erlaubt sind höchstens ${max}.`,
      `Höchstens ${max} Erinnerungen von Claude gleichzeitig: weniger Erinnerungen liefern, ältere mit item_withdraw zurückziehen oder eine bestehende mit item_update ändern.`),
  invalidDay: (path: string) =>
    e('INVALID_DATE', path, `${label(path)} ist kein gültiges Datum.`,
      `${label(path)} als JJJJ-MM-TT angeben, echtes Kalenderdatum (Kalendertag des Geräts), z. B. 2026-11-14.`),
  startInPast: (path: string) =>
    e('START_IN_PAST', path, `${label(path)} liegt in der Vergangenheit.`,
      `${label(path)} auf heute oder einen späteren Tag setzen (frühestens der Tag vor dem Tag von createdAt, höchstens 30 Tage danach).`),
  startTooLate: (path: string) =>
    e('OUT_OF_RANGE', path, `${label(path)} liegt mehr als 30 Tage nach dem Tag von createdAt.`,
      `${label(path)} auf höchstens 30 Tage nach dem Liefertag setzen.`),
  impulseCount: (path: string, count: number, days: number) =>
    e('IMPULSE_COUNT', path, `${label(path)} hat ${count} Impulse, die Stufe dauert aber ${days} Tage.`,
      `Genau ${days} Impulse liefern, einen je Tag in Tagesreihenfolge, oder days auf ${count} ändern.`),
  totalDays: (path: string, total: number, max: number) =>
    e('TOTAL_TOO_LONG', path, `Die Gesamtdauer beträgt ${total} Tage und liegt über ${max} Tagen.`,
      `Die Tage der Stufen verringern, bis die Gesamtdauer höchstens ${max} Tage beträgt.`),
  contentType: (path: string) =>
    e('VALUE_NOT_ALLOWED', path, `${label(path)} hat einen nicht erlaubten Wert.`,
      'Erlaubt sind „impulses“ (Impuls-Stufe) und „goal“ (Ziel-Stufe: Meditation, Workout oder ein Tracker).'),
  stepNoEnd: (path: string) =>
    e('FIELD_MISSING', path, 'Der Schritt hat weder „workSeconds“ noch „reps“.',
      'Gib genau eines davon an: „workSeconds“ für einen Schritt nach Zeit oder „reps“ für einen Schritt nach Wiederholungen.'),
  stepBothEnds: (path: string) =>
    e('FIELD_UNKNOWN', path, 'Der Schritt hat „workSeconds“ und „reps“.', 'Lass eines davon weg.'),
  partsAndRounds: (path: string) =>
    e('VALUE_NOT_ALLOWED', path, '„parts“ und „rounds“ mit „steps“ gelten nicht zusammen.',
      'Nimm entweder „parts“ oder „rounds“ mit „steps“.'),
  partsOrRounds: (path: string) =>
    e('FIELD_MISSING', path, 'Das Programm braucht „parts“ oder „rounds“ mit „steps“; beides fehlt.',
      'Nimm entweder „parts“ oder „rounds“ mit „steps“.'),
  rolledOut: (path: string, count: number, max: number) =>
    e('LIST_SIZE', path, `Das Programm hat ausgerollt ${count} Schritte, erlaubt sind ${max}.`, 'Weniger Runden oder weniger Schritte.'),
  sectionsCount: (path: string, count: number, max: number) =>
    e('LIST_SIZE', path, `Die Folge hat ${count} Abschnitte, erlaubt sind 1 bis ${max}.`,
      count === 0 ? 'Füge mindestens einen Abschnitt mit Stille oder Atem hinzu.' : 'Kürze die Folge oder fasse Abschnitte zusammen.'),
  sectionsAndFlat: (path: string) =>
    e('VALUE_NOT_ALLOWED', path,
      '„sections“ und die Atemzeiten („inhaleSeconds“, „holdInSeconds“, „exhaleSeconds“, „holdOutSeconds“, „rounds“) gelten nicht zusammen.',
      'Nimm entweder „sections“ oder die flachen Atemzeiten.'),
  untilTapExtra: (path: string, fields: string[]) =>
    e('FIELD_UNKNOWN', path, `Ein Abschnitt mit „untilTap“ darf kein weiteres Feld haben (${fields.map(show).join(', ')}).`,
      'Lass die weiteren Felder weg oder mache daraus einen Atem-Abschnitt.'),
  untilTapTrue: (path: string) =>
    e('VALUE_NOT_ALLOWED', path, '„untilTap“ darf nur „true“ sein.', 'Lass das Feld weg oder setze „true“.'),
  noBreathSection: (path: string) =>
    e('FIELD_MISSING', path, 'Die Folge hat keinen Abschnitt mit Atem oder Stille.',
      'Füge einen Abschnitt mit „inhaleSeconds“ und „exhaleSeconds“ oder mit „type“: „silence“ und „seconds“ hinzu.'),
  sectionType: (path: string) =>
    e('VALUE_NOT_ALLOWED', path, '„type“ darf nur „breath“ oder „silence“ sein.', 'Lass das Feld weg (Atem) oder setze „silence“.'),
  silenceBreath: (path: string, field: string) =>
    e('FIELD_UNKNOWN', path, `Ein Stille-Abschnitt hat keine Atemzeiten (${show(field)}).`, 'Lass die Atemzeiten weg oder setze „type“: „breath“.'),
  silenceUntilTap: (path: string) =>
    e('FIELD_UNKNOWN', path, 'Stille gibt es nur mit fester Dauer („seconds“); „Stille bis Tippen“ gibt es nicht.',
      'Gib „seconds“ an, oder setze hinter die Stille einen eigenen Abschnitt „untilTap“: true (Halten bis Tippen).'),
  silenceOnly: (path: string, field: string) =>
    e('FIELD_UNKNOWN', path, `${show(field)} gilt nur im Stille-Abschnitt.`, `Setze „type“: „silence“ oder lass ${show(field)} weg.`),
  sectionsRolledOut: (path: string, count: number, max: number) =>
    e('LIST_SIZE', path, `Die Folge hat ausgerollt ${count} Abschnitte, erlaubt sind ${max}.`,
      'Weniger Runden der Folge oder weniger Abschnitte.'),
  displayCircle: (path: string) =>
    e('VALUE_NOT_ALLOWED', path, '„display“ darf nur „circle“ sein.', 'Lass das Feld weg (Ringe) oder setze „circle“.'),
  scaleBound: (path: string, value: number, fixed: number) =>
    e('OUT_OF_RANGE', path, `${label(path)} ist ${Number.isFinite(value) ? value : 'unendlich'}; die Skala geht genau von 1 bis 5.`,
      `${label(path)} auf ${fixed} setzen oder min und max weglassen (die Skala ist immer 1 bis 5).`),
  answerLater: (path: string, type: string) =>
    e('FIELD_UNKNOWN', path, `Die Antwortart ${show(type)} gibt es noch nicht.`,
      'Heute lieferbar sind „scale“ (Skala 1 bis 5), „note“ (Notiz) und „auto“ (füllt sich selbst, mit goal und rhythm).'),
  rhythmNoAnswer: (path: string) =>
    e('FIELD_UNKNOWN', path, `${label(path)} gilt nur an einer Karte (Gewohnheit mit answer).`,
      'answer ergänzen (der Rhythmus gehört nur zur Karte) oder rhythm weglassen.'),
  rhythmUnit: (path: string) =>
    e('VALUE_NOT_ALLOWED', path, `${label(path)} hat einen nicht erlaubten Wert.`,
      'Erlaubt ist nur „week“; für täglich rhythm weglassen (täglich ist die Vorgabe).'),
  autoNoRhythm: (path: string) =>
    e('FIELD_MISSING', path, `${label(path)} fehlt: eine Karte, die sich selbst füllt (answer.type „auto“), braucht einen Wochenrhythmus.`,
      'rhythm mit unit „week“ und times 1 bis 7 ergänzen (für „jeden Tag“ 7) oder eine Challenge für bis zu 90 Tage liefern.'),
  autoExtra: (path: string, way: string) =>
    e('FIELD_UNKNOWN', path, `${label(path)} hat bei answer.type „auto“ keine Wirkung.`, `${label(path)} entfernen; ${way}.`),
  goalNotAuto: (path: string) =>
    e('FIELD_UNKNOWN', path, `${label(path)} gilt nur bei answer.type „auto“.`, 'goal entfernen oder answer.type „auto“ verwenden.'),
  ruleNeedsRhythm: (path: string) =>
    e('VALUE_NOT_ALLOWED', path, `${label(path)} „atLeast“ oder „atMost“ hat an einer täglichen Karte keine Wirkung.`,
      'rhythm mit unit „week“ ergänzen oder „entered“ verwenden.'),
  levelsNoSuccess: (path: string) =>
    e('LEVELS_NO_SUCCESS', path, `${label(path)} enthält keine Stufe, die als gelungen zählt.`,
      'Mindestens eine Stufe mit effect „success“ angeben, sonst kann der Tag nie gelingen.'),
};
