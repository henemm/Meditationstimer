// Referenz-Prüfer für Lieferungen (Spec: openspec/specs/integrations/claude-lieferformat.md).
// Deterministisch, ohne Laufzeit-Abhängigkeiten; die Eingabe wird nie verändert.
import { loadCatalog } from './catalog.ts';
import type { DeliveryError, ValidationResult } from './messages.ts';
import { M } from './messages.ts';
import { checkChallenge } from './challenge.ts';
import { checkTracker, collectTrackerIds } from './tracker.ts';
import { checkReminder, collectTargetIds, REMINDER_MAX } from './reminder.ts';
import type { TargetIds } from './reminder.ts';
import {
  checkDate, parseDay, checkId, checkInt, checkSymbol, checkText, field, has, isDeliveryId, isObj, isScopedId, list, noUnknown, normalizeName, ptr,
} from './rules.ts';
import type { Check, Obj } from './rules.ts';

export { ERROR_CODES } from './messages.ts';
export type { DeliveryError, ErrorCode, ValidationResult } from './messages.ts';

export type KnownExercise = { id: string; name: string };
export type ValidationContext = { knownExercises?: KnownExercise[]; knownPrograms?: string[]; knownBreaths?: string[]; knownTrackers?: string[]; knownCards?: string[]; knownChallenges?: string[]; keepStartDate?: string };

const FORMATS = ['hhhaven.delivery/1', 'hhhaven.delivery/2', 'hhhaven.delivery/3', 'hhhaven.delivery/4'];
const CATEGORIES = ['strength', 'stretching', 'core', 'cardio', 'legs', 'upperBody', 'fullBody', 'warmup', 'cooldown'];
const ITEM_ID_FORM = 'Muster: „claude.“ gefolgt von 2–63 Zeichen aus a–z, 0–9 und „-“ (nicht am Anfang), z. B. claude.ruecken-a.';
const EXERCISE_ID_FORM = 'Muster: „builtin.“, „own.“ oder „claude.“ gefolgt von 2–63 Zeichen aus a–z, 0–9 und „-“ (nicht am Anfang).';
const DELIVERY_ID_FORM = 'Muster: 8–64 Zeichen aus A–Z, a–z, 0–9 und „-“, nicht mit „-“ beginnend (eine UUID passt).';

type State = {
  errors: DeliveryError[];
  builtinIds: Set<string>;
  builtinNames: Set<string>;
  context: { id: string; name: string }[];
  deliveryExerciseIds: Set<string>;
  seenItemIds: Set<string>;
  seenNames: Set<string>;
  targets: TargetIds;
  trackers: Set<string>;
  createdDay: number | undefined;
  keepStartDate: string | undefined;
};

const isItemId = (s: string): boolean => isScopedId(s, ['claude']);
const itemIdCheck: Check = (v, p) => checkId(v, p, isItemId, ITEM_ID_FORM);
const single = (max: number): Check => (v, p) => checkText(v, p, max, false);
const multi = (max: number): Check => (v, p) => checkText(v, p, max, true);
const int = (min: number, max: number): Check => (v, p) => checkInt(v, p, min, max);

function checkPackage(st: State, pkg: unknown, path: string): void {
  if (!isObj(pkg)) {
    st.errors.push(M.type(path, 'ein Objekt'));
    return;
  }
  noUnknown(st, pkg, path, ['packageId', 'name']);
  field(st, pkg, 'packageId', path, true, itemIdCheck);
  field(st, pkg, 'name', path, true, single(40));
}

function checkEnvelope(st: State, d: Obj): void {
  noUnknown(st, d, '', ['format', 'deliveryId', 'source', 'createdAt', 'why', 'package', 'items']);
  field(st, d, 'format', '', true, (v, p) => (typeof v !== 'string' ? M.type(p, 'ein Text') : FORMATS.includes(v) ? null : M.formatUnknown(p)));
  field(st, d, 'deliveryId', '', true, (v, p) => checkId(v, p, isDeliveryId, DELIVERY_ID_FORM));
  field(st, d, 'source', '', true, (v, p) => (typeof v !== 'string' ? M.type(p, 'ein Text') : v === 'claude' ? null : M.notAllowed(p, '„claude“')));
  field(st, d, 'createdAt', '', true, checkDate);
  field(st, d, 'why', '', true, single(300));
  if (has(d, 'package')) checkPackage(st, d.package, '/package');
}

