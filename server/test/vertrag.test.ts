// S0 Vertrag der Beschreibungen (Issue #215): TDD RED. Spec: DOCS/specs/features/feature-215-vertrag-lieferformat.md
// Abschnitt „Test server/test/vertrag.test.ts“ (Testfälle 1 bis 13). Muster: mcp-challenge.test.ts (MCP-Client gegen echtes Postgres).
// Fehlende Vertragsdateien führen zu klaren Fehlschlägen, nie zu stillem Grün mit null Fällen.
import { after, test } from "node:test";
import { randomUUID } from "node:crypto";
import assert from "node:assert/strict";
import { existsSync, readdirSync, readFileSync } from "node:fs";
import { join } from "node:path";
import type pg from "pg";
import { migrate } from "../src/migrate.ts";
import { validateDelivery } from "../../Contracts/validator/src/index.ts";
import { freshPool } from "./db.ts";
import { call, connect, type Doc, type T } from "./mcp-client.ts";
import { pairExerciseContext, reminderItem, withStock } from "./s10-stock.ts";

const root = join(import.meta.dirname, "..", "..");
const migrations = join(import.meta.dirname, "..", "migrations");
const VERTRAG_DIR = join(root, "Contracts", "deliveries", "vertrag");
const VALID_DIR = join(root, "Contracts", "deliveries", "valid");
const INVALID_DIR = join(root, "Contracts", "deliveries", "invalid");
const FELDER_PATH = join(root, "DOCS", "vertrag", "felder.json");
const DOC_PATH = join(root, "DOCS", "vertrag", "lieferformat.md");
const DAY = 24 * 3_600_000;
const NOW = Date.now();
// UTC-Kalendertag „heute plus N Tage“ (wie day(offset) in mcp-challenge.test.ts)
const day = (offset: number) => new Date(NOW + offset * DAY).toISOString().slice(0, 10);

const KEYS = ["description", "formatVersion", "step", "area", "tool", "deliverableToday", "newFields", "input"];
// Seit S9 (#177) darf eine Paar-Datei zusätzlich die Lieferung selbst und ihre Spielarten tragen (Spec „Kette“).
const PAIR_KEYS = ["delivery", "variants", "update", "withdraw"];
const AREAS = ["meditation", "workout", "habits"];
const TOOLS = ["program_create", "breath_create", "challenge_create", "tracker_create", "reminder_create", "exercise_define"];
const STEP = /^S([1-9]|1[01])$/;
// S10b (#238): Nachholschritt von S10; Beispiele s10b-<name>.json und die Angabe-Paare reminder-wirkung-<name>.json.
// S10c (#243): Leiter nach "erledigt"; Beispiele s10c-<name>.json (Paare).
const EXAMPLE_STEP = /^S([1-9]|1[01]|10[bc])$/;
const PLACEHOLDER = /^\+[0-9]{1,2}$/;
// Pflichtfelder der heutigen Form, die eine neue Form ersetzt (Spec „Beispieldatei: genaue Form“)
const REPLACED_REQUIRED = new Set(["rounds", "steps", "inhaleSeconds", "holdInSeconds", "exhaleSeconds", "holdOutSeconds", "mode"]);
// Meldungsarten, die eine Ablehnung nicht enthalten darf (Typ, Länge, Zeichen, Bezug und übrige Prüferfehler, Contracts/validator/src/messages.ts)
const OTHER_ERRORS: RegExp[] = [
  /falschen Typ/, /länger als/, /\bleer\b/, /Bezug/, /unzulässige Zeichen/, /kein gültiges/, /kein gültiger/, /keine gültige/,
  /erlaubten Bereich/, /Kennungs-Muster/, /nicht erlaubten Wert/, /ist unbekannt/, /weder eingebaut/, /zeigt auf/,
  /Vergangenheit/, /Gesamtdauer/, /mehr als 30 Tage/, /schon vor\./, /namens/,
];

type Example = { file: string; data?: Doc; error?: string };

function loadExamples(): Example[] {
  if (!existsSync(VERTRAG_DIR)) return [];
  return readdirSync(VERTRAG_DIR)
    .filter((f) => f.endsWith(".json"))
    .sort()
    .map((file) => {
      try {
        return { file, data: JSON.parse(readFileSync(join(VERTRAG_DIR, file), "utf8")) as Doc };
      } catch (err) {
        return { file, error: String(err) };
      }
    });
}

