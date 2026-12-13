// S10 Erinnerung an jedem Inhalt (Issue #178), Teil Dienst und Beispiele: TDD RED.
// Spec: DOCS/specs/features/feature-178-erinnerung.md, Entscheidungen 1, 3, 4, 8; Test Plan AC-5, AC-10, AC-11, AC-13, AC-14.
// Muster: mcp-reminder.test.ts (reminder_create gegen echtes Postgres), karte-s6.test.ts (Fassung im Abgleich), meditation-satz.test.ts.
import { test } from "node:test";
import assert from "node:assert/strict";
import { randomUUID } from "node:crypto";
import { existsSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { isDeepStrictEqual } from "node:util";
import type pg from "pg";
import { migrate } from "../src/migrate.ts";
import { appRoutes } from "../src/app-routes.ts";
import { listDeliveries, putDelivery } from "../src/deliveries.ts";
import { validateDelivery } from "../../Contracts/validator/src/index.ts";
import { freshPool } from "./db.ts";
import { call, connect, json, type T } from "./mcp-client.ts";
import { reminderItem, withStock, type Doc } from "./s10-stock.ts";

const root = join(import.meta.dirname, "..", "..");
const migrations = join(import.meta.dirname, "..", "migrations");
const HENNING = "henning";
const CLAIM = "/app/deliveries/claim";

const read = (...parts: string[]): any => {
  const path = join(root, "Contracts", "deliveries", ...parts);
  assert.ok(existsSync(path), `Datei fehlt: Contracts/deliveries/${parts.join("/")}`);
  return JSON.parse(readFileSync(path, "utf8"));
};
const vertrag = (file: string): Doc => read("vertrag", file);
const valid = (file: string): Doc => read("valid", file);
const invalid = (file: string): Doc => read("invalid", file);

// Die vier Vertragspaare von S10 und ihre Kopien in valid/ (Spec „Beispielinhalte“)
const PAIRS: [string, string][] = [
  ["s10-zazen-25-erinnerung.json", "reminder-zazen-25.json"],
  ["s10-kraft-zu-hause-erinnerung.json", "reminder-kraft-zu-hause.json"],
  ["s10-schlaf-check-erinnerung.json", "reminder-schlaf-check.json"],
  ["s10-wenn-dann-anker.json", "reminder-wenn-dann-anker.json"],
];

/** Werkzeug-Eingabe reminder_create aus einer Lieferung: Felder der Erinnerung ohne Dienstfelder, why aus dem Umschlag. */
function inputOf(delivery: Doc): Doc {
  const { kind, itemId, revision, ...fields } = reminderItem(delivery);
  return { ...fields, why: delivery.why };
}
const withoutId = (item: Doc): Doc => { const { itemId, ...rest } = item; return rest; };

async function migrated(t: T): Promise<pg.Pool> {
  const pool = await freshPool(t);
  await migrate(pool, migrations);
  return pool;
}
const count = async (pool: pg.Pool) => (await listDeliveries(pool, HENNING)).length;
async function stored(pool: pg.Pool, deliveryId: string): Promise<Doc> {
  const rows = await listDeliveries(pool, HENNING, { deliveryId });
  assert.equal(rows.length, 1, "Lieferung nicht gespeichert");
  return rows[0] as unknown as Doc;
}
function claimRequest(formats: string): Request {
  return new Request(`http://localhost${CLAIM}`, {
    method: "POST", body: "{}",
    headers: { "X-Test-Account": HENNING, "X-Device": randomUUID(), "Content-Type": "application/json", "X-Delivery-Formats": formats },
  });
}
const routesFor = (pool: pg.Pool) => appRoutes({ pool, appAccount: async (req) => req.headers.get("X-Test-Account") ?? undefined });

/** Prüfkontext des Dienstes für eine Lieferung mit Inhalt (Ziele aus der Lieferung selbst). */
const contextOf = (delivery: Doc): Doc => {
  const ids = (kind: string) => (delivery.items as Doc[]).filter((i) => i.kind === kind).map((i) => i.itemId as string);
  return { knownBreaths: ids("breath"), knownPrograms: ids("program"), knownTrackers: ids("tracker"), knownCards: ids("tracker") };
};

// 1. AC-5: Annahme von Zazen-25-Ziel und Karte Schlaf-Check

test("accepts zazen target and schlaf-check card", async (t) => {
  for (const file of ["reminder-zazen-25.json", "reminder-schlaf-check.json"]) {
    const pool = await migrated(t);
    const delivery = valid(file).delivery as Doc;
    await withStock(pool, HENNING, delivery);
    const input = inputOf(delivery);
    const { text, isError } = await call(await connect(t, pool, HENNING), "reminder_create", input);
    assert.equal(isError, false, `${file} abgelehnt: ${text}`);
    const answer = JSON.parse(text);
    assert.equal(answer.state, "waiting");
    const doc = (await stored(pool, answer.deliveryId)).delivery as Doc;
    assert.equal(doc.format, "hhhaven.delivery/2", `${file}: Ziel mit itemId muss als Fassung /2 gespeichert werden`);
    assert.deepEqual(doc.items[0].target, input.target, `${file}: Ziel nicht unverändert gespeichert`);
    assert.deepEqual(validateDelivery(doc, contextOf(delivery) as any).errors, [], `${file}: gespeicherte Lieferung besteht den Prüfer nicht`);
  }
});

// 2. AC-5: Ziel ohne Inhalt -> isError mit Feldpfad und Ausweg, nichts gespeichert

test("rejects target without stock with path and remedy", async (t) => {
  for (const file of ["reminder-zazen-25.json", "reminder-schlaf-check.json"]) {
    const pool = await migrated(t);
    await withStock(pool, HENNING, undefined);
    const input = inputOf(valid(file).delivery);
    const { text, isError } = await call(await connect(t, pool, HENNING), "reminder_create", input);
    assert.equal(isError, true, `${file} ohne Bestand angenommen: ${text}`);
    assert.ok(text.includes("/items/0/target/itemId"), `${file}: Feldpfad /items/0/target/itemId fehlt in: ${text}`);
    assert.ok(text.includes(input.target.itemId), `${file}: Kennung ${input.target.itemId} fehlt in: ${text}`);
    assert.match(text, /zeigt auf/, `${file}: keine Meldung „unbekanntes Ziel“ (TARGET_UNKNOWN): ${text}`);
    assert.doesNotMatch(text, /ist im Format nicht vorgesehen/, `${file}: itemId wird als unbekanntes Feld abgelehnt, nicht als unbekanntes Ziel`);
    assert.match(text, /Ausweg:/);
    assert.equal(await count(pool), 0, "nichts gespeichert");
  }
  // Der Prüfer meldet dasselbe für die Beispieldateien in invalid/
  for (const file of ["reminder-target-without-stock.json", "reminder-card-unknown.json"]) {
    const ex = invalid(file);
    const codes = validateDelivery(ex.delivery, ex.context).errors.map((e) => `${e.code} @ ${e.path}`);
    assert.deepEqual(codes, ["TARGET_UNKNOWN @ /items/0/target/itemId"], `${file}: ${JSON.stringify(codes)}`);
  }
});

// 2b. AC-5 (Validierung F005): Kartenziel auf einen Claude-Tracker ohne Heute-Karte -> abgelehnt, nichts gespeichert.
// Die Abschrift führt den Tracker, aber keine Lieferung trägt ihn mit Karte (`text`).

test("rejects card target on tracker without card", async (t) => {
  const pool = await migrated(t);
  const delivery = structuredClone(valid("reminder-schlaf-check.json").delivery) as Doc;
  for (const item of delivery.items as Doc[]) if (item.kind === "tracker") delete item.text;
  await withStock(pool, HENNING, delivery);
  const input = inputOf(delivery);
  assert.equal(input.target.type, "card");
  const { text, isError } = await call(await connect(t, pool, HENNING), "reminder_create", input);
  assert.equal(isError, true, `Kartenziel ohne Karte angenommen: ${text}`);
  assert.ok(text.includes("/items/0/target/itemId"), `Feldpfad /items/0/target/itemId fehlt in: ${text}`);
  assert.match(text, /zeigt auf/, `keine Meldung „unbekanntes Ziel“ (TARGET_UNKNOWN): ${text}`);
  assert.equal(await count(pool), 0, "nichts gespeichert");
});

// 3. AC-5: siebte Erinnerung

test("rejects seventh reminder", async (t) => {
  const ex = invalid("reminder-seven.json");
  const codes = validateDelivery(ex.delivery, ex.context).errors.map((e) => `${e.code} @ ${e.path}`);
  assert.deepEqual(codes, ["REMINDER_LIMIT @ /items"]);
  // Dienst: sechs aktive Erinnerungen von Claude im Bestand, die siebte mit neuem Ziel wird abgelehnt
  const pool = await migrated(t);
  const delivery = valid("reminder-zazen-25.json").delivery as Doc;
  const active = Array.from({ length: 6 }, (_, n) => ({
    id: `claude.erinnerung${n + 1}-k3x9p2`, title: `Erinnerung ${n + 1}`, message: "Hallo.", time: "18:00", weekdays: ["monday"],
    lookbackHours: 12, enabled: true, target: { type: "meditation" }, origin: "claude", revision: 1, state: "active",
  }));
  await withStock(pool, HENNING, delivery, active);
  const { text, isError } = await call(await connect(t, pool, HENNING), "reminder_create", inputOf(delivery));
  assert.equal(isError, true, `siebte Erinnerung angenommen: ${text}`);
  assert.match(text, /sechs/);
  assert.match(text, /Ausweg:/);
  assert.equal(await count(pool), 0, "nichts gespeichert");
});

// 4. Entscheidung 1: Doppelangabe itemId und breathId

test("rejects itemId together with breathId", async (t) => {
  const ex = invalid("reminder-itemid-and-breathid.json");
  const codes = validateDelivery(ex.delivery, ex.context).errors.map((e) => `${e.code} @ ${e.path}`);
  assert.deepEqual(codes, ["VALUE_NOT_ALLOWED @ /items/0/target"], `Prüfer: ${JSON.stringify(codes)}`);
  const pool = await migrated(t);
  await withStock(pool, HENNING, undefined);
  const target = reminderItem(ex.delivery).target as Doc;
  const input = { ...inputOf(ex.delivery), target };
  const { text, isError } = await call(await connect(t, pool, HENNING), "reminder_create", input);
  assert.equal(isError, true, `Doppelangabe angenommen: ${text}`);
  assert.ok(text.includes("/items/0/target"), text);
  assert.match(text, /itemId/);
  assert.match(text, /breathId/);
  assert.doesNotMatch(text, /ist im Format nicht vorgesehen/, `Doppelangabe wird als unbekanntes Feld gemeldet: ${text}`);
  assert.match(text, /Ausweg:/);
  assert.equal(await count(pool), 0);
});

// 5. AC-10: Wirkungspaare unterscheiden sich nur in einer Angabe

/** Pfade aller Blätter, in denen sich a und b unterscheiden. */
function diffPaths(a: unknown, b: unknown, path = ""): string[] {
  const isObj = (v: unknown) => v !== null && typeof v === "object";
  if (Array.isArray(a) && Array.isArray(b) && a.length === b.length && a.some(isObj)) {
    return a.flatMap((x, i) => diffPaths(x, b[i], `${path}/${i}`));
  }
  if (isObj(a) && isObj(b) && !Array.isArray(a) && !Array.isArray(b)) {
    const keys = new Set([...Object.keys(a as Doc), ...Object.keys(b as Doc)]);
    return [...keys].flatMap((k) => diffPaths((a as Doc)[k], (b as Doc)[k], `${path}/${k}`));
  }
  return JSON.stringify(a) === JSON.stringify(b) ? [] : [path];
}
const body = (file: string): Doc => { const { deliveryId, ...rest } = valid(file).delivery; return rest; };

test("wirkung pairs differ only in one field", () => {
  const pairs: [string, string][] = [["uhrzeit", "time"], ["wochentage", "weekdays"], ["text", "message"]];
  for (const [name, field] of pairs) {
    const a = body(`reminder-wirkung-${name}-a.json`);
    const b = body(`reminder-wirkung-${name}-b.json`);
    assert.deepEqual(diffPaths(a, b), [`/items/1/${field}`], `Paar ${name}: nur „${field}“ der Erinnerung darf verschieden sein`);
  }
  // Die vier Ziel-Dateien: nur das Ziel und dessen Inhalt (items/0) verschieden, die übrigen Angaben gleich
  const ziele = ["meditation", "atem", "workout", "karte"].map((z) => body(`reminder-wirkung-ziel-${z}.json`));
  const types = ziele.map((d) => reminderItem(d).target.type);
  assert.deepEqual(types, ["meditation", "breath", "workout", "card"]);
  for (let i = 1; i < ziele.length; i++) {
    const extra = diffPaths(ziele[0], ziele[i]).filter((p) => !p.startsWith("/items/0") && !p.startsWith("/items/1/target"));
    assert.deepEqual(extra, [], `Ziel-Datei ${i}: weitere Unterschiede außer Ziel und Inhalt`);
    const own = reminderItem(ziele[i] as Doc).target.itemId;
    assert.equal((ziele[i] as Doc).items[0].itemId, own, `Ziel-Datei ${i}: Inhalt der Lieferung ist nicht das Ziel`);
  }
});

// 6. AC-11: Kette input -> delivery, valid-Kopie == delivery

test("delivery is built from input", async (t) => {
  for (const [file] of PAIRS) {
    const pool = await migrated(t);
    const pair = vertrag(file);
    assert.ok(pair.delivery, `${file}: delivery fehlt`);
    await withStock(pool, HENNING, pair.delivery);
    const { text, isError } = await call(await connect(t, pool, HENNING), "reminder_create", pair.input);
    assert.equal(isError, false, `${file}: input abgelehnt: ${text}`);
    const doc = (await stored(pool, JSON.parse(text).deliveryId)).delivery as Doc;
    // Der Inhalt (Meditation, Programm, Karte) kommt aus dem Bestand; reminder_create erzeugt genau die Erinnerung der delivery.
    assert.equal(doc.items.length, 1, `${file}: reminder_create liefert nur die Erinnerung`);
    assert.equal(doc.format, pair.delivery.format, `${file}: Fassung`);
    assert.equal(doc.source, pair.delivery.source);
    assert.equal(doc.why, pair.delivery.why, `${file}: why`);
    assert.deepEqual(withoutId(doc.items[0]), withoutId(reminderItem(pair.delivery)), `${file}: Erinnerung weicht von der delivery ab`);
  }
});

test("valid copy equals delivery", () => {
  for (const [file, copy] of PAIRS) {
    const pair = vertrag(file);
    assert.deepEqual(valid(copy).delivery, pair.delivery, `valid/${copy} ist nicht gleich der delivery von vertrag/${file}`);
    assert.deepEqual(validateDelivery(pair.delivery).errors, [], `vertrag/${file}: delivery besteht den Prüfer nicht`);
    assert.equal(pair.deliverableToday, true, `vertrag/${file}: deliverableToday`);
  }
  assert.equal(reminderItem(vertrag("s10-wenn-dann-anker.json").delivery).message, "Nach dem Zähneputzen eine Minute atmen");
});

// 7. AC-13: Fassung im Abgleich

async function zazenReminder(t: T, pool: pg.Pool): Promise<string> {
  const delivery = valid("reminder-zazen-25.json").delivery as Doc;
  await withStock(pool, HENNING, delivery);
  return (await json(await connect(t, pool, HENNING), "reminder_create", inputOf(delivery))).deliveryId as string;
}

test("old app does not get new targets", async (t) => {
  const pool = await migrated(t);
  const deliveryId = await zazenReminder(t, pool);
  const res = await routesFor(pool)[CLAIM](claimRequest("1"));
  assert.equal(res.status, 204, "App mit Fassung 1 darf die Erinnerung mit itemId nicht bekommen");
  assert.equal((await stored(pool, deliveryId)).state, "waiting");
});

test("new app gets it as /2", async (t) => {
  const pool = await migrated(t);
  const deliveryId = await zazenReminder(t, pool);
  const res = await routesFor(pool)[CLAIM](claimRequest("1,2"));
  assert.equal(res.status, 200);
  const found = (await res.json()) as Doc;
  assert.equal(found.deliveryId, deliveryId);
  assert.equal(found.delivery.format, "hhhaven.delivery/2");
  assert.deepEqual(found.delivery.items[0].target, { type: "meditation", itemId: "claude.zazen-25" });
});

test("legacy reminder stays /1", async (t) => {
  const pool = await migrated(t);
  await withStock(pool, HENNING, undefined);
  const client = await connect(t, pool, HENNING);
  const legacy = { ...inputOf(valid("reminder-zazen-25.json").delivery), target: { type: "meditation" } };
  const answer = await json(client, "reminder_create", legacy);
  assert.equal(((await stored(pool, answer.deliveryId)).delivery as Doc).format, "hhhaven.delivery/1");
  const res = await routesFor(pool)[CLAIM](claimRequest("1"));
  assert.equal(res.status, 200, "Bestandsziel bleibt für Apps mit Fassung 1 lieferbar");
  assert.equal(((await res.json()) as Doc).deliveryId, answer.deliveryId);
});

// 8. AC-14: Ändern und Zurücknehmen

test("item_update and item_withdraw work on reminder", async (t) => {
  const pool = await migrated(t);
  const delivery = valid("reminder-zazen-25.json").delivery as Doc;
  await withStock(pool, HENNING, delivery);
  const client = await connect(t, pool, HENNING);
  const { why, ...fields } = inputOf(delivery);
  const first = await json(client, "reminder_create", { ...fields, why });
  const updated = await json(client, "item_update", { itemId: first.itemId, basedOnRevision: 1, why: "Später.", fields: { ...fields, time: "07:15" } });
  assert.equal(updated.revision, 2);
  const doc = (await stored(pool, updated.deliveryId)).delivery as Doc;
  assert.equal(doc.format, "hhhaven.delivery/2");
  assert.equal(doc.items[0].kind, "reminder");
  assert.equal(doc.items[0].time, "07:15");
  assert.deepEqual(doc.items[0].target, { type: "meditation", itemId: "claude.zazen-25" });
  assert.deepEqual(validateDelivery(doc, contextOf(delivery) as any).errors, []);
  // Rücknahme eines nur wartenden Bausteins wäre „superseded“ ohne neue Lieferung; die App führt die Erinnerung hier als aktiv.
  // Die Abschrift führt das Ziel in der Form des App-Bestands (meditation + itemId wird zu breath + breathId).
  const active = { ...fields, id: first.itemId, revision: 2, origin: "claude", state: "active", enabled: true, time: "07:15",
    target: { type: "breath", breathId: (fields.target as Doc).itemId } };
  await withStock(pool, HENNING, delivery, [active]);
  const withdrawn = await json(client, "item_withdraw", { itemId: first.itemId, why: "Nicht mehr nötig." });
  const wdoc = (await stored(pool, withdrawn.deliveryId)).delivery as Doc;
  assert.deepEqual(wdoc.items, [{ kind: "withdrawal", itemId: first.itemId }]);
});

// ---------------------------------------------------------------------------------------------------------------------
// S10b (#238, Epic #160): Kette input -> delivery für die 13 neuen Paare (AC-4) und F008 (Kartenziel nur aus der höchsten
// Revision). Spec: DOCS/specs/features/feature-238-s10b-erinnerung.md, Entscheidungen 8 und 9, Test Plan AC-4 und F008.

const S10B_PAIRS: string[] = [
  "s10b-zazen-25-2000.json", "s10b-kraft-zu-hause-folgewoche.json", "s10b-schlaf-check-taeglich.json",
  ...["uhrzeit-a", "uhrzeit-b", "wochentage-a", "wochentage-b", "text-a", "text-b", "ziel-meditation", "ziel-atem", "ziel-workout", "ziel-karte"]
    .map((n) => `reminder-wirkung-${n}.json`),
];

test("s10b pairs: delivery is built from input", async (t) => {
  for (const file of S10B_PAIRS) {
    const pool = await migrated(t);
    const pair = vertrag(file);
    assert.ok(pair.delivery, `${file}: delivery fehlt`);
    await withStock(pool, HENNING, pair.delivery);
    const { text, isError } = await call(await connect(t, pool, HENNING), "reminder_create", pair.input);
    assert.equal(isError, false, `${file}: input abgelehnt: ${text}`);
    const doc = (await stored(pool, JSON.parse(text).deliveryId)).delivery as Doc;
    assert.equal(doc.items.length, 1, `${file}: reminder_create liefert nur die Erinnerung`);
    assert.equal(doc.format, pair.delivery.format, `${file}: Fassung`);
    assert.equal(doc.source, pair.delivery.source);
    assert.equal(doc.why, pair.delivery.why, `${file}: why`);
    assert.deepEqual(withoutId(doc.items[0]), withoutId(reminderItem(pair.delivery)), `${file}: Erinnerung weicht von der delivery ab`);
  }
});

// S10c (#243, Runde 7 AC-48/AC-4a): auch die beiden Leiter-Paare werden aus ihrem input erzeugt und mit der delivery verglichen.
const S10C_PAIRS: string[] = ["s10c-abendruhe-taeglich.json", "s10c-sechs-taeglich.json"];

test("s10c pairs: delivery is built from input", async (t) => {
  for (const file of S10C_PAIRS) {
    const pool = await migrated(t);
    const pair = vertrag(file);
    assert.ok(pair.delivery, `${file}: delivery fehlt`);
    await withStock(pool, HENNING, pair.delivery);
    const { text, isError } = await call(await connect(t, pool, HENNING), "reminder_create", pair.input);
    assert.equal(isError, false, `${file}: input abgelehnt: ${text}`);
    const doc = (await stored(pool, JSON.parse(text).deliveryId)).delivery as Doc;
    assert.equal(doc.items.length, 1, `${file}: reminder_create liefert nur die Erinnerung`);
    assert.equal(doc.format, pair.delivery.format, `${file}: Fassung`);
    assert.equal(doc.source, pair.delivery.source);
    assert.equal(doc.why, pair.delivery.why, `${file}: why`);
    // Die delivery darf mehrere Erinnerungen tragen (Bestand bis zur Grenze): genau eine muss dem input entsprechen.
    const asInput = (item: Doc): Doc => { const { kind, itemId, revision, ...fields } = item; return { ...fields, why: pair.delivery.why }; };
    const matching = (pair.delivery.items as Doc[]).filter((i) => i.kind === "reminder" && isDeepStrictEqual(asInput(i), pair.input));
    assert.equal(matching.length, 1, `${file}: genau eine Erinnerung der delivery muss dem input entsprechen, gefunden ${matching.length}`);
    assert.deepEqual(withoutId(doc.items[0]), withoutId(matching[0]), `${file}: Erinnerung weicht von der delivery ab`);
    assert.deepEqual(pair.input, asInput(matching[0]), `${file}: input ist nicht die Werkzeug-Eingabe der delivery`);
  }
});

test("s10b pairs: update of the Lieferprobe is built by item_update", async (t) => {
  const pool = await migrated(t);
  const pair = vertrag("s10b-zazen-25-2000.json");
  assert.ok(pair.update?.input && pair.update?.delivery, "s10b-zazen-25-2000.json: update fehlt");
  await withStock(pool, HENNING, pair.delivery);
  const client = await connect(t, pool, HENNING);
  const first = await json(client, "reminder_create", pair.input);
  const updated = await json(client, "item_update", { itemId: first.itemId, ...pair.update.input });
  assert.equal(updated.revision, 2);
  const doc = (await stored(pool, updated.deliveryId)).delivery as Doc;
  assert.equal(doc.format, pair.update.delivery.format);
  assert.equal(doc.why, pair.update.delivery.why);
  assert.deepEqual(withoutId(doc.items[0]), withoutId(reminderItem(pair.update.delivery)), "update: Erinnerung weicht ab");
});

// #229 Runde 7 (AC-47, AC-2): Varianten und Rücknahme der Lieferprobe s10b-zazen-25-2000 kommen aus dem Dienst. Je Variante ergibt
// reminder_create mit der geänderten Eingabe genau die Erinnerung der Varianten-delivery; die Varianten-delivery trägt wie die Basis
// den Inhalt (Zazen 25) mit. item_withdraw einer angenommenen Erinnerung ergibt withdraw.delivery.
test("s10b pairs: variants and withdraw of the Lieferprobe are built by the service", async (t) => {
  const file = "s10b-zazen-25-2000.json";
  const pair = vertrag(file);
  const variants = (pair.variants ?? []) as Doc[];
  assert.deepEqual(variants.map((v) => v.name), ["titel-anders", "lookback-kurz", "ziel-ohne"], `${file}: Varianten`);
  for (const v of variants) {
    const pool = await migrated(t);
    await withStock(pool, HENNING, pair.delivery);
    const input = structuredClone(pair.input);
    input[v.change.path] = structuredClone(v.change.value);
    const { text, isError } = await call(await connect(t, pool, HENNING), "reminder_create", input);
    assert.equal(isError, false, `${file} / ${v.name}: ${text}`);
    const doc = (await stored(pool, JSON.parse(text).deliveryId)).delivery as Doc;
    assert.deepEqual(withoutId(doc.items[0]), withoutId(reminderItem(v.delivery)), `${file} / ${v.name}: Erinnerung weicht ab`);
    assert.notDeepEqual(withoutId(reminderItem(v.delivery)), withoutId(reminderItem(pair.delivery)), `${file} / ${v.name}: gleich der Basis`);
    const content = (d: Doc) => (d.items as Doc[]).filter((i) => i.kind !== "reminder");
    assert.deepEqual(content(v.delivery), content(pair.delivery), `${file} / ${v.name}: Inhalt der Lieferung geändert`);
  }
  assert.ok(pair.withdraw?.input && pair.withdraw?.delivery, `${file}: withdraw fehlt`);
  const pool = await migrated(t);
  await withStock(pool, HENNING, pair.delivery);
  const client = await connect(t, pool, HENNING);
  const first = await json(client, "reminder_create", pair.input);
  const { kind: _k, itemId: _i, target, ...fields } = reminderItem(pair.delivery);
  const active = { ...fields, id: first.itemId, origin: "claude", state: "active", enabled: true, target: { type: "breath", breathId: target.itemId } };
  await withStock(pool, HENNING, pair.delivery, [active]);
  const withdrawn = await json(client, "item_withdraw", { itemId: first.itemId, ...pair.withdraw.input });
  const doc = (await stored(pool, withdrawn.deliveryId)).delivery as Doc;
  assert.equal(doc.format, pair.withdraw.delivery.format);
  assert.equal(doc.why, pair.withdraw.delivery.why);
  assert.deepEqual(doc.items.map((i: Doc) => i.kind), ["withdrawal"]);
  assert.deepEqual(pair.withdraw.delivery.items, [{ kind: "withdrawal", itemId: reminderItem(pair.delivery).itemId }], `${file}: withdraw zeigt nicht auf die Erinnerung`);
});

test("s10b: reminder-wirkung pairs equal valid copy", () => {
  for (const file of S10B_PAIRS.filter((f) => f.startsWith("reminder-wirkung-"))) {
    const pair = vertrag(file);
    assert.deepEqual(valid(file).delivery, pair.delivery, `valid/${file} ist nicht gleich der delivery von vertrag/${file}`);
    assert.equal(pair.step, "S10b", `vertrag/${file}: step`);
    assert.deepEqual(pair.input, inputOf(pair.delivery), `vertrag/${file}: input ist nicht die Werkzeug-Eingabe der delivery`);
  }
});

// F008: Kartenwissen nur aus der höchsten Revision je Kennung

/** Karte Schlaf-Check als angenommene Lieferung in der gegebenen Revision, mit oder ohne Karte (`text`). */
async function cardRevision(pool: pg.Pool, tracker: Doc, revision: number, withCard: boolean): Promise<void> {
  const item: Doc = { ...structuredClone(tracker), revision };
  if (!withCard) { delete item.text; delete item.answer; delete item.fulfilled; }
  const doc = { format: "hhhaven.delivery/2", deliveryId: randomUUID(), source: "claude", createdAt: new Date().toISOString(), items: [item] };
  await putDelivery(pool, HENNING, doc);
  await pool.query("UPDATE deliveries SET state = 'accepted', claimed_by = 'f008-device', claimed_at = now(), decided_at = now(), result = '{}'::jsonb WHERE id = $1", [doc.deliveryId]);
}

/** Abschrift mit dem Tracker (ohne Karten-Lieferung), dazu die Revisionen in dieser Reihenfolge. */
async function cardStock(t: T, revisions: [number, boolean][]): Promise<{ pool: pg.Pool; input: Doc }> {
  const pool = await migrated(t);
  const delivery = structuredClone(valid("reminder-schlaf-check.json").delivery) as Doc;
  const tracker = (delivery.items as Doc[]).find((i) => i.kind === "tracker") as Doc;
  assert.equal(typeof tracker.text, "string", "Aufbau: Schlaf-Check trägt eine Karte");
  const bare = structuredClone(delivery);
  for (const item of bare.items as Doc[]) if (item.kind === "tracker") delete item.text;
  await withStock(pool, HENNING, bare);   // Abschrift kennt den Tracker, keine Kartenlieferung
  for (const [revision, withCard] of revisions) await cardRevision(pool, tracker, revision, withCard);
  return { pool, input: inputOf(delivery) };
}

test("card target uses only highest revision", async (t) => {
  const { pool, input } = await cardStock(t, [[1, true], [2, false]]);
  assert.equal(input.target.type, "card");
  const before = await count(pool);
  const { text, isError } = await call(await connect(t, pool, HENNING), "reminder_create", input);
  assert.equal(isError, true, `Kartenziel angenommen, obwohl die höchste Revision keine Karte trägt: ${text}`);
  assert.ok(text.includes("/items/0/target/itemId"), `Feldpfad target.itemId fehlt in: ${text}`);
  assert.match(text, /zeigt auf/, `keine Meldung „unbekanntes Ziel“ (TARGET_UNKNOWN): ${text}`);
  assert.equal(await count(pool), before, "nichts gespeichert");
});

test("reminder with card in highest revision still accepted", async (t) => {
  const { pool, input } = await cardStock(t, [[1, false], [2, true]]);
  const { text, isError } = await call(await connect(t, pool, HENNING), "reminder_create", input);
  assert.equal(isError, false, `Kartenziel mit Karte in der höchsten Revision abgelehnt: ${text}`);
  assert.equal(JSON.parse(text).state, "waiting");
});