/** Übungen der Lieferung (auch fehlerhafte) zählen für Bezüge; nur Kennungen im Muster. */
function collectExerciseIds(st: State, items: unknown[]): void {
  for (const it of items) {
    if (isObj(it) && it.kind === 'exercise' && typeof it.itemId === 'string' && isItemId(it.itemId)) {
      st.deliveryExerciseIds.add(it.itemId);
    }
  }
}

function checkNameTaken(st: State, item: Obj, path: string): void {
  const name = normalizeName(item.name as string);
  const id = item.itemId;
  const taken = st.builtinNames.has(name) || st.seenNames.has(name)
    || st.context.some((c) => c.id !== id && normalizeName(c.name) === name);
  st.seenNames.add(name);
  if (taken) st.errors.push(M.nameTaken(path, item.name as string));
}

function checkExercise(st: State, item: Obj, base: string): void {
  noUnknown(st, item, base, ['kind', 'itemId', 'revision', 'name', 'nameEn', 'category', 'effect', 'instructions', 'notes']);
  const nameOk = field(st, item, 'name', base, true, single(40));
  field(st, item, 'nameEn', base, false, single(40));
  field(st, item, 'category', base, true, (v, p) =>
    typeof v !== 'string' ? M.type(p, 'ein Text') : CATEGORIES.includes(v) ? null : M.categoryUnknown(p, v));
  field(st, item, 'effect', base, true, multi(600));
  field(st, item, 'instructions', base, true, multi(1500));
  field(st, item, 'notes', base, false, multi(600));
  if (nameOk) checkNameTaken(st, item, ptr(base, 'name'));
}

function exerciseRef(st: State): Check {
  return (v, p) => {
    const err = checkId(v, p, (s) => isScopedId(s, ['builtin', 'own', 'claude']), EXERCISE_ID_FORM);
    if (err !== null) return err;
    const id = v as string;
    const known = id.startsWith('builtin.')
      ? st.builtinIds.has(id)
      : st.deliveryExerciseIds.has(id) || st.context.some((c) => c.id === id);
    return known ? null : M.exerciseUnknown(p, id);
  };
}

const SWITCH_SECONDS = 5;
const MAX_ROLLED_OUT = 120;
const boolCheck: Check = (v, p) => (typeof v === 'boolean' ? null : M.type(p, 'ein Wahrheitswert (true oder false)'));

/** Prüft einen Schritt; gibt seine Dauer zurück (Zeit oder 0 bei reps, beide Seiten doppelt plus Wechsel, plus Pause), sonst undefined. */
function checkStep(st: State, step: unknown, path: string): number | undefined {
  if (!isObj(step)) {
    st.errors.push(M.type(path, 'ein Objekt', true));
    return undefined;
  }
  noUnknown(st, step, path, ['exerciseId', 'workSeconds', 'reps', 'bothSides', 'restSeconds', 'hint']);
  field(st, step, 'exerciseId', path, true, exerciseRef(st));
  const hasWork = has(step, 'workSeconds');
  const hasReps = has(step, 'reps');
  let endOk = false;
  if (!hasWork && !hasReps) st.errors.push(M.stepNoEnd(path));
  else if (hasWork && hasReps) st.errors.push(M.stepBothEnds(ptr(path, 'reps')));
  else endOk = hasWork ? field(st, step, 'workSeconds', path, true, int(1, 600)) : field(st, step, 'reps', path, true, int(1, 99));
  const sidesOk = !has(step, 'bothSides') || field(st, step, 'bothSides', path, false, boolCheck);
  const rest = field(st, step, 'restSeconds', path, true, int(0, 600));
  field(st, step, 'hint', path, false, single(80));
  if (!endOk || !sidesOk || !rest) return undefined;
  const work = hasWork ? (step.workSeconds as number) : 0;
  const active = step.bothSides === true ? 2 * work + SWITCH_SECONDS : work;
  return active + (step.restSeconds as number);
}

