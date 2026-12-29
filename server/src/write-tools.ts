// Lieferwerkzeuge (B2a-5): Lieferung aufbauen, durch den Prüfer aus B0 schicken, ablegen. Neu für den Claude-Dienst; Muster der
// Schreibwerkzeuge (erst prüfen, dann speichern, Ablehnung mit Grund und Ausweg): loose-ends server/src/mcp.ts @ 24a6da6.
// Ein String als Ergebnis ist eine Ablehnung (nichts gespeichert), alles andere die JSON-Antwort.
import { randomInt, randomUUID } from "node:crypto";
import type pg from "pg";

import { validateDelivery, type DeliveryError } from "../../Contracts/validator/src/index.ts";
import { knownDeliveries, putDelivery, supersede, type KnownDelivery } from "./deliveries.ts";
import { getTranscript } from "./transcripts.ts";

type Db = pg.Pool | pg.PoolClient;
export type Doc = Record<string, any>;
export type Outcome = Doc | string;
export type Kind = "exercise" | "program" | "breath" | "reminder" | "challenge" | "tracker" | "meditationText";

// Höchstens so viele Erinnerungen von Claude gleichzeitig (Spec claude-erinnerung.md Abschnitt 4).
const REMINDER_CAP = 6;

const isRecord = (v: unknown): v is Doc => typeof v === "object" && v !== null && !Array.isArray(v);
const refuse = (what: string, way: string): string => `${what} Ausweg: ${way}`;

// itemId und packageId: Kleinbuchstaben a–z/0–9/-, Umlaute umschrieben, Folgen und Ränder bereinigt, gekürzt.
export function slug(text: string, max = 40): string {
  const plain = text.toLowerCase().replaceAll("ä", "ae").replaceAll("ö", "oe").replaceAll("ü", "ue").replaceAll("ß", "ss");
  return plain.replace(/[^a-z0-9]+/g, "-").replace(/^-+/, "").slice(0, max).replace(/-+$/, "");
}

function randomSuffix(): string {
  return Array.from({ length: 6 }, () => "abcdefghijklmnopqrstuvwxyz0123456789"[randomInt(36)]).join("");
}

export const newItemId = (name: unknown): string =>
  `claude.${slug(typeof name === "string" ? name : "") || "baustein"}-${randomSuffix()}`;

// Paket aus dem Namen im Aufruf (ohne Rand-Leerzeichen); gleicher Name in anderer Schreibweise ergibt dieselbe packageId.
// Ein Wert, der kein Text ist, bekommt eine Platzhalter-Kennung, damit der Prüfer genau den Namen beanstandet.
export function packageOf(name: unknown): Doc | undefined {
  if (name === undefined) return undefined;
  if (typeof name !== "string") return { packageId: "claude.paket", name };
  return { packageId: `claude.${slug(name)}`, name: name.trim() };
}

// Bestand aus Abschrift und Lieferungen (waiting, claimed, accepted) in einer Form.
type Known = {
  id: string; kind: Kind; revision: number; name: unknown; pkg?: Doc; at?: number;
  source: "transcript" | "waiting" | "claimed" | "accepted"; state?: string; origin?: string; enabled?: boolean; startDate?: string; ended?: boolean;
  answerType?: string; // nur aus Lieferungen (#229): die Abschrift trägt keine Antwortart
};
type Snapshot = {
  entries: Known[]; rows: KnownDelivery[]; exercises: { id: string; name: string }[]; programs: string[]; breaths: string[]; trackers: string[];
  cards: string[]; challenges: string[];
};

const LISTS: [string, Kind][] = [["exercises", "exercise"], ["programs", "program"], ["breaths", "breath"], ["reminders", "reminder"], ["challenges", "challenge"], ["trackers", "tracker"]];

