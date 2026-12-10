# Kontext: feat-267-rueckmeldung-gewohnheiten (#267, S13e, Epic #160)

## Ziel
Claude liefert Gewohnheiten (Karten, Zähler, Stufenpläne), sieht aber nie, was daraus wurde. Nach diesem Schritt schickt die App
ihren Stand in der Abschrift mit und `history` am Dienst zeigt ihn. Bereich Gewohnheiten, Baustein Rückweg. Keine neue Oberfläche.

## Was es gibt
- **App baut** die Abschrift in `Meditationstimer iOS/Models/TranscriptBuilder.swift` (rein, Fassung 2, ohne `challenges`/`trackers`);
  `ClaudeSync.pass` (`Claude/ClaudeSync.swift`) holt Lieferungen, meldet, sendet danach die Abschrift mit `clock()` = `Date.init`.
- **Auslöser heute:** nur App-Start und Rückkehr in den Vordergrund (`Meditationstimer_iOSApp.swift:101-104`). Nach einer Sitzung gibt es
  entgegen dem Wortlaut von AC-4 keinen Auslöser; `SessionDiary.didChange` plant nur Erinnerungen neu. Läuft ein Durchlauf, verfällt der nächste (`busy`).
- **Dienst nimmt an:** `server/src/transcripts.ts` (Schema `Contracts/transcript/transcript-v2.schema.json`): `challenges` (max 20, mit
  `progress.days`, `progress.goals {stage, met, of}`, `extendedBy`), `trackers` (max 50, reine Bausteine).
- **Dienst zeigt:** `server/src/history.ts` `challenges` (Zähler, Notizen, Ziele); Tracker gar nicht. `read-tools.ts` zählt und listet sie.
- **Daten in der App:** Stufenpläne als Rahmen in UserDefaults (`ClaudeStoredChallenge`: Tage, `impulses` je Tag mit `kind` impulse/question/goal,
  `stageDays`), Antworten als `TrackerLog` am versteckten Tracker (`challengeItemId`). Karten und Gewohnheiten als `Tracker` mit `claudeOrigin`
  (`card`: text, answer scale/note/auto, rhythm, fulfilled). Rechenkerne: `ChallengeProgress`, `ChallengeSource`, `WeekRhythm`
  (`Services/ChallengeProgress.swift`), `Tracker.successDays`, `DayAssignment`. Minuten aus Health lädt nur `TrackerTab.reloadSources/reloadWeekSources`.