const EXAMPLES = loadExamples();
const parsed = (): { file: string; data: Doc }[] => {
  assert.ok(existsSync(VERTRAG_DIR), `Ordner fehlt: Contracts/deliveries/vertrag/`);
  assert.ok(EXAMPLES.length > 0, "keine Beispieldatei unter Contracts/deliveries/vertrag/");
  for (const ex of EXAMPLES) assert.equal(ex.error, undefined, `${ex.file}: kein gültiges JSON (${ex.error})`);
  return EXAMPLES.map((ex) => ({ file: ex.file, data: ex.data as Doc }));
};

function readFelder(): Doc {
  assert.ok(existsSync(FELDER_PATH), "Datei fehlt: DOCS/vertrag/felder.json");
  return JSON.parse(readFileSync(FELDER_PATH, "utf8"));
}
function readDoc(): string {
  assert.ok(existsSync(DOC_PATH), "Datei fehlt: DOCS/vertrag/lieferformat.md");
  return readFileSync(DOC_PATH, "utf8");
}
const felderNames = (felder: Doc): Set<string> => new Set((felder.fields as Doc[]).map((f) => f.name as string));
const newNames = (felder: Doc): Set<string> =>
  new Set((felder.fields as Doc[]).filter((f) => f.status === "neu").map((f) => f.name as string));

// Alle Schlüssel eines Werts, rekursiv durch Objekte und Listen
function allKeys(value: unknown, out: Set<string> = new Set()): Set<string> {
  if (Array.isArray(value)) for (const v of value) allKeys(v, out);
  else if (value !== null && typeof value === "object") {
    for (const [k, v] of Object.entries(value)) { out.add(k); allKeys(v, out); }
  }
  return out;
}

// Ersetzt jeden Platzhalter "+N" unter dem Schlüssel startDate (rekursiv) durch day(N); ein anderer Wert ist ein Fehler.
function withStartDates(value: unknown, file: string): any {
  if (Array.isArray(value)) return value.map((v) => withStartDates(v, file));
  if (value === null || typeof value !== "object") return value;
  const out: Doc = {};
  for (const [k, v] of Object.entries(value)) {
    if (k === "startDate") {
      assert.ok(typeof v === "string" && PLACEHOLDER.test(v), `${file}: startDate ist kein Platzhalter „+N“ (ist ${JSON.stringify(v)})`);
      const n = Number(v.slice(1));
      assert.ok(n >= 0 && n <= 30, `${file}: startDate „${v}“ liegt nicht zwischen +0 und +30`);
      out[k] = day(n);
    } else out[k] = withStartDates(v, file);
  }
  return out;
}

// Prüft eine Beispieldatei gegen die Form laut Spec; Rückgabe: Liste der Abweichungen
function formProblems(file: string, d: Doc): string[] {
  const p: string[] = [];
  const keys = Object.keys(d).sort();
  const base = keys.filter((k) => !PAIR_KEYS.includes(k));
  if (JSON.stringify(base) !== JSON.stringify([...KEYS].sort())) p.push(`${file}: Schlüssel ${keys.join(",")} statt genau ${KEYS.join(",")} (dazu nur ${PAIR_KEYS.join(", ")})`);
  if (typeof d.description !== "string" || d.description.trim() === "") p.push(`${file}: description ist kein Text`);
  if (d.formatVersion !== 2) p.push(`${file}: formatVersion ist nicht die Zahl 2`);
  if (typeof d.step !== "string" || !EXAMPLE_STEP.test(d.step)) p.push(`${file}: step ist nicht S1 bis S11 (oder S10b, S10c)`);
  if (!AREAS.includes(d.area)) p.push(`${file}: area ist nicht meditation, workout oder habits`);
  if (!TOOLS.includes(d.tool)) p.push(`${file}: tool ist kein Lieferwerkzeug`);
  if (typeof d.deliverableToday !== "boolean") p.push(`${file}: deliverableToday ist kein Wahrheitswert`);
  if (!Array.isArray(d.newFields) || !d.newFields.every((n: unknown) => typeof n === "string")) p.push(`${file}: newFields ist keine Liste von Namen`);
  const input = d.input;
  if (input === null || typeof input !== "object" || Array.isArray(input)) p.push(`${file}: input ist kein Objekt`);
  else {
    for (const k of ["kind", "revision", "itemId"]) if (k in input) p.push(`${file}: input hat „${k}“ auf oberster Ebene`);
    if (typeof input.why !== "string" || input.why.length < 1 || input.why.length > 300) p.push(`${file}: input.why fehlt oder ist nicht 1 bis 300 Zeichen`);
  }
  const m = /^(zusatz-)?s([0-9]+[bc]?)-[^/]+\.json$/.exec(file);
  if (/^reminder-wirkung-[^/]+\.json$/.test(file)) {
    // S10b (#238): Angabe-Paare tragen den Namen ihrer valid/-Kopie, nur als Paar mit delivery
    if (d.step !== "S10b") p.push(`${file}: Angabe-Paar mit step ${d.step} statt S10b`);
    if (!("delivery" in d)) p.push(`${file}: Angabe-Paar ohne delivery`);
  } else if (!m) p.push(`${file}: Dateiname ist weder s<N>-<name>.json noch zusatz-s<N>-<name>.json`);
  else if (d.step !== `S${m[2]}`) p.push(`${file}: step ${d.step} passt nicht zum Dateinamen (S${m[2]})`);
  return p;
}