// #396: Satz der freien Meditation; ein Eintrag nur, solange er unverändert von Claude stammt (itemId in der Abschrift).
function textFromTranscript(transcript: Doc | undefined): Known[] {
  const t = transcript?.meditationText;
  return isRecord(t) && typeof t.itemId === "string"
    ? [{ id: t.itemId, kind: "meditationText", revision: 1, name: t.text, source: "transcript", origin: "claude" }] : [];
}

function fromTranscript(transcript: Doc | undefined): Known[] {
  return [...textFromTranscript(transcript), ...LISTS.flatMap(([list, kind]) => ((transcript?.[list] ?? []) as Doc[]).map((e): Known => ({
    id: e.id, kind, revision: e.revision ?? 1, name: e.name ?? e.title, source: "transcript", state: e.state, origin: e.origin,
    ...(e.enabled === undefined ? {} : { enabled: e.enabled }),
    ...(typeof e.startDate === "string" ? { startDate: e.startDate } : {}),
    ...(e.ended === undefined ? {} : { ended: true }),
    ...(typeof e.packageId === "string" ? { pkg: { packageId: e.packageId, name: e.packageName ?? e.packageId.replace(/^claude\./, "") } } : {}),
  })))];
}

function fromDeliveries(rows: KnownDelivery[]): Known[] {
  return rows.flatMap((row, at) => {
    const doc = row.delivery as Doc;
    return (doc.items as Doc[]).filter((i) => i.kind !== "withdrawal").map((i): Known => ({
      id: i.itemId, kind: i.kind, revision: i.revision, name: i.name ?? i.title ?? i.text, source: row.state, at,
      ...(typeof i.startDate === "string" ? { startDate: i.startDate } : {}),
      ...(typeof i.answer?.type === "string" ? { answerType: i.answer.type } : {}),
      ...(isRecord(doc.package) ? { pkg: doc.package } : {}),
    }));
  });
}

// Prüfkontext knownExercises: Übungen der Abschrift (ohne builtin) und Übungen aus Lieferungen, die noch nicht in der Abschrift stehen
// (bei mehreren Fassungen zählt die höchste).
function knownExercises(entries: Known[], transcriptIds: Set<string>): { id: string; name: string }[] {
  const out = new Map<string, Known>();
  for (const e of entries) {
    if (e.kind !== "exercise" || e.origin === "builtin" || typeof e.name !== "string") continue;
    if (e.source !== "transcript" && transcriptIds.has(e.id)) continue;
    const seen = out.get(e.id);
    if (seen === undefined || e.revision > seen.revision) out.set(e.id, e);
  }
  return [...out.values()].map((e) => ({ id: e.id, name: e.name as string }));
}

// Prüfkontext knownPrograms/knownBreaths: Kennungen aus Abschrift und Lieferungen (auch zurückgenommene sind als Ziel nicht ausgeschlossen, der Prüfer prüft nur die Form).
const idsOf = (entries: Known[], kind: Kind): string[] => [...new Set(entries.filter((e) => e.kind === kind).map((e) => e.id))];

async function snapshot(pool: Db, owner: string): Promise<Snapshot> {
  const transcript = await getTranscript(pool, owner);
  const own = fromTranscript(transcript);
  const rows = await knownDeliveries(pool, owner);
  const entries = [...own, ...fromDeliveries(rows)];
  return {
    entries, rows, exercises: knownExercises(entries, new Set(own.map((e) => e.id))),
    programs: idsOf(entries, "program"), breaths: idsOf(entries, "breath"), trackers: idsOf(entries, "tracker"),
    cards: cardIds(transcript, rows), challenges: challengeIds(entries, rows),
  };
}

