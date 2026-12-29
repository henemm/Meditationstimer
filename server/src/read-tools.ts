// Reine Funktionen der Lesewerkzeuge (B2a-4); mcp.ts holt die Daten und reicht sie hierher. Muster der Suche: loose-ends server/src/mcp.ts @ 24a6da6.
import type { DeliveryRow, OpenDelivery, Rejection } from "./deliveries.ts";
import { builtinExercises } from "./forms.ts";
import type { Transcript } from "./transcripts.ts";

export type Kind = "exercise" | "program" | "breath" | "reminder" | "challenge" | "tracker";
type Origin = "builtin" | "own" | "claude";
export type Entry = { id: string; name: string; origin: Origin; category?: string; rounds?: number; state?: string; enabled?: boolean; time?: string; weekdays?: string[]; target?: unknown; type?: string; mode?: string; startDate?: string; stages?: { days: number; content?: { type: string } }[]; deliveredAt?: string; progress?: { extendedBy: number }; steps?: { workSeconds: number; restSeconds: number }[] };
type Lists = Record<Kind, Entry[]>;
type Doc = Record<string, any>;

const HOUR = 3_600_000;
const DAY = 24 * HOUR;
const collator = new Intl.Collator("de", { sensitivity: "base" });
// ß zerfällt nicht in Grund- und Akzentzeichen, daher eigens zu ss.
const plain = (text: string): string => text.normalize("NFD").replace(/\p{M}/gu, "").toLowerCase().replaceAll("ß", "ss");

// Ohne Abschrift gibt es nur die eingebauten Übungen aus dem Katalog.
function lists(transcript: Transcript | undefined): Lists {
  if (transcript === undefined) {
    const exercise = builtinExercises.map((e) => ({ ...e, origin: "builtin" as const }));
    return { exercise, program: [], breath: [], reminder: [], challenge: [], tracker: [] };
  }
  const doc = transcript as unknown as { exercises: Entry[]; programs: Entry[]; breaths: Entry[]; reminders?: (Entry & { title: string })[]; challenges?: (Entry & { title: string })[]; trackers?: Entry[] };
  // Erinnerungen und Challenges tragen ihren Namen im Feld title (Fassung 2, optional).
  const reminder = (doc.reminders ?? []).map((e) => ({ ...e, name: e.title }));
  const challenge = (doc.challenges ?? []).map((e) => ({ ...e, name: e.title }));
  return { exercise: doc.exercises, program: doc.programs, breath: doc.breaths, reminder, challenge, tracker: doc.trackers ?? [] };
}

export function ageHours(transcript: Transcript, now: Date): number {
  return Math.floor((now.getTime() - new Date(transcript.generatedAt).getTime()) / HOUR);
}

type Message = { kind: string; text: string; deliveryId?: string; itemId?: string };

const dayOf = (ms: number): number => Math.floor(ms / DAY);

// „Heute“ als UTC-Tageszahl: der spätere von UTC-Tag von generatedAt und letztem gemeldetem Tag (Gewohnheiten und Stufenpläne). Kurz nach
// Mitternacht deutscher Zeit ist der UTC-Tag noch der Vortag (#267).
export function todayOf(transcript: Transcript): number {
  const reported = [...(transcript.trackers ?? []), ...(transcript.challenges ?? [])].flatMap((e) => (e.progress?.days ?? []).map((d) => dayOf(Date.parse(d.date))));
  return reported.reduce((latest, day) => Math.max(latest, day), dayOf(Date.parse(transcript.generatedAt)));
}
const totalDays = (e: Entry): number => (e.stages ?? []).reduce((sum, st) => sum + st.days, 0);

// Letzter Tag einer Challenge als UTC-Tageszahl: startDate + Summe(days) + extendedBy - 1 (Spec claude-challenge.md, Festlegungen).
export function lastDay(e: Entry): number {
  return dayOf(Date.parse(`${e.startDate}T00:00:00Z`)) + totalDays(e) + (e.progress?.extendedBy ?? 0) - 1;
}

