// Übernommen aus loose-ends server/src/transcripts.ts @ 24a6da6 (Muster: einzelnes INSERT … ON CONFLICT … WHERE, Form vor Ablage);
// angepasst: Form kommt aus dem JSON-Schema (Ajv) statt aus handgeschriebenen Prüfungen, Ergebnis "invalid" | "stale" | "stored".
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { Ajv2020 } from "ajv/dist/2020.js";
import type pg from "pg";

// Die Abschrift als Dokument; die Form sichert das Schema (Contracts/transcript/transcript-v1.schema.json).
export type HistorySession = {
  startedAt: string; kind: "meditation" | "workout" | "breath"; programId?: string; durationSeconds: number; completed: boolean;
  feedback?: { rating: "too_easy" | "right" | "too_hard"; note?: string };
  topic?: string; // #191: Thema einer Meditation (Schema erlaubt es nur bei kind=meditation)
  intention?: { text: string; carried?: "yes" | "partly" | "barely"; note?: string }; // #395: Satz und Rückblick, nur Meditation
};
export type Stage = { days: number; content: { type: "impulses" | "goal"; goal?: { type: string; trackerId?: string } } };
export type ChallengeEntry = {
  id: string; startDate: string; ended?: string; stages: Stage[]; deliveredAt?: string;
  progress: { days: { date: string; status: string; note?: string }[]; goals?: { stage: number; met: number; of: number }[]; extendedBy: number };
};
export type TrackerDay = { date: string; fulfilled: boolean; value?: number; level?: string; note?: string };
export type TrackerWeek = { start: string; met: number; of: number };
export type TrackerCard = {
  text?: string; answer: { type: "scale" | "note" | "auto"; note?: boolean; goal?: { type: string; minutes?: number; trackerId?: string } };
  rhythm?: { unit: "week"; times: number }; fulfilled?: { rule: string; value?: number };
};
export type TrackerEntry = {
  id: string; name: string; origin: string; deliveredAt?: string; mode?: string; levels?: { name: string }[]; card?: TrackerCard;
  progress?: { days: TrackerDay[]; week?: TrackerWeek };
};
export type Shortened = { trackersFrom?: string; omitted?: ("trackerDays" | "trackers" | "challenges")[] };
export type Streak = { current: number; longest: number };
export type History = { sessions: HistorySession[]; streaks: { meditation: Streak; workout: Streak } };

// Fassung 1 (ohne Verlauf) und Fassung 2 (mit history); Spec: openspec/specs/integrations/claude-rueckblick.md
export type Transcript = {
  version: 1 | 2;
  generatedAt: string;
  exercises: { id: string }[];
  programs: { id: string }[];
  breaths: { id: string }[];
  deliveries: { deliveryId: string; outcome: string }[];
  history?: History;
  reminders?: { id: string; target?: { type: string; programId?: string; breathId?: string; itemId?: string } }[];
  challenges?: ChallengeEntry[];
  trackers?: TrackerEntry[];
  shortened?: Shortened;
  meditationText?: { text: string; itemId?: string };   // #396
};

// Einmal kompiliert; das Schema ist die einzige Quelle der Regeln. Im Image liegt es unter /app/Contracts, im Repo an derselben Stelle relativ zu server/.
const schemaPath = (version: 1 | 2) => join(import.meta.dirname, "..", "..", "Contracts", "transcript", `transcript-v${version}.schema.json`);
const ajv = new Ajv2020({ allErrors: false, strict: true, strictRequired: false });
const validators = {
  1: ajv.compile(JSON.parse(readFileSync(schemaPath(1), "utf8"))),
  2: ajv.compile(JSON.parse(readFileSync(schemaPath(2), "utf8"))),
};

const lists = ["exercises", "programs", "breaths"] as const;

// Kennungen je Liste eindeutig; nennt nur Liste und Position, nie Inhalte.
function duplicateId(doc: Transcript): string | undefined {
  for (const name of lists) {
    const seen = new Set<string>();
    for (const [index, item] of doc[name].entries()) {
      if (seen.has(item.id)) return `/${name}/${index}/id: Kennung kommt in der Liste mehrfach vor`;
      seen.add(item.id);
    }
  }
  return undefined;
}