// S10 (#178): Kartenziele. Die Abschrift kennt die Karte eines Trackers nicht; das Kartenwissen kommt allein aus den Lieferungen
// (wartend, abgeholt, angenommen): ein Tracker zählt nur, wenn eine Lieferung ihn mit Karte (`text`) trägt. Führt die Abschrift
// ihn als zurückgenommen, zählt er nicht (F005). F008 (#238): je Kennung zählt nur die höchste Revision (bei gleicher Revision
// gewinnt die Lieferung mit Karte); trägt sie keine Karte, ist das Kartenziel unbekannt.
function cardIds(transcript: Doc | undefined, rows: KnownDelivery[]): string[] {
  const withdrawn = new Set(((transcript?.trackers ?? []) as Doc[]).filter((e) => e.state === "withdrawn").map((e) => e.id as string));
  const latest = new Map<string, { revision: number; card: boolean }>();
  for (const i of rows.flatMap((row) => ((row.delivery as Doc).items as Doc[]).filter((x) => x.kind === "tracker"))) {
    const revision = Number(i.revision ?? 1), card = typeof i.text === "string", prev = latest.get(i.itemId as string);
    if (!prev || revision > prev.revision || (revision === prev.revision && card)) latest.set(i.itemId as string, { revision, card });
  }
  return [...latest].filter(([id, v]) => v.card && !withdrawn.has(id)).map(([id]) => id);
}

// #342: Stufenpläne als Ziel einer Erinnerung, aus Abschrift und Lieferungen. Beendete (`ended`) und zurückgenommene Pläne
// (Abschrift oder Rücknahme-Lieferung) gelten als unbekannt.
function challengeIds(entries: Known[], rows: KnownDelivery[]): string[] {
  return idsOf(entries, "challenge").filter((id) => {
    const group = entries.filter((e) => e.id === id);
    return isLive(group) && !group.some((e) => e.ended) && !withdrawing(rows, group);
  });
}

const highest = (entries: Known[]): Known => entries.reduce((a, b) => (b.revision > a.revision ? b : a));
// Ein Baustein lebt, solange die Abschrift ihn nicht als zurückgenommen führt (ohne Abschrift-Eintrag: solange eine Lieferung ihn trägt).
const isLive = (entries: Known[]): boolean => {
  const own = entries.find((e) => e.source === "transcript");
  return own === undefined ? entries.length > 0 : own.state !== "withdrawn";
};
const inApp = (e: Known): boolean => (e.source === "transcript" ? e.state !== "withdrawn" : e.source !== "waiting");

// #193: Fassung 2, sobald Teile, Wiederholungen oder Seiten vorkommen; #180: ebenso Atem-Abschnitte und Darstellung;
// #173: ebenso Antwort/Erfüllt-Regel einer Karte oder ein Impuls mit kind; #211: Schlussgong; #178: Ziel einer Erinnerung
// mit itemId (Objekt mit type und itemId, ohne kind). Sonst bleibt alles /1.
// `text` und `kind` allein zählen nicht: beide stehen schon in Fassung 1 (Impuls-Text, Art des Bausteins).
// #177: ebenso Rhythmus, Ziel (`goal`, Ziel-Stufe oder Karte) und ein Stufenplan (`stages` mit mehr als einer Stufe; eine Stufe bleibt /1).
const V2_FIELDS = ["parts", "reps", "bothSides", "sections", "display", "answer", "fulfilled", "endGong", "goal", "rhythm"];
const isStagePlan = (key: string, v: unknown): boolean => key === "stages" && Array.isArray(v) && v.length > 1;
function usesV2(value: unknown): boolean {
  if (Array.isArray(value)) return value.some(usesV2);
  if (typeof value !== "object" || value === null) return false;
  const impulseKind = "moment" in value && "kind" in value;
  const itemTarget = "type" in value && "itemId" in value && !("kind" in value);
  return impulseKind || itemTarget || Object.entries(value).some(([key, v]) => V2_FIELDS.includes(key) || isStagePlan(key, v) || usesV2(v));
}

// #342: Fassung 3, sobald eine Erinnerung ohne Ziel (`target`) oder mit einem Stufenplan als Ziel in der Lieferung steht.
const usesV3 = (items: Doc[]): boolean =>
  items.some((i) => i.kind === "reminder" && (!("target" in i) || (isRecord(i.target) && i.target.type === "challenge")));
