// Prüfregeln für Gewohnheiten/Tracker (Spec: openspec/specs/integrations/claude-gewohnheit-stufenplan.md, Abschnitt 1).
import { checkGoal } from './challenge.ts';
import type { GoalState } from './challenge.ts';
import { M } from './messages.ts';
import { checkInt, checkSymbol, checkText, field, has, isObj, isScopedId, list, noUnknown, normalizeName, ptr } from './rules.ts';
import type { Obj, Sink } from './rules.ts';

const TYPES = ['good', 'saboteur'];
const MODES: Record<string, string[]> = { good: ['counter', 'yesNo', 'levels'], saboteur: ['awareness', 'avoidance', 'levels'] };
const ALL_MODES = ['counter', 'yesNo', 'levels', 'awareness', 'avoidance'];
const EFFECTS = ['success', 'needsGrace', 'breaksStreak'];
const ALLOWED = ['kind', 'itemId', 'revision', 'name', 'symbol', 'type', 'mode', 'dailyGoal', 'levels', 'joker', 'dayStartHour', 'text', 'answer', 'fulfilled', 'rhythm'];
const ANSWER_TYPES = ['scale', 'note', 'auto'];
const LATER_ANSWERS = ['check', 'count', 'levels'];
const RULES = ['entered', 'atLeast', 'atMost'];
const MODE_KEYS = ['mode', 'dailyGoal', 'levels', 'joker', 'dayStartHour'];

/** Tracker der Lieferung (auch fehlerhafte) mit musterkonformer Kennung. */
export function collectTrackerIds(items: unknown[], into: Set<string>): void {
  for (const it of items) {
    if (isObj(it) && it.kind === 'tracker' && typeof it.itemId === 'string' && isScopedId(it.itemId, ['claude'])) into.add(it.itemId);
  }
}

/** Ein Text-Feld mit festem Wertevorrat; gibt den Wert zurück, wenn gültig. */
function enumField(st: Sink, item: Obj, key: string, base: string, allowed: string[], text: string): string | undefined {
  const ok = field(st, item, key, base, true, (v, p) =>
    typeof v !== 'string' ? M.type(p, 'ein Text') : allowed.includes(v) ? null : M.notAllowed(p, text));
  return ok ? (item[key] as string) : undefined;
}

function checkLevel(st: Sink, level: unknown, path: string): void {
  if (!isObj(level)) return void st.errors.push(M.type(path, 'ein Objekt', true));
  noUnknown(st, level, path, ['name', 'icon', 'effect']);
  field(st, level, 'name', path, true, (v, p) => checkText(v, p, 20, false));
  field(st, level, 'icon', path, true, checkSymbol);
  field(st, level, 'effect', path, true, (v, p) =>
    typeof v !== 'string' ? M.type(p, 'ein Text') : EFFECTS.includes(v) ? null : M.notAllowed(p, 'success, needsGrace oder breaksStreak'));
}

/** Stufennamen normalisiert eindeutig (Fehler an der späteren Stufe). */
function checkLevelNames(st: Sink, levels: unknown[], base: string): void {
  const seen = new Set<string>();
  levels.forEach((l, i) => {
    if (!isObj(l) || checkText(l.name, '', 20, false) !== null) return;
    const name = normalizeName(l.name as string);
    if (seen.has(name)) st.errors.push(M.duplicateValue(ptr(ptr(base, i), 'name'), l.name as string));
    seen.add(name);
  });
}

function checkLevels(st: Sink, item: Obj, base: string): void {
  const levels = list(st, item, 'levels', base, 2, 5);
  if (levels === undefined) return;
  const path = ptr(base, 'levels');
  levels.forEach((l, i) => checkLevel(st, l, ptr(path, i)));
  checkLevelNames(st, levels, path);
  const effects = levels.map((l) => (isObj(l) ? l.effect : undefined));
  const valid = effects.every((e) => typeof e === 'string' && EFFECTS.includes(e));
  if (valid && !effects.includes('success')) st.errors.push(M.levelsNoSuccess(path));
}

function checkJoker(st: Sink, joker: unknown, path: string): void {
  if (!isObj(joker)) return void st.errors.push(M.type(path, 'ein Objekt'));
  noUnknown(st, joker, path, ['earnEveryDays', 'maxOnHand']);
  field(st, joker, 'earnEveryDays', path, true, (v, p) => checkInt(v, p, 1, 30));
  field(st, joker, 'maxOnHand', path, true, (v, p) => checkInt(v, p, 1, 10));
}

