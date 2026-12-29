// Übernommen aus loose-ends server/src/mcp.ts @ 24a6da6 (Muster: zustandslos, createMcpHandler, frischer McpServer je Anfrage,
// Konto nur aus authInfo, Lesewerkzeug-Hülle "reading"); angepasst: Werkzeuge für Bausteine und Lieferungen (B2a-4 Lesen, B2a-5 Liefern).
import type pg from "pg";
import { createMcpHandler, McpServer, type CallToolResult, type McpHttpHandler, type ServerContext } from "@modelcontextprotocol/server";
import { z } from "zod";
import { listDeliveries, openDeliveries, recentRejections } from "./deliveries.ts";
import { BOTH_SIDES_HELP, buildForms, FORM_KINDS, ONE_SIDE_HELP } from "./forms.ts";
import { historyDoc, type HistoryArgs } from "./history.ts";
import { catalogDoc, deliveryStatusDoc, overviewDoc, showDoc, type Kind } from "./read-tools.ts";
import { getTranscript } from "./transcripts.ts";
import { createItem, reportWish, updateItem, withdrawItem, type Doc, type Kind as WriteKind } from "./write-tools.ts";

// Die elf Grundregeln aus DOCS/konzept-claude-verbindung.md Abschnitt 10, wörtlich, dazu die zwei Zusätze der Spec.
export const INSTRUCTIONS = [
  "Grundregeln:",
  "1. Beginne mit `overview` und nenne Meldungen zuerst.",
  "2. Lies vor dem ersten Liefern den Bauplan und den Katalog. Nutze Vorhandenes, bevor du Neues anlegst.",
  "3. Lass dir vor jedem Liefern bestätigen, was genau du lieferst.",
  "4. Sage „liegt bereit\", solange die App nicht bestätigt hat, und „ist in der App\" erst danach.",
  "5. Nenne Namen, keine Kennungen.",
  "6. Du löschst nie. Du ziehst nur eigene Lieferungen zurück und sagst, wie es zurückgeht.",
  "7. Hennings eigene und die mitgelieferten Inhalte änderst du nicht. Biete eine Kopie an.",
  "8. Lehnt der Dienst ab, gib den Grund weiter und korrigiere.",
  "9. Du startest nichts und trägst nichts ein. Das Eintragen ist Hennings Übung.",
  "10. Impulse laden ein und bewerten nicht. Kein Leistungsdruck, keine Schuld.",
  "11. Trainings sind Vorschläge und kein medizinischer Rat. Halte dich an genannte Einschränkungen und frage im Zweifel nach.",
  "",
  "Werkzeuge zum Lesen: `overview`, `catalog`, `show`, `forms` (der Bauplan), `delivery_status` und `history` (Rückblick auf die Einheiten der letzten 90 Tage, dazu Antworten, Notizen und Wochenstand deiner Gewohnheiten und der Stand deiner Stufenpläne).",
  "Werkzeuge zum Liefern: `exercise_define`, `program_create`, `breath_create`, `reminder_create`, `challenge_create`, `tracker_create`, `meditation_text_set`, `item_update`, `item_withdraw` und `wish_report`.",
  "Den Satz über dem Ring der freien Meditation setzt du mit `meditation_text_set` nur, wenn Henning im Gespräch darum bittet; den aktuellen Satz zeigt `overview` (meditationText). `item_withdraw` stellt seinen Satz von vorher wieder her.",
  "Höchstens sechs Erinnerungen von Claude gleichzeitig; Erinnerungen laden ein und mahnen nicht. Bei `reminder_create` ist `target` optional; ohne `target` gilt kein Rückblick, die Erinnerung öffnet die App ohne Sprungziel. Mit `target` {type: challenge, itemId} zeigt sie auf einen Stufenplan: Sie kommt nur an seinen Tagen, entfällt an einem schon erledigten Tag, und nach dem letzten Plantag bleibt es still; sie belegt dann weiter einen der sechs Plätze, bis du sie zurückziehst. `lookbackHours` ist dabei Pflicht, hat aber keine Wirkung.",
  "Eine Challenge (`challenge_create`) hat 1 bis 6 Stufen: Impuls-Stufen mit einem Impuls je Tag oder Ziel-Stufen (Minuten Meditation oder Workout, oder ein Tracker); `history` zeigt Fortschritt, Notizen zu deinen Impulsen und bei Ziel-Stufen die Summe erreichter Tage. Ausgelassene Tage sind neutral; frag nach, statt zu bewerten.",
  "Eine neue Gewohnheit legst du mit `tracker_create` an (Zähler, Ja/Nein, Stufen, Bewusstsein, Vermeiden; ohne Kopplung an Apple Health) oder als Karte mit Frage (`text`, `answer` Skala 1 bis 5 oder Notiz, `fulfilled`), täglich oder mit `rhythm` einige Male pro Woche (1 bis 7), oder als Karte, die sich selbst füllt (`answer` auto mit `goal`, immer mit `rhythm`); ausgelassene Tage sind neutral; vorhandene Tracker änderst du nie.",
  "Stoße von dir aus höchstens zwei neue Gewohnheiten oder Stufenpläne gleichzeitig an (overview.building). Wünscht Henning ausdrücklich mehr, weise einmal darauf hin und folge dann seinem Wunsch. Beobachtende Gewohnheiten zählen nicht mit.",
  "Lieferungen erscheinen beim nächsten Öffnen von Healthy Habits.",
  "Trainings sind Vorschläge von Claude und kein medizinischer Rat.",
].join("\n");