// #396: Fassung 4, sobald ein Satz für die freie Meditation (`meditationText`) in der Lieferung steht.
const usesV4 = (items: Doc[]): boolean => items.some((i) => i.kind === "meditationText");
const formatOf = (items: Doc[]): string => (usesV4(items) ? "hhhaven.delivery/4" : usesV3(items) ? "hhhaven.delivery/3" : usesV2(items) ? "hhhaven.delivery/2" : "hhhaven.delivery/1");

function envelope(why: unknown, pkg: Doc | undefined, items: Doc[]): Doc {
  return {
    format: formatOf(items), deliveryId: randomUUID(), source: "claude", createdAt: new Date().toISOString(),
    ...(why === undefined ? {} : { why }), ...(pkg === undefined ? {} : { package: pkg }), items,
  };
}

// Feldpfad als Zeigerpfad und lesbar (items[0].answer.max), damit Claude das Feld sofort findet.
const dotted = (path: string): string => path.split("/").slice(1).map((s) => s.replaceAll("~1", "/").replaceAll("~0", "~")).reduce((a, s) => (/^\d+$/.test(s) ? `${a}[${s}]` : a === "" ? s : `${a}.${s}`), "");
const errorLine = (e: DeliveryError): string => `${e.path === "" ? "Lieferung" : `${e.path} (${dotted(e.path)})`}: ${e.message} Ausweg: ${e.hint}`;

// Der Prüfer aus B0 ist die einzige Instanz für die Form; ohne Fehler wird abgelegt, sonst nichts.
function check(doc: Doc, snap: Snapshot, keepStartDate?: string): string | undefined {
  const { errors } = validateDelivery(doc, {
    knownExercises: snap.exercises, knownPrograms: snap.programs, knownBreaths: snap.breaths, knownTrackers: snap.trackers,
    knownCards: snap.cards, knownChallenges: snap.challenges, ...(keepStartDate === undefined ? {} : { keepStartDate }),
  });
  return errors.length === 0 ? undefined : `Die Lieferung wurde abgelehnt, nichts wurde gespeichert:\n${errors.map(errorLine).join("\n")}`;
}

async function submit(pool: Db, owner: string, snap: Snapshot, doc: Doc, answer: Doc, keepStartDate?: string): Promise<Outcome> {
  const problem = check(doc, snap, keepStartDate);
  if (problem !== undefined) return problem;
  await putDelivery(pool, owner, doc as { deliveryId: string });
  return { deliveryId: doc.deliveryId, ...answer, state: "waiting" };
}

// Ein Schreiber je Konto: eine Transaktion mit Kontosperre umschließt Lesen des Bestands, Prüfen und Ablegen bzw. Überholen.
async function locked(pool: pg.Pool, owner: string, run: (db: pg.PoolClient) => Promise<Outcome>): Promise<Outcome> {
  const client = await pool.connect();
  try {
    await client.query("BEGIN");
    await client.query("SELECT pg_advisory_xact_lock(hashtextextended('hhhaven:' || $1::text, 0))", [owner]);
    const out = await run(client);
    await client.query("COMMIT");
    return out;
  } catch (error) {
    await client.query("ROLLBACK").catch(() => {});
    throw error;
  } finally {
    client.release();
  }
}

// kind, itemId und revision vergibt der Dienst; sie in den Eingaben still zu überschreiben wäre irreführend.
function serviceField(fields: unknown): string | undefined {
  if (!isRecord(fields)) return undefined;
  const name = ["kind", "itemId", "revision"].find((f) => Object.hasOwn(fields, f));
  return name === undefined ? undefined : refuse(`${name} vergibt der Dienst; bitte weglassen.`, `Den Aufruf ohne ${name} wiederholen.`);
}