/** Modusabhängige Felder: nur das, was zum Modus passt, ist erlaubt. */
function checkModeFields(st: Sink, item: Obj, base: string, mode: string): void {
  const fieldsFor: string[] = mode === 'counter' ? ['dailyGoal'] : mode === 'levels' ? ['levels', 'joker', 'dayStartHour'] : [];
  for (const key of ['dailyGoal', 'levels', 'joker', 'dayStartHour']) {
    if (!fieldsFor.includes(key) && has(item, key)) st.errors.push(M.unknown(ptr(base, key)));
  }
  if (mode === 'counter') field(st, item, 'dailyGoal', base, false, (v, p) => checkInt(v, p, 1, 100));
  if (mode !== 'levels') return;
  checkLevels(st, item, base);
  if (has(item, 'joker')) checkJoker(st, item.joker, ptr(base, 'joker'));
  field(st, item, 'dayStartHour', base, false, (v, p) => checkInt(v, p, 0, 23));
}

/** Skala genau 1 bis 5: min und max sind freiwillig, wenn angegeben genau 1 und 5. */
function checkScaleBounds(st: Sink, answer: Obj, path: string): void {
  for (const [key, fixed] of [['min', 1], ['max', 5]] as const) {
    field(st, answer, key, path, false, (v, p) => (typeof v !== 'number' ? M.type(p, 'eine ganze Zahl') : v === fixed ? null : M.scaleBound(p, v, fixed)));
  }
  if (has(answer, 'note') && typeof answer.note !== 'boolean') st.errors.push(M.type(ptr(path, 'note'), 'wahr oder falsch'));
}

/** Antwort der Karte; gibt die Antwortart zurück, wenn sie gültig ist, „later“ für eine noch nicht lieferbare Art. */
function checkAnswer(st: GoalState, answer: unknown, path: string): string | undefined {
  if (!isObj(answer)) return void st.errors.push(M.type(path, 'ein Objekt'));
  const typePath = ptr(path, 'type');
  if (!has(answer, 'type')) return void st.errors.push(M.missing(typePath));
  const type = answer.type;
  if (typeof type !== 'string') return void st.errors.push(M.type(typePath, 'ein Text'));
  if (LATER_ANSWERS.includes(type)) {
    st.errors.push(M.answerLater(typePath, type));
    return 'later';
  }
  if (!ANSWER_TYPES.includes(type)) return void st.errors.push(M.notAllowed(typePath, '„scale“ (Skala 1 bis 5), „note“ (Notiz) oder „auto“ (füllt sich selbst)'));
  const scale = type === 'scale';
  noUnknown(st, answer, path, scale ? ['type', 'goal', 'note', 'min', 'max'] : ['type', 'goal']);
  const goalPath = ptr(path, 'goal');
  if (type === 'auto') {
    // Der eingebaute NoAlc-Tracker ist in jeder App vorhanden; als Quelle der Karte gilt er auch ohne Prüfkontext als bekannt.
    if (has(answer, 'goal')) checkGoal({ errors: st.errors, trackers: new Set([...st.trackers, 'builtin.noalc']) }, answer.goal, goalPath);
    else st.errors.push(M.missing(goalPath));
  } else if (has(answer, 'goal')) st.errors.push(M.goalNotAuto(goalPath));
  if (scale) checkScaleBounds(st, answer, path);
  return type;
}

/** Erfüllt-Regel: entered, atLeast oder atMost; der Wert (1 bis 5) gehört nur zu atLeast/atMost bei Skala. */
function checkFulfilled(st: Sink, fulfilled: unknown, path: string, answerType: string | undefined, weekly: boolean): void {
  if (!isObj(fulfilled)) return void st.errors.push(M.type(path, 'ein Objekt'));
  noUnknown(st, fulfilled, path, ['rule', 'value']);
  const rulePath = ptr(path, 'rule');
  if (!has(fulfilled, 'rule')) st.errors.push(M.missing(rulePath));
  else if (typeof fulfilled.rule !== 'string') st.errors.push(M.type(rulePath, 'ein Text'));
  else if (!RULES.includes(fulfilled.rule)) st.errors.push(M.notAllowed(rulePath, '„entered“, „atLeast“ oder „atMost“'));
  else if (answerType === 'note' && fulfilled.rule !== 'entered') st.errors.push(M.notAllowed(rulePath, '„entered“ (bei Antwort Notiz)'));
  const valued = fulfilled.rule === 'atLeast' || fulfilled.rule === 'atMost';
  // S9: atLeast/atMost wirken nur beim Wochenrhythmus (bei Notiz lehnt schon die Regel darüber ab).
  if (valued && answerType !== 'note' && !weekly) st.errors.push(M.ruleNeedsRhythm(rulePath));
  if (has(fulfilled, 'value') && typeof fulfilled.rule === 'string' && RULES.includes(fulfilled.rule) && (!valued || answerType === 'note')) st.errors.push(M.unknown(ptr(path, 'value')));
  else if (valued) field(st, fulfilled, 'value', path, true, (v, p) => checkInt(v, p, 1, 5));
}