const reply = (text: string): CallToolResult => ({ content: [{ type: "text", text }] });
const refusal = (text: string): CallToolResult => ({ ...reply(text), isError: true });

// Das Konto kommt nur aus authInfo (B2b füllt es aus einem echten Token); der Handler prüft selbst keinen Token.
function account(ctx: ServerContext): string | undefined {
  const value = ctx.http?.authInfo?.extra?.account;
  return typeof value === "string" && value !== "" ? value : undefined;
}

// Werkzeug-Hülle: ohne Konto Ablehnung vor jedem Zugriff; ein String vom Werkzeug ist eine Ablehnung, alles andere die JSON-Antwort.
function guarded<A = Record<string, never>>(run: (owner: string, args: A) => Promise<unknown>) {
  return async (args: A, ctx: ServerContext): Promise<CallToolResult> => {
    const owner = account(ctx);
    if (owner === undefined) return refusal("kein Konto");
    const out = await run(owner, args);
    return typeof out === "string" ? refusal(out) : reply(JSON.stringify(out));
  };
}

const ReadOnly = { readOnlyHint: true };
// Lieferwerkzeuge legen etwas ab, löschen nichts und sind nicht wiederholbar (jeder Aufruf ist eine neue Lieferung).
const Writes = { readOnlyHint: false, destructiveHint: false, idempotentHint: false };

