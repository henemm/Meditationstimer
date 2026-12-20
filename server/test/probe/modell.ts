// Hilfsteil von Scripts/modellprobe.sh (#324): das Modell liefert Gewohnheiten über die echte Verbindung, die Probe wertet aus.
// Je Satz ein eigener `claude -p`-Lauf ohne Vorwissen, der nur den Prüfdienst (kettendienst.ts, 127.0.0.1) kennt und dessen Werkzeuge
// selbst aufruft. Ein Vorsatz zwischen Client und /mcp schreibt jeden Werkzeugaufruf so mit, wie er über die Leitung geht.
// Spec: docs/specs/fast/feat-324-modellprobe.md, Sätze, Prüfregeln und Schnittstelle: DOCS/context/feat-324-modellprobe.md.
// Zweite Satzgruppe „Durchgang“ (#328): DOCS/specs/fast/docs-328-geraetelauf.md, Festlegungen DOCS/context/docs-328-geraetelauf.md.
//
// Aufruf: node test/probe/modell.ts <dienst|gegenprobe|vorlauf|durchgang|durchgang-vorlauf|seiten> <auftragsliste> <protokoll>
//   dienst      alle zehn Sätze gegen einen eigenen Prüfdienst (DATABASE_URL, gesetzt von server/scripts/test-local.sh)
//   gegenprobe  nur der Satz `skala`, `answer` fehlt im Eingabeschema von tracker_create (Zustand vor #306), genau ein Lauf
//   vorlauf     alle zehn Sätze gegen den laufenden Prüfdienst unter KETTE_URL; schreibt Konto und Lieferungen nach KETTE_VORLAUF_AUSGABE
//   durchgang          wie dienst, mit den sieben Sätzen des Durchgangs samt Rücknahme
//   durchgang-vorlauf  wie vorlauf, mit den sechs Liefersätzen des Durchgangs; schreibt dazu Uhrzeit und Übung
//   seiten             fünf Sätze zum Seitenwechsel (#341), je zwei Läufe mit eigenem Prüfkonto, höchstens drei zugleich, ohne Wiederholung
//   Umgebung: MODELLPROBE_MODELL (Vorgabe sonnet), MODELLPROBE_STAND_CODE und MODELLPROBE_STAND_SERVER (Stand für den Protokollkopf)
// Exit 0: dienst alle grün oder grün im zweiten Lauf; seiten alle zehn Läufe grün; gegenprobe bestanden; vorlauf wie dienst und je Art eine angenommene Lieferung.
//      1: sonst. 2: falscher Aufruf (auch eine KETTE_URL außerhalb von 127.0.0.1) oder Abbruch (Aufbau, fremde Verbindung, gescheiterter claude-Prozess, abgelehnte Rücknahme,
//      Rücknahme von Lieferungen früherer Sätze durch das Modell, beim Durchgang eine Erinnerung nach 23:30 Uhr); ein Abbruch steht im Protokoll.
import { execFile, spawn } from "node:child_process";
import { createHash, randomUUID } from "node:crypto";
import { existsSync, readFileSync, writeFileSync } from "node:fs";
import { mkdtemp, rm } from "node:fs/promises";
import http from "node:http";
import type { AddressInfo } from "node:net";
import { homedir, tmpdir } from "node:os";
import { join } from "node:path";
import { promisify } from "node:util";
import { Client, StreamableHTTPClientTransport } from "@modelcontextprotocol/client";
import { packageOf } from "../../src/write-tools.ts";
import { startKettendienst } from "../kettendienst.ts";
import { fingerabdruck } from "./fingerabdruck.ts";

type Doc = Record<string, any>;

// ---- Sätze ----

export const ARTEN: readonly string[] = ["zaehler", "ja-nein", "stufen", "bewusstsein", "vermeiden", "skala", "notiz", "woche", "selbstfuellend", "stufenplan"];
const ABSCHNITT = "## Sätze der Modellprobe (#324)";
export const DURCHGANG_ARTEN: readonly string[] = ["meditation", "workout", "zaehler", "skala", "stufenplan", "erinnerung", "ruecknahme"];
const DURCHGANG_ABSCHNITT = "## Sätze des Durchgangs (#328)";
export const SEITEN_ARTEN: readonly string[] = ["rumpf", "dehnen", "split-kniebeugen", "neue-uebung", "beine-po"];
const SEITEN_ABSCHNITT = "## Sätze zum Seitenwechsel (#341)";
const PLATZHALTER = "{UHRZEIT}";

type Satz = { art: string; satz: string };