/** Schrittliste (1 bis 40) prüfen; gibt Anzahl und Summe einer Runde zurück, wenn alles gültig ist. */
function checkSteps(st: State, o: Obj, base: string): { count: number; sum: number } | undefined {
  const steps = list(st, o, 'steps', base, 1, 40);
  if (steps === undefined) return undefined;
  const sums = steps.map((s, i) => checkStep(st, s, ptr(ptr(base, 'steps'), i)));
  if (steps.length < 1 || steps.length > 40 || sums.some((s) => s === undefined)) return undefined;
  return { count: steps.length, sum: (sums as number[]).reduce((a, b) => a + b, 0) };
}

/** Teile (1 bis 8): je Name, Runden und Schritte; gibt ausgerollte Schrittzahl und Gesamtzeit zurück, wenn alles gültig ist. */
function checkParts(st: State, item: Obj, base: string): { count: number; total: number } | undefined {
  const parts = list(st, item, 'parts', base, 1, 8);
  if (parts === undefined) return undefined;
  let ok = parts.length >= 1 && parts.length <= 8;
  let count = 0;
  let total = 0;
  for (const [i, part] of parts.entries()) {
    const path = ptr(ptr(base, 'parts'), i);
    if (!isObj(part)) {
      st.errors.push(M.type(path, 'ein Objekt', true));
      ok = false;
      continue;
    }
    noUnknown(st, part, path, ['name', 'rounds', 'steps']);
    field(st, part, 'name', path, true, single(40));
    const roundsOk = field(st, part, 'rounds', path, true, int(1, 99));
    const steps = checkSteps(st, part, path);
    if (!roundsOk || steps === undefined) {
      ok = false;
      continue;
    }
    count += (part.rounds as number) * steps.count;
    total += (part.rounds as number) * steps.sum;
  }
  return ok ? { count, total } : undefined;
}

function checkProgram(st: State, item: Obj, base: string): void {
  noUnknown(st, item, base, ['kind', 'itemId', 'revision', 'name', 'symbol', 'description', 'rounds', 'steps', 'parts']);
  field(st, item, 'name', base, true, single(40));
  field(st, item, 'symbol', base, true, checkSymbol);
  field(st, item, 'description', base, false, multi(500));
  const hasParts = has(item, 'parts');
  const hasFlat = has(item, 'rounds') || has(item, 'steps');
  if (hasParts && hasFlat) return void st.errors.push(M.partsAndRounds(base));
  if (!hasParts && !hasFlat) return void st.errors.push(M.partsOrRounds(base));
  if (hasParts) {
    const rolled = checkParts(st, item, base);
    if (rolled === undefined) return;
    if (rolled.count > MAX_ROLLED_OUT) st.errors.push(M.rolledOut(ptr(base, 'parts'), rolled.count, MAX_ROLLED_OUT));
    else if (rolled.total > 14400) st.errors.push(M.total(base, rolled.total, 14400));
    return;
  }
  const roundsOk = field(st, item, 'rounds', base, true, int(1, 99));
  const steps = checkSteps(st, item, base);
  if (!roundsOk || steps === undefined) return;
  const total = (item.rounds as number) * steps.sum;
  if (total > 14400) st.errors.push(M.total(base, total, 14400));
}

const BREATH_TIMES: [string, number, number][] = [
  ['inhaleSeconds', 1, 60], ['holdInSeconds', 0, 60], ['exhaleSeconds', 1, 60], ['holdOutSeconds', 0, 60],
];

const MAX_SECTIONS_ROLLED_OUT = 30;
const BREATH_FLAT = BREATH_TIMES.map((t) => t[0]);

/** Abschnitt Halten bis Tippen: nur `untilTap: true`; gibt false zurück, wenn der Abschnitt fehlerhaft ist. */
function checkHoldSection(st: State, section: Obj, path: string): boolean {
  const extra = Object.keys(section).filter((k) => k !== 'untilTap');
  if (extra.length > 0) st.errors.push(M.untilTapExtra(path, extra));
  else if (section.untilTap !== true) st.errors.push(M.untilTapTrue(ptr(path, 'untilTap')));
  else return true;
  return false;
}