// Eingabeschemas der Lieferwerkzeuge: Felder für Claude beschrieben, aber jeder Wert und jedes weitere Feld geht durch (passthrough, unknown);
// die eigentliche Prüfung macht validateDelivery, damit Claude dieselben Gründe und Auswege bekommt wie die App (genaue Grenzen: `forms`).
const field = (text: string) => z.unknown().optional().describe(text);
const typed = (type: "string" | "object", text: string) => z.unknown().optional().meta({ type, description: text });
const WHY = field("Pflicht: warum Claude das liefert, höchstens 300 Zeichen, eine Zeile");
const PACKAGE = field("Optional: Paketname (höchstens 40 Zeichen), um zusammengehörige Bausteine gemeinsam zurückziehen zu können");
const NAME = field("Pflicht: Name, höchstens 40 Zeichen");
const SYMBOL = field("Pflicht: ein Emoji ohne Buchstaben und Ziffern");
const DESCRIPTION = field("Optional: Beschreibung, höchstens 500 Zeichen");
const ROUNDS = field("Pflicht: Runden, ganze Zahl 1 bis 99");
const EXERCISE_FIELDS = {
  name: NAME, nameEn: field("Optional: englischer Name, höchstens 40 Zeichen"),
  category: field("Pflicht: strength, stretching, core, cardio, legs, upperBody, fullBody, warmup oder cooldown"),
  effect: field("Pflicht: Wirkung, höchstens 600 Zeichen"), instructions: field("Pflicht: Anleitung, höchstens 1500 Zeichen"),
  notes: field("Optional: Hinweise, höchstens 600 Zeichen"),
};
const STEP = `{exerciseId, genau eines von workSeconds 1-600 (nach Zeit) oder reps 1-99 (nach Wiederholungen, Ende mit „Fertig“), bothSides? (true = rechts, Wechsel, links), restSeconds 0-600, hint? bis 80}; exerciseId aus catalog oder einer eigenen Lieferung; ${BOTH_SIDES_HELP}`;
const PROGRAM_FIELDS = {
  name: NAME, symbol: SYMBOL, description: DESCRIPTION,
  rounds: field("Entweder rounds mit steps oder parts: Runden des ganzen Programms, ganze Zahl 1 bis 99"),
  steps: field(`Entweder rounds mit steps oder parts: 1 bis 40 Schritte ${STEP}`),
  parts: field(`Entweder parts oder rounds mit steps: 1 bis 8 Teile {name bis 40, rounds 1-99, steps: 1 bis 40 Schritte}; Schritt ${STEP}; ausgerollt (Runden × Schritte über alle Teile) höchstens 120 Schritte, zusammen höchstens 14400 s`),
};
const BREATH_SECTION = "Atem {type? \"breath\", inhaleSeconds 1-60, exhaleSeconds 1-60, holdInSeconds? 0-60, holdOutSeconds? 0-60, rounds? 1-99, title? 1-40 Zeichen, text? 1-300 Zeichen} oder Stille {type: \"silence\", seconds 1-3600, bell? {atStart? true|false, everyMinutes? 1-60, soft? true|false (leise Glocke)}, title? 1-40 Zeichen, text? 1-300 Zeichen} oder Halten bis Tippen {untilTap: true} ohne weitere Felder";
const BREATH_FIELDS = {
  name: NAME, symbol: SYMBOL, description: DESCRIPTION,
  rounds: field("Ohne sections: Pflicht, Runden 1 bis 99. Mit sections: optional, Runden der ganzen Folge 1 bis 10 (fehlt = 1)"),
  inhaleSeconds: field("Ohne sections Pflicht: Einatmen in Sekunden, 1 bis 60"), holdInSeconds: field("Ohne sections Pflicht: Halten nach dem Einatmen, 0 bis 60"),
  exhaleSeconds: field("Ohne sections Pflicht: Ausatmen in Sekunden, 1 bis 60"), holdOutSeconds: field("Ohne sections Pflicht: Halten nach dem Ausatmen, 0 bis 60"),
  sections: field(`Entweder sections oder die flachen Atemzeiten: 1 bis 30 Abschnitte, je ${BREATH_SECTION}; text = Satz des Abschnitts, die App zeigt ihn während des Abschnitts unter dem Ring; mindestens ein Abschnitt mit Atem oder Stille; ausgerollt (Runden der Folge × Abschnitte) höchstens 30, zusammen höchstens 3600 s (Stille zählt seconds, Halten bis Tippen 0); Intervallglocke klingt nach everyMinutes, 2 × everyMinutes, … ab Abschnittsbeginn, nicht genau am Abschnittsende`),
  display: field("Optional: Darstellung, nur \"circle\" (Kreis); fehlt es, Ringe bzw. bei einer Aktualisierung die bisherige Darstellung"),
  endGong: field("Optional: Schlussgong true oder false (fehlt = true); false = endet still"),
};
const loose = (shape: z.ZodRawShape) => z.looseObject({ ...shape, why: WHY, package: PACKAGE });
const Kinds = z.enum(["exercise", "program", "breath", "reminder", "challenge", "tracker"]);
const REMINDER_FIELDS = {
  title: field("Pflicht: Titel, höchstens 40 Zeichen"),
  time: field("Pflicht: Uhrzeit hh:mm (Ortszeit des Geräts)"),
  weekdays: field("Pflicht: 1 bis 7 verschiedene Wochentage aus monday, tuesday, wednesday, thursday, friday, saturday, sunday"),
  lookbackHours: field("Pflicht mit target: nur erinnern, wenn in so vielen Stunden davor nichts passiert ist, ganze Zahl 1 bis 24; ohne target entfällt es; bei einem Stufenplan (challenge) Pflicht, aber ohne Wirkung"),
  message: field("Pflicht: Text der Mitteilung, 1 bis 200 Zeichen; gern als Wenn-dann-Satz (z. B. „Nach dem Zähneputzen eine Minute atmen“)"),
  target: field("Optional: ohne target gilt kein Rückblick, die Erinnerung erinnert einfach und öffnet die App ohne Sprungziel. Ziel, das beim Antippen geöffnet wird: {type: meditation | breath | workout | card | challenge, itemId} für genau einen Inhalt (Meditation, Atemübung, Workout-Programm, Karte oder Stufenplan unter „Heute“; itemId aus catalog oder einer eigenen Lieferung), oder Bestand {type: meditation | noalc}, {type: workout, programId?}, {type: breath, breathId}; itemId nie zusammen mit programId oder breathId. challenge = Stufenplan, nicht beendet oder zurückgenommen: Die Erinnerung kommt nur an seinen Tagen und entfällt, wenn der Tag schon erledigt ist; ist der letzte Plantag vorbei, kommt keine Mitteilung mehr (nach dem letzten Plantag bleibt es still), sie belegt aber weiter einen der sechs Plätze, bis du sie mit item_withdraw zurückziehst"),
};