// Ein Schema und eine Migration je Datei: migrate() hält die clusterweite Sperre MIGRATE_LOCK_ID, die
// migrate.test.ts (lockIsFree) parallel frei sehen muss. Die Fälle trennt je ein eigenes Konto: Abschrift,
// Lieferungen und Erinnerungsgrenze gelten je Konto (snapshot und locked in src/write-tools.ts).
const cleanups: (() => Promise<void>)[] = [];
let shared: Promise<pg.Pool> | undefined;
function migrated(): Promise<pg.Pool> {
  shared ??= (async () => {
    const pool = await freshPool({ after: (fn) => { cleanups.push(fn); } });
    await migrate(pool, migrations);
    return pool;
  })();
  return shared;
}
after(async () => { for (const fn of cleanups.reverse()) await fn(); });
// stock: Lieferung eines S10-Paars; ihr Inhalt (Meditation, Programm, Karte) liegt dann als App-Bestand vor.
async function deliver(t: T, tool: string, input: Doc, stock?: Doc): Promise<{ text: string; isError: boolean }> {
  const pool = await migrated();
  const account = `vertrag-${randomUUID()}`;
  if (stock !== undefined) await withStock(pool, account, stock);
  return call(await connect(t, pool, account), tool, input);
}

// 0. Mindestzahl (macht einen fehlenden Ordner sichtbar)

test("Beispieldateien: Contracts/deliveries/vertrag/ enthält mindestens neun Dateien", () => {
  assert.ok(existsSync(VERTRAG_DIR), "Ordner fehlt: Contracts/deliveries/vertrag/");
  assert.ok(EXAMPLES.length >= 9, `nur ${EXAMPLES.length} Beispieldateien, erwartet mindestens neun`);
});

// 1. Form

test("Beispieldateien: genau die acht Schlüssel (Paare zusätzlich delivery), Werte und Formen laut Spec", () => {
  const problems = parsed().flatMap((ex) => formProblems(ex.file, ex.data));
  assert.deepEqual(problems, []);
});

// 1b. Paar-Dateien (S9, #177): jede Datei mit delivery trägt eine Lieferung, die der Prüfer ohne Fehler annimmt

test("Paar-Dateien: delivery, variants[].delivery, update.delivery und withdraw.delivery bestehen validateDelivery", () => {
  const withDelivery = parsed().filter((ex) => "delivery" in ex.data);
  assert.ok(withDelivery.length >= 3, `nur ${withDelivery.length} Dateien mit delivery, erwartet mindestens die drei von S9`);
  for (const ex of withDelivery) {
    const all: [string, unknown][] = [["delivery", ex.data.delivery]];
    for (const v of (ex.data.variants ?? []) as Doc[]) all.push([`variants[${v.name}]`, v.delivery]);
    if (ex.data.update) all.push(["update", (ex.data.update as Doc).delivery]);
    if (ex.data.withdraw) all.push(["withdraw", (ex.data.withdraw as Doc).delivery]);
    // S10b (#238): update baut auf der delivery auf; ihr Inhalt ist dann Bestand (Prüfkontext wie im Dienst)
    const ids = (kind: string) => ((ex.data.delivery.items ?? []) as Doc[]).filter((i) => i.kind === kind).map((i) => i.itemId as string);
    const after = { knownBreaths: ids("breath"), knownPrograms: ids("program"), knownTrackers: ids("tracker"), knownCards: ids("tracker") };
    // #234: zeigt ein Schritt auf eine Übung der Übungs-Paare, gilt sie als bekannt; sonst wie bisher ohne Kontext (undefined).
    const context = (name: string, d: Doc) => {
      const ex2 = pairExerciseContext(d);
      return name === "update" ? ({ ...after, ...(ex2 ?? {}) } as any) : ex2;
    };
    for (const [name, d] of all) assert.deepEqual(validateDelivery(d, context(name, d as Doc)).errors, [], `${ex.file}: ${name}`);
  }
});