// Erinnerungen (Fassung 2, Spec claude-erinnerung.md Abschnitt 3): Kennungen eindeutig, Ziel-Programm bzw. Ziel-Atemübung steht in der Abschrift
// (ein Programm, das auf eine Atemübung zeigt, oder umgekehrt, fällt hier durch). Ein Stufenplan als Ziel (`challenge`, #342) wird nicht nachgeschlagen: Die Erinnerung bleibt auch nach Planende
// sichtbar und rücknehmbar; `itemId` verlangt das Schema. Nennt nur Pfade, nie Inhalte.
function reminderProblem(doc: Transcript): string | undefined {
  const programs = new Set(doc.programs.map((p) => p.id));
  const breaths = new Set(doc.breaths.map((b) => b.id));
  const seen = new Set<string>();
  for (const [index, reminder] of (doc.reminders ?? []).entries()) {
    if (seen.has(reminder.id)) return `/reminders/${index}/id: Kennung kommt in der Liste mehrfach vor`;
    seen.add(reminder.id);
    if (reminder.target === undefined) continue; // #342: Erinnerung ohne Ziel, nichts nachzuschlagen
    const { type, programId, breathId } = reminder.target;
    if (type === "workout" && programId !== undefined && !programs.has(programId)) return `/reminders/${index}/target/programId: kein Programm in der Abschrift`;
    if (type === "breath" && !breaths.has(breathId!)) return `/reminders/${index}/target/breathId: keine Atemübung in der Abschrift`;
  }
  return undefined;
}

const DAY = 86_400_000;
const dayNumber = (text: string): number => Date.parse(`${text.slice(0, 10)}T00:00:00Z`) / DAY;

// Echtes Kalenderdatum? Der Tag wird über Date.UTC zurückgerechnet (30. Februar bleibt nicht 30. Februar).
function realDate(text: unknown): boolean {
  const m = typeof text === "string" ? /^(\d{4})-(\d{2})-(\d{2})/.exec(text) : null;
  if (m === null) return false;
  const [y, mo, d] = [Number(m[1]), Number(m[2]), Number(m[3])];
  const back = new Date(Date.UTC(y, mo - 1, d));
  back.setUTCFullYear(y);
  return back.getUTCFullYear() === y && back.getUTCMonth() === mo - 1 && back.getUTCDate() === d;
}

// Erster Zeitstempel ohne echtes Kalenderdatum (Pfad, nie Inhalt) oder undefined.
function calendarProblem(doc: Transcript): string | undefined {
  if (!realDate(doc.generatedAt)) return "/generatedAt: kein echtes Kalenderdatum";
  for (const name of [...lists, "reminders", "challenges", "trackers"] as const) {
    for (const [index, item] of ((doc[name] ?? []) as { deliveredAt?: unknown }[]).entries()) {
      if (item.deliveredAt !== undefined && !realDate(item.deliveredAt)) return `/${name}/${index}/deliveredAt: kein echtes Kalenderdatum`;
    }
  }
  for (const [index, s] of (doc.history?.sessions ?? []).entries()) {
    if (!realDate(s.startedAt)) return `/history/sessions/${index}/startedAt: kein echtes Kalenderdatum`;
  }
  for (const [index, c] of (doc.challenges ?? []).entries()) {
    if (!realDate(c.startDate)) return `/challenges/${index}/startDate: kein echtes Kalenderdatum`;
    if (c.ended !== undefined && !realDate(c.ended)) return `/challenges/${index}/ended: kein echtes Kalenderdatum`;
    for (const [at, d] of c.progress.days.entries()) {
      if (!realDate(d.date)) return `/challenges/${index}/progress/days/${at}/date: kein echtes Kalenderdatum`;
    }
  }
  const from = doc.shortened?.trackersFrom;
  if (from !== undefined && !realDate(from)) return "/shortened/trackersFrom: kein echtes Kalenderdatum";
  return trackerCalendarProblem(doc);
}

// Tage und Wochenbeginn der Gewohnheiten (Fassung 2).
function trackerCalendarProblem(doc: Transcript): string | undefined {
  for (const [index, t] of (doc.trackers ?? []).entries()) {
    for (const [at, d] of (t.progress?.days ?? []).entries()) {
      if (!realDate(d.date)) return `/trackers/${index}/progress/days/${at}/date: kein echtes Kalenderdatum`;
    }
    if (t.progress?.week !== undefined && !realDate(t.progress.week.start)) return `/trackers/${index}/progress/week/start: kein echtes Kalenderdatum`;
  }
  return undefined;
}