// Aktive Challenges, deren letzter Tag heute, morgen oder übermorgen (todayOf) ist.
function endingMessages(transcript: Transcript | undefined): Message[] {
  if (transcript === undefined) return [];
  const today = todayOf(transcript);
  return lists(transcript).challenge
    .filter((e) => e.state === "active" && lastDay(e) >= today && lastDay(e) <= today + 2)
    .map((e) => ({ kind: "challenge_ending", itemId: e.id, text: `Die Challenge „${e.name}“ endet ${["heute", "morgen", "übermorgen"][lastDay(e) - today]}` }));
}

// Meldungen zuerst: abgelehnte, lange wartende, Abschrift (fehlend oder zu alt).
export function overviewMessages(transcript: Transcript | undefined, open: OpenDelivery[], rejected: Rejection[], now: Date): Message[] {
  const messages: Message[] = rejected.map((r) => ({
    kind: "rejected", deliveryId: r.deliveryId,
    text: `Die App hat eine Lieferung abgelehnt${r.errors?.[0] === undefined ? "" : `: ${r.errors[0].message}`}`,
  }));
  for (const d of open) {
    if (d.state === "waiting" && now.getTime() - d.createdAt.getTime() > DAY) {
      messages.push({ kind: "waiting_long", deliveryId: d.deliveryId, text: "Eine Lieferung wartet seit über 24 Stunden darauf, dass die App geöffnet wird" });
    }
  }
  if (transcript === undefined) messages.push({ kind: "no_transcript", text: "Es gibt noch keine Abschrift der App; bitte Healthy Habits öffnen" });
  else if (now.getTime() - new Date(transcript.generatedAt).getTime() > 7 * DAY) {
    messages.push({ kind: "transcript_old", text: "Die Abschrift der App ist älter als 7 Tage; der Bestand kann veraltet sein" });
  }
  messages.push(...endingMessages(transcript));
  if (transcript?.version === 1) messages.push({ kind: "history_missing", text: "Die App schickt noch keinen Verlauf; bitte Healthy Habits aktualisieren und öffnen" });
  return messages;
}

const BUILDING_LIMIT = 2;
const TRACKER_BUILDING_DAYS = 66;
type Building = { id: string; name: string; kind: "tracker" | "challenge"; since: string };

// Aus Lieferungen, die die App noch nicht abgeholt oder bestätigt hat: Claude-Tracker und Challenges mit Ziel-Stufe, ohne Rücknahmen und ohne
// Bausteine, die schon in der Abschrift stehen (dort zählt der Abschrift-Eintrag).
function buildingFromOpen(open: OpenDelivery[], known: Set<string>, today: number): Building[] {
  const items = open.flatMap((d) => ((d.delivery as Doc).items as Doc[]).map((i) => ({ i, at: d.createdAt.toISOString(), pkg: (d.delivery as Doc).package?.packageId })));
  const withdrawn = (x: (typeof items)[number]) => items.some((w) => w.i.kind === "withdrawal" && (w.i.itemId === x.i.itemId || (x.pkg !== undefined && w.i.packageId === x.pkg)));
  const rows: Building[] = [];
  for (const x of items) {
    if (known.has(x.i.itemId) || withdrawn(x) || rows.some((r) => r.id === x.i.itemId)) continue;
    if (x.i.kind === "tracker" && x.i.mode !== "awareness") rows.push({ id: x.i.itemId, name: x.i.name, kind: "tracker", since: x.at });
    const entry = x.i.kind === "challenge" ? ({ startDate: x.i.startDate, stages: x.i.stages } as Entry) : undefined;
    if (entry !== undefined && hasGoal(entry) && lastDay(entry) >= today) rows.push({ id: x.i.itemId, name: x.i.title, kind: "challenge", since: x.i.startDate });
  }
  return rows;
}

const hasGoal = (e: Entry): boolean => (e.stages ?? []).some((st) => st.content?.type === "goal");