test("Paar-Dateien: S9 hat drei Paare (Kraft, Wochenrückblick, Dehnen), Kraft mit Varianten, update und withdraw", () => {
  const files = parsed().map((ex) => ex.file);
  for (const f of ["s9-kraft-dreimal-die-woche.json", "zusatz-s9-wochenrueckblick-sonntag.json", "zusatz-s9-dehnen-zweimal-die-woche.json"]) {
    assert.ok(files.includes(f), `Datei fehlt: ${f}`);
    assert.ok("delivery" in (parsed().find((e) => e.file === f) as { data: Doc }).data, `${f}: kein delivery`);
  }
  const k = (parsed().find((e) => e.file === "s9-kraft-dreimal-die-woche.json") as { data: Doc }).data;
  assert.deepEqual((k.variants as Doc[]).map((v) => v.name), ["quelle-meditation", "minuten-20", "quelle-tracker"]);
  assert.ok(k.update && k.withdraw, "Kraft: update oder withdraw fehlt");
});

// 2. Lieferproben

// S10 (#178): mehrere Dateien eines Schritts nur als Paare mit delivery (Spec feature-178 „Beispielinhalte“).
test("Lieferproben: S1 bis S11 je genau einmal, mehrere Dateien eines Schritts nur als Paare mit delivery", () => {
  const files = parsed().map((ex) => ex.file);
  for (let n = 1; n <= 11; n++) {
    const hits = files.filter((f) => f.startsWith(`s${n}-`));
    const pairs = hits.filter((f) => "delivery" in ((EXAMPLES.find((e) => e.file === f) as Example).data ?? {}));
    if (hits.length !== 1) assert.ok(hits.length > 1 && pairs.length === hits.length, `Lieferprobe S${n}: ${hits.length} Dateien s${n}-*.json (erwartet genau eine, oder nur Paare mit delivery)`);
    for (const f of hits) assert.equal((EXAMPLES.find((e) => e.file === f) as Example).data?.step, `S${n}`, `${f}: step ist nicht S${n}`);
  }
});

// 3. Bereiche

test("Bereiche: je Bereich mindestens drei Beispiele", () => {
  const examples = parsed();
  for (const area of AREAS) {
    const n = examples.filter((ex) => ex.data.area === area).length;
    assert.ok(n >= 3, `Bereich ${area}: nur ${n} Beispiele (erwartet mindestens drei)`);
  }
});

// 4. und 5. je Beispieldatei: Annahme oder Ablehnung, wie deliverableToday sagt

for (const ex of EXAMPLES) {
  const d = ex.data;
  if (d?.deliverableToday === true) {
    test(`Annahme: ${ex.file} wird angenommen (deliverableToday true)`, async (t) => {
      const { text, isError } = await deliver(t, d.tool, withStartDates(d.input, ex.file), d.delivery);
      assert.equal(isError, false, `${ex.file} abgelehnt: ${text}`);
      assert.equal(JSON.parse(text).state, "waiting", text);
    });
  } else if (d?.deliverableToday === false) {
    test(`Ablehnung: ${ex.file} wird abgelehnt und nennt jedes neue Feld als nicht vorgesehen (deliverableToday false)`, async (t) => {
      const { text, isError } = await deliver(t, d.tool, withStartDates(d.input, ex.file));
      assert.equal(isError, true, `${ex.file} wurde angenommen: ${text}`);
      assert.ok(Array.isArray(d.newFields) && d.newFields.length > 0, `${ex.file}: deliverableToday false ohne newFields`);
      for (const name of d.newFields as string[]) {
        assert.ok(text.includes(`Feld „${name}“ ist im Format nicht vorgesehen`), `${ex.file}: „${name}“ nicht als nicht vorgesehen gemeldet: ${text}`);
      }
    });
  }
}