/** Rhythmus der Karte: nur „week“ mit times 1 bis 7 (täglich = Feld weglassen). */
function checkRhythm(st: Sink, rhythm: unknown, path: string): void {
  if (!isObj(rhythm)) return void st.errors.push(M.type(path, 'ein Objekt'));
  noUnknown(st, rhythm, path, ['unit', 'times']);
  field(st, rhythm, 'unit', path, true, (v, p) => (typeof v !== 'string' ? M.type(p, 'ein Text') : v === 'week' ? null : M.rhythmUnit(p)));
  field(st, rhythm, 'times', path, true, (v, p) => checkInt(v, p, 1, 7));
}

/** Karte, die sich selbst füllt: nur „good“, mit Rhythmus, ohne Frage und Erfüllt-Regel (das Ziel bestimmt den Tag). */
function checkAutoCard(st: Sink, item: Obj, base: string, trackerType: string | undefined): void {
  if (trackerType === 'saboteur') st.errors.push(M.notAllowed(ptr(base, 'type'), '„good“ (bei Antwort „auto“)'));
  if (has(item, 'text')) st.errors.push(M.autoExtra(ptr(base, 'text'), 'die Karte trägt den Namen'));
  if (has(item, 'fulfilled')) st.errors.push(M.autoExtra(ptr(base, 'fulfilled'), 'das Ziel bestimmt den Tag'));
  if (!has(item, 'rhythm')) st.errors.push(M.autoNoRhythm(ptr(base, 'rhythm')));
}

/** Felder der Karte (Frage, Antwort, Erfüllt-Regel, Rhythmus); ohne Antwort sind text, fulfilled und rhythm verboten. */
function checkCard(st: GoalState, item: Obj, base: string, trackerType: string | undefined): void {
  if (!has(item, 'answer')) {
    for (const key of ['text', 'fulfilled']) if (has(item, key)) st.errors.push(M.unknown(ptr(base, key)));
    if (has(item, 'rhythm')) st.errors.push(M.rhythmNoAnswer(ptr(base, 'rhythm')));
    return;
  }
  const type = checkAnswer(st, item.answer, ptr(base, 'answer'));
  if (type === 'later') return;
  if (type === 'auto') checkAutoCard(st, item, base, trackerType);
  else {
    // Die App liest Notiz als Ja/Nein; „saboteur“ kennt das nicht (Bewusstsein, Vermeiden, Stufen).
    // Für „saboteur“ zeigt die App auch keine Skala-Karte: mit „answer“ ist nur „good“ lieferbar (#233, E1).
    const way = 'Ausweg: type „good“ setzen oder „answer“ weglassen';
    if (type === 'note' && trackerType === 'saboteur') st.errors.push(M.notAllowed(ptr(ptr(base, 'answer'), 'type'), `„note“ bei Typ „good“; ${way}`));
    if (type === 'scale' && trackerType === 'saboteur') st.errors.push(M.notAllowed(ptr(base, 'type'), `„good“ (bei „answer“); ${way}`));
    field(st, item, 'text', base, true, (v, p) => checkText(v, p, 300, false));
    if (has(item, 'fulfilled')) checkFulfilled(st, item.fulfilled, ptr(base, 'fulfilled'), type, has(item, 'rhythm'));
  }
  if (has(item, 'rhythm')) checkRhythm(st, item.rhythm, ptr(base, 'rhythm'));
  for (const key of MODE_KEYS) if (has(item, key)) st.errors.push(M.unknown(ptr(base, key)));
}

/** Prüft einen Tracker (ohne itemId/revision, die prüft der Aufrufer). */
export function checkTracker(st: GoalState, item: Obj, base: string): void {
  noUnknown(st, item, base, ALLOWED);
  field(st, item, 'name', base, true, (v, p) => checkText(v, p, 40, false));
  field(st, item, 'symbol', base, true, checkSymbol);
  const type = enumField(st, item, 'type', base, TYPES, '„good“ oder „saboteur“');
  checkCard(st, item, base, type);
  if (has(item, 'answer')) return;
  const allowed = type === undefined ? ALL_MODES : (MODES[type] as string[]);
  const text = type === undefined ? 'counter, yesNo, levels, awareness oder avoidance' : `${allowed.join(', ')}`
    + ` (passend zum Typ „${type}“)`;
  const mode = enumField(st, item, 'mode', base, allowed, text);
  if (mode !== undefined) checkModeFields(st, item, base, mode);
}