// Späteste erlaubte Tageszahl: UTC-Tag von generatedAt plus 1 (kurz nach Mitternacht ist in Deutschland schon der nächste Tag, #267).
const latestDay = (doc: Transcript): number => dayNumber(doc.generatedAt) + 1;

// Welche Werte ein Tag je Art trägt (#267): genau diese, dazu Notizen nur bei Karten mit Skala oder Notiz.
const NUMBERED = ["scale", "counter", "awareness", "avoidance"];
const NOTED = ["scale", "note"];

// Werte eines Tages nach der Art der Gewohnheit. Nennt nur den Pfad und das Feld, nie den Wert.
function trackerDayProblem(t: TrackerEntry, d: TrackerDay, path: string): string | undefined {
  const art = t.card?.answer.type ?? t.mode!;
  if (NUMBERED.includes(art) !== (d.value !== undefined)) return `${path}: value ${d.value === undefined ? "fehlt" : "passt nicht zur Art"}`;
  if ((art === "levels") !== (d.level !== undefined)) return `${path}: level ${d.level === undefined ? "fehlt" : "passt nicht zur Art"}`;
  if (d.level !== undefined && !(t.levels ?? []).some((l) => l.name === d.level)) return `${path}/level: keine Stufe dieser Gewohnheit`;
  if (d.note !== undefined && !NOTED.includes(art)) return `${path}: note passt nicht zur Art`;
  if (art === "auto" && !d.fulfilled) return `${path}/fulfilled: nur Tage mit erreichtem Ziel`;
  return undefined;
}

// Antworten einer Gewohnheit von Claude: Tage aufsteigend und eindeutig, höchstens 90 Tage vor dem UTC-Tag von generatedAt; Wochenstand nur mit Rhythmus.
function trackerProgressProblem(t: TrackerEntry, base: string, latest: number): string | undefined {
  let last = -Infinity;
  for (const [at, d] of (t.progress?.days ?? []).entries()) {
    const path = `${base}/days/${at}`;
    const day = dayNumber(d.date);
    if (day <= last) return `${path}/date: Tage müssen aufsteigen und eindeutig sein`;
    if (day > latest) return `${path}/date: liegt mehr als einen Tag nach dem Tag von generatedAt`;
    if (day < latest - 1 - 90) return `${path}/date: liegt mehr als 90 Tage vor generatedAt`;
    last = day;
    const problem = trackerDayProblem(t, d, path);
    if (problem !== undefined) return problem;
  }
  const week = t.progress?.week;
  if (week === undefined) return undefined;
  if (t.card?.rhythm === undefined) return `${base}/week: nur bei einer Karte mit Rhythmus`;
  return week.met > week.of ? `${base}/week/met: größer als of` : undefined;
}

// Tracker (Fassung 2, Spec claude-gewohnheit-stufenplan.md Abschnitt 3): Kennungen eindeutig, Antworten. Nennt nur Pfade, nie Inhalte.
function trackerProblem(doc: Transcript): string | undefined {
  const seen = new Set<string>();
  for (const [index, tracker] of (doc.trackers ?? []).entries()) {
    if (seen.has(tracker.id)) return `/trackers/${index}/id: Kennung kommt in der Liste mehrfach vor`;
    seen.add(tracker.id);
    const problem = trackerProgressProblem(tracker, `/trackers/${index}/progress`, latestDay(doc));
    if (problem !== undefined) return problem;
  }
  return undefined;
}