// 5b. S5 (#212): Körperreise am Abend ist lieferbar und hat ihr Beispiel in valid/ mit demselben Inhalt

test("S5: s5-koerperreise-am-abend.json ist lieferbar (deliverableToday true) und wird angenommen", async (t) => {
  const ex = parsed().find((e) => e.file === "s5-koerperreise-am-abend.json");
  assert.ok(ex, "Lieferprobe s5-koerperreise-am-abend.json fehlt");
  assert.equal(ex.data.deliverableToday, true, "Körperreise gilt seit S5 als lieferbar");
  const { text, isError } = await deliver(t, ex.data.tool, withStartDates(ex.data.input, ex.file));
  assert.equal(isError, false, `Körperreise abgelehnt: ${text}`);
  assert.equal(JSON.parse(text).state, "waiting", text);
});

test("S5: valid/breath-koerperreise-am-abend.json gleicht dem input der Lieferprobe und besteht den Prüfer", () => {
  const probe = parsed().find((e) => e.file === "s5-koerperreise-am-abend.json");
  assert.ok(probe, "Lieferprobe s5-koerperreise-am-abend.json fehlt");
  const file = join(VALID_DIR, "breath-koerperreise-am-abend.json");
  assert.ok(existsSync(file), "Beispiel fehlt: Contracts/deliveries/valid/breath-koerperreise-am-abend.json");
  const ex = JSON.parse(readFileSync(file, "utf8"));
  const { why, ...fields } = probe.data.input;
  const { kind, itemId, revision, ...item } = ex.delivery.items[0] as Doc;
  assert.equal(kind, "breath");
  assert.deepEqual(item, fields);
  assert.equal(ex.delivery.why, why);
  assert.equal(ex.delivery.format, "hhhaven.delivery/2");
  assert.deepEqual(validateDelivery(ex.delivery, ex.context).errors, []);
});

// 6. Ablehnung nur aus bekannten Gründen

test("Ablehnung: nur bekannte neue Felder und ersetzte Pflichtfelder", async (t) => {
  const felder = readFelder();
  const neu = newNames(felder);
  const rejected = parsed().filter((ex) => ex.data.deliverableToday === false);
  if (rejected.length === 0) {
    t.skip("alle Beispieldateien sind lieferbar (deliverableToday true); nichts abzulehnen, Endzustand des Vertrags");
    return;
  }
  for (const ex of rejected) {
    const { text, isError } = await deliver(t, ex.data.tool, withStartDates(ex.data.input, ex.file));
    assert.equal(isError, true, `${ex.file} wurde angenommen: ${text}`);
    for (const m of text.matchAll(/Feld „([^“]+)“ ist im Format nicht vorgesehen/g)) {
      const name = m[1] as string;
      assert.ok((ex.data.newFields as string[]).includes(name) || neu.has(name), `${ex.file}: „${name}“ nicht vorgesehen, steht aber weder in newFields noch als neu in felder.json`);
    }
    for (const m of text.matchAll(/Feld „([^“]+)“ fehlt, ist aber Pflicht/g)) {
      assert.ok(REPLACED_REQUIRED.has(m[1] as string), `${ex.file}: Pflichtfeld „${m[1]}“ fehlt, wird aber von keiner neuen Form ersetzt`);
    }
    for (const re of OTHER_ERRORS) assert.doesNotMatch(text, re, `${ex.file}: andere Fehlerart (${re}) in: ${text}`);
  }
});

// 7. Feldnamen

test("Feldnamen: jeder Schlüssel jedes input steht in felder.json", () => {
  const names = felderNames(readFelder());
  const missing = parsed().flatMap((ex) => [...allKeys(ex.data.input)].filter((k) => !names.has(k)).map((k) => `${ex.file}: ${k}`));
  assert.deepEqual(missing, []);
});

// 8. Rückbezug ins Dokument

test("Rückbezug: jeder Eintrag aus felder.json steht als Backtick-Wort in lieferformat.md", () => {
  const doc = readDoc();
  const felder = readFelder();
  assert.ok(Array.isArray(felder.fields) && felder.fields.length > 0, "felder.json ohne Einträge");
  const missing = (felder.fields as Doc[]).map((f) => f.name as string).filter((n) => !doc.includes(`\`${n}\``));
  assert.deepEqual(missing, []);
});