const SILENCE_ONLY = ['bell', 'seconds'];
const titleCheck = single(40);
/** #212 (S5): Satz je Abschnitt (Atem und Stille), 1 bis 300 Zeichen. */
const sectionTextCheck = single(300);
const MAX_SECTIONS = 30;

/** Atem-Abschnitt: Ein- und Ausatmen Pflicht, Halten, Runden, Titel (#211) und Satz (#212) optional; gibt die Dauer zurück, sonst undefined. */
function checkBreathSection(st: State, section: Obj, path: string): number | undefined {
  noUnknown(st, section, path, [...BREATH_FLAT, 'rounds', 'type', 'title', 'text', ...SILENCE_ONLY]);
  for (const key of SILENCE_ONLY) if (has(section, key)) st.errors.push(M.silenceOnly(ptr(path, key), key));
  const titleOk = !has(section, 'title') || field(st, section, 'title', path, false, titleCheck);
  const textOk = !has(section, 'text') || field(st, section, 'text', path, false, sectionTextCheck);
  const timesOk = BREATH_TIMES.map(([key, min, max]) => {
    const required = !key.startsWith('hold');
    return (!required && !has(section, key)) || field(st, section, key, path, required, int(min, max));
  });
  const roundsOk = !has(section, 'rounds') || field(st, section, 'rounds', path, false, int(1, 99));
  if (!roundsOk || !titleOk || !textOk || timesOk.includes(false) || SILENCE_ONLY.some((key) => has(section, key))) return undefined;
  const cycle = BREATH_FLAT.reduce((sum, key) => sum + ((section[key] as number | undefined) ?? 0), 0);
  return cycle * ((section.rounds as number | undefined) ?? 1);
}

/** #211: Stille-Abschnitt: `seconds` 1 bis 3600 Pflicht, `bell`, `title` und `text` (#212) optional; keine Atemzeiten. Gibt die Dauer zurück. */
function checkSilenceSection(st: State, section: Obj, path: string): number | undefined {
  const breathKey = [...BREATH_FLAT, 'rounds', 'untilTap'].find((key) => has(section, key));
  if (breathKey !== undefined) st.errors.push(breathKey === 'untilTap' ? M.silenceUntilTap(path) : M.silenceBreath(path, breathKey));
  noUnknown(st, section, path, ['type', 'seconds', 'bell', 'title', 'text', ...BREATH_FLAT, 'rounds', 'untilTap']);
  const secondsOk = field(st, section, 'seconds', path, true, int(1, 3600));
  const titleOk = !has(section, 'title') || field(st, section, 'title', path, false, titleCheck);
  const textOk = !has(section, 'text') || field(st, section, 'text', path, false, sectionTextCheck);
  let bellOk = true;
  if (has(section, 'bell')) {
    const bp = ptr(path, 'bell');
    const bell = section.bell;
    if (!isObj(bell)) {
      st.errors.push(M.type(bp, 'ein Objekt'));
      bellOk = false;
    } else {
      const bellKeys = ['atStart', 'everyMinutes', 'soft'];
      noUnknown(st, bell, bp, bellKeys);
      const atStartOk = !has(bell, 'atStart') || field(st, bell, 'atStart', bp, false, boolCheck);
      const everyOk = !has(bell, 'everyMinutes') || field(st, bell, 'everyMinutes', bp, false, int(1, 60));
      const softOk = !has(bell, 'soft') || field(st, bell, 'soft', bp, false, boolCheck);
      bellOk = atStartOk && everyOk && softOk && Object.keys(bell).every((k) => bellKeys.includes(k));
    }
  }
  const extra = Object.keys(section).some((k) => !['type', 'seconds', 'bell', 'title', 'text'].includes(k));
  if (!secondsOk || !titleOk || !textOk || !bellOk || extra) return undefined;
  return section.seconds as number;
}

/** Ein Abschnitt der Folge; gibt `hold` (Halten bis Tippen), die Dauer (Atem oder Stille) oder undefined (fehlerhaft) zurück. */
function checkFlowSection(st: State, section: Obj, path: string): number | 'hold' | undefined {
  if (has(section, 'type') && section.type !== 'breath' && section.type !== 'silence') {
    st.errors.push(M.sectionType(ptr(path, 'type')));
    return undefined;
  }
  if (section.type === 'silence') return checkSilenceSection(st, section, path);
  if (has(section, 'untilTap')) return checkHoldSection(st, section, path) ? 'hold' : undefined;
  return checkBreathSection(st, section, path);
}