- **Kettenprobe** (#259/#260): `LeanHealthTimerUITests/KettenprobeUITestCase.swift`, `Scripts/kettenprobe.sh`, `server/test/kettendienst.ts`.

## Lücken im Vertrag (gefunden)
1. Tracker dürfen laut Schema keine Antworten tragen (`tracker-entries`, `tracker-note` bewusst ungültig, Konzept Abschnitt 7). Die PO-Entscheidung
   vom 10.12.2026 hebt das für Gewohnheiten **von Claude** auf.
2. `mode` ist Pflicht; eine Karte (`answer`) hat im Lieferformat keinen `mode`, eine Skala hätte als Stufen verbotene Ziffern-Symbole.
3. Fragen eines Stufenplans (`kind: question`) kennt das Impuls-Schema nicht.
4. Tage nach dem UTC-Tag von `generatedAt` werden abgelehnt: in Deutschland wäre zwischen 0 und 1 (Sommer 2) Uhr die **ganze** Abschrift ungültig.
5. Ein Ziel-Tracker, der nicht in `trackers` steht, macht die ganze Abschrift ungültig (gelöscht, zurückgezogen, NoAlc nicht mitgeschickt).

## Lücke Datum (AC-8)
`ChallengeTodayCard.submitCard`/`submitInline` schreiben mit `Date()` statt `AppClock.now` (Zeilen 380, 435); der Abgleich nutzt `Date.init`.

## Risiken
- Eine ungültige Einzelheit verwirft die ganze Abschrift, auch Meditation und Workout: jedes Feld vor dem Senden bereinigen.
- Reihenfolge der Auslieferung: erst der Dienst (nimmt neue Felder an), dann die App.
- Datenschutztext der Zustimmungsseite (`server/src/oauth-consent.ts`) sagt heute „Tracker-Einträge, Stimmung, Notizen kann … nicht lesen“.
- Nachbarn: #229 (iMac) und #261/#262 (MacBook) arbeiten an UI-Tests; Kettenprobe-Dateien nur ergänzen.

## Entwurf des technischen Ansatzes (Vorarbeit, in der Analyse prüfen)
**Vertrag (zuerst):** Tracker in der Abschrift tragen entweder `mode` oder `answer` (`type` scale/note/auto, `goal`), dazu optional `text`, `rhythm`,
`fulfilled`, und nur bei `origin: claude` ein `progress {days: [{date, value?, note?}], week?: {met, of}}`. `value`: Zähler = Tagessumme, Skala 1-5,
Stufen = Index, awareness/avoidance = Anzahl; bei yesNo und note kein Wert. `note` nur bei Karten (scale, note). Höchstens 90 Tage.
Impuls mit optionalem `kind: question`. Tage bis UTC-Tag + 1 erlaubt (Zeitzonen). `progress.goals[].of` = vergangene Tage der Ziel-Stufe inkl. heute.
**AC-6, Vorschlag:** gleiche Regel wie bei Programmen (Konzept 7): eigene Gewohnheiten gehen als Baustein mit (Name, Art), **nie** mit Antworten; der Vertrag
verlangt das schon (Ziel `own.<uuid>` gilt nur, wenn die Abschrift ihn führt). Antworten nur bei Gewohnheiten von Claude. Versteckte Challenge-Tracker nie.
`builtin.noalc` immer. Auswahl bei mehr als 50: Claude und Ziel-Tracker zuerst. Zurückgezogen: `claude.<id>` fehlt, die Gewohnheit bleibt als eigener Baustein ohne Antworten.
Stufenplan mit nicht mehr vorhandenem Ziel-Tracker: weglassen (wie Sitzungen mit gelöschtem Programm), sonst fällt die ganze Abschrift durch.
**App:** neue reine Datei für den Gewohnheiten-Teil der Abschrift; Laden der Quellen (Minuten, Ziel-Tracker) aus `TrackerTab` in gemeinsamen Helfer ziehen;
Health nicht lesbar = `goals`/`week` weglassen, nie 0 melden. SF-Symbol-Namen und Ziffern sind als `symbol` verboten: neutrales Ersatzsymbol.
**Auslöser:** `ModelContext.didSave` + `SessionDiary.didChange` + `claudeStoreDidChange`, kurz entprellt; läuft schon ein Durchlauf, danach genau einer mehr.
**Datum:** `AppClock.now` in beiden Schreibstellen und als Uhr des Abgleichs.
**Dienst:** `history` bekommt `trackers` (nur von Claude, Tage im Zeitraum, Stufenname, Frage, Wochenstand) und `finished` je Challenge; aktueller Tag folgt
dem letzten gemeldeten Tag, nicht nur UTC. Texte der Zustimmungsseite und Server-Anweisung angleichen, Konzept Abschnitt 7 nachtragen.
**Beispielpaare (AC-2):** je Art (scale, note, auto, counter, yesNo, levels, awareness, avoidance, impulse, question, goal) eine Datei Lieferung → Antwort →
Abschrift → Rückblick, gelesen von Swift- und Dienst-Test; `felder.json` bekommt die Werte je Feld, Vollständigkeit dagegen und gegen das Liefer-Schema geprüft.
**Auslieferung:** Dienst vor App ausrollen (`docs/habits-runbook.md` und `scripts/deploy-habits.sh` in henemm-infra); nach dem Zusammenführen prüfen.