// 9. felder.json

test("felder.json: Form, eindeutige Namen, gültige area, step und status", () => {
  const felder = readFelder();
  assert.deepEqual(Object.keys(felder).sort(), ["fields", "formatVersion"]);
  assert.equal(felder.formatVersion, 2);
  assert.ok(Array.isArray(felder.fields) && felder.fields.length > 0, "fields ist keine nicht-leere Liste");
  const seen = new Set<string>();
  for (const f of felder.fields as Doc[]) {
    assert.deepEqual(Object.keys(f).sort(), ["area", "name", "status", "step"], JSON.stringify(f));
    assert.ok(typeof f.name === "string" && f.name.length > 0, JSON.stringify(f));
    assert.ok(!seen.has(f.name), `Name doppelt: ${f.name}`);
    seen.add(f.name);
    assert.ok(["common", "meditation", "workout", "habits"].includes(f.area), `${f.name}: area ${f.area}`);
    assert.ok(["bestand", "neu"].includes(f.status), `${f.name}: status ${f.status}`);
    if (f.status === "bestand") assert.equal(f.step, null, `${f.name}: bestand mit step ${f.step}`);
    else assert.ok(typeof f.step === "string" && STEP.test(f.step), `${f.name}: neu ohne step S1 bis S11`);
  }
});

test("newFields: jeder Name steht in felder.json", () => {
  const names = felderNames(readFelder());
  const missing = parsed().flatMap((ex) => ((ex.data.newFields ?? []) as string[]).filter((n) => !names.has(n)).map((n) => `${ex.file}: ${n}`));
  assert.deepEqual(missing, []);
});

// 10. Startdatum

test("Startdatum: Platzhalter +N wird ersetzt, ein echtes Datum ist ein Fehler", () => {
  // Die Ersetzung selbst
  assert.deepEqual(withStartDates({ startDate: "+1", stages: [{ days: 7 }] }, "probe"), { startDate: day(1), stages: [{ days: 7 }] });
  assert.deepEqual(withStartDates({ startDate: "+0" }, "probe"), { startDate: day(0) });
  assert.throws(() => withStartDates({ startDate: "2026-12-06" }, "probe"));
  assert.throws(() => withStartDates({ startDate: "+31" }, "probe"));
  // Jede Beispieldatei mit startDate trägt nur Platzhalter
  const withStart = parsed().filter((ex) => allKeys(ex.data.input).has("startDate"));
  assert.ok(withStart.length > 0, "keine Beispieldatei mit startDate (erwartet S3, S7, S8)");
  for (const ex of withStart) {
    const replaced = withStartDates(ex.data.input, ex.file);
    assert.ok(!JSON.stringify(replaced).includes('"+'), `${ex.file}: Platzhalter nicht ersetzt`);
    assert.match(replaced.startDate, /^\d{4}-\d{2}-\d{2}$/, ex.file);
  }
});

// 11. Ort

test("Ort: keine Beispieldatei liegt in valid/ oder invalid/", () => {
  const files = parsed().map((ex) => ex.file);
  for (const dir of [VALID_DIR, INVALID_DIR]) {
    const there = readdirSync(dir).filter((f) => f.endsWith(".json"));
    // S10b (#238): ein Angabe-Paar darf wie seine valid/-Kopie heißen, wenn deren delivery gleich ist
    const same = files.filter((f) => there.includes(f)).filter((f) => {
      const pair = (EXAMPLES.find((e) => e.file === f) as Example).data as Doc;
      const copy = JSON.parse(readFileSync(join(dir, f), "utf8"));
      return !(dir === VALID_DIR && f.startsWith("reminder-wirkung-") && JSON.stringify(copy.delivery) === JSON.stringify(pair.delivery));
    });
    assert.deepEqual(same, [], `gleiche Dateinamen in ${dir}`);
    for (const f of there) {
      const d = JSON.parse(readFileSync(join(dir, f), "utf8"));
      assert.ok(!("newFields" in d) && !("deliverableToday" in d), `${f} in ${dir} hat die Form einer Vertrags-Beispieldatei`);
    }
  }
});

// 12. Nur Ergänzen: Prüfer