const CHALLENGE_FIELDS = {
  title: field("Pflicht: Titel, höchstens 40 Zeichen"), symbol: SYMBOL, description: DESCRIPTION,
  startDate: field("Pflicht: Starttag JJJJ-MM-TT (Kalendertag des Geräts), frühestens gestern, höchstens 30 Tage voraus"),
  stages: field("Pflicht: 1 bis 6 Stufen, zusammen höchstens 90 Tage; Stufe {days 1-90, content}: content {type: \"impulses\", impulses: [{text 1-300, moment day|evening, question? 1-120}]} mit genau so vielen Impulsen wie Tage, oder {type: \"goal\", goal: {type: meditation|workout, minutes 1-180} oder {type: tracker, trackerId}} (trackerId aus catalog kind tracker, eigener Lieferung oder builtin.noalc)"),
};
const TRACKER_FIELDS = {
  name: NAME, symbol: SYMBOL,
  type: field("Pflicht: good oder saboteur"),
  mode: field("Pflicht: bei good counter, yesNo oder levels; bei saboteur awareness, avoidance oder levels"),
  dailyGoal: field("Optional, nur bei counter: Tagesziel, ganze Zahl 1 bis 100"),
  levels: field("Pflicht bei levels, sonst verboten: 2 bis 5 Stufen {name 1-20, icon (Emoji), effect success|needsGrace|breaksStreak}, mindestens eine success"),
  joker: field("Optional, nur bei levels: {earnEveryDays 1-30, maxOnHand 1-10}"),
  dayStartHour: field("Optional, nur bei levels: Tageswechsel als Stunde 0 bis 23"),
  // Typ nur als Angabe im Werkzeugschema (#306), damit Clients Objekte als Objekte schicken; geprüft wird weiter in validateDelivery.
  text: typed("string", "Karte mit Frage: Pflicht bei answer scale oder note, sonst verboten: die Frage, 1 bis 300 Zeichen"),
  answer: typed("object", "Karte mit Frage (dann ohne mode, dailyGoal, levels, joker, dayStartHour): {type: \"scale\", note?: true|false} (Skala 1 bis 5, optional mit Notiz), {type: \"note\"} (nur Notiz) oder {type: \"auto\", goal} (füllt sich selbst, ohne text, immer mit rhythm); goal {type: meditation|workout, minutes 1-180} oder {type: tracker, trackerId}"),
  fulfilled: typed("object", "Optional, nur mit answer: wann der Tag erfüllt ist, {rule: \"entered\"} (ein Eintrag zählt) oder {rule: \"atLeast\"|\"atMost\", value 1-5} (nur bei scale)"),
  rhythm: typed("object", "Optional, nur mit answer (bei auto Pflicht): einige Male pro Woche statt täglich, {unit: \"week\", times 1-7}"),
};