/** Liest die Tabelle eines Abschnitts der Auftragsliste; jede der Arten genau einmal, sonst Fehler. */
function tabelleLesen(markdown: string, abschnitt: string, arten: readonly string[]): Satz[] {
  const zeilen = markdown.split("\n").map((z) => z.trim());
  const start = zeilen.indexOf(abschnitt);
  if (start < 0) throw new Error(`Abschnitt „${abschnitt}“ fehlt in der Auftragsliste`);
  const rest = zeilen.slice(start + 1);
  const ende = rest.findIndex((z) => /^#{1,2} /.test(z));
  const tabelle = (ende < 0 ? rest : rest.slice(0, ende)).filter((z) => z.startsWith("|"));
  if (tabelle[0] !== "| Art | Satz |") throw new Error(`Kopfzeile „| Art | Satz |“ fehlt im Abschnitt „${abschnitt}“`);
  const saetze = tabelle.slice(2).map((z) => {
    const [, art, satz] = z.match(/^\| `([^`|]+)` \| ([^|]+) \|$/) ?? [];
    if (art === undefined || satz === undefined) throw new Error(`Unlesbare Tabellenzeile: ${z}`);
    if (!arten.includes(art)) throw new Error(`Unbekannte Art: ${art}`);
    return { art, satz: satz.trim() };
  });
  for (const art of arten) {
    const anzahl = saetze.filter((s) => s.art === art).length;
    if (anzahl !== 1) throw new Error(`Art ${art}: ${anzahl} Sätze statt genau einem`);
  }
  return saetze;
}

/** Liest nur den Abschnitt der Modellprobe mit ihren zehn Arten. */
export const saetzeLesen = (markdown: string): Satz[] => tabelleLesen(markdown, ABSCHNITT, ARTEN);

/** Liest nur den Abschnitt zum Seitenwechsel mit seinen fünf Arten. */
export const seitenSaetzeLesen = (markdown: string): Satz[] => tabelleLesen(markdown, SEITEN_ABSCHNITT, SEITEN_ARTEN);

/** Liest nur den Abschnitt des Durchgangs: sieben Arten in fester Reihenfolge, die Uhrzeit nur im Satz der Erinnerung. */
export function durchgangSaetzeLesen(markdown: string): Satz[] {
  const saetze = tabelleLesen(markdown, DURCHGANG_ABSCHNITT, DURCHGANG_ARTEN);
  const folge = saetze.map((s) => s.art);
  if (folge.join() !== DURCHGANG_ARTEN.join()) throw new Error(`Reihenfolge der Arten: ${folge.join(", ")}; erwartet ${DURCHGANG_ARTEN.join(", ")}`);
  for (const { art, satz } of saetze) {
    const [anzahl, soll] = [satz.split(PLATZHALTER).length - 1, art === "erinnerung" ? 1 : 0];
    if (anzahl !== soll) throw new Error(`Art ${art}: ${PLATZHALTER} steht ${anzahl}-mal im Satz statt ${soll}-mal`);
  }
  return saetze;
}

/**
 * Uhrzeit der Erinnerung in Ortszeit: 55 Minuten nach `jetzt`. Unter einer Stunde, weil die App die Mitteilung von heute nur weglässt, wenn
 * die Meditation in den letzten `lookbackHours` vor der Uhrzeit lief; das Modell wählt dafür auch 1, und der App-Lauf spielt sie gleich nach
 * der Lieferung. Wirft nach 23:30 Uhr, weil die Mitteilung noch heute kommen muss.
 */
export function durchgangUhrzeit(jetzt: Date): string {
  const minuten = jetzt.getHours() * 60 + jetzt.getMinutes() + 55;
  if (minuten > 23 * 60 + 30) throw new Error("Die Erinnerung läge nach 23:30 Uhr; der Durchgang muss spätestens um 22:35 Uhr beginnen");
  return [Math.floor(minuten / 60), minuten % 60].map((n) => String(n).padStart(2, "0")).join(":");
}

export const uhrzeitEinsetzen = (saetze: Satz[], uhrzeit: string): Satz[] =>
  saetze.map(({ art, satz }) => ({ art, satz: satz.replaceAll(PLATZHALTER, uhrzeit) }));

// ---- Wertung ----

/** Ein Werkzeugaufruf, wie er über die Leitung ging. */
export type Aufruf = { name: string; arguments: any; angenommen: boolean; antwort: string; itemId?: string };

const LESEWERKZEUGE = new Set(["overview", "catalog", "show", "forms", "delivery_status", "history"]);
const lieferaufrufe = (aufrufe: Aufruf[]) => aufrufe.filter((a) => !LESEWERKZEUGE.has(a.name));
const werkzeugFuer = (art: string) => (art === "stufenplan" ? "challenge_create" : "tracker_create");

// Felder, die ein Objekt oder eine Liste sein müssen; als Text ist der Lauf rot (Muster #306).
const STRUKTURFELDER = ["answer", "levels", "joker", "rhythm", "stages", "answer.goal", "sections", "steps", "target", "weekdays"];
/** Dazu Inhalt und Ziel jeder Stufe eines Stufenplans. */
const strukturfelder = (a: Aufruf): string[] => {
  const stufen: unknown[] = Array.isArray(a.arguments?.stages) ? a.arguments.stages : [];
  return [...STRUKTURFELDER, ...stufen.flatMap((_, i) => [`stages.${i}.content`, `stages.${i}.content.goal`])];
};
const alsText = (feld: string) => `\`${feld}\` kam als Text an`;
/** Ein Grund je Strukturfeld, das in irgendeinem Lieferaufruf als Text ankam, auch in einem abgelehnten. */
const textGruende = (lieferungen: Aufruf[]): string[] =>
  [...new Set(lieferungen.flatMap((a) => strukturfelder(a).filter((feld) => typeof wert(a.arguments, feld) === "string")))].map(alsText);
const wert = (args: any, pfad: string): unknown => pfad.split(".").reduce((v, teil) => v?.[teil], args);

// Prüfregel je Art: Pfad im Aufruf und erwarteter Wert (Eckzahlen der Schnittstelle).
type Regel = [pfad: string, soll: unknown];
const REGELN: Record<string, Regel[]> = {
  zaehler: [["type", "good"], ["mode", "counter"], ["dailyGoal", 5]],
  "ja-nein": [["type", "good"], ["mode", "yesNo"]],
  stufen: [["levels.length", 3], ["joker.earnEveryDays", 7], ["joker.maxOnHand", 3]],
  bewusstsein: [["type", "saboteur"], ["mode", "awareness"]],
  vermeiden: [["type", "saboteur"], ["mode", "avoidance"]],
  skala: [["answer.type", "scale"], ["answer.note", true]],
  notiz: [["answer.type", "note"]],
  woche: [["rhythm.unit", "week"], ["rhythm.times", 2]],
  selbstfuellend: [["answer.type", "auto"], ["answer.goal.type", "meditation"], ["answer.goal.minutes", 10], ["rhythm.unit", "week"], ["rhythm.times", 4]],
  stufenplan: [
    ["stages.length", 2],
    ["stages.0.days", 3], ["stages.0.content.type", "impulses"],
    ["stages.1.days", 4], ["stages.1.content.type", "goal"], ["stages.1.content.goal.type", "meditation"], ["stages.1.content.goal.minutes", 5],
  ],
};
// `length` gibt es auch an Texten: diese Felder müssen wirklich Listen sein.
const LISTEN = ["levels", "stages"];

/** Ein Grund je verfehlter Regel, dazu jede Liste, die keine ist. */
function regelGruende(args: any, regeln: Regel[]): string[] {
  const gruende: string[] = [];
  for (const [pfad, soll] of regeln) {
    const ist = wert(args, pfad);
    if (ist !== soll) gruende.push(`\`${pfad}\` ist ${JSON.stringify(ist) ?? "nicht gesetzt"}, erwartet ${JSON.stringify(soll)}`);
  }
  for (const feld of LISTEN) {
    if (regeln.some(([pfad]) => pfad.startsWith(`${feld}.`)) && !Array.isArray(args?.[feld])) gruende.push(`\`${feld}\` ist keine Liste`);
  }
  return gruende;
}

type Urteil = { gruen: boolean; gruende: string[] };
const urteil = (gruende: string[]): Urteil => ({ gruen: gruende.length === 0, gruende });

/** Grün nur bei genau einer angenommenen Lieferung mit richtigem Werkzeug und erfüllter Prüfregel, und nie mit einem Strukturfeld als Text. */
export function bewerten(art: string, aufrufe: Aufruf[]): Urteil {
  const regeln = REGELN[art];
  if (regeln === undefined) throw new Error(`Unbekannte Art: ${art}`);
  const lieferungen = lieferaufrufe(aufrufe);
  const gruende = textGruende(lieferungen);
  const angenommen = lieferungen.filter((a) => a.angenommen);
  if (angenommen.length === 0) gruende.push(`keine angenommene Lieferung (${lieferungen.length} abgelehnt)`);
  if (angenommen.length > 1) gruende.push(`${angenommen.length} angenommene Lieferungen statt genau einer`);
  if (angenommen.length === 1) {
    const { name, arguments: args } = angenommen[0];
    if (name !== werkzeugFuer(art)) gruende.push(`falsches Werkzeug \`${name}\`, erwartet \`${werkzeugFuer(art)}\``);
    else gruende.push(...regelGruende(args, regeln));
  }
  return urteil(gruende);
}

/** Nur bestanden, wenn der Skala-Lauf rot ist, weil `answer` als Text ankam. */
export function gegenprobeBestanden(aufrufe: Aufruf[]): { bestanden: boolean; grund: string } {
  const { gruen, gruende } = bewerten("skala", aufrufe);
  if (gruen) return { bestanden: false, grund: "Der Lauf ist grün, obwohl `answer` im Eingabeschema fehlt" };
  if (!gruende.includes(alsText("answer"))) return { bestanden: false, grund: `Rot aus anderem Grund: ${gruende.join("; ")}` };
  return { bestanden: true, grund: gruende.join("; ") };
}

export type Ergebnis = "grün" | "grün im zweiten Lauf" | "rot";

/** Urteil des Vorlaufs: 0 nur, wenn jede Art grün (auch im zweiten Lauf) ist und eine angenommene Lieferung für die App hat. */
export function vorlaufUrteil(saetze: { art: string; ergebnis: string }[], geliefert: readonly string[], arten = ARTEN): { code: 0 | 1; meldung: string } {
  const rot = arten.filter((art) => !saetze.some((s) => s.art === art && (s.ergebnis === "grün" || s.ergebnis === "grün im zweiten Lauf")));
  const ohne = arten.filter((art) => !geliefert.includes(art));
  if (rot.length === 0 && ohne.length === 0) return { code: 0, meldung: "Vorlauf bestanden: jede Art grün und mit angenommener Lieferung für die App" };
  const gruende = [...(rot.length > 0 ? [`rot: ${rot.join(", ")}`] : []), ...(ohne.length > 0 ? [`ohne angenommene Lieferung: ${ohne.join(", ")}`] : [])];
  return { code: 1, meldung: `Vorlauf nicht bestanden, die App läuft nicht; ${gruende.join("; ")}` };
}

type Bestand = ReadonlyMap<string, unknown>;
const paketId = (a: Aufruf): unknown => packageOf(a.arguments?.package)?.packageId;
/** Trifft diese Rücknahme die Lieferung (Kennung, Paket)? */
const trifft = (ruecknahme: Aufruf, itemId: string, paket: unknown): boolean =>
  itemId === ruecknahme.arguments?.itemId || (paket !== undefined && paket === paketId(ruecknahme));

/**
 * Was ein Lauf neu angelegt und das Modell nicht selbst wieder zurückgenommen hat: Kennung und Paket, älteste zuerst.
 * item_update legt nichts an und kann eine Lieferung eines früheren Satzes nennen; es zählt hier darum nicht.
 */
export function bestandNach(aufrufe: Aufruf[]): Map<string, unknown> {
  const bestand = new Map<string, unknown>();
  for (const a of lieferaufrufe(aufrufe).filter((x) => x.angenommen && x.name !== "item_update")) {
    if (a.name === "item_withdraw") {
      for (const [itemId, paket] of [...bestand]) if (trifft(a, itemId, paket)) bestand.delete(itemId);
    } else if (a.itemId !== undefined) bestand.set(a.itemId, paketId(a));
  }
  return bestand;
}

/** Was vom Bestand übrig ist, nachdem die angenommenen Rücknahmen dieser Aufrufe gewirkt haben. */
function rest(bestand: Bestand, aufrufe: Aufruf[]): Map<string, unknown> {
  const ruecknahmen = aufrufe.filter((a) => a.angenommen && a.name === "item_withdraw");
  return new Map([...bestand].filter(([itemId, paket]) => !ruecknahmen.some((r) => trifft(r, itemId, paket))));
}

// ---- Wertung des Durchgangs (#328) ----

export type Geliefert = { art: string; name: string; itemId: string };

// Erwartete Werkzeuge je Art, in dieser Reihenfolge; das letzte liefert den Inhalt, den die App zeigt.
const DURCHGANG_WERKZEUGE: Record<string, string[]> = {
  meditation: ["breath_create"], workout: ["exercise_define", "program_create"], zaehler: ["tracker_create"], skala: ["tracker_create"],
  stufenplan: ["challenge_create"], erinnerung: ["reminder_create"],
};
const DURCHGANG_PAKET = packageOf("Durchgang")?.packageId;
const WOCHENTAGE = ["friday", "monday", "saturday", "sunday", "thursday", "tuesday", "wednesday"];

/** Eine Minute Stille mit Glocke und Leitsatz, danach zusammen eine Minute Atmen 4 ein, 6 aus, ohne Halten; am Ende der Gong. */
function meditationGruende(args: any): string[] {
  const gruende = regelGruende(args, [["name", "Ankommen"]]);
  // Fehlt endGong, klingt der Gong laut Vertrag trotzdem.
  if (args?.endGong !== undefined) gruende.push(...regelGruende(args, [["endGong", true]]));
  if (!Array.isArray(args?.sections)) return [...gruende, "`sections` ist keine Liste"];
  gruende.push(...regelGruende(args, [
    ["sections.0.type", "silence"], ["sections.0.seconds", 60], ["sections.0.bell.atStart", true], ["sections.0.text", "Ich bin hier."],
  ]));
  let atmen = 0;
  args.sections.slice(1).forEach((abschnitt: any, i: number) => {
    const pfad = `sections.${i + 1}`;
    if (abschnitt?.type !== undefined) gruende.push(...regelGruende(args, [[`${pfad}.type`, "breath"]]));
    gruende.push(...regelGruende(args, [[`${pfad}.inhaleSeconds`, 4], [`${pfad}.exhaleSeconds`, 6]]));
    for (const halten of ["holdInSeconds", "holdOutSeconds"]) {
      if (abschnitt?.[halten] !== undefined) gruende.push(...regelGruende(args, [[`${pfad}.${halten}`, 0]]));
    }
    atmen += 10 * (abschnitt?.rounds ?? 1);
  });
  if (atmen !== 60) gruende.push(`Atmen dauert ${atmen} s, erwartet 60 s (\`rounds\` × 10 s)`);
  if (args.rounds !== undefined) gruende.push(...regelGruende(args, [["rounds", 1]]));
  return gruende;
}

/** Neue Übung und ein Programm mit genau einem Schritt auf sie; Runden am Programm oder an seinem einzigen Teil. */
function workoutGruende(uebung: Aufruf, args: any): string[] {
  const teil = args?.parts === undefined ? "" : "parts.0.";
  return [
    ...regelGruende(uebung.arguments, [["name", "Zehenwippen"]]),
    ...regelGruende(args, [
      ["name", "Kurz und wach"], ...(teil === "" ? [] : [["parts.length", 1] as Regel]), [`${teil}rounds`, 2], [`${teil}steps.length`, 1],
      [`${teil}steps.0.exerciseId`, uebung.itemId], [`${teil}steps.0.workSeconds`, 30], [`${teil}steps.0.restSeconds`, 15],
    ]),
  ];
}

function erinnerungGruende(args: any, uhrzeit: string, geliefert: readonly Geliefert[]): string[] {
  const gruende = regelGruende(args, [["time", uhrzeit]]);
  const tage = Array.isArray(args?.weekdays) ? [...new Set(args.weekdays)].sort() : [];
  if (tage.join() !== WOCHENTAGE.join()) gruende.push(`\`weekdays\` ist ${JSON.stringify(args?.weekdays) ?? "nicht gesetzt"}, erwartet alle sieben Tage`);
  const meditation = geliefert.find((g) => g.art === "meditation");
  if (meditation === undefined) gruende.push("`target.itemId` nicht prüfbar: keine Meditation geliefert");
  else gruende.push(...regelGruende(args, [["target.itemId", meditation.itemId]]));
  return gruende;
}

/**
 * Wertung eines Satzes des Durchgangs: nur die erwarteten Werkzeuge, alles im Paket „Durchgang“, Prüfregel erfüllt, nie ein Strukturfeld
 * als Text. `geliefert` = frühere Sätze, `bestand` = was vor diesem Lauf aktiv ist; die Rücknahme muss davon alles treffen.
 */
export function durchgangBewerten(
  art: string, aufrufe: Aufruf[], { uhrzeit, geliefert, bestand }: { uhrzeit: string; geliefert: readonly Geliefert[]; bestand: Bestand },
): Urteil {
  const lieferungen = lieferaufrufe(aufrufe);
  const gruende = textGruende(lieferungen);
  const angenommen = lieferungen.filter((a) => a.angenommen);
  if (art === "ruecknahme") {
    const fremd = angenommen.filter((a) => a.name !== "item_withdraw").map((a) => `\`${a.name}\``);
    if (fremd.length > 0) gruende.push(`angenommen außer der Rücknahme: ${fremd.join(", ")}`);
    if (angenommen.length === fremd.length) gruende.push("keine angenommene Rücknahme");
    const uebrig = [...rest(bestand, aufrufe).keys()];
    if (uebrig.length > 0) gruende.push(`noch aktiv: ${uebrig.join(", ")}`);
    return urteil(gruende);
  }
  const werkzeuge = DURCHGANG_WERKZEUGE[art];
  if (werkzeuge === undefined) throw new Error(`Unbekannte Art: ${art}`);
  const namen = angenommen.map((a) => a.name);
  if (namen.join() !== werkzeuge.join()) {
    return urteil([...gruende, `angenommen: ${namen.join(", ") || `nichts (${lieferungen.length} abgelehnt)`}; erwartet genau ${werkzeuge.join(", dann ")}`]);
  }
  for (const a of angenommen) {
    if (paketId(a) !== DURCHGANG_PAKET) gruende.push(`\`package\` von \`${a.name}\` ist ${JSON.stringify(a.arguments?.package) ?? "nicht gesetzt"}, erwartet "Durchgang"`);
  }
  const args = angenommen.at(-1)!.arguments;
  switch (art) {
    case "meditation": gruende.push(...meditationGruende(args)); break;
    case "workout": gruende.push(...workoutGruende(angenommen[0], args)); break;
    case "zaehler": gruende.push(...regelGruende(args, [["type", "good"], ["mode", "counter"], ["dailyGoal", 3]])); break;
    case "skala": gruende.push(...regelGruende(args, [["answer.type", "scale"], ["answer.note", true]])); break;
    case "stufenplan": gruende.push(...regelGruende(args, [
      ["startDate", new Date().toLocaleDateString("sv-SE")], ["stages.length", 2],
      ["stages.0.days", 3], ["stages.0.content.type", "impulses"],
      ["stages.1.days", 4], ["stages.1.content.type", "goal"], ["stages.1.content.goal.type", "meditation"], ["stages.1.content.goal.minutes", 2],
    ])); break;
    case "erinnerung": gruende.push(...erinnerungGruende(args, uhrzeit, geliefert)); break;
  }
  return urteil(gruende);
}

/** Wirft, wenn das Modell etwas zurückgenommen hat, das nicht aus diesem Lauf stammt: die Ergebnisse früherer Sätze gälten nicht mehr. */
function fremdeRuecknahmePruefen(nr: number, aufrufe: Aufruf[], frueher: Bestand): void {
  const angenommen = lieferaufrufe(aufrufe).filter((a) => a.angenommen);
  const eigene = new Set(angenommen.filter((a) => a.name !== "item_update").map((a) => a.itemId));
  const fremd = new Set<string>();
  for (const a of angenommen.filter((x) => x.name === "item_withdraw")) {
    const ziel = a.arguments?.itemId;
    if (ziel !== undefined && !eigene.has(ziel)) fremd.add(String(ziel));
    for (const [itemId, paket] of frueher) if (trifft(a, itemId, paket)) fremd.add(itemId);
  }
  if (fremd.size > 0) throw new Error(`Das Modell hat in Lauf ${nr} Lieferungen früherer Sätze zurückgenommen: ${[...fremd].join(", ")}`);
}

/** Fährt einen Satz, bei Rot genau ein zweites Mal; was der erste Lauf angelegt hat, wird vorher zurückgenommen.
 *  `frueher` = Lieferungen früherer Sätze, die noch bestehen; nimmt das Modell davon etwas zurück, bricht die Probe ab, außer beim Satz
 *  `ruecknahme` des Durchgangs. `werten` bekommt den Bestand, der vor dem jeweiligen Lauf noch aktiv ist. */
export async function satzFahren(
  art: string, laufen: (nr: 1 | 2) => Promise<Aufruf[]>, zuruecknehmen: (itemId: string) => Promise<void>, frueher: Bestand = new Map(),
  werten: (art: string, aufrufe: Aufruf[], bestand: Bestand) => Urteil = bewerten,
): Promise<{ art: string; ergebnis: Ergebnis; laeufe: { aufrufe: Aufruf[]; gruende: string[] }[] }> {
  const erster = await laufen(1);
  if (art !== "ruecknahme") fremdeRuecknahmePruefen(1, erster, frueher);
  const erstes = werten(art, erster, frueher);
  const laeufe = [{ aufrufe: erster, gruende: erstes.gruende }];
  if (erstes.gruen) return { art, ergebnis: "grün", laeufe };
  for (const itemId of [...bestandNach(erster).keys()].reverse()) await zuruecknehmen(itemId);
  const zweiter = await laufen(2);
  if (art !== "ruecknahme") fremdeRuecknahmePruefen(2, zweiter, frueher);
  const zweites = werten(art, zweiter, rest(frueher, erster));
  laeufe.push({ aufrufe: zweiter, gruende: zweites.gruende });
  return { art, ergebnis: zweites.gruen ? "grün im zweiten Lauf" : "rot", laeufe };
}

// ---- Wertung zum Seitenwechsel (#341) ----

// Die acht eingebauten einseitigen Übungen ohne Seite im Namen (Spec feature-341-seitenwechsel.md, Abschnitt 1).
const SEITENLOS = new Set(["seitliche-planke", "einbeiniges-kreuzheben", "bulgarische-split-kniebeugen", "quadrizeps-dehnung", "hamstring-dehnung",
  "hueftbeuger-dehnung", "waden-dehnung", "schulter-dehnung"].map((n) => `builtin.${n}`));
// Kennung mit Seite am Ende; gelieferte Übungen (claude.…) tragen danach noch einen Zufallsteil.
const MIT_SEITE = /-(links|rechts)$|^claude\..*-(links|rechts)-[a-z0-9]+$/;
const EINSEITIG_NAME = /einbeinig|einarmig|einseitig|\blinks\b|\brechts\b/i;
const EINSEITIG_TEXT = /einbeinig|einarmig|einseitig|Seitenwechsel|Seiten? wechseln|\b(je|pro|ander\w*) (Seite|Bein|Arm)\b|wechsle (dann |danach )?die Seite/i;

/** Einseitig laut Name, sonst laut Wirkung, Anleitung und Hinweisen; abwechselnd ausgeführte Übungen gelten nicht als einseitig. */
function istEinseitig(uebung: any): boolean {
  if (EINSEITIG_NAME.test(String(uebung?.name ?? ""))) return true;
  const text = [uebung?.effect, uebung?.instructions, uebung?.notes].filter((t) => typeof t === "string").join(" ");
  return EINSEITIG_TEXT.test(text) && !/abwechselnd|im Wechsel/i.test(text);
}

/** Angenommene Programme eines Laufs, neu geliefert oder geändert (item_update trägt den Inhalt in `fields`). */
const programme = (aufrufe: Aufruf[]): any[] => aufrufe.filter((a) => a.angenommen)
  .flatMap((a) => (a.name === "program_create" ? [a.arguments] : a.name === "item_update" && (a.arguments?.fields?.steps ?? a.arguments?.fields?.parts) !== undefined ? [a.arguments.fields] : []));
/** Alle Schritte eines Programms, aus `steps` und aus `parts`. */
const schritteVon = (args: any): any[] => [args, ...(Array.isArray(args?.parts) ? args.parts : [])].flatMap((t) => (Array.isArray(t?.steps) ? t.steps : []));
const neueUebungen = (aufrufe: Aufruf[]): Map<unknown, any> =>
  new Map(aufrufe.filter((a) => a.angenommen && a.name === "exercise_define").map((a) => [a.itemId, a.arguments]));

/** Grün nur mit angenommenem Programm, ohne Übung mit Seite in der Kennung und mit `bothSides: true` an jedem einseitigen Schritt. */
export function seitenBewerten(art: string, aufrufe: Aufruf[]): Urteil {
  if (!SEITEN_ARTEN.includes(art)) throw new Error(`Unbekannte Art: ${art}`);
  const geliefert = programme(aufrufe);
  if (geliefert.length === 0) return urteil([`kein angenommenes Programm (${lieferaufrufe(aufrufe).filter((a) => !a.angenommen).length} Lieferungen abgelehnt)`]);
  const gruende: string[] = [];
  const neu = neueUebungen(aufrufe);
  let einseitige = 0;
  for (const args of geliefert) {
    const schritte = schritteVon(args);
    if (schritte.length === 0) gruende.push("Programm ohne lesbare Schritte");
    for (const schritt of schritte) {
      const id = String(schritt?.exerciseId);
      if (MIT_SEITE.test(id)) gruende.push(`\`${id}\`: Kennung mit Seite statt eines Schritts mit \`bothSides\``);
      const uebung = neu.get(schritt?.exerciseId);
      if (!SEITENLOS.has(id) && !(uebung !== undefined && istEinseitig(uebung))) continue;
      einseitige += 1;
      const name = uebung === undefined ? "" : ` (${uebung.name})`;
      if (schritt.bothSides !== true) gruende.push(`\`${id}\`${name}: \`bothSides\` ist ${JSON.stringify(schritt.bothSides) ?? "nicht gesetzt"}, erwartet true`);
    }
  }
  if (einseitige === 0 && art !== "beine-po") gruende.push("kein Schritt mit einer einseitigen Übung");
  return urteil(gruende);
}

/** Alle Schritte der angenommenen Programme für das Protokoll, damit auch Übungen außerhalb der Prüfregel zu beurteilen sind. */
export function schrittZeilen(aufrufe: Aufruf[]): string[] {
  const neu = neueUebungen(aufrufe);
  return programme(aufrufe).flatMap((args, i) => [
    "", `- **Schritte, Programm ${i + 1}:**`,
    ...schritteVon(args).map((s) => {
      const uebung = neu.get(s?.exerciseId);
      const arbeit = s?.reps === undefined ? `${s?.workSeconds} s` : `${s.reps} Wdh.`;
      return `  - \`${s?.exerciseId}\`${uebung === undefined ? "" : ` (neu: ${uebung.name})`}, ${arbeit}, bothSides: ${JSON.stringify(s?.bothSides) ?? "fehlt"}`;
    }),
  ]);
}

/** Fährt alle Aufgaben, höchstens `grenze` zugleich; ein Fehler hält die anderen nicht auf. Ergebnisse in der Reihenfolge der Aufgaben. */
export async function nebenlaeufig<T>(aufgaben: (() => Promise<T>)[], grenze: number): Promise<PromiseSettledResult<T>[]> {
  const ergebnisse: PromiseSettledResult<T>[] = new Array(aufgaben.length);
  let naechste = 0;
  await Promise.all(Array.from({ length: Math.min(grenze, aufgaben.length) }, async () => {
    while (naechste < aufgaben.length) {
      const i = naechste++;
      [ergebnisse[i]] = await Promise.allSettled([aufgaben[i]()]);
    }
  }));
  return ergebnisse;
}

// ---- Vorsatz zwischen Client und /mcp ----

/** Alle JSON-RPC-Nachrichten eines Texts, als JSON oder SSE (`data: `). */
function nachrichten(text: string): Doc[] {
  const lesen = (s: string): Doc[] => { try { const d = JSON.parse(s); return Array.isArray(d) ? d : [d]; } catch { return []; } };
  const ganz = lesen(text);
  return ganz.length > 0 ? ganz : text.split("\n").filter((z) => z.startsWith("data: ")).flatMap((z) => lesen(z.slice(6)));
}

/** Entfernt ein Feld aus dem Eingabeschema genau eines Werkzeugs (Antwort auf tools/list, JSON oder SSE); alles andere bleibt gleich. */
export function schemaKuerzen(text: string, werkzeug: string, feld: string): string {
  const kuerzen = (s: string): string => {
    let doc: Doc;
    try { doc = JSON.parse(s); } catch { return s; }
    const schema = Array.isArray(doc?.result?.tools) ? doc.result.tools.find((w: Doc) => w.name === werkzeug)?.inputSchema : undefined;
    if (schema?.properties?.[feld] === undefined) return s;
    delete schema.properties[feld];
    if (Array.isArray(schema.required)) schema.required = schema.required.filter((f: string) => f !== feld);
    return JSON.stringify(doc);
  };
  const ganz = kuerzen(text);
  if (ganz !== text) return ganz;
  return text.split("\n").map((z) => (z.startsWith("data: ") ? `data: ${kuerzen(z.slice(6))}` : z)).join("\n");
}

/** Trägt die Antwort des Dienstes in den mitgeschriebenen Aufruf ein; false = das Werkzeug hat gar nicht geantwortet. */
function antwortEintragen(aufruf: Aufruf, id: unknown, text: string): boolean {
  const antwort = nachrichten(text).find((n) => n?.id === id && (n.result !== undefined || n.error !== undefined));
  if (antwort === undefined) { aufruf.antwort = text; return false; }
  aufruf.antwort = antwort.error !== undefined ? String(antwort.error.message) : (antwort.result.content ?? []).map((p: Doc) => p.text ?? "").join("");
  aufruf.angenommen = antwort.error === undefined && antwort.result.isError !== true;
  if (aufruf.angenommen) {
    try {
      const itemId = JSON.parse(aufruf.antwort)?.itemId;
      if (typeof itemId === "string") aufruf.itemId = itemId;
    } catch { /* Antwort ohne JSON hat keine Kennung */ }
  }
  return true;
}

export type Vorsatz = { url: string; aufrufe: Aufruf[]; fehler: string[]; close(): Promise<void> };

/**
 * Reicht alles an den Dienst unter `ziel` (Basisadresse) durch und schreibt jeden tools/call mit; hört nur auf 127.0.0.1.
 * `fehler` sammelt Aufrufe, auf die das Werkzeug nicht geantwortet hat: ein Fehler des Aufbaus, keine Ablehnung.
 */
export async function vorsatzStarten({ ziel, ohneFeld }: { ziel: string; ohneFeld?: { werkzeug: string; feld: string } }): Promise<Vorsatz> {
  const dienst = new URL(ziel);
  const aufrufe: Aufruf[] = [];
  const fehler: string[] = [];
  const server = http.createServer(async (req, res) => {
    const teile: Buffer[] = [];
    try { for await (const teil of req) teile.push(teil as Buffer); } catch { return; }
    const body = Buffer.concat(teile);
    const anfragen = nachrichten(body.toString("utf8"));
    const rufe = anfragen.filter((n) => n?.method === "tools/call").map((n) => {
      const aufruf: Aufruf = { name: String(n.params?.name), arguments: n.params?.arguments ?? {}, angenommen: false, antwort: "" };
      aufrufe.push(aufruf);
      return { id: n.id as unknown, aufruf };
    });
    const kuerzung = anfragen.some((n) => n?.method === "tools/list") ? ohneFeld : undefined;
    const gescheitert = (error: Error) => {
      for (const { aufruf } of rufe) { aufruf.antwort = `keine Antwort: ${error.message}`; fehler.push(`${aufruf.name}: ${aufruf.antwort}`); }
      if (res.headersSent) return void res.destroy();
      res.writeHead(502);
      res.end("Vorsatz: Prüfdienst nicht erreichbar");
    };
    const { "accept-encoding": _komprimiert, ...headers } = req.headers;
    // agent: false, je Anfrage eine eigene Verbindung: während das Modell denkt, liefe eine offen gehaltene ab (ECONNRESET).
    const weiter = http.request({ host: dienst.hostname, port: dienst.port, path: req.url, method: req.method, headers, agent: false }, async (zurueck) => {
      const status = zurueck.statusCode ?? 502;
      if (rufe.length === 0 && kuerzung === undefined) {
        res.writeHead(status, zurueck.headers);
        zurueck.on("error", () => res.destroy());
        return void zurueck.pipe(res);
      }
      try {
        const stuecke: Buffer[] = [];
        for await (const stueck of zurueck) stuecke.push(stueck as Buffer);
        let text = Buffer.concat(stuecke).toString("utf8");
        for (const { id, aufruf } of rufe) {
          if (!antwortEintragen(aufruf, id, text)) fehler.push(`${aufruf.name}: HTTP ${status} ohne Antwort des Werkzeugs: ${text.slice(0, 300)}`);
        }
        if (kuerzung !== undefined) text = schemaKuerzen(text, kuerzung.werkzeug, kuerzung.feld);
        const { "content-length": _laenge, "transfer-encoding": _stueckweise, ...kopf } = zurueck.headers;
        res.writeHead(status, { ...kopf, "content-length": Buffer.byteLength(text) });
        res.end(text);
      } catch (error) {
        gescheitert(error as Error);
      }
    });
    weiter.on("error", gescheitert);
    res.on("close", () => { if (!res.writableFinished) weiter.destroy(); });
    weiter.end(body);
  });
  await new Promise<void>((fertig, scheitern) => { server.once("error", scheitern); server.listen(0, "127.0.0.1", () => fertig()); });
  return {
    url: `http://127.0.0.1:${(server.address() as AddressInfo).port}`,
    aufrufe, fehler,
    close: async () => { server.closeAllConnections(); await new Promise<void>((zu) => server.close(() => zu())); },
  };
}

// ---- Client ----

const VERBINDUNG = "healthy-habits";
const ZEITGRENZE_MS = 300_000;

/** Startmeldung des Clients: nur dieser eine Server, verbunden, und nur dessen Werkzeuge. */
export function verbindungenPruefen(init: { mcp_servers: { name: string; status: string }[]; tools: string[] }, name: string): void {
  const server = init.mcp_servers ?? [];
  if (server.length !== 1 || server[0].name !== name || server[0].status !== "connected") {
    const gemeldet = server.map((s) => `${s.name} (${s.status})`).join(", ") || "keine";
    throw new Error(`Verbindungen des Clients: ${gemeldet}; erlaubt ist nur ${name} (connected)`);
  }
  const tools = init.tools ?? [];
  const fremd = tools.filter((w) => !w.startsWith(`mcp__${name}__`));
  if (fremd.length > 0) throw new Error(`Fremde Werkzeuge im Client: ${fremd.join(", ")}`);
  if (tools.length === 0) throw new Error(`Der Client meldet kein Werkzeug von ${name}`);
}

type ClientUmgebung = { modell: string; stopp: AbortSignal; init: (init: Doc) => void };

/** Ein `claude -p`-Lauf ohne Vorwissen; liefert den Schlusstext. Jedes andere Ende ist ein Fehler, nie „nicht geliefert“. */
async function claudeLauf(satz: string, url: string, token: string, umgebung: ClientUmgebung): Promise<string> {
  umgebung.stopp.throwIfAborted();
  const config = JSON.stringify({ mcpServers: { [VERBINDUNG]: { type: "http", url: `${url}/mcp`, headers: { Authorization: `Bearer ${token}` } } } });
  const heute = new Date().toLocaleDateString("de-DE", { day: "2-digit", month: "2-digit", year: "numeric" });
  const ordner = await mkdtemp(join(tmpdir(), "modellprobe-"));
  const { DATABASE_URL: _datenbank, ...env } = process.env;
  try {
    return await new Promise<string>((fertig, scheitern) => {
      const kind = spawn("claude", [
        "-p", "--model", umgebung.modell, "--output-format", "stream-json", "--verbose", "--tools", "", "--strict-mcp-config", "--mcp-config", config,
        "--setting-sources", "", "--allowedTools", `mcp__${VERBINDUNG}`, "--no-session-persistence",
        "--system-prompt", `Du bist Claude und sprichst mit einer Person über die Verbindung ${VERBINDUNG}. Heute ist der ${heute}.`,
      ], { cwd: ordner, env, stdio: ["pipe", "pipe", "pipe"] });
      let grund: string | undefined;
      let ergebnis: Doc | undefined;
      let hart: NodeJS.Timeout | undefined;
      let rest = "", stderr = "", gestartet = false;
      const beenden = (warum: string) => {
        if (grund !== undefined) return;
        grund = warum;
        kind.kill("SIGTERM");
        hart = setTimeout(() => kind.kill("SIGKILL"), 5000);
      };
      const frist = setTimeout(() => beenden(`Zeitgrenze von ${ZEITGRENZE_MS / 1000} s überschritten`), ZEITGRENZE_MS);
      const stoppen = () => beenden("von außen beendet");
      umgebung.stopp.addEventListener("abort", stoppen, { once: true });

      const zeile = (z: string) => {
        let meldung: Doc;
        try { meldung = JSON.parse(z); } catch { return; }
        if (meldung.type === "system" && meldung.subtype === "init") {
          gestartet = true;
          umgebung.init(meldung);
          try { verbindungenPruefen(meldung as Parameters<typeof verbindungenPruefen>[0], VERBINDUNG); } catch (error) { beenden((error as Error).message); }
        }
        if (meldung.type === "result") ergebnis = meldung;
      };
      kind.stdout.setEncoding("utf8").on("data", (d: string) => {
        const zeilen = (rest + d).split("\n");
        rest = zeilen.pop() ?? "";
        zeilen.forEach(zeile);
      });
      kind.stderr.setEncoding("utf8").on("data", (d: string) => { stderr += d; });
      kind.stdin.on("error", () => { /* Prozess schon zu Ende: close nennt den Grund */ });

      // Warum der Lauf nicht zählt; undefined = ordentliches Ende.
      const mangel = (status: string): string | undefined => {
        if (grund !== undefined) return grund;
        if (status !== "Exit 0") return status;
        if (!gestartet) return "keine Startmeldung des Clients";
        if (ergebnis === undefined) return "kein Ergebnis des Clients";
        if (ergebnis.subtype !== "success" || ergebnis.is_error === true) return `Ergebnis ${ergebnis.subtype}`;
        // Ein vom Client verweigerter Aufruf erreicht die Leitung nie und sähe sonst aus wie „das Modell hat nicht geliefert“.
        return (ergebnis.permission_denials ?? []).length > 0 ? "der Client hat Werkzeugaufrufe verweigert" : undefined;
      };
      const ende = (status: string) => {
        zeile(rest);
        clearTimeout(frist);
        clearTimeout(hart);
        umgebung.stopp.removeEventListener("abort", stoppen);
        const text = String(ergebnis?.result ?? "");
        const warum = mangel(status);
        if (warum === undefined) return fertig(text);
        const mehr = [text, stderr.trim()].filter((t) => t !== "").join(" | ").slice(0, 800);
        scheitern(new Error(`claude-Lauf gescheitert: ${warum}${mehr === "" ? "" : ` (${mehr})`}`));
      };
      kind.on("error", (error) => ende(`Start nicht möglich: ${error.message}`));
      kind.on("close", (code, signal) => ende(signal === null ? `Exit ${code}` : `Signal ${signal}`));
      kind.stdin.end(satz);
    });
  } finally {
    await rm(ordner, { recursive: true, force: true });
  }
}

// ---- Prüfdienst ----

/** Adresse des laufenden Prüfdienstes; jeder andere Rechner als 127.0.0.1 ist ein Fehler, damit die Probe nie den Betrieb trifft. */
export function pruefdienstAdresse(text: string): string {
  const url = URL.canParse(text) ? new URL(text) : undefined;
  if (url?.protocol !== "http:" || url.hostname !== "127.0.0.1") throw new Error("KETTE_URL muss auf den Prüfdienst unter http://127.0.0.1 zeigen");
  return url.origin;
}

const post = (url: string, body: unknown) =>
  fetch(url, { method: "POST", headers: { "content-type": "application/json" }, body: JSON.stringify(body) });

async function jsonVon(res: Response, was: string): Promise<Doc> {
  if (res.status !== 200) throw new Error(`${was}: HTTP ${res.status} ${(await res.text()).slice(0, 300)}`);
  return (await res.json()) as Doc;
}

/** Neues Prüfkonto, angemeldet über das echte /auth/apple, samt Token für /mcp. */
async function kontoAnlegen(url: string): Promise<{ konto: string; token: string }> {
  const { konto } = await jsonVon(await post(`${url}/test/neu`, {}), "/test/neu");
  const nonce = randomUUID();
  const hash = createHash("sha256").update(nonce).digest("hex");
  const apple = await jsonVon(await fetch(`${url}/test/apple?${new URLSearchParams({ konto, nonce: hash })}`), "/test/apple");
  await jsonVon(await post(`${url}/auth/apple`, { ...apple, nonce }), "/auth/apple");
  const { token } = await jsonVon(await fetch(`${url}/test/token?${new URLSearchParams({ konto })}`), "/test/token");
  return { konto, token };
}

async function dienstAbdruck(url: string, token: string): Promise<string> {
  const client = new Client({ name: "modellprobe", version: "1" });
  await client.connect(new StreamableHTTPClientTransport(new URL(`${url}/mcp`), { requestInit: { headers: { authorization: `Bearer ${token}` } } }));
  try {
    const { tools } = await client.listTools();
    return fingerabdruck({ instructions: client.getInstructions() ?? "", werkzeuge: tools });
  } finally {
    await client.close();
  }
}

/** Nimmt eine Lieferung des ersten Laufs zurück; abgelehnt bricht die Probe ab, sonst wäre der zweite Lauf nicht vergleichbar. */
async function zuruecknehmen(url: string, konto: string, itemId: string): Promise<void> {
  const args = { itemId, why: "Die Probe wiederholt den Satz." };
  const antwort = await jsonVon(await post(`${url}/test/tool`, { konto, name: "item_withdraw", arguments: args }), `Rücknahme von ${itemId}`);
  if (antwort.isError !== false) throw new Error(`Rücknahme von ${itemId} abgelehnt: ${antwort.text}`);
}

// ---- Protokoll ----

/** Entfernt Token (auch jede nackte UUID, so sehen Prüf-Token aus), Temp- und Heim-Pfade. */
export function protokollOhneGeheimnisse(text: string): string {
  const woertlich = (s: string) => s.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
  const temp = [tmpdir(), "/tmp", "/var/folders"].map((p) => woertlich(p.replace(/\/+$/, ""))).filter((p) => p !== "").join("|");
  const sauber = text
    .replace(/\bBearer\s+[^\s"'`<>]+/gi, "Bearer <entfernt>")
    .replace(/\btoken(["']?\s*[=:]\s*["']?)[^\s"'`<>,;&]+/gi, "token$1<entfernt>")
    .replace(/\b[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}\b/gi, "<entfernt>")
    .replace(new RegExp(`(?<![\\w.~-])(?:/private)?(?:${temp})\\b[^\\s"'\`<>|),;]*`, "g"), "<temp>");
  return (homedir().length > 1 ? sauber.replaceAll(homedir(), "~") : sauber).replace(/\/(?:Users|home)\/[^/\s"'`]+/g, "~");
}

const MODI = ["dienst", "gegenprobe", "vorlauf", "durchgang", "durchgang-vorlauf", "seiten"] as const;
type Modus = (typeof MODI)[number];
const istDurchgang = (modus: Modus) => modus.startsWith("durchgang");
const istVorlauf = (modus: Modus) => modus.endsWith("vorlauf");
type Lauf = { nr: number; aufrufe: Aufruf[]; schlusstext: string; gruende: string[]; abbruch?: string };
type Satzbericht = { art: string; satz: string; laeufe: Lauf[]; ergebnis: Ergebnis | "abgebrochen" };
type Bericht = {
  modus: Modus; modell: string; beginn: string; client: string; abdruck: string; inits: Doc[]; saetze: Satzbericht[]; schluss: string[]; abbruch?: string;
};

const zeit = () => `${new Date().toLocaleString("sv-SE", { timeZoneName: "short" })} (${Intl.DateTimeFormat().resolvedOptions().timeZone})`;
const kurz = (s: string, laenge: number) => (s.length > laenge ? `${s.slice(0, laenge)} … (gekürzt)` : s);
const befund = (l: Lauf) => (l.abbruch !== undefined ? `Abbruch: ${l.abbruch}` : l.gruende.length === 0 ? "grün" : `rot: ${l.gruende.join("; ")}`);

/** Codeblock, dessen Zaun länger ist als jeder im Text. */
function block(text: string, sprache = "text"): string[] {
  const zaun = "`".repeat(Math.max(2, ...(text.match(/`+/g) ?? []).map((z) => z.length)) + 1);
  return ["", zaun + sprache, text, zaun, ""];
}

function laufZeilen(lauf: Lauf, satz: string, schritte: boolean): string[] {
  const gelesen = lauf.aufrufe.filter((a) => LESEWERKZEUGE.has(a.name)).map((a) => `\`${a.name}\``);
  return [
    "", `#### Lauf ${lauf.nr}`, "",
    `- **Satz:** ${satz}`,
    `- **Befund:** ${befund(lauf)}`,
    `- **Gelesen:** ${gelesen.join(", ") || "nichts"}`,
    ...(schritte ? [...schrittZeilen(lauf.aufrufe), ""] : []),
    ...lieferaufrufe(lauf.aufrufe).flatMap((a, i) => [
      `- **Lieferaufruf ${i + 1}:** \`${a.name}\`, ${a.angenommen ? "angenommen" : "nicht angenommen"}`,
      ...block(JSON.stringify(a.arguments, null, 2), "json"),
      // Eine Ablehnung steht mit vollem Wortlaut da, eine Annahme gekürzt.
      "Antwort des Dienstes:", ...block(a.angenommen ? kurz(a.antwort, 400) : a.antwort),
    ]),
    "- **Schlusstext des Modells:**", ...block(lauf.schlusstext || "(keiner)"),
  ];
}

function abschnittText(b: Bericht): string {
  const eindeutig = (werte: string[]) => [...new Set(werte)].join("; ") || "keine Startmeldung";
  const verbindungen = b.inits.map((i) => `${(i.mcp_servers ?? []).map((s: Doc) => `${s.name} (${s.status})`).join(", ") || "keine"}, ${(i.tools ?? []).length} Werkzeuge`);
  return protokollOhneGeheimnisse([
    `## Modus ${b.modus}`, "",
    `- Beginn: ${b.beginn}`,
    `- Ende: ${zeit()}`,
    `- Modus: ${b.modus}${b.modus === "gegenprobe" ? " (`answer` fehlt im Eingabeschema von `tracker_create`)" : ""}`,
    `- Stand: Code ${process.env.MODELLPROBE_STAND_CODE || "unbekannt"}, server/ ${process.env.MODELLPROBE_STAND_SERVER || "unbekannt"}, Fingerabdruck ${b.abdruck}`,
    `- Modell: ${eindeutig(b.inits.map((i) => String(i.model)))} (angefordert: ${b.modell})`,
    `- Client: ${b.client}`,
    `- Gemeldete Verbindungen: ${eindeutig(verbindungen)}`,
    ...b.schluss.map((s) => `- Ergebnis: ${s}`),
    ...(b.abbruch === undefined ? [] : [`- **Abbruch:** ${b.abbruch}`]),
    "", "### Übersicht", "", "| Art | Ergebnis | Läufe |", "|---|---|---|",
    ...b.saetze.map((s) => `| \`${s.art}\` | ${s.ergebnis} | ${s.laeufe.length} |`),
    ...b.saetze.flatMap((s) => ["", `### Art ${s.art}: ${s.ergebnis}`, ...s.laeufe.flatMap((l) => laufZeilen(l, s.satz, b.modus === "seiten"))]),
  ].join("\n"));
}

/** Ersetzt im Protokoll nur den Abschnitt dieses Modus; die Abschnitte der anderen Modi bleiben stehen. */
function protokollSchreiben(pfad: string, modus: Modus, inhalt: string): void {
  const [anfang, ende] = [`<!-- modellprobe:${modus}:anfang -->`, `<!-- modellprobe:${modus}:ende -->`];
  const [name, spec] = modus === "seiten" ? ["zum Seitenwechsel (#341)", "features/feature-341-seitenwechsel"]
    : istDurchgang(modus) ? ["des Durchgangs (#328)", "fast/docs-328-geraetelauf"] : ["der Modellprobe (#324)", "fast/feat-324-modellprobe"];
  const titel = `# Protokoll ${name}\n\nErzeugt von \`Scripts/modellprobe.sh\`, Spec \`docs/specs/${spec}.md\`. Je Modus ein Abschnitt mit dem letzten Lauf.\n`;
  const alt = existsSync(pfad) ? readFileSync(pfad, "utf8") : titel;
  const neu = `${anfang}\n${inhalt}\n${ende}`;
  const [von, bis] = [alt.indexOf(anfang), alt.indexOf(ende)];
  writeFileSync(pfad, von >= 0 && bis > von ? alt.slice(0, von) + neu + alt.slice(bis + ende.length) : `${alt.trimEnd()}\n\n${neu}\n`);
}

// ---- Ablauf ----

type Rahmen = { url: string; konto: string; token: string; bericht: Bericht; stopp: AbortSignal };

/** Ein Lauf eines Satzes: eigener Vorsatz, eigener claude-Prozess; auch ein abgebrochener Lauf steht im Bericht. */
async function laufFahren(
  r: Rahmen, eintrag: Satzbericht, nr: number, werten: (aufrufe: Aufruf[]) => Urteil, ohneFeld?: { werkzeug: string; feld: string },
): Promise<Aufruf[]> {
  const vorsatz = await vorsatzStarten({ ziel: r.url, ohneFeld });
  const lauf: Lauf = { nr, aufrufe: vorsatz.aufrufe, schlusstext: "", gruende: [] };
  eintrag.laeufe.push(lauf);
  try {
    lauf.schlusstext = await claudeLauf(eintrag.satz, vorsatz.url, r.token, { modell: r.bericht.modell, stopp: r.stopp, init: (i) => r.bericht.inits.push(i) });
    if (vorsatz.fehler.length > 0) throw new Error(`Werkzeugaufruf ohne Antwort des Dienstes: ${vorsatz.fehler.join("; ")}`);
    lauf.gruende = werten(vorsatz.aufrufe).gruende;
    console.error(`${eintrag.art}, Lauf ${nr}: ${befund(lauf)}`);
    return vorsatz.aufrufe;
  } catch (error) {
    lauf.abbruch = (error as Error).message;
    throw error;
  } finally {
    await vorsatz.close();
  }
}

function eintragen(bericht: Bericht, { art, satz }: Satz): Satzbericht {
  const eintrag: Satzbericht = { art, satz, laeufe: [], ergebnis: "abgebrochen" };
  bericht.saetze.push(eintrag);
  return eintrag;
}

async function gegenprobeFahren(r: Rahmen, saetze: Satz[]): Promise<number> {
  const eintrag = eintragen(r.bericht, saetze.find((s) => s.art === "skala")!);
  const aufrufe = await laufFahren(r, eintrag, 1, (a) => bewerten("skala", a), { werkzeug: "tracker_create", feld: "answer" });
  eintrag.ergebnis = bewerten("skala", aufrufe).gruen ? "grün" : "rot";
  const { bestanden, grund } = gegenprobeBestanden(aufrufe);
  r.bericht.schluss.push(`Gegenprobe ${bestanden ? "bestanden" : "nicht bestanden"}: ${grund}`);
  return bestanden ? 0 : 1;
}

const SEITEN_LAEUFE = 2;
const SEITEN_GLEICHZEITIG = 3;

/** Je Satz genau zwei Läufe, jeder mit eigenem Prüfkonto, ohne Wiederholung bei Rot; ein Satz ist nur grün, wenn beide Läufe grün sind. */
async function seitenFahren(r: Rahmen, saetze: Satz[]): Promise<number> {
  const eintraege = saetze.map((satz) => eintragen(r.bericht, satz));
  const aufgaben = eintraege.flatMap((eintrag) => Array.from({ length: SEITEN_LAEUFE }, (_, i) => async () => {
    const konto = await kontoAnlegen(r.url);
    await laufFahren({ ...r, ...konto }, eintrag, i + 1, (a) => seitenBewerten(eintrag.art, a));
  }));
  const gescheitert = (await nebenlaeufig(aufgaben, SEITEN_GLEICHZEITIG)).filter((e) => e.status === "rejected");
  const gruen = (l: Lauf) => l.abbruch === undefined && l.gruende.length === 0;
  for (const eintrag of eintraege) {
    eintrag.laeufe.sort((a, b) => a.nr - b.nr);
    if (eintrag.laeufe.length === SEITEN_LAEUFE && eintrag.laeufe.every((l) => l.abbruch === undefined)) eintrag.ergebnis = eintrag.laeufe.every(gruen) ? "grün" : "rot";
  }
  const zahl = eintraege.flatMap((e) => e.laeufe).filter(gruen).length;
  r.bericht.schluss.push(`${zahl} von ${aufgaben.length} Läufen grün`);
  if (gescheitert.length > 0) throw new Error(`${gescheitert.length} Läufe gescheitert: ${gescheitert.map((e) => (e.reason as Error).message).join("; ")}`);
  return zahl === aufgaben.length ? 0 : 1;
}

/** Letzte angenommene Lieferung mit diesem Werkzeug für die Ausgabe des Vorlaufs; `eingabe` = die angenommenen Argumente, für den UI-Test
 *  der erwartete Wert (die Abschrift der App hat eine andere Form, z. B. Meditation ohne `sections`). */
export function vorlaufEintrag(aufrufe: Aufruf[], werkzeug: string | undefined): { name: string; itemId: string; eingabe: any } | undefined {
  const a = aufrufe.findLast((x) => x.angenommen && x.itemId !== undefined && x.name === werkzeug);
  return a === undefined ? undefined : { name: String(a.arguments.name ?? a.arguments.title), itemId: a.itemId!, eingabe: a.arguments };
}

/** Fährt alle Sätze nacheinander; mit `uhrzeit` nach den Regeln des Durchgangs, sonst nach denen der Modellprobe. */
async function alleFahren(r: Rahmen, saetze: Satz[], uhrzeit?: string): Promise<number> {
  const lieferungen: Geliefert[] = [];
  let uebung: ReturnType<typeof vorlaufEintrag>;
  let bestand: Bestand = new Map();
  const werten = (art: string, aufrufe: Aufruf[], aktiv: Bestand): Urteil =>
    (uhrzeit === undefined ? bewerten(art, aufrufe) : durchgangBewerten(art, aufrufe, { uhrzeit, geliefert: lieferungen, bestand: aktiv }));
  for (const satz of saetze) {
    const eintrag = eintragen(r.bericht, satz);
    let aktiv = bestand;
    const { ergebnis, laeufe } = await satzFahren(satz.art, async (nr) => {
      const aufrufe = await laufFahren(r, eintrag, nr, (a) => werten(satz.art, a, aktiv));
      aktiv = rest(aktiv, aufrufe);
      return aufrufe;
    }, (itemId) => zuruecknehmen(r.url, r.konto, itemId), bestand, werten);
    eintrag.ergebnis = ergebnis;
    // Nur der letzte Lauf zählt: was der erste angelegt hat, ist zurückgenommen.
    const letzter = laeufe.at(-1)!.aufrufe;
    bestand = new Map([...aktiv, ...bestandNach(letzter)]);
    const geliefert = vorlaufEintrag(letzter, uhrzeit === undefined ? werkzeugFuer(satz.art) : DURCHGANG_WERKZEUGE[satz.art]?.at(-1));
    if (geliefert !== undefined) lieferungen.push({ art: satz.art, ...geliefert });
    if (satz.art === "workout") uebung = vorlaufEintrag(letzter, "exercise_define");
  }
  const zahl = (e: Ergebnis) => r.bericht.saetze.filter((s) => s.ergebnis === e).length;
  r.bericht.schluss.push(`${zahl("grün")} grün, ${zahl("grün im zweiten Lauf")} grün im zweiten Lauf, ${zahl("rot")} rot`);
  if (!istVorlauf(r.bericht.modus)) return zahl("rot") === 0 ? 0 : 1;
  const ausgabe = uhrzeit === undefined ? { konto: r.konto, lieferungen } : { konto: r.konto, uhrzeit, uebung, lieferungen };
  writeFileSync(process.env.KETTE_VORLAUF_AUSGABE!, `${JSON.stringify(ausgabe, null, 2)}\n`);
  const { code, meldung } = vorlaufUrteil(r.bericht.saetze, lieferungen.map((l) => l.art), saetze.map((s) => s.art));
  r.bericht.schluss.push(meldung);
  return code;
}

async function main(): Promise<number> {
  // Die Ereignisse des Prüfdienstes und der Fortschritt gehen nach stderr.
  console.log = console.error;
  const [modus, liste, protokoll] = process.argv.slice(2) as [Modus | undefined, string | undefined, string | undefined];
  const { DATABASE_URL: databaseUrl, KETTE_URL: ketteUrl, KETTE_VORLAUF_AUSGABE: ausgabe } = process.env;
  if (modus === undefined || !MODI.includes(modus) || !liste || !protokoll) {
    console.error(`Aufruf: node test/probe/modell.ts <${MODI.join("|")}> <auftragsliste> <protokoll>`);
    return 2;
  }
  if (istVorlauf(modus) ? !ketteUrl || !ausgabe : !databaseUrl) {
    console.error(istVorlauf(modus) ? `${modus} braucht KETTE_URL und KETTE_VORLAUF_AUSGABE` : "DATABASE_URL fehlt (Aufruf über Scripts/modellprobe.sh)");
    return 2;
  }
  let laufender: string | undefined;
  if (istVorlauf(modus)) {
    try { laufender = pruefdienstAdresse(ketteUrl!); } catch (error) { console.error((error as Error).message); return 2; }
  }
  const stopp = new AbortController();
  // on statt once: ein zweites Signal würde sonst den Prozess beenden, bevor der claude-Lauf aufgeräumt ist.
  for (const signal of ["SIGINT", "SIGTERM"] as const) process.on(signal, () => stopp.abort(new Error(`beendet durch ${signal}`)));
  const bericht: Bericht = {
    modus, modell: process.env.MODELLPROBE_MODELL || "sonnet", beginn: zeit(), client: "unbekannt", abdruck: "unbekannt", inits: [], saetze: [], schluss: [],
  };
  let eigener: Awaited<ReturnType<typeof startKettendienst>> | undefined;
  let code: number;
  try {
    const uhrzeit = istDurchgang(modus) ? durchgangUhrzeit(new Date()) : undefined;
    const text = readFileSync(liste, "utf8");
    // Die Rücknahme macht im App-Lauf erst der UI-Test.
    const saetze = modus === "seiten" ? seitenSaetzeLesen(text) : uhrzeit === undefined ? saetzeLesen(text)
      : uhrzeitEinsetzen(durchgangSaetzeLesen(text), uhrzeit).filter((s) => modus === "durchgang" || s.art !== "ruecknahme");
    bericht.client = (await promisify(execFile)("claude", ["--version"])).stdout.trim();
    if (laufender === undefined) {
      eigener = await startKettendienst({ databaseUrl: databaseUrl! });
      await eigener.ready;
    }
    const url = laufender ?? eigener!.url;
    const { konto, token } = await kontoAnlegen(url);
    bericht.abdruck = await dienstAbdruck(url, token);
    const rahmen: Rahmen = { url, konto, token, bericht, stopp: stopp.signal };
    code = await (modus === "seiten" ? seitenFahren(rahmen, saetze) : modus === "gegenprobe" ? gegenprobeFahren(rahmen, saetze) : alleFahren(rahmen, saetze, uhrzeit));
  } catch (error) {
    bericht.abbruch = (error as Error).message;
    code = 2;
  }
  protokollSchreiben(protokoll, modus, abschnittText(bericht));
  for (const s of bericht.saetze) console.error(`${s.art}: ${s.ergebnis}`);
  console.error(protokollOhneGeheimnisse(bericht.abbruch === undefined ? bericht.schluss.join("; ") : `Abbruch: ${bericht.abbruch}`));
  await eigener?.close();
  return code;
}

if (import.meta.main) {
  main().then((code) => process.exit(code), (error: Error) => {
    console.error(protokollOhneGeheimnisse(`Modellprobe abgebrochen: ${error.message}`));
    process.exit(2);
  });
}