// Tage einer Challenge: nur aus Impuls-Stufen, je Stufe lückenlos ab deren erstem Tag, aufsteigend, keiner mehr als einen Tag nach dem UTC-Tag von generatedAt,
// höchstens Gesamtdauer + extendedBy. Tage nach der Gesamtdauer (Verlängerung) gehören zur letzten Stufe.
function challengeDaysProblem(c: ChallengeEntry, base: string, latest: number): string | undefined {
  const start = dayNumber(c.startDate);
  const total = c.stages.reduce((sum, st) => sum + st.days, 0);
  if (c.progress.days.length > total + c.progress.extendedBy) return `${base}/progress/days: mehr Tage als Dauer plus Verlängerung`;
  const firsts = c.stages.map((_, i) => c.stages.slice(0, i).reduce((sum, st) => sum + st.days, 0));
  const next = new Map<number, number>();
  let last = -1;
  for (const [at, d] of c.progress.days.entries()) {
    const path = `${base}/progress/days/${at}/date`;
    const offset = dayNumber(d.date) - start;
    const stage = Math.max(0, firsts.findLastIndex((first) => first <= offset));
    if (c.stages[stage]!.content.type !== "impulses") return `${path}: Tage gibt es nur in Impuls-Stufen`;
    if (offset !== (next.get(stage) ?? firsts[stage]!) || offset <= last) return `${path}: Tage müssen lückenlos ab dem ersten Tag der Stufe aufsteigen`;
    if (dayNumber(d.date) > latest) return `${path}: liegt mehr als einen Tag nach dem Tag von generatedAt`;
    next.set(stage, offset + 1);
    last = offset;
  }
  return undefined;
}

// Vorzeitig beendet (#267 D5): ended nicht vor startDate, höchstens einen Tag nach dem UTC-Tag von generatedAt, kein gemeldeter Tag danach.
function challengeEndedProblem(c: ChallengeEntry, base: string, latest: number): string | undefined {
  if (c.ended === undefined) return undefined;
  const ended = dayNumber(c.ended);
  if (ended < dayNumber(c.startDate)) return `${base}/ended: liegt vor startDate`;
  if (ended > latest) return `${base}/ended: liegt mehr als einen Tag nach dem Tag von generatedAt`;
  const after = c.progress.days.findIndex((d) => dayNumber(d.date) > ended);
  return after === -1 ? undefined : `${base}/progress/days/${after}/date: liegt nach ended`;
}

// Summen der Ziel-Stufen: je Ziel-Stufe höchstens ein Eintrag, 0 <= met <= of <= Tage der Stufe. Ein Tracker-Ziel darf auf eine Gewohnheit zeigen,
// die es in der App nicht mehr gibt (#267).
function challengeGoalsProblem(c: ChallengeEntry, base: string): string | undefined {
  const seen = new Set<number>();
  for (const [at, g] of (c.progress.goals ?? []).entries()) {
    const path = `${base}/progress/goals/${at}`;
    if (c.stages[g.stage]?.content.type !== "goal") return `${path}/stage: keine Ziel-Stufe`;
    if (seen.has(g.stage)) return `${path}/stage: Stufe kommt in der Liste mehrfach vor`;
    seen.add(g.stage);
    if (g.met > g.of) return `${path}/met: größer als of`;
    if (g.of > c.stages[g.stage]!.days) return `${path}/of: größer als die Tage der Stufe`;
  }
  return undefined;
}

// Challenges (Fassung 2, Spec claude-challenge.md Abschnitt 3 und claude-gewohnheit-stufenplan.md Abschnitt 3): Kennungen eindeutig, Tage, Summen.
function challengeProblem(doc: Transcript): string | undefined {
  const seen = new Set<string>();
  for (const [index, c] of (doc.challenges ?? []).entries()) {
    if (seen.has(c.id)) return `/challenges/${index}/id: Kennung kommt in der Liste mehrfach vor`;
    seen.add(c.id);
    const base = `/challenges/${index}`;
    const problem = challengeDaysProblem(c, base, latestDay(doc)) ?? challengeEndedProblem(c, base, latestDay(doc)) ?? challengeGoalsProblem(c, base);
    if (problem !== undefined) return problem;
  }
  return undefined;
}