test("Nur Ergänzen: jede Datei unter Contracts/deliveries/valid/ besteht validateDelivery weiter", () => {
  const files = readdirSync(VALID_DIR).filter((f) => f.endsWith(".json")).sort();
  assert.ok(files.length > 0, "keine Dateien in valid/");
  for (const f of files) {
    const ex = JSON.parse(readFileSync(join(VALID_DIR, f), "utf8"));
    const result = validateDelivery(ex.delivery, ex.context);
    assert.equal(ex.expected.valid, true, `${f}: expected.valid ist nicht true`);
    assert.equal(result.valid, ex.expected.valid, `${f}: ${JSON.stringify(result.errors)}`);
  }
});

// 13. Nur Ergänzen: Werkzeuge

test("Nur Ergänzen: eine Auswahl heutiger Werkzeug-Eingaben wird angenommen", async (t) => {
  const picks: [string, string][] = [
    ["program-builtin.json", "program_create"],
    ["breath.json", "breath_create"],
    ["reminder-meditation.json", "reminder_create"],
    ["challenge-week.json", "challenge_create"],
    ["tracker-counter.json", "tracker_create"],
  ];
  for (const [file, tool] of picks) {
    const ex = JSON.parse(readFileSync(join(VALID_DIR, file), "utf8"));
    const { kind, itemId, revision, ...rest } = ex.delivery.items[0] as Doc;
    const input: Doc = { ...rest, why: ex.delivery.why };
    if ("startDate" in input) input.startDate = "+1";
    const { text, isError } = await deliver(t, tool, withStartDates(input, file));
    assert.equal(isError, false, `${file} (${tool}) abgelehnt: ${text}`);
    assert.equal(JSON.parse(text).state, "waiting", `${file}: ${text}`);
  }
});

// 14. S10 (#178, AC-11): Paare input/delivery der Erinnerung an jedem Inhalt

const S10_PAIRS: [string, string][] = [
  ["s10-zazen-25-erinnerung.json", "reminder-zazen-25.json"],
  ["s10-kraft-zu-hause-erinnerung.json", "reminder-kraft-zu-hause.json"],
  ["s10-schlaf-check-erinnerung.json", "reminder-schlaf-check.json"],
  ["s10-wenn-dann-anker.json", "reminder-wenn-dann-anker.json"],
];

test("s10 pairs", async (t) => {
  const examples = parsed();
  for (const [file, copy] of S10_PAIRS) {
    const ex = examples.find((e) => e.file === file);
    assert.ok(ex, `Paar fehlt: Contracts/deliveries/vertrag/${file}`);
    const d = ex.data;
    assert.equal(d.step, "S10", `${file}: step`);
    assert.equal(d.tool, "reminder_create", `${file}: tool`);
    assert.equal(d.deliverableToday, true, `${file}: nach S10 lieferbar`);
    assert.ok(d.delivery, `${file}: delivery fehlt`);
    // delivery: Umschlag /2, Inhalt plus genau eine Erinnerung, deren Ziel der Inhalt ist; besteht den Prüfer ohne Kontext
    assert.equal(d.delivery.format, "hhhaven.delivery/2", `${file}: Fassung`);
    assert.equal(d.delivery.source, "claude");
    const reminder = reminderItem(d.delivery);
    const content = (d.delivery.items as Doc[]).filter((i) => i.kind !== "reminder");
    assert.ok(content.some((i) => i.itemId === reminder.target.itemId), `${file}: Ziel ${reminder.target.itemId} ist nicht Inhalt der delivery`);
    assert.deepEqual(validateDelivery(d.delivery).errors, [], `${file}: delivery besteht den Prüfer nicht`);
    // input -> delivery: gleiche Felder, why im Umschlag
    const { why, ...fields } = d.input;
    const { kind, itemId, revision, ...item } = reminder;
    assert.deepEqual(item, fields, `${file}: Erinnerung der delivery weicht vom input ab`);
    assert.equal(d.delivery.why, why, `${file}: why`);
    // valid/-Kopie gleich der delivery
    const vfile = join(VALID_DIR, copy);
    assert.ok(existsSync(vfile), `Kopie fehlt: Contracts/deliveries/valid/${copy}`);
    assert.deepEqual(JSON.parse(readFileSync(vfile, "utf8")).delivery, d.delivery, `valid/${copy} ist nicht gleich der delivery`);
    // Dienst: reminder_create aus input erzeugt genau diese Erinnerung (Inhalt liegt im Bestand)
    const { text, isError } = await deliver(t, d.tool, d.input, d.delivery);
    assert.equal(isError, false, `${file}: input abgelehnt: ${text}`);
    assert.equal(JSON.parse(text).state, "waiting", text);
  }
  const anker = examples.find((e) => e.file === "s10-wenn-dann-anker.json");
  assert.equal(anker?.data.input.message, "Nach dem Zähneputzen eine Minute atmen");
});