/** Abschnitte (1 bis 30, #212) und Runden der Folge (1 bis 10): ausgerollt höchstens 30, zusammen höchstens 3600 s. */
function checkSections(st: State, item: Obj, base: string): void {
  const roundsOk = !has(item, 'rounds') || field(st, item, 'rounds', base, false, int(1, 10));
  const path = ptr(base, 'sections');
  const sections = item.sections;
  if (!Array.isArray(sections)) return void st.errors.push(M.type(path, 'eine Liste'));
  let ok = sections.length >= 1 && sections.length <= MAX_SECTIONS;
  if (!ok) st.errors.push(M.sectionsCount(path, sections.length, MAX_SECTIONS));
  let total = 0;
  let breaths = 0;
  for (const [i, section] of sections.entries()) {
    const p = ptr(path, i);
    if (!isObj(section)) {
      st.errors.push(M.type(p, 'ein Objekt', true));
      ok = false;
      continue;
    }
    const seconds = checkFlowSection(st, section, p);
    if (seconds === undefined) ok = false;
    else if (seconds !== 'hold') {
      breaths += 1;
      total += seconds;
    }
  }
  if (!ok || !roundsOk) return;
  if (breaths === 0) return void st.errors.push(M.noBreathSection(path));
  const rounds = (item.rounds as number | undefined) ?? 1;
  if (rounds * sections.length > MAX_SECTIONS_ROLLED_OUT) st.errors.push(M.sectionsRolledOut(path, rounds * sections.length, MAX_SECTIONS_ROLLED_OUT));
  else if (rounds * total > 3600) st.errors.push(M.total(base, rounds * total, 3600));
}

function checkBreath(st: State, item: Obj, base: string): void {
  noUnknown(st, item, base, ['kind', 'itemId', 'revision', 'name', 'symbol', 'description', 'rounds', 'display', 'endGong', 'sections', ...BREATH_FLAT]);
  field(st, item, 'name', base, true, single(40));
  field(st, item, 'endGong', base, false, boolCheck);
  field(st, item, 'symbol', base, true, checkSymbol);
  field(st, item, 'description', base, false, multi(500));
  field(st, item, 'display', base, false, (v, p) => (v === 'circle' ? null : M.displayCircle(p)));
  if (has(item, 'sections')) {
    if (BREATH_FLAT.some((key) => has(item, key))) return void st.errors.push(M.sectionsAndFlat(base));
    return checkSections(st, item, base);
  }
  const timesOk = BREATH_TIMES.map(([key, min, max]) => field(st, item, key, base, true, int(min, max)));
  const roundsOk = field(st, item, 'rounds', base, true, int(1, 99));
  if (!roundsOk || timesOk.includes(false)) return;
  const cycle = BREATH_TIMES.reduce((sum, [key]) => sum + (item[key] as number), 0);
  const total = (item.rounds as number) * cycle;
  if (total > 3600) st.errors.push(M.total(base, total, 3600));
}

/** #396: Satz für die freie Meditation, eine Zeile mit 1 bis 300 Zeichen. */
function checkMeditationText(st: State, item: Obj, base: string): void {
  noUnknown(st, item, base, ['kind', 'itemId', 'revision', 'text']);
  field(st, item, 'text', base, true, single(300));
}

function checkWithdrawal(st: State, item: Obj, base: string): void {
  noUnknown(st, item, base, ['kind', 'itemId', 'packageId']);
  const hasItem = has(item, 'itemId');
  const hasPackage = has(item, 'packageId');
  if (hasItem === hasPackage) st.errors.push(M.withdrawalTarget(base));
  if (hasPackage) field(st, item, 'packageId', base, false, itemIdCheck);
}