// Aktive Claude-Erinnerungen: jede Kennung einmal. Aus der Abschrift (state active, enabled), sonst aus Lieferungen, die dort noch nicht stehen;
// beides nur ohne wartende Rücknahme.
function activeReminders(snap: Snapshot): number {
  const groups = new Map<string, Known[]>();
  for (const e of snap.entries.filter((x) => x.kind === "reminder")) groups.set(e.id, [...(groups.get(e.id) ?? []), e]);
  let active = 0;
  for (const group of groups.values()) {
    const own = group.find((e) => e.source === "transcript");
    const counts = own === undefined ? true : own.origin === "claude" && own.state === "active" && own.enabled === true;
    if (counts && !withdrawing(snap.rows, group)) active += 1;
  }
  return active;
}

const REMINDER_FULL = refuse(`Höchstens sechs Erinnerungen von Claude gleichzeitig.`,
  "Ziehe eine mit item_withdraw zurück oder ändere eine bestehende mit item_update.");

// exercise_define, program_create, breath_create, reminder_create, challenge_create, tracker_create, meditation_text_set: why und package aus dem Aufruf, alles andere ist der Eintrag.
export async function createItem(pool: pg.Pool, owner: string, kind: Kind, args: Doc): Promise<Outcome> {
  const { why, package: pkg, ...fields } = args;
  const reserved = serviceField(fields);
  if (reserved !== undefined) return reserved;
  const itemId = newItemId(kind === "meditationText" ? "satz" : kind === "reminder" || kind === "challenge" ? fields.title : fields.name);
  const doc = envelope(why, packageOf(pkg), [{ ...fields, kind, itemId, revision: 1 }]);
  return locked(pool, owner, async (db) => {
    const snap = await snapshot(db, owner);
    if (kind === "reminder" && activeReminders(snap) >= REMINDER_CAP) return REMINDER_FULL;
    return submit(db, owner, snap, doc, { itemId, revision: 1 });
  });
}

const NOT_OWN = refuse("Nur eigene Lieferungen von Claude lassen sich ändern oder zurückziehen (eigene und mitgelieferte Inhalte von Henning nie).",
  "Biete Henning stattdessen eine Kopie als neuen Baustein an.");
const NOT_FOUND = refuse("Nicht gefunden: diesen Baustein hat Claude nicht geliefert.", "Kennungen liefert catalog.");

// Eigener, noch lebender Baustein: die Einträge dazu, oder die Ablehnung.
function ownEntries(snap: Snapshot, itemId: string): Known[] | string {
  if (!itemId.startsWith("claude.")) return NOT_OWN;
  const entries = snap.entries.filter((e) => e.id === itemId);
  if (entries.length === 0) return NOT_FOUND;
  if (entries.some((e) => e.origin !== undefined && e.origin !== "claude")) return NOT_OWN;
  return entries;
}

// #229 (AC-7d): Die Antwortart einer Gewohnheit bleibt, wie sie geliefert wurde. Vergleich nur gegen eine Lieferung;
// ist die höchste Fassung nur in der Abschrift bekannt (ohne Antwortart), lehnt erst die App ab.
function answerTypeChange(latest: Known, fields: Doc): string | undefined {
  if (latest.kind !== "tracker" || latest.source === "transcript") return undefined;
  // F008 (#233): answer vorhanden, aber kein Objekt -> kein Vergleich, der Prüfer meldet den Grund (/items/0/answer).
  if (fields.answer !== undefined && !isRecord(fields.answer)) return undefined;
  // F004 (#233): Antwortart vorhanden, aber kein Text -> kein Vergleich, der Prüfer meldet den Grund (/items/0/answer/type).
  if (isRecord(fields.answer) && fields.answer.type !== undefined && typeof fields.answer.type !== "string") return undefined;
  const now = isRecord(fields.answer) && typeof fields.answer.type === "string" ? fields.answer.type : undefined;
  if (now === latest.answerType) return undefined;
  const named = (type: string | undefined) => (type === undefined ? "ohne Antwort" : `„${type}“`);
  const keep = latest.answerType === undefined ? "Lass „answer“ in der Aktualisierung weg" : `Behalte „${latest.answerType}“ in der Aktualisierung`;
  const message = `Die Antwortart einer Gewohnheit lässt sich nicht ändern (bisher ${named(latest.answerType)}, jetzt ${named(now)}).`;
  const hint = `${keep}, oder ziehe die Gewohnheit mit item_withdraw zurück und liefere sie mit neuer itemId neu.`;
  return `Die Lieferung wurde abgelehnt, nichts wurde gespeichert:\n${errorLine({ code: "VALUE_NOT_ALLOWED", path: "/items/0/answer/type", message, hint })}`;
}