// Vermerk bei Kürzung (Fassung 2, #267 AC-19): Was als fehlend genannt ist, steht nicht zugleich in der Abschrift. Nennt nur Pfade, nie Inhalte.
function shortenedProblem(doc: Transcript): string | undefined {
  const { trackersFrom: from, omitted = [] } = doc.shortened ?? {};
  if (omitted.includes("trackers") && (doc.trackers !== undefined || from !== undefined || omitted.includes("trackerDays"))) return "/shortened/omitted: trackers schließt die Liste trackers, trackerDays und trackersFrom aus";
  if (omitted.includes("trackerDays")) {
    if (doc.trackers === undefined) return "/shortened/omitted: trackerDays nur zusammen mit der Liste trackers";
    if (from !== undefined) return "/shortened/omitted: trackerDays schließt trackersFrom aus";
    if (doc.trackers.some((t) => (t.progress?.days ?? []).length > 0)) return "/shortened/omitted: trackerDays, aber eine Gewohnheit trägt Tage";
  }
  if (omitted.includes("challenges") && doc.challenges !== undefined) return "/shortened/omitted: challenges schließt die Liste challenges aus";
  if (from === undefined) return undefined;
  if (doc.trackers === undefined) return "/shortened/trackersFrom: nur zusammen mit der Liste trackers";
  return dayNumber(from) > latestDay(doc) ? "/shortened/trackersFrom: liegt mehr als einen Tag nach dem Tag von generatedAt" : undefined;
}

// Was das Schema nicht kann (Fassung 2): Zeitfenster, Kennungen der Bausteine, Serien. Nennt nur Pfade, nie Inhalte.
function historyProblem(doc: Transcript): string | undefined {
  const history = doc.history!;
  const generated = new Date(doc.generatedAt).getTime();
  const programs = new Set(doc.programs.map((p) => p.id));
  const breaths = new Set(doc.breaths.map((b) => b.id));
  for (const [index, session] of history.sessions.entries()) {
    const started = new Date(session.startedAt).getTime();
    if (started > generated) return `/history/sessions/${index}/startedAt: liegt nach generatedAt`;
    if (started < generated - 90 * DAY) return `/history/sessions/${index}/startedAt: liegt mehr als 90 Tage vor generatedAt`;
    const known = session.kind === "workout" ? programs : session.kind === "breath" ? breaths : undefined;
    if (known !== undefined && !known.has(session.programId!)) return `/history/sessions/${index}/programId: kein Baustein dieser Art in der Abschrift`;
  }
  for (const name of ["meditation", "workout"] as const) {
    if (history.streaks[name].current > history.streaks[name].longest) return `/history/streaks/${name}: current ist größer als longest`;
  }
  return undefined;
}

// Grund (deutsch, mit Pfad, ohne Inhalte aus dem Dokument) oder undefined, wenn die Abschrift gültig ist.
export function checkTranscript(doc: unknown): string | undefined {
  const version = (doc as { version?: unknown } | null)?.version;
  if (version !== 1 && version !== 2) return "/version: nur Fassung 1 und 2 der Abschrift werden angenommen";
  const validate = validators[version];
  if (!validate(doc)) {
    const path = validate.errors?.[0]?.instancePath || "Wurzel";
    return `${path}: entspricht nicht der Abschrift, Fassung ${version}`;
  }
  return duplicateId(doc as Transcript) ?? calendarProblem(doc as Transcript) ?? (version === 2 ? historyProblem(doc as Transcript) ?? reminderProblem(doc as Transcript) ?? trackerProblem(doc as Transcript) ?? challengeProblem(doc as Transcript) ?? shortenedProblem(doc as Transcript) : undefined);
}

// Erst Form, dann ein Statement: die erste Abschrift wird abgelegt, eine neuere ersetzt sie, eine ältere oder gleich alte nicht.
export async function putTranscript(pool: pg.Pool | pg.PoolClient, account: string, doc: unknown): Promise<"stored" | "stale" | "invalid"> {
  if (checkTranscript(doc) !== undefined) return "invalid";
  const transcript = doc as Transcript;
  const result = await pool.query(
    `INSERT INTO transcripts (account_id, doc, generated_at) VALUES ($1, $2::jsonb, $3)
     ON CONFLICT (account_id) DO UPDATE SET doc = excluded.doc, generated_at = excluded.generated_at, received_at = now()
     WHERE transcripts.generated_at < excluded.generated_at
     RETURNING account_id`,
    [account, JSON.stringify(transcript), transcript.generatedAt],
  );
  return result.rowCount === 1 ? "stored" : "stale";
}

// Ein Statement: die abgelegte Abschrift des Kontos unverändert, oder undefined.
export async function getTranscript(pool: pg.Pool | pg.PoolClient, account: string): Promise<Transcript | undefined> {
  const result = await pool.query<{ doc: Transcript }>("SELECT doc FROM transcripts WHERE account_id = $1", [account]);
  return result.rows[0]?.doc;
}
