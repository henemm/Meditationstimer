// Verträge für die Lesewerkzeuge (B2a-4): der Bauplan wird aus dem Lieferformat abgeleitet (eine einzige Quelle der Grenzen),
// die eingebauten Übungen kommen aus dem Katalog. Im Image liegen beide unter /app/Contracts, im Repo an derselben Stelle relativ zu server/.
import { readFileSync } from "node:fs";
import { join } from "node:path";

const contracts = join(import.meta.dirname, "..", "..", "Contracts");
const schema = JSON.parse(readFileSync(join(contracts, "schema", "delivery-v1.schema.json"), "utf8"));

export type CatalogExercise = { id: string; name: string; category: string };
export const builtinExercises: CatalogExercise[] =
  JSON.parse(readFileSync(join(contracts, "catalog", "builtin-exercises.json"), "utf8")).exercises;

export const CATEGORY_NAMES: Record<string, string> = {
  strength: "Kraft", stretching: "Dehnung", core: "Core", cardio: "Cardio", legs: "Beine", upperBody: "Oberkörper",
  fullBody: "Ganzkörper", warmup: "Aufwärmen", cooldown: "Cool-Down",
};

type Node = Record<string, any>;

// Einen "$ref" auf "#/$defs/…" auflösen; alles andere bleibt, wie es ist.
function resolve(node: Node): Node {
  const ref: unknown = node.$ref;
  return typeof ref === "string" ? resolve(schema.$defs[ref.replace("#/$defs/", "")]) : node;
}

// Das Feld in knapper Form: Typ, Grenzen, erlaubte Werte, bei Listen die Felder der Einträge.
function describe(name: string, node: Node, required: boolean): Node {
  const def = resolve(node);
  const values: unknown[] | undefined = def.enum ?? (def.const === undefined ? undefined : [def.const]);
  const field: Node = { name, required, type: values !== undefined ? "enum" : def.type };
  for (const key of ["minimum", "maximum", "minLength", "maxLength", "minItems", "maxItems"]) {
    if (def[key] !== undefined) field[key] = def[key];
  }
  if (values !== undefined) field.values = values;
  if (def.type === "array") field.items = fieldsOf(resolve(def.items));
  // Verschachtelte Objekte (Stufe, Inhalt, Impuls der Challenge) werden mit ihren Feldern gezeigt; Listen von Objekten ebenso.
  if (def.type === "object" && (def.properties !== undefined || def.allOf !== undefined)) field.fields = fieldsOf(def);
  return field;
}

// Bedingte Felder (allOf → if/then): zusätzlich zu den festen Feldern, mit dem Hinweis, wann sie gelten; schon bekannte Namen bleiben unberührt.
function conditionalFields(def: Node, known: Set<string>): Node[] {
  const out: Node[] = [];
  for (const branch of def.allOf ?? []) {
    const then: Node = branch.then ?? {};
    const [key, cond] = Object.entries<Node>(branch.if?.properties ?? {})[0] ?? [];
    const values: unknown[] | undefined = cond?.const === undefined ? cond?.enum : [cond.const];
    for (const [name, node] of Object.entries<Node>(then.properties ?? {})) {
      if (known.has(name) || Object.keys(node).length === 0) continue;
      known.add(name);
      const when = key === undefined || values === undefined ? {} : { when: `${key} = ${values.join(" | ")}` };
      out.push({ ...describe(name, node, (then.required ?? []).includes(name)), ...when });
    }
  }
  return out;
}

function fieldsOf(def: Node, skip: string[] = []): Node[] {
  const required: string[] = def.required ?? [];
  const fixed = Object.entries<Node>(def.properties ?? {})
    .filter(([name]) => !skip.includes(name))
    .map(([name, node]) => describe(name, node, required.includes(name)));
  return [...fixed, ...conditionalFields(def, new Set(Object.keys(def.properties ?? {})))];
}