export async function updateItem(pool: pg.Pool, owner: string, args: Doc): Promise<Outcome> {
  return locked(pool, owner, (db) => updateLocked(db, owner, args));
}

async function updateLocked(db: Db, owner: string, args: Doc): Promise<Outcome> {
  const { itemId, basedOnRevision, why, fields } = args;
  if (typeof itemId !== "string") return refuse("itemId fehlt oder ist kein Text.", "itemId aus catalog oder show angeben.");
  const snap = await snapshot(db, owner);
  const entries = ownEntries(snap, itemId);
  if (typeof entries === "string") return entries;
  const state = entries.find((e) => e.source === "transcript")?.state;
  if (state === "withdrawn") return refuse("Der Baustein ist zurückgenommen.", "Biete bei Bedarf eine Kopie als neuen Baustein an.");
  const latest = highest(entries);
  if (basedOnRevision !== latest.revision) return refuse("Stand hat sich geändert, bitte neu lesen.", "Mit show den aktuellen Stand holen und basedOnRevision anpassen.");
  if (!isRecord(fields)) return refuse("fields fehlt oder ist kein Objekt.", "fields = vollständige neue Fassung wie bei der Erstellung, ohne why und package.");
  const reserved = serviceField(fields);
  if (reserved !== undefined) return reserved;
  const changed = answerTypeChange(latest, fields);
  if (changed !== undefined) return changed;
  const revision = latest.revision + 1;
  const doc = envelope(why, latest.pkg, [{ ...fields, kind: latest.kind, itemId, revision }]);
  // Laufende Challenge: unverändertes Startdatum der höchsten bekannten Fassung bleibt zulässig.
  const keep = latest.kind === "challenge" ? latest.startDate : undefined;
  return submit(db, owner, snap, doc, { itemId, revision }, keep);
}

// Wartende Lieferungen (Kennungen), die einen der Bausteine enthalten.
function waitingFor(ids: Set<string>, rows: KnownDelivery[]): string[] {
  return rows.filter((r) => r.state === "waiting" && ((r.delivery as Doc).items as Doc[]).some((i) => ids.has(i.itemId) && i.kind !== "withdrawal"))
    .map((r) => r.deliveryId);
}

const ALREADY = refuse("Rücknahme liegt schon bereit.", "Nichts weiter zu tun; den Stand zeigt delivery_status.");

// Schon zurückgenommen oder zurückgezogen? Eine Rücknahme-Lieferung (waiting, claimed, accepted) für den Baustein oder sein Paket, die
// nicht älter ist als der jüngste Eintrag aus einer Lieferung (die Abschrift zeigt sie vielleicht noch nicht).
function withdrawing(rows: KnownDelivery[], group: Known[]): boolean {
  const pkgId = group.find((e) => e.pkg !== undefined)?.pkg?.packageId;
  const newest = Math.max(-1, ...group.map((e) => e.at ?? -1));
  return rows.some((row, index) => index > newest && ((row.delivery as Doc).items as Doc[]).some((i) =>
    i.kind === "withdrawal" && (i.itemId === group[0]!.id || (pkgId !== undefined && i.packageId === pkgId))));
}

type Target = { ids: Set<string>; live: Known[][]; item: Doc; pkg?: Doc };