// "Im Aufbau" (Spec claude-gewohnheit-stufenplan.md Abschnitt 4): aktive Claude-Tracker, höchstens 66 Tage nach der Auslieferung, und aktive
// Claude-Challenges mit Ziel-Stufe, die noch nicht beendet sind; dazu das, was noch auf dem Weg in die App ist. Hinweis ab zwei, keine Sperre.
export function buildingDoc(transcript: Transcript | undefined, open: OpenDelivery[], now: Date): Doc {
  const all = lists(transcript);
  const today = transcript === undefined ? dayOf(now.getTime()) : todayOf(transcript);
  const active = (e: Entry) => e.origin === "claude" && e.state === "active";
  const trackers = all.tracker.filter(active).filter((e) => e.mode !== "awareness")
    .filter((e) => e.deliveredAt === undefined || now.getTime() - Date.parse(e.deliveredAt) <= TRACKER_BUILDING_DAYS * DAY)
    .map((e): Building => ({ id: e.id, name: e.name, kind: "tracker", since: e.deliveredAt ?? transcript!.generatedAt }));
  const challenges = all.challenge.filter(active).filter((e) => hasGoal(e) && lastDay(e) >= today)
    .map((e): Building => ({ id: e.id, name: e.name, kind: "challenge", since: e.startDate! }));
  const known = new Set([...all.tracker, ...all.challenge].map((e) => e.id));
  const items = [...trackers, ...challenges, ...buildingFromOpen(open, known, today)];
  return { count: items.length, limit: BUILDING_LIMIT, items };
}

export function overviewDoc(transcript: Transcript | undefined, open: OpenDelivery[], rejected: Rejection[], now: Date): Doc {
  const all = lists(transcript);
  const counts: Doc = {};
  for (const kind of Object.keys(all) as Kind[]) {
    counts[kind] = { builtin: 0, own: 0, claude: 0 };
    for (const entry of all[kind]) counts[kind][entry.origin] += 1;
  }
  const building = buildingDoc(transcript, open, now);
  const messages = overviewMessages(transcript, open, rejected, now);
  if (building.count >= BUILDING_LIMIT) {
    messages.push({ kind: "building_limit", text: `Es laufen schon ${building.count} neue Gewohnheiten oder Stufenpläne; stoße von dir aus keine weitere an, außer Henning wünscht es ausdrücklich` });
  }
  return {
    messages, counts, waiting: open.length, building,
    activeClaudeReminders: all.reminder.filter((e) => e.origin === "claude" && e.state === "active" && e.enabled === true).length,
    ...(transcript?.meditationText === undefined ? {} : { meditationText: transcript.meditationText }),   // #396
    ...(transcript === undefined ? {} : { generatedAt: transcript.generatedAt, transcriptAgeHours: ageHours(transcript, now) }),
  };
}

// #193: Schritt wie in der App: Wiederholungsschritt 0 s Arbeit, beide Seiten 2 × Arbeit + 5 s Wechsel, dann die Pause.
type Step = { workSeconds?: number; reps?: number; bothSides?: boolean; restSeconds: number };
type Part = { rounds: number; steps: Step[] };
const stepSeconds = (s: Step): number => {
  const work = s.reps === undefined ? (s.workSeconds ?? 0) : 0;
  return (s.bothSides === true ? 2 * work + 5 : work) + s.restSeconds;
};
// Ohne Teile ein Teil aus rounds und steps; Summen über alle Teile (Runden × Schritte).
const partsOf = (e: Entry): Part[] => (e as Doc).parts ?? [{ rounds: e.rounds ?? 1, steps: e.steps ?? [] }];
const roundsTotal = (e: Entry): number => partsOf(e).reduce((sum, p) => sum + p.rounds * p.steps.reduce((a, s) => a + stepSeconds(s), 0), 0);
const stepCount = (e: Entry): number => ((e as Doc).parts === undefined ? (e.steps?.length ?? 0)
  : partsOf(e).reduce((sum, p) => sum + p.rounds * p.steps.length, 0));
const breathTotal = (e: Doc): number => e.rounds * (e.inhaleSeconds + e.holdInSeconds + e.exhaleSeconds + e.holdOutSeconds);

function row(kind: Kind, e: Entry): Doc {
  const { id, name, origin } = e;
  if (kind === "exercise") return { id, name, origin, category: e.category };
  if (kind === "tracker") return { id, name, origin, type: e.type, mode: e.mode };
  if (kind === "challenge") return { id, name, origin, startDate: e.startDate, totalDays: totalDays(e) };
  if (kind === "reminder") return { id, name, origin, time: e.time, weekdays: e.weekdays, target: e.target };
  if (kind === "program") return { id, name, origin, steps: stepCount(e), durationSeconds: roundsTotal(e) };
  return { id, name, origin, durationSeconds: breathTotal(e) };
}

