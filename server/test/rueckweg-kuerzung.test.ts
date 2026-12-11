// #267 D3 Vermerk bei Kürzung (`shortened`) und Rückblick (Dienst und Vertrag): TDD RED.
// Spec: DOCS/specs/features/feature-267-rueckmeldung-gewohnheiten.md (Vermerk bei Kürzung, Rückblick, AC-19), Schnittstelle: DOCS/context/feat-267-schnittstelle-d3.md
// Reine Funktionen (checkTranscript, historyDoc) und die Werkzeugliste des MCP-Servers; kein Postgres nötig.
import { test } from "node:test";
import assert from "node:assert/strict";
import { existsSync, readdirSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { historyDoc } from "../src/history.ts";
import { checkTranscript } from "../src/transcripts.ts";
import { connect } from "./mcp-client.ts";

type Doc = Record<string, any>;
const root = join(import.meta.dirname, "..", "..");
const V2_DIR = join(root, "Contracts", "transcript", "v2");
const STREAKS = { meditation: { current: 0, longest: 0 }, workout: { current: 0, longest: 0 } };

function example(kind: "valid" | "invalid", name: string): Doc {
  const file = join(V2_DIR, kind, `${name}.json`);
  assert.ok(existsSync(file), `Beispiel fehlt: Contracts/transcript/v2/${kind}/${name}.json`);
  return JSON.parse(readFileSync(file, "utf8"));
}
const base = (extra: Doc = {}): Doc => ({ version: 2, generatedAt: "2026-11-13T10:00:00Z", exercises: [], programs: [], breaths: [], deliveries: [], history: { sessions: [], streaks: STREAKS }, ...extra });
const tracker = (progress?: Doc): Doc => ({
  id: "claude.abendspaziergang-a1s3p5", name: "Abendspaziergang", symbol: "🚶", type: "good", mode: "yesNo", origin: "claude", revision: 1, state: "active",
  deliveredAt: "2026-11-01T18:00:00Z", ...(progress === undefined ? {} : { progress }),
});
const history = (doc: Doc): Doc => {
  const result = historyDoc(doc as any, {});
  assert.equal(typeof result, "object", `historyDoc lehnt ab: ${String(result)}`);
  return result as Doc;
};
function leaves(value: unknown, out: string[] = []): string[] {
  if (typeof value === "string") out.push(value);
  else if (value !== null && typeof value === "object") for (const v of Object.values(value)) leaves(v, out);
  return out;
}

// 1. Je Regel mindestens ein gültiges und ein ungültiges Beispiel

const GUELTIG = [
  "shortened-tracks-from", "shortened-from-utc-plus-one", "shortened-day-before-from", "shortened-from-and-challenges",
  "shortened-omitted-tracker-days", "shortened-omitted-tracker-days-builtin-only", "shortened-omitted-trackers", "shortened-omitted-challenges",
  "shortened-omitted-trackers-and-challenges", "shortened-omitted-tracker-days-and-challenges",
];

// Je ungültigem Beispiel: der Pfad, mit dem der Grund beginnen muss, und die kleinste Reparatur, nach der dieselbe Abschrift gültig ist.
type Fall = { pfad: string | undefined; repair: (t: Doc) => void };
const UNGUELTIG: Record<string, Fall> = {
  "shortened-empty-object": { pfad: "/shortened", repair: (t) => { t.shortened = { omitted: ["challenges"] }; } },
  "shortened-unknown-field": { pfad: "/shortened", repair: (t) => { delete t.shortened.reason; } },
  "shortened-omitted-unknown-name": { pfad: "/shortened/omitted", repair: (t) => { t.shortened.omitted = ["challenges"]; } },
  "shortened-omitted-duplicate": { pfad: "/shortened/omitted", repair: (t) => { t.shortened.omitted = ["challenges"]; } },
  "shortened-omitted-empty-list": { pfad: "/shortened/omitted", repair: (t) => { delete t.shortened.omitted; } },
  "shortened-omitted-not-a-list": { pfad: "/shortened/omitted", repair: (t) => { t.shortened.omitted = ["trackers"]; } },
  "shortened-from-without-trackers": { pfad: "/shortened/trackersFrom", repair: (t) => { t.shortened = { omitted: ["trackers"] }; } },
  "shortened-from-not-a-date": { pfad: "/shortened/trackersFrom", repair: (t) => { t.shortened.trackersFrom = "2026-11-07"; } },
  "shortened-from-wrong-format": { pfad: "/shortened/trackersFrom", repair: (t) => { t.shortened.trackersFrom = "2026-11-07"; } },
  "shortened-from-after-utc-plus-one": { pfad: "/shortened/trackersFrom", repair: (t) => { t.shortened.trackersFrom = "2026-11-14"; } },
  "shortened-omit-trackers-with-list": { pfad: "/shortened", repair: (t) => { delete t.trackers; } },
  "shortened-omit-trackers-with-tracker-days": { pfad: "/shortened", repair: (t) => { t.shortened.omitted = ["trackers"]; } },
  "shortened-omit-trackers-with-from": { pfad: "/shortened", repair: (t) => { delete t.shortened.trackersFrom; } },
  "shortened-tracker-days-without-trackers": { pfad: "/shortened", repair: (t) => { t.shortened.omitted = ["trackers"]; } },
  "shortened-tracker-days-with-from": { pfad: "/shortened", repair: (t) => { delete t.shortened.trackersFrom; } },
  "shortened-tracker-days-with-days": { pfad: "/shortened", repair: (t) => { for (const x of t.trackers) delete x.progress; } },
  "shortened-omit-challenges-with-list": { pfad: "/shortened", repair: (t) => { delete t.challenges; } },
  "shortened-in-version-1": { pfad: undefined, repair: (t) => { delete t.shortened; } },
};

test("Beispiele: keine Datei shortened-*.json ohne Eintrag in diesem Test, keine ohne Datei", () => {
  for (const kind of ["valid", "invalid"] as const) {
    const dir = join(V2_DIR, kind);
    const onDisk = readdirSync(dir).filter((f) => f.startsWith("shortened-") && f.endsWith(".json")).map((f) => f.replace(/\.json$/, "")).sort();
    const expected = (kind === "valid" ? GUELTIG : Object.keys(UNGUELTIG)).slice().sort();
    assert.deepEqual(onDisk, expected, `${kind}: Beispiele und Testliste stimmen nicht überein`);
  }
});

for (const name of GUELTIG) {
  test(`Vermerk gültig: ${name} wird angenommen, und der Vermerk ist die Ursache (ohne ihn derselbe Befund)`, () => {
    const ex = example("valid", name);
    assert.equal(ex.expected.accepted, true);
    assert.ok(ex.transcript.shortened !== undefined, `${name}: Beispiel trägt keinen Vermerk`);
    assert.equal(checkTranscript(ex.transcript), undefined);
  });
}

for (const [name, fall] of Object.entries(UNGUELTIG)) {
  test(`Vermerk ungültig: ${name} wird mit dem Pfad der Regel und ohne Inhalt abgelehnt`, () => {
    const ex = example("invalid", name);
    assert.equal(ex.expected.accepted, false);
    assert.equal(ex.expected.rejectPath, fall.pfad, `${name}: rejectPath im Beispiel`);
    const reason = checkTranscript(ex.transcript);
    assert.equal(typeof reason, "string", `${name} muss abgelehnt werden`);
    if (fall.pfad !== undefined) {
      // Heute lautet der Grund „Wurzel: …“ (unbekanntes Feld an der Wurzel): das genügt nicht, der Pfad muss in den Vermerk zeigen.
      assert.ok((reason as string).startsWith(fall.pfad), `${name}: Grund beginnt nicht mit ${fall.pfad}: ${reason}`);
    }
    for (const text of leaves(ex.transcript).filter((t) => t.length >= 6 && /[ \d]/.test(t))) assert.ok(!(reason as string).includes(text), `${name}: Grund nennt Inhalt „${text}“`);
  });

  test(`Vermerk ungültig: ${name} fällt durch genau diese Regel (nach der kleinsten Reparatur gültig, ohne Vermerk gültig)`, () => {
    const ex = example("invalid", name);
    const without = structuredClone(ex.transcript);
    delete without.shortened;
    assert.equal(checkTranscript(without), undefined, `${name}: ohne Vermerk muss die Abschrift gültig sein`);
    if (ex.transcript.version !== 2) return; // Fassung 1: der Vermerk selbst ist der Fehler
    const repaired = structuredClone(ex.transcript);
    fall.repair(repaired);
    assert.equal(checkTranscript(repaired), undefined, `${name}: nach der Reparatur der einen Regel muss die Abschrift gültig sein`);
  });
}

test("Fassung 1 mit shortened ist ungültig, dieselbe Abschrift ohne shortened gültig", () => {
  const ex = example("invalid", "shortened-in-version-1");
  assert.equal(ex.transcript.version, 1);
  assert.equal(typeof checkTranscript(ex.transcript), "string");
});

// Gegenprobe (AC-9): der Pfadvergleich schlägt bei einem falschen Pfad nachweislich fehl; die Beispiele ohne rejectPath-Treffer wären sonst unbemerkt grün.
test("Gegenprobe: ein falscher Pfad besteht den Vergleich nicht, ein Vermerk-Pfad nur für Vermerk-Fehler", () => {
  const reason = checkTranscript(example("invalid", "shortened-from-after-utc-plus-one").transcript);
  assert.equal(typeof reason, "string");
  assert.throws(() => assert.ok((reason as string).startsWith("/trackers")), assert.AssertionError);
  assert.throws(() => assert.ok((reason as string).startsWith("Wurzel")), assert.AssertionError);
  assert.ok((reason as string).startsWith("/shortened/trackersFrom"), String(reason));
});

test("Gegenprobe Annahme: ein gültiger Vermerk wird bei verfälschtem Datum abgelehnt", () => {
  const ex = example("valid", "shortened-tracks-from");
  assert.equal(checkTranscript(ex.transcript), undefined);
  const falsch = structuredClone(ex.transcript);
  falsch.shortened.trackersFrom = "2026-11-31";
  assert.equal(typeof checkTranscript(falsch), "string");
});

// 2. Rückblick: shortened unverändert, fehlendes days, Werkzeugbeschreibung

test("Rückblick: shortened steht unverändert im Rückblick (Tag und Namen)", () => {
  const doc = base({ trackers: [tracker({ days: [{ date: "2026-11-13", fulfilled: true }] })], shortened: { trackersFrom: "2026-11-07", omitted: ["challenges"] } });
  assert.equal(checkTranscript(doc), undefined, "Testaufbau muss gültig sein");
  assert.deepEqual(history(doc).shortened, { trackersFrom: "2026-11-07", omitted: ["challenges"] });
  assert.deepEqual(history(base({ shortened: { omitted: ["trackers", "challenges"] } })).shortened, { omitted: ["trackers", "challenges"] });
  assert.deepEqual(history(base({ trackers: [tracker()], shortened: { omitted: ["trackerDays"] } })).shortened, { omitted: ["trackerDays"] });
});

test("Rückblick: ohne Vermerk in der Abschrift fehlt der Schlüssel shortened (kein null, kein leeres Objekt)", () => {
  const result = history(base({ trackers: [tracker({ days: [] })] }));
  assert.equal("shortened" in result, false);
});

test("Rückblick: Gegenprobe, ein anderer Vermerk als der gesendete ist nicht derselbe", () => {
  const doc = base({ shortened: { omitted: ["challenges"] } });
  assert.deepEqual(history(doc).shortened, { omitted: ["challenges"] });
  assert.throws(() => assert.deepEqual(history(doc).shortened, { omitted: ["trackers"] }), assert.AssertionError);
  assert.throws(() => assert.deepEqual(history(doc).shortened, undefined), assert.AssertionError);
});

test("Rückblick: Gewohnheit ohne progress hat keinen Schlüssel days; mit days: [] steht die leere Liste", () => {
  const doc = base({ trackers: [tracker(), { ...tracker({ days: [] }), id: "claude.zweite-z1w3e5", name: "Zweite" }], shortened: { omitted: ["trackerDays"] } });
  // trackerDays schließt Tage aus, progress mit leerer Liste trägt keine Tage: gültig
  assert.equal(checkTranscript(doc), undefined, "Testaufbau muss gültig sein");
  const rows = history(doc).trackers as Doc[];
  assert.equal("days" in rows[0], false, "ohne progress darf days nicht als leere Liste auftauchen");
  assert.deepEqual(rows[0], { id: "claude.abendspaziergang-a1s3p5", name: "Abendspaziergang", mode: "yesNo" });
  assert.deepEqual(rows[1].days, [], "mit progress.days: [] heißt es: nichts getan");
  assert.deepEqual(rows[1], { id: "claude.zweite-z1w3e5", name: "Zweite", mode: "yesNo", days: [] });
  // Gegenprobe: eine leere Liste wäre falsch
  assert.throws(() => assert.deepEqual(rows[0], { ...rows[0], days: [] }), assert.AssertionError);
});

test("Werkzeug history: die Beschreibung nennt shortened, trackersFrom, omitted und sagt, dass Fehlendes unbekannt ist, nicht unerledigt", async (t) => {
  const client = await connect(t, null as never);
  const tool = (await client.listTools()).tools.find((x) => x.name === "history");
  assert.ok(tool, "history fehlt");
  const text = String(tool.description ?? "");
  for (const word of ["shortened", "trackersFrom", "omitted"]) assert.ok(text.includes(word), `Beschreibung nennt ${word} nicht`);
  assert.ok(/unbekannt/i.test(text), "Beschreibung sagt nicht, dass Tage davor unbekannt sind");
  assert.ok(/nicht unerledigt|unerledigt/i.test(text), "Beschreibung grenzt unbekannt nicht gegen unerledigt ab");
  assert.ok(text.includes("days"), "Beschreibung sagt nicht, was ein fehlendes days bedeutet");
  // Gegenprobe: ein Wort, das nicht dort steht, besteht den Vergleich nicht
  assert.throws(() => assert.ok(text.includes("shortenedXYZ-nie-vorhanden")), assert.AssertionError);
});