// Zustandslos: für jede Anfrage ein frischer Server mit den Lesewerkzeugen, nichts wird zwischengespeichert.
export function mcpHandler(pool: pg.Pool): McpHttpHandler {
  return createMcpHandler(() => {
    const server = new McpServer({ name: "healthy-habits", version: "1" }, { instructions: INSTRUCTIONS });
    server.registerTool("overview", {
      description: "Einstieg: Meldungen zuerst (abgelehnte oder lange wartende Lieferungen, fehlende oder alte Abschrift), dann der Bestand in Zahlen je Art und Herkunft",
      inputSchema: z.object({}), annotations: ReadOnly,
    }, guarded(async (owner) => overviewDoc(
      await getTranscript(pool, owner), await openDeliveries(pool, owner), await recentRejections(pool, owner, 14), new Date())));
    server.registerTool("catalog", {
      description: "Bausteine einer Art auflisten oder suchen (Übungen, Programme, Atemübungen); Suche ohne Groß-/Kleinschreibung und Akzente, alle Wörter müssen vorkommen",
      inputSchema: z.object({ kind: Kinds, query: z.string().max(100).optional(), origin: z.enum(["builtin", "own", "claude"]).optional() }),
      annotations: ReadOnly,
    }, guarded<{ kind: Kind; query?: string; origin?: "builtin" | "own" | "claude" }>(async (owner, args) =>
      catalogDoc(await getTranscript(pool, owner), args)));
    server.registerTool("show", {
      description: "Einen Baustein vollständig zeigen, mit Herkunft, Stand und offenen Lieferungen dazu; die Kennung liefert catalog",
      inputSchema: z.object({ id: z.string().max(100) }), annotations: ReadOnly,
    }, guarded<{ id: string }>(async (owner, { id }) =>
      showDoc(await getTranscript(pool, owner), id, await openDeliveries(pool, owner)) ?? "Nicht gefunden; Kennungen liefert catalog"));
    server.registerTool("forms", {
      description: "Bauplan: Felder, Grenzen und erlaubte Werte je Baustein (Übung, Programm, Atemübung, Erinnerung, Challenge, Tracker, Rücknahme), dazu die Kategorien mit deutschem Namen",
      inputSchema: z.object({ kind: z.enum(FORM_KINDS).optional() }), annotations: ReadOnly,
    }, guarded<{ kind?: (typeof FORM_KINDS)[number] }>(async (_owner, { kind }) => buildForms(kind)));
    server.registerTool("delivery_status", {
      description: "Ist eine Lieferung angekommen? Eine Lieferung (deliveryId) oder die letzten 20: waiting (wartet), in_app (abgeholt), accepted, rejected mit Gründen, withdrawn",
      inputSchema: z.object({ deliveryId: z.string().max(100).optional() }), annotations: ReadOnly,
    }, guarded<{ deliveryId?: string }>(async (owner, { deliveryId }) => {
      const rows = await listDeliveries(pool, owner, { limit: 20, ...(deliveryId === undefined ? {} : { deliveryId }) });
      return rows.length === 0 && deliveryId !== undefined ? "Lieferung nicht gefunden" : deliveryStatusDoc(rows);
    }));
    server.registerTool("history", {
      description: "Rückblick: Einheiten (Meditation, Workout, Atemübung) mit Dauer, Abbruch und Rückmeldung nach dem Training, Zusammenfassung und Serien; Zeitraum from/to als JJJJ-MM-TT (UTC, höchstens 90 Tage, Vorgabe die letzten 30 Tage), Filter kind und programId (nur für Einheiten). Dazu `trackers`: Antworten, Notizen und Wochenstand der Gewohnheiten, die du geliefert hast; `challenges`: Stand, Notizen und Abschluss (`completed`) deiner Stufenpläne. Ziel-Stufen stehen in `goals`: `stage` zählt ab 0, `of` sind die vergangenen Tage der Stufe mit heute, `met` die geschafften. Fehlt dort eine Stufe, nennt `goalsMissing` den Grund: `notStarted` heißt noch nicht begonnen, `unknown` heißt unbekannt (Tagebuch der App nicht lesbar oder voll, Beginn der Stufe vor den letzten 90 Tagen oder Ziel gelöscht), nie nicht geschafft. Trägt ein Stufenplan `ended`, hat Henning ihn an diesem Tag vorzeitig beendet: Stand, `day` und `completed` gelten für diesen Tag und ändern sich nicht mehr. Steht `shortened` da, fehlt der Abschrift etwas: Antworten der Gewohnheiten sind erst ab `trackersFrom` vollständig, und was `omitted` nennt, fehlt ganz (`trackerDays` alle Tage der Gewohnheiten, `trackers` alle Gewohnheiten, `challenges` alle Stufenpläne). Tage davor und genannte Listen sind unbekannt, nicht unerledigt; fehlt `days` bei einer Gewohnheit, ist ihr Stand ebenfalls unbekannt. Serien, Minuten und selbstfüllende Karten rechnet die App aus ihrem eigenen Tagebuch der letzten 90 Tage, nicht aus Apple Health; laufende und längste Serie sind darum höchstens 90 Tage.",
      inputSchema: z.object({ from: z.string().max(20).optional(), to: z.string().max(20).optional(), kind: z.string().max(20).optional(), programId: z.string().max(100).optional() }),
      annotations: ReadOnly,
    }, guarded<HistoryArgs>(async (owner, args) => historyDoc(await getTranscript(pool, owner), args)));
    registerWriteTools(server, pool);
    return server;
  });
}