/** itemId und (außer bei Rücknahmen) revision; Dubletten nur bei gültigem Muster. */
function checkIdentity(st: State, item: Obj, base: string, kind: string): void {
  const withdrawal = kind === 'withdrawal';
  if (withdrawal && !has(item, 'itemId')) return;
  const idOk = field(st, item, 'itemId', base, true, itemIdCheck);
  if (idOk) {
    const id = item.itemId as string;
    if (st.seenItemIds.has(id)) st.errors.push(M.duplicateId(ptr(base, 'itemId'), id));
    st.seenItemIds.add(id);
  }
}

function checkItem(st: State, item: unknown, base: string): void {
  if (!isObj(item)) {
    st.errors.push(M.type(base, 'ein Objekt', true));
    return;
  }
  const kindPath = ptr(base, 'kind');
  if (!has(item, 'kind')) return void st.errors.push(M.missing(kindPath));
  const kind = item.kind;
  if (typeof kind !== 'string') return void st.errors.push(M.type(kindPath, 'ein Text'));
  if (!['exercise', 'program', 'breath', 'reminder', 'challenge', 'tracker', 'meditationText', 'withdrawal'].includes(kind)) return void st.errors.push(M.kindUnknown(kindPath, kind));
  checkIdentity(st, item, base, kind);
  if (kind !== 'withdrawal') field(st, item, 'revision', base, true, int(1, 1_000_000));
  if (kind === 'exercise') checkExercise(st, item, base);
  else if (kind === 'program') checkProgram(st, item, base);
  else if (kind === 'breath') checkBreath(st, item, base);
  else if (kind === 'reminder') checkReminder(st, item, base);
  else if (kind === 'challenge') checkChallenge(st, item, base);
  else if (kind === 'tracker') checkTracker(st, item, base);
  else if (kind === 'meditationText') checkMeditationText(st, item, base);
  else checkWithdrawal(st, item, base);
}

/** Kennungsliste aus dem Prüfkontext; alles, was keine Liste von Texten ist, zählt als fehlend. */
function idSet(v: unknown): Set<string> {
  return new Set(Array.isArray(v) ? v.filter((x): x is string => typeof x === 'string') : []);
}

function newState(context: ValidationContext | undefined, createdAt: unknown): State {
  const catalog = loadCatalog();
  const known = Array.isArray(context?.knownExercises) ? context.knownExercises : [];
  return {
    errors: [],
    builtinIds: new Set(catalog.map((c) => c.id)),
    builtinNames: new Set(catalog.map((c) => normalizeName(c.name))),
    context: known.filter((k) => typeof k?.id === 'string' && typeof k?.name === 'string'),
    deliveryExerciseIds: new Set(),
    seenItemIds: new Set(),
    seenNames: new Set(),
    targets: { programs: idSet(context?.knownPrograms), breaths: idSet(context?.knownBreaths), cards: idSet(context?.knownCards), challenges: idSet(context?.knownChallenges) },
    trackers: idSet(context?.knownTrackers),
    keepStartDate: typeof context?.keepStartDate === 'string' ? context.keepStartDate : undefined,
    createdDay: checkDate(createdAt, '') === null ? parseDay((createdAt as string).slice(0, 10)) : undefined,
  };
}

export function validateDelivery(input: unknown, context?: ValidationContext): ValidationResult {
  const st = newState(context, isObj(input) ? input.createdAt : undefined);
  if (!isObj(input)) {
    st.errors.push(M.type('', 'ein Objekt'));
    return { valid: false, errors: st.errors };
  }
  checkEnvelope(st, input);
  const items = list(st, input, 'items', '', 1, 20);
  if (items !== undefined) {
    collectExerciseIds(st, items);
    collectTargetIds(items, st.targets);
    collectTrackerIds(items, st.trackers);
    const reminders = items.filter((it) => isObj(it) && it.kind === 'reminder').length;
    if (reminders > REMINDER_MAX) st.errors.push(M.reminderLimit('/items', reminders, REMINDER_MAX));
    const texts = items.filter((it) => isObj(it) && it.kind === 'meditationText').length;
    if (texts > 1) st.errors.push(M.meditationTextCount('/items', texts));   // #396
    items.forEach((item, i) => checkItem(st, item, ptr('/items', i)));
  }
  return { valid: st.errors.length === 0, errors: st.errors };
}
