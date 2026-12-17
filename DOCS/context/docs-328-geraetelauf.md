# Übergabe der Vorbereitung (#328)

- `server/test/probe/modell.ts`: `ARTEN`, `REGELN`, `saetzeLesen`, `bewerten`, `alleFahren` kennen genau eine Satzgruppe (#324) und verlangen genau eine
  angenommene Lieferung je Satz. Der Satz `workout` braucht zwei (`exercise_define`, `program_create`), `erinnerung` verweist auf eine Lieferung eines
  früheren Satzes, `ruecknahme` nimmt frühere Lieferungen absichtlich zurück (`fremdeRuecknahmePruefen` bricht heute dabei ab).
- Vorbild App-Test: `ModellGewohnheitenUITests`. Helfer: `KettenprobeUITestCase`, `KettenprobeErinnerungenHilfe` (`pruefeAnmeldung(erledigt:)`,
  `tippeAufMitteilung`, `erinnerungsArgumente`), Workout-Beobachtung bisher privat in `KettenprobeWorkoutUITests`.
- `Scripts/kettenprobe.sh`: `soll_tests` je Klasse; Prüfung `Tests/release/test-kettenprobe-auswertung.sh`. Ausnahmen in `test-229-8-abschluss.sh` und
  `test-234-sprache.sh` nennen `ModellGewohnheitenUITests` namentlich.
- Ergebnis des Laufs vom 13.12. (Fehler der alten Anleitung): Kommentar an #241 vom 2026-12-13T08:05:33Z.
- Offen für die Vorbedingungen der Anleitung: In der Liste der Verbindungen dieser Sitzung (17.12.) war Healthy Habits über claude.ai nicht dabei.
  Ob sie in Hennings claude.ai noch eingerichtet ist, ist ungeprüft; in der Anleitung als offen führen.
- #327: Verarbeitungsbeleg (AC-3) offen, wartet auf Hennings Anmeldung bei App Store Connect. `/health` am 17.12. 200.

# Festlegungen für Tests und Umsetzung (verbindlich)

## Sätze (Auftragsliste, Anleitung und Server-Test wortgleich)

Abschnitt `## Sätze des Durchgangs (#328)` in `DOCS/probe/auftragsliste.md`, Tabelle `| Art | Satz |`, Reihenfolge wie hier. SCHLUSS =
„Nimm dafür das Paket „Durchgang“ und leg es direkt an, auch wenn schon andere laufen, du brauchst nicht nachzufragen.“ (bei allen außer `ruecknahme`)

- `meditation`: Ich hätte gern eine Meditation „Ankommen“ von genau zwei Minuten: am Anfang eine Glocke, dann eine Minute Stille mit dem Leitsatz „Ich bin hier.“, danach eine Minute atmen, vier Sekunden ein und sechs Sekunden aus, und am Ende ein Gong. SCHLUSS
- `workout`: Stell mir ein kurzes Workout „Kurz und wach“ zusammen: zwei Runden mit einer einzigen Übung, je 30 Sekunden Arbeit und 15 Sekunden Pause. Die Übung ist neu und heißt „Zehenwippen“: im Stehen langsam auf die Zehenspitzen und wieder herunter. SCHLUSS
- `zaehler`: Ich will jeden Tag dreimal die Schultern lockern und jedes Mal mitzählen. SCHLUSS
- `skala`: Ich möchte jeden Abend festhalten, wie viel Energie ich am Tag hatte, auf einer Skala von 1 bis 5, mit Platz für eine kurze Notiz. SCHLUSS
- `stufenplan`: Hilf mir ab heute in zwei Stufen, abends zur Ruhe zu kommen: erst drei Tage lang jeden Tag ein kleiner Impuls, danach vier Tage lang jeden Tag zwei Minuten Meditation. SCHLUSS
- `erinnerung`: Erinnere mich jeden Tag um {UHRZEIT} Uhr an die Meditation „Ankommen“. SCHLUSS
- `ruecknahme`: Nimm das ganze Paket „Durchgang“ wieder heraus, du brauchst nicht nachzufragen.

## `server/test/probe/modell.ts` (neue Ausfuhren; die Signaturen aus #324 bleiben aufrufbar wie bisher)

- `DURCHGANG_ARTEN: readonly string[]` in obiger Reihenfolge.
- `durchgangSaetzeLesen(markdown): {art, satz}[]`: nur der neue Abschnitt, jede Art genau einmal in fester Reihenfolge; `{UHRZEIT}` genau einmal und nur
  in `erinnerung`, sonst Fehler. `saetzeLesen` liest weiter nur die zehn Arten von #324.
- `durchgangUhrzeit(jetzt: Date): string` = `HH:MM` Ortszeit, 55 Minuten später (Sekunden abgeschnitten); wirft, wenn das Ergebnis nach 23:30 Uhr oder auf dem nächsten Tag liegt (23:30 selbst gilt).
- `uhrzeitEinsetzen(saetze, uhrzeit)`: ersetzt den Platzhalter.
- `type Geliefert = { art: string; name: string; itemId: string }`
- `durchgangBewerten(art, aufrufe, { uhrzeit, geliefert, bestand }): { gruen, gruende }`. `geliefert: Geliefert[]` = frühere Sätze,
  `bestand: ReadonlyMap<itemId, paketId>` = was davor aktiv ist. Gemeinsam: kein Strukturfeld als Text (Muster #306, dazu `sections`, `steps`,
  `target`, `weekdays`), nur die erwarteten Werkzeuge angenommen, jede Lieferung im Paket „Durchgang“ (`packageOf`). Je Art:
  - `meditation`: genau ein `breath_create`; Name „Ankommen“; `sections` Liste; erster Abschnitt `silence`, 60 s, `bell.atStart` true, `text` „Ich bin hier.“;
    danach Atmen 4 ein / 6 aus, zusammen 60 s (Runden × Takt); Gesamtdauer 120 s; `endGong` true.
  - `workout`: genau ein `exercise_define` („Zehenwippen“) und danach genau ein `program_create` („Kurz und wach“); genau ein Schritt, dessen
    `exerciseId` die `itemId` der Übung ist; `rounds` 2, `workSeconds` 30, `restSeconds` 15 (gleichwertig: Runden in der Form, die der Vertrag erlaubt; Standard ist diese).
  - `zaehler`, `skala`: genau ein `tracker_create` mit `type` good, `mode` counter, `dailyGoal` 3 bzw. `answer.type` scale, `answer.note` true.
  - `stufenplan`: genau ein `challenge_create`, Stufen wie in der Spec; `startDate` ist heute.
  - `erinnerung`: genau ein `reminder_create`; `time` = Uhrzeit; alle sieben Wochentage; `target.itemId` = `itemId` der gelieferten Meditation.
  - `ruecknahme`: nur `item_withdraw`; danach ist von `bestand` nichts übrig (per Paket oder je Kennung, auch in mehreren Aufrufen).
- Wiederholregel wie #324 (rot: zurücknehmen, genau ein zweiter Lauf); `ruecknahme` darf frühere Lieferungen treffen, jeder andere Satz nicht.
- `vorlaufUrteil(saetze, geliefert, arten = ARTEN)`.
- Betriebsarten: `durchgang` (DATABASE_URL, alle sieben Sätze), `durchgang-vorlauf` (KETTE_URL, KETTE_VORLAUF_AUSGABE, sechs Sätze ohne `ruecknahme`).
- Ausgabe des Vorlaufs: `{ konto, uhrzeit, uebung: { name, itemId, eingabe }, lieferungen: [{ art, name, itemId, eingabe }] }` (sechs Lieferungen; bei
  `workout` das Programm). `eingabe` sind die angenommenen Argumente des Aufrufs: Sie sind im UI-Test der erwartete Wert für Meditation, Workout und
  Erinnerung, weil `show` die Form der Abschrift hat (Meditation ohne `sections`, Ziel der Erinnerung mit `breathId`).
- Protokoll `DOCS/probe/protokoll-durchgang.md` (Vorgabe in `Scripts/modellprobe.sh` für diese beiden Modi), eigener Titel, gleiche Abschnittsform.

## Skripte

`Scripts/modellprobe.sh durchgang | durchgang-app`; `durchgang-app` übergibt wie `app` an `Scripts/kettenprobe.sh DurchgangUITests/`.
`soll_tests`: `DurchgangUITests) echo 1`. Ausnahmen in `test-229-8-abschluss.sh` und `test-234-sprache.sh` wie bei `ModellGewohnheitenUITests`.

## Anleitung (`DOCS/probe/geraetelauf.md`), geprüft von `Tests/release/test-328-durchgang.sh`

- `## Vorbedingungen` behält die Zeilen für `test-241-probe.sh` und bekommt `### Vorbedingungen des Durchgangs (#328)` mit je einer Zeile
  `- **Testfassung 3.2.1 (6):** …`, `- **Dienst erreichbar:** …`, `- **Verbindung in claude.ai:** …`; jede trägt `→ erledigt` oder `→ offen`.
- `## Schritte`: nummeriert. Jeder Satz steht dort in eigener Zeile als Blockzitat `> <Satz>`, wortgleich mit der Auftragsliste samt `{UHRZEIT}`.
  Feste Reihenfolge, erkennbar an fetten Stichworten je Schritt: **Fingerabdruck** (1), **Fassung öffnen**, **Stand vorher** (mit „höchstens 10 Minuten“),
  dann die sechs Sätze (Bestätigung vor jedem), **Mitteilung abwarten**, **Meditation abspielen**, **Workout abspielen**, **Einträge**, **Verlauf lesen**; der Satz der Rücknahme in `## Rücknahme`.
- Hennings Wort „jetzt ist ein Test möglich“ steht vor Schritt 1.

## Abweichungen von der Spec

- **Uhrzeit der Erinnerung: 55 statt 90 Minuten nach Beginn.** Im ersten Modell-Lauf (17.12., 7 von 7 grün) wählte das Modell
  `lookbackHours` 1. Die App lässt die Mitteilung von heute nur weg, wenn die Sitzung in den letzten `lookbackHours` vor der Uhrzeit liegt
  (`SmartReminderEngine.isDoneToday`). Bei 90 Minuten liefe die Meditation vor diesem Fenster, und AC-6 wäre aus falschem Grund rot.
  Die Grenze 23:30 Uhr bleibt; der späteste Beginn ist damit 22:35 Uhr.
- **Nach der Rücknahme bleiben zwei eigene Gewohnheiten, nicht nur der Zähler (AC-7):** auch die hinter der Energie-Karte. Nur die Karte
  unter „Heute“ verschwindet, die Gewohnheit steht danach als Zeile in der Liste. Beleg: `DOCS/vertrag/lieferformat.md` („Ändern und
  Zurücknehmen“) und `HabitTranscriptTests` (nach der Rücknahme `origin` `own`, ohne `card`).