// #341: Kennungen der eingebauten Paare „… links“/„… rechts“, deren seitenlose Fassung in derselben (ungefilterten) Liste steht.
function replacedPairs(entries: Entry[]): Set<string> {
  const ids = entries.filter((e) => e.origin === "builtin" && e.id.startsWith("builtin.")).map((e) => e.id);
  return new Set(ids.flatMap((id) => [`${id}-links`, `${id}-rechts`]));
}

// Suche ohne Groß-/Kleinschreibung und Akzente, alle Wörter müssen im Namen vorkommen; höchstens 100 Zeilen, nach Name sortiert.
export function catalogDoc(transcript: Transcript | undefined, args: { kind: Kind; query?: string; origin?: Origin }): Doc {
  const words = plain(args.query ?? "").split(/\s+/).filter((w) => w !== "");
  const all = lists(transcript)[args.kind];
  const hidden = args.kind === "exercise" ? replacedPairs(all) : new Set<string>();
  const found = all
    .filter((e) => !(e.origin === "builtin" && hidden.has(e.id)))
    .filter((e) => args.origin === undefined || e.origin === args.origin)
    .filter((e) => words.every((w) => plain(e.name).includes(w)))
    .sort((a, b) => collator.compare(a.name, b.name));
  return {
    kind: args.kind, count: found.length, items: found.slice(0, 100).map((e) => row(args.kind, e)),
    ...(transcript === undefined ? { note: "noch keine Abschrift" } : {}),
  };
}

// Lieferungen in waiting oder claimed, die den Baustein enthalten oder (einzeln oder als Paket) zurücknehmen.
function pendingFor(item: Doc, open: OpenDelivery[]): Doc[] {
  const touches = (d: OpenDelivery) => ((d.delivery as Doc).items as Doc[]).some((i) =>
    i.itemId === item.id || (i.kind === "withdrawal" && i.packageId !== undefined && i.packageId === item.packageId));
  return open.filter(touches).map((d) => ({ deliveryId: d.deliveryId, state: d.state === "claimed" ? "in_app" : "waiting" }));
}

export function showDoc(transcript: Transcript | undefined, id: string, open: OpenDelivery[]): Doc | undefined {
  const all = lists(transcript);
  for (const kind of ["exercise", "program", "breath", "reminder", "challenge", "tracker"] as Kind[]) {
    const item = all[kind].find((e) => e.id === id);
    if (item !== undefined) return { kind, item, pending: pendingFor(item, open) };
  }
  return undefined;
}

const OUTER_STATE: Record<string, string> = { waiting: "waiting", claimed: "in_app", accepted: "accepted", rejected: "rejected", superseded: "withdrawn" };

// Inhalt kurz: Art und Name, bei Rücknahmen Baustein- oder Paketkennung.
function brief(delivery: unknown): Doc[] {
  return ((delivery as Doc).items as Doc[]).map((i) => ({
    kind: i.kind, ...(i.name === undefined ? {} : { name: i.name }),
    ...(i.itemId === undefined ? {} : { itemId: i.itemId }), ...(i.packageId === undefined ? {} : { packageId: i.packageId }),
  }));
}

// Grund, warum eine Lieferung liegen bleiben kann (#259): eine App, die nur Fassung 1 meldet, bekommt Fassung 2 nie;
// ebenso Fassung 3 (#342) bei einer App, die nur 1 und 2 meldet, und Fassung 4 (#396, Satz der Meditation).
const formatNote = (n: string): string => `Braucht eine App, die Fassung ${n} annimmt; eine ältere App bekommt diese Lieferung nicht.`;

function waitNote(r: DeliveryRow): string | undefined {
  const format = (r.delivery as Doc).format;
  if (r.state !== "waiting" || !["hhhaven.delivery/2", "hhhaven.delivery/3", "hhhaven.delivery/4"].includes(format)) return undefined;
  return formatNote(format.slice(-1));
}

export function deliveryStatusDoc(rows: DeliveryRow[]): Doc {
  return {
    deliveries: rows.map((r) => ({
      deliveryId: r.deliveryId, state: OUTER_STATE[r.state], createdAt: r.createdAt,
      ...(r.decidedAt === undefined ? {} : { decidedAt: r.decidedAt }),
      ...(r.errors === undefined ? {} : { errors: r.errors }),
      ...(waitNote(r) === undefined ? {} : { note: waitNote(r) }), items: brief(r.delivery),
    })),
  };
}