// Ziel der Rücknahme: ein Baustein oder ein Paket; die lebenden Gruppen von Einträgen, oder die Ablehnung.
function withdrawTarget(snap: Snapshot, itemId: unknown, pkgName: unknown): Target | string {
  if ((itemId === undefined) === (pkgName === undefined)) return refuse("Genau eins von itemId oder package angeben.", "Einen Baustein über itemId oder ein ganzes Paket über package zurückziehen.");
  if (itemId !== undefined) {
    if (typeof itemId !== "string") return refuse("itemId ist kein Text.", "itemId aus catalog oder show angeben.");
    const entries = ownEntries(snap, itemId);
    if (typeof entries === "string") return entries;
    if (!isLive(entries)) return refuse("Der Baustein ist schon zurückgenommen.", "Nichts weiter zu tun.");
    if (withdrawing(snap.rows, entries)) return ALREADY;
    return { ids: new Set([itemId]), live: [entries], item: { kind: "withdrawal", itemId } };
  }
  const pkg = packageOf(pkgName) as Doc;
  const members = snap.entries.filter((e) => e.pkg?.packageId === pkg.packageId);
  if (members.length === 0) return refuse("Unbekanntes Paket.", "Paketnamen wie bei der Lieferung angeben; Kennungen liefert catalog.");
  const groups = [...new Set(members.map((e) => e.id))].map((id) => snap.entries.filter((e) => e.id === id)).filter(isLive);
  if (groups.length === 0) return refuse("Alle Teile des Pakets sind schon zurückgenommen.", "Nichts weiter zu tun.");
  if (groups.every((g) => withdrawing(snap.rows, g))) return ALREADY;
  return { ids: new Set(groups.map((g) => g[0]!.id)), live: groups, item: { kind: "withdrawal", packageId: pkg.packageId }, pkg };
}

// Wartende Lieferungen werden überholt; nur was schon in der App ist (oder zwischendurch abgeholt wurde), braucht eine Rücknahme-Lieferung.
export async function withdrawItem(pool: pg.Pool, owner: string, args: Doc): Promise<Outcome> {
  return locked(pool, owner, (db) => withdrawLocked(db, owner, args));
}

async function withdrawLocked(db: Db, owner: string, args: Doc): Promise<Outcome> {
  const snap = await snapshot(db, owner);
  const target = withdrawTarget(snap, args.itemId, args.package);
  if (typeof target === "string") return target;
  const doc = envelope(args.why, target.pkg, [target.item]);
  const problem = check(doc, snap);
  if (problem !== undefined) return problem;
  let needed = target.live.some((group) => group.some(inApp));
  const superseded: string[] = [];
  for (const id of waitingFor(target.ids, snap.rows)) {
    if (await supersede(db, owner, id)) superseded.push(id);
    else needed = true;
  }
  if (!needed) return { state: "withdrawn", superseded };
  await putDelivery(db, owner, doc as { deliveryId: string });
  return { deliveryId: doc.deliveryId, state: "waiting", superseded };
}

const textOf = (v: unknown, max: number): v is string => typeof v === "string" && v.trim() !== "" && Array.from(v).length <= max && !v.includes("\u0000");

// Wunsch an Henning: Text 1–1000 Zeichen (nur Leerraum gilt als leer), Kontext optional 1–300.
export async function reportWish(pool: pg.Pool, owner: string, args: Doc): Promise<Outcome> {
  const { text, context } = args;
  if (!textOf(text, 1000)) return refuse("text fehlt oder ist leer, zu lang (über 1000 Zeichen) oder kein Text.", "Den Wunsch in 1 bis 1000 Zeichen formulieren.");
  if (context !== undefined && !textOf(context, 300)) return refuse("context ist leer, zu lang (über 300 Zeichen) oder kein Text.", "context weglassen oder in 1 bis 300 Zeichen fassen.");
  const wishId = randomUUID();
  await pool.query("INSERT INTO wishes (id, account_id, text, context) VALUES ($1, $2, $3, $4)", [wishId, owner, text, context ?? null]);
  return { wishId };
}