export type FormKind = "exercise" | "program" | "breath" | "reminder" | "challenge" | "tracker" | "withdrawal";
export const FORM_KINDS: [FormKind, ...FormKind[]] = ["exercise", "program", "breath", "reminder", "challenge", "tracker", "withdrawal"];

const ASSIGNED = ["kind", "itemId", "revision"];
// #341: gleicher Wortlaut im Bauplan (forms) und in der Schrittbeschreibung der Werkzeuge (mcp.ts).
export const BOTH_SIDES_HELP = "Einseitige Übungen (eine Körperseite nach der anderen) als einen Schritt mit bothSides: true liefern, nie als zwei Schritte links und rechts; "
  + "workSeconds und reps gelten je Seite, den Wechsel von 5 s macht die App selbst; "
  + "deshalb in Anleitung und Hinweis keinen Seitenwechsel verlangen (nicht „nach der Hälfte die Seite wechseln“)";
export const ONE_SIDE_HELP = "Bei einer einseitigen Übung beschreibt die Anleitung eine Seite; Anleitung und Hinweise dürfen keinen Seitenwechsel verlangen "
  + "(nicht „nach der Hälfte die Seite wechseln“), den macht die App über bothSides: true im Programm";
const NOTES: Record<FormKind, string> = {
  exercise: `Kennung (itemId), Fassung (revision) und Zeitpunkt vergibt der Dienst. ${ONE_SIDE_HELP}.`,
  program: "Kennung (itemId), Fassung (revision) und Zeitpunkt vergibt der Dienst. Schritte verweisen auf Übungen per Kennung (exerciseId). "
    + `${BOTH_SIDES_HELP}.`,
  breath: "Kennung (itemId), Fassung (revision) und Zeitpunkt vergibt der Dienst.",
  reminder: "Kennung (itemId), Fassung (revision) und Zeitpunkt vergibt der Dienst. Uhrzeit hh:mm in Ortszeit des Geräts; weekdays aus monday bis sunday, ohne Doppelte; "
    + "message gern als Wenn-dann-Satz; target ist optional: ohne target gilt kein Rückblick (lookbackHours entfällt), die Erinnerung öffnet die App ohne Sprungziel; "
    + "mit target ist lookbackHours Pflicht, 1 bis 24; target: {type: meditation | breath | workout | card, itemId} öffnet genau diesen Inhalt "
    + "(card = Karte eines Trackers unter „Heute“; ist er am Tag schon erledigt, entfällt die Erinnerung), {type: challenge, itemId} einen Stufenplan (Regeln unten), sonst Bestand {type: meditation | noalc}, "
    + "{type: workout, programId?} oder {type: breath, breathId}; itemId nie zusammen mit programId oder breathId; Ziele müssen es geben: "
    + "itemId im target kommt aus der Antwort der Lieferung (itemId) oder aus catalog, nie selbst ausdenken. "
    + "Stufenplan als Ziel (challenge): nicht beendet oder zurückgenommen; ist der letzte Plantag vorbei, kommt keine Mitteilung mehr; er darf in derselben Lieferung stehen. "
    + "Die Erinnerung kommt nur an den Tagen des Plans, vom ersten bis zum letzten, an den gewählten Wochentagen; ist der Tag im Plan schon erledigt, entfällt sie. "
    + "Nach dem letzten Plantag kommt nichts mehr, sie belegt aber weiter einen der sechs Plätze, bis du sie mit item_withdraw zurückziehst. "
    + "lookbackHours ist auch hier Pflicht, hat aber keine Wirkung. "
    + "Höchstens sechs Erinnerungen von Claude gleichzeitig.",
  challenge: "Kennung (itemId), Fassung (revision) und Zeitpunkt vergibt der Dienst. 1 bis 6 Stufen, zusammen höchstens 90 Tage; je Stufe days 1 bis 90 und content: "
    + "{type: impulses, impulses} (genau so viele Impulse wie Tage, einer je Tag in Tagesreihenfolge: text, moment day oder evening, question optional; oder kind question: dann ist text die Frage des Tages (eigene Frage je Tag, Antwort als Notiz) und question verboten) oder "
    + "{type: goal, goal}: goal {type: meditation | workout, minutes 1 bis 180} oder {type: tracker, trackerId} (trackerId aus catalog kind tracker, einer eigenen Lieferung, "
    + "oder builtin.noalc für den eingebauten NoAlc-Tracker, der immer bekannt ist). Ein Tag gilt als erreicht, wenn die Minuten erreicht sind bzw. der Tag beim Tracker nach dessen Regeln gelungen ist. "
    + "startDate JJJJ-MM-TT, frühestens der Tag vor dem Liefertag, höchstens 30 Tage danach. Ausgelassene Tage sind neutral.",
  tracker: "Kennung (itemId), Fassung (revision) und Zeitpunkt vergibt der Dienst. Wie der Bildschirm „Eigener Tracker“, ohne Kopplung an Apple Health. "
    + "type good: mode counter (dailyGoal 1 bis 100), yesNo oder levels; type saboteur: mode awareness, avoidance oder levels. levels nur bei mode levels (2 bis 5 Stufen, "
    + "mindestens eine mit effect success), joker und dayStartHour nur bei levels. Karte mit Frage: text (Frage, 1 bis 300 Zeichen) und answer {type scale (Skala 1 bis 5, min und max weglassen oder genau 1 und 5, note true oder false für die freiwillige Notiz) oder note (nur Notiz)}, optional fulfilled {rule entered | atLeast | atMost, value 1 bis 5 nur bei atLeast/atMost mit Skala und rhythm}; mit answer entfallen mode, levels, dailyGoal, joker, dayStartHour, ohne answer sind text, fulfilled und rhythm verboten. Eine Karte (answer) gibt es nur bei type good; bei saboteur wird answer abgelehnt (good setzen oder answer weglassen). "
    + "Rhythmus: ohne rhythm ist die Karte täglich; rhythm {unit week, times 1 bis 7} heißt so viele Tage pro Woche (unit day gibt es nicht, für täglich rhythm weglassen). Die Karte zeigt den Wochenstand; ausgelassene Tage sind neutral, es gibt kein „verfehlt“ und keine Serie. Ein Tag zählt nach fulfilled: entered = Eintrag vorhanden (Vorgabe), atLeast/atMost = Skalenwert mindestens/höchstens value (nur mit rhythm, an täglicher Karte abgelehnt). "
    + "Karte, die sich selbst füllt: answer {type auto, goal}, nur bei type good und nur mit rhythm (für „jeden Tag“ times 7); goal {type meditation | workout, minutes 1 bis 180} (Tagessumme der Minuten) oder {type tracker, trackerId} (Tag beim Tracker gelungen; trackerId aus catalog kind tracker oder builtin.noalc); text, fulfilled, note, min und max sind bei auto verboten, die Karte trägt den Namen. Vorhandene Tracker änderst du nicht; höchstens zwei neue Gewohnheiten gleichzeitig (overview.building).",
  withdrawal: "Genau eines von itemId oder packageId.",
};

// Bauplan: je Art die Felder mit Pflicht, Typ, Grenzen und erlaubten Werten; Kategorien mit deutschem Namen.
export function buildForms(kind?: FormKind): Node {
  const kinds = kind === undefined ? FORM_KINDS : [kind];
  const forms = Object.fromEntries(kinds.map((k) => [k, {
    note: NOTES[k], fields: fieldsOf(resolve({ $ref: `#/$defs/${k}` }), k === "withdrawal" ? ["kind"] : ASSIGNED),
  }]));
  const showCategories = kind === undefined || kind === "exercise";
  return {
    forms,
    ...(showCategories ? { categories: Object.entries(CATEGORY_NAMES).map(([id, name]) => ({ id, name })) } : {}),
    note: "Texte ohne Steuerzeichen; symbol ist ein Emoji ohne Buchstaben und Ziffern.",
  };
}