// Die Lieferwerkzeuge; jede Antwort ist JSON, jede Ablehnung ein Text mit Grund und Ausweg (nichts ist dann gespeichert).
function registerWriteTools(server: McpServer, pool: pg.Pool): void {
  const create = (kind: WriteKind) => guarded<Doc>((owner, args) => createItem(pool, owner, kind, args));
  server.registerTool("exercise_define", {
    description: `Neue Übung für Henning liefern (Lieferung erscheint beim nächsten Öffnen der App); vorher Bauplan (forms) und Katalog lesen und Henning bestätigen lassen. ${ONE_SIDE_HELP}`,
    inputSchema: loose(EXERCISE_FIELDS), annotations: Writes,
  }, create("exercise"));
  server.registerTool("program_create", {
    description: "Neues Programm aus Übungen liefern (Schritte verweisen per Kennung auf Übungen; entweder rounds mit steps oder Teile parts mit eigener Rundenzahl; Schritte nach Zeit workSeconds oder Wiederholungen reps, optional bothSides); vorher forms und catalog lesen und Henning bestätigen lassen",
    inputSchema: loose(PROGRAM_FIELDS), annotations: Writes,
  }, create("program"));
  server.registerTool("breath_create", {
    description: "Neue Atemübung oder Meditation liefern (entweder flach mit Ein-, Halte- und Ausatemzeiten in Sekunden und rounds oder als Folge sections mit bis zu 30 Abschnitten: Atem, Stille mit Dauer und Glocken (auch leise), Halten bis Tippen, je Abschnitt optional ein Titel und ein Satz, Runden der Folge; optional display circle und endGong für den Schlussgong); vorher forms lesen und Henning bestätigen lassen",
    inputSchema: loose(BREATH_FIELDS), annotations: Writes,
  }, create("breath"));
  server.registerTool("reminder_create", {
    description: "Neue smarte Erinnerung liefern (Uhrzeit, Wochentage, Rückblick in Stunden, Ziel; höchstens sechs von Claude gleichzeitig); target ist optional, ohne target gilt kein Rückblick; vorher forms lesen und Henning bestätigen lassen",
    inputSchema: loose(REMINDER_FIELDS), annotations: Writes,
  }, create("reminder"));
  server.registerTool("challenge_create", {
    description: "Neue Challenge auf Zeit liefern: 1 bis 6 Stufen, je Impuls-Stufe ein Achtsamkeits-Impuls je Tag (Impulse laden ein und bewerten nicht) oder, mit kind question, eine eigene Frage je Tag mit Antwort als Notiz oder Ziel-Stufe mit Tagesziel (Minuten Meditation/Workout oder ein Tracker); vorher forms lesen und Henning bestätigen lassen",
    inputSchema: loose(CHALLENGE_FIELDS), annotations: Writes,
  }, create("challenge"));
  server.registerTool("tracker_create", {
    description: "Neue Gewohnheit (Tracker) liefern: Zähler, Ja/Nein, Stufen, Bewusstsein oder Vermeiden, ohne Kopplung an Apple Health, oder eine Karte mit Frage (text, answer Skala 1 bis 5 oder Notiz, fulfilled), täglich oder mit rhythm {unit week, times 1 bis 7} einige Male pro Woche, oder eine Karte, die sich selbst füllt (answer {type auto, goal}, nur mit rhythm); höchstens zwei neue Gewohnheiten gleichzeitig anstoßen (overview.building); vorher forms lesen und Henning bestätigen lassen",
    inputSchema: loose(TRACKER_FIELDS), annotations: Writes,
  }, create("tracker"));
  server.registerTool("meditation_text_set", {
    description: "Den Satz über dem Ring der freien Meditation setzen (Satz oder Mantra im Meditations-Tab, eine Zeile, 1 bis 300 Zeichen); nur auf ausdrückliche Bitte von Henning, nie von dir aus; ersetzt seinen Satz, item_withdraw stellt den vorigen wieder her; den aktuellen Satz zeigt overview; vorher Henning den Wortlaut bestätigen lassen",
    inputSchema: loose({ text: field("Pflicht: der Satz, eine Zeile, 1 bis 300 Zeichen") }), annotations: Writes,
  }, create("meditationText"));
  server.registerTool("item_update", {
    description: "Einen eigenen Baustein von Claude ändern: neue vollständige Fassung in fields; basedOnRevision ist die Fassung, die du zuletzt mit show gelesen hast",
    inputSchema: z.looseObject({
      itemId: field("Pflicht: Kennung des Bausteins (claude.…)"), basedOnRevision: field("Pflicht: zuletzt gelesene Fassung, ganze Zahl"), why: WHY,
      fields: field("Pflicht: vollständige neue Fassung wie bei der Erstellung, ohne why und package (das Paket bleibt)"),
    }), annotations: Writes,
  }, guarded<Doc>((owner, args) => updateItem(pool, owner, args)));
  server.registerTool("item_withdraw", {
    description: "Einen eigenen Baustein oder ein ganzes Paket von Claude zurückziehen (genau eins von itemId oder package); wartende Lieferungen werden überholt, nichts wird gelöscht",
    inputSchema: z.looseObject({ itemId: field("Kennung des Bausteins (claude.…), oder"), package: field("Paketname, nicht beides"), why: WHY }),
    annotations: Writes,
  }, guarded<Doc>((owner, args) => withdrawItem(pool, owner, args)));
  server.registerTool("wish_report", {
    description: "Einen Wunsch für Henning festhalten, den kein Werkzeug erfüllt (Text 1 bis 1000 Zeichen, Kontext optional bis 300)",
    inputSchema: z.looseObject({ text: field("Pflicht: der Wunsch"), context: field("Optional: Anlass, höchstens 300 Zeichen") }), annotations: Writes,
  }, guarded<Doc>((owner, args) => reportWish(pool, owner, args)));
}