// 15. S10b (#238, AC-4 Kette): 13 Paare input/delivery; reminder_create aus input erzeugt genau die Erinnerung der delivery

const S10B_PAIRS = [
  "s10b-zazen-25-2000.json", "s10b-kraft-zu-hause-folgewoche.json", "s10b-schlaf-check-taeglich.json",
  ...["uhrzeit-a", "uhrzeit-b", "wochentage-a", "wochentage-b", "text-a", "text-b", "ziel-meditation", "ziel-atem", "ziel-workout", "ziel-karte"]
    .map((n) => `reminder-wirkung-${n}.json`),
];

test("s10b pairs", async (t) => {
  const examples = parsed();
  for (const file of S10B_PAIRS) {
    const ex = examples.find((e) => e.file === file);
    assert.ok(ex, `Paar fehlt: Contracts/deliveries/vertrag/${file}`);
    const d = ex.data;
    assert.equal(d.step, "S10b", `${file}: step`);
    assert.equal(d.tool, "reminder_create", `${file}: tool`);
    assert.equal(d.deliverableToday, true, `${file}: lieferbar`);
    assert.deepEqual(d.newFields, [], `${file}: S10b ändert das Format nicht`);
    assert.equal(d.delivery?.format, "hhhaven.delivery/2", `${file}: Fassung`);
    assert.equal(d.delivery.source, "claude");
    const reminder = reminderItem(d.delivery);
    const content = (d.delivery.items as Doc[]).filter((i) => i.kind !== "reminder");
    assert.ok(content.some((i) => i.itemId === reminder.target.itemId), `${file}: Ziel ${reminder.target.itemId} ist nicht Inhalt der delivery`);
    assert.deepEqual(validateDelivery(d.delivery).errors, [], `${file}: delivery besteht den Prüfer nicht`);
    const { why, ...fields } = d.input;
    const { kind, itemId, revision, ...item } = reminder;
    assert.deepEqual(item, fields, `${file}: Erinnerung der delivery weicht vom input ab`);
    assert.equal(d.delivery.why, why, `${file}: why`);
    const { text, isError } = await deliver(t, d.tool, d.input, d.delivery);
    assert.equal(isError, false, `${file}: input abgelehnt: ${text}`);
    assert.equal(JSON.parse(text).state, "waiting", text);
  }
  // Lieferprobe: täglich um 20:00, update ändert nur die Uhrzeit
  const z = (examples.find((e) => e.file === "s10b-zazen-25-2000.json") as { data: Doc }).data;
  assert.equal(z.input.time, "20:00");
  assert.equal(z.input.weekdays.length, 7);
  const upd = reminderItem(z.update.delivery);
  assert.equal(upd.itemId, reminderItem(z.delivery).itemId, "update: gleiche itemId");
  assert.equal(upd.revision, 2, "update: höhere Revision");
  assert.notEqual(upd.time, z.input.time, "update: andere Uhrzeit");
  const { time: _a, ...restUpd } = upd; const { time: _b, ...restOrig } = reminderItem(z.delivery);
  assert.deepEqual({ ...restUpd, revision: 1 }, restOrig, "update: nur die Uhrzeit verschieden");
});

test("s10b: reminder-wirkung pairs equal their valid/ copy", () => {
  for (const file of S10B_PAIRS.filter((f) => f.startsWith("reminder-wirkung-"))) {
    const pair = (parsed().find((e) => e.file === file) as { data: Doc } | undefined)?.data;
    assert.ok(pair, `Paar fehlt: vertrag/${file}`);
    const vfile = join(VALID_DIR, file);
    assert.ok(existsSync(vfile), `Kopie fehlt: valid/${file}`);
    assert.deepEqual(JSON.parse(readFileSync(vfile, "utf8")).delivery, pair.delivery, `valid/${file} ist nicht gleich der delivery von vertrag/${file}`);
  }
});
