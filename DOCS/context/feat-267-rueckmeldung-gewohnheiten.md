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

## Analysis

### Type
Feature. Bereich Gewohnheiten, Baustein Rückweg. Kein neuer Inhalt, keine neue Oberfläche. Von Claude lieferbar: ja (Hinrichtung besteht), hier entsteht nur die Rückmeldung.

### Was bleibt als echter Unterschied
Der Dienst kann `challenges`/`trackers` annehmen und zeigt Challenges im Rückblick; die App sendet beides nie. Für Antworten an Karten fehlt auch im Vertrag der Platz.

### Entscheidungen (Ansatz)
1. **Vertrag: Fassung 2 wird ergänzt, keine Fassung 3.** Nur neue freiwillige Felder; ältere Apps bleiben gültig (AC-7). Verworfen: Fassung 3 (zweiter Prüfweg, Weiche in Datenbank-Wand und Dienst, ohne Nutzen, solange nichts wegfällt).
2. **AC-6, nur Eigenes von Claude? Regel übertragbar, keine PO-Frage:** Wie bei Meditation und Workout gehen alle Gewohnheiten als **Baustein** mit (Kennung, Name, Symbol, Art; `claude-gewohnheit-stufenplan.md` Abschnitt 3; nötig, damit Claude ein Ziel auf `own.<uuid>`/`builtin.noalc` setzen kann). **Antworten und Tage nur bei `claude.*`** (PO-Entscheidung 10.12.2026). Der Prüfer lehnt sie an `own`/`builtin` ab.
3. **Tracker von Claude:** neu `card` (`text`, `answer` mit `type` scale/note/auto und `goal?`, `rhythm?`, `fulfilled?`) und `progress` mit `days` (höchstens 90 Tage: `date`, `fulfilled`, je nach Art `value` (Skala, Zähler) oder `level` (Name der Stufe), `note` nur bei Karten) und `weeks` (höchstens 13: `start`, `met`, `of`). `mode` entfällt genau dann, wenn `card` da ist. Wochen statt nur der laufenden Woche: sonst sähe Claude am Montag nie das Ergebnis der Vorwoche.
4. **Stufenpläne:** `stages` aus `impulses`/`stageDays` des Rahmens zurückgebaut; Impuls bekommt freiwillig `kind: question`. Ziel-Stufen nur als Summe `goals {stage, met, of}`, nie Minuten. Rückblick ergänzt `completed`, sobald der letzte Tag erledigt oder vorbei ist.
5. **Ortstag:** neues freiwilliges Feld `localDate` (Tag des iPhones; höchstens 1 Tag neben dem UTC-Tag von `generatedAt`). Der Dienst nutzt es für „nicht in der Zukunft“, aktuellen Tag und Ende des Zeitraums; ohne Feld gilt wie bisher der UTC-Tag. Verworfen: Prüfung pauschal um 1 Tag lockern (dann wäre `day` im Rückblick nach Mitternacht um 1 falsch).
6. **Gelöschter Ziel-Tracker:** Ein `trackerId` ohne Eintrag in `trackers` macht die Abschrift nicht mehr ungültig (in der App ist Löschen erlaubt). Beispiel `goal-tracker-unknown` wandert nach `valid`.
7. **Auslöser (AC-4):** Entgegen dem Issue-Text gibt es heute auch nach einer Sitzung keinen. Neu für beides: Speichern in der Gewohnheiten-Datenbank (`ModelContext.didSave`) und `SessionDiary.didChange` stoßen nach kurzer Sammelpause einen Abgleich an; läuft gerade einer, folgt genau ein weiterer statt zu verfallen. Hintergrundzeit anfordern, damit „antworten und App sofort verlassen“ noch ankommt. Verworfen: Aufruf an jeder Schreibstelle (leicht zu vergessen).
8. **Datum (AC-8):** `submitCard`/`submitInline` und der Abgleich nutzen `AppClock.now`. Karten: Kalendertag; übrige Gewohnheiten: `DayAssignment` (`dayStartHour`).
9. **Robustheit:** Die App lässt eine Einzelheit weg, die der Dienst ablehnen würde, nie die ganze Abschrift. Beleg über Goldendateien, die App und Dienst prüfen.
10. **AC-5:** Zurückgenommen = Eintrag `claude.<id>` samt Antworten fehlt; die Gewohnheit selbst bleibt laut S9-Regel in der App und erscheint als eigener Baustein ohne Antworten.
11. **Datenschutztext** der Zustimmungsseite wird wahr gemacht: Antworten auf Gewohnheiten und Stufenpläne von Claude sind lesbar, Einträge eigener Gewohnheiten, Stimmung und Health-Daten nicht.

### Was hinausgeht (AC-10)
Alle Gewohnheiten: Kennung, Name, Symbol, Art, Einstellungen. Von Claude zusätzlich: Kartentext, Regel, je Tag Antwort/Stufe/Zahl, Notiz der Karte, Wochenstand, Tagesstatus und Summen der Stufenpläne. Nie: Health-Minuten, Uhrzeit eines Eintrags, Auslöser, Ort, Notizen an Nicht-Karten, Einträge eigener Gewohnheiten.

### Scope und Schnitte (je Schnitt ein Durchgang, 250 Zeilen App-Code)
| Schnitt | Inhalt | App-Code (Schätzung) |
|---|---|---|
| 1 | Gewohnheiten: Vertrag, Prüfer, Dienst, Rückblick `trackers`, Zustimmungstext; App sendet Trackerbausteine, Antworten, Wochen (Skala, Notiz, Bestand), `localDate`, Auslöser, Uhr; Kettenprobe Karte und 3 von 3 | 5 Dateien, ~220 |
| 2 | Stufenpläne und selbstfüllende Karten: Vertrag `kind`, `completed`, gelöschter Ziel-Tracker; Quellen-Laden aus `TrackerTab` in einen gemeinsamen Dienst; Kettenprobe bis zum letzten Tag | 4 Dateien, ~200 |

#267 schließt erst nach Schnitt 2.

### Risk Level: MEDIUM
Eine ungültige Abschrift nähme auch Meditation und Workout mit; Schleife Speichern → Abgleich → Speichern (Abgleich speichert nur bei echter Lieferung).

### Open Questions
- keine Produktfrage offen

### Nach der Gegenprüfung (gilt vor dem Text oben)
- **Zu 3, Wochen:** nur `week {start, met, of}` der laufenden Woche. Vergangene Wochen liest Claude aus `days[].fulfilled` (90 Tage). Keine Liste `weeks`.
- **Zu 5, Ortstag:** kein Feld `localDate` (bräuchte eine Migration der Datenbank-Wand). Der Dienst erlaubt Tage bis UTC-Tag + 1; „heute“ für `day`, `completed` und das Ende des Standard-Zeitraums ist der spätere von UTC-Tag und letztem gemeldetem Tag. Damit stimmt der Rückblick auch nach Mitternacht.
- **Zu 6:** nur die Lockerung am Dienst, keine zusätzliche Weglass-Regel in der App.
- **Zu 7, Auslöser:** `TrackerManager.logEntry` speichert nicht selbst (Autosave). `didSave` bleibt der eine Beobachter, muss aber für Zähler/Stufen in der Kettenprobe belegt werden; sonst ausdrücklicher Aufruf an den 3-4 Schreibstellen. `SessionDiary.didChange` kommt VOR dem Health-Schreiben (`MeditationTab.swift:534-545`): nach dem Health-Schreiben erneut anstoßen, sonst fehlt die Minute im Ziel-Tag.
- **Neu 12, gleiche Sekunde:** Der Dienst verwirft eine Abschrift mit gleichem `generatedAt` still. Die App sendet mindestens letzte Zeit + 1 s.
- **Neu 13, Größe:** Der Dienst nimmt höchstens 256 KiB (413 träfe auch Meditation und Workout). Die App kürzt das Tagefenster 90 → 30 → 7 → 0, bis es passt; Test mit maximalem Inhalt.
- **Neu 14, Rückbau der Stufen:** `kind: question` trägt die Frage in `text`, nie zusätzlich `question`. Passen `days` und Zahl der Impulse nicht zusammen, entfällt dieser eine Stufenplan.
- **Neu 15, AC-8:** dritte Stelle mit echtem Datum: Standard-Zeitstempel von `TrackerManager.logEntry`.
- **Im Aufbau** (`overview.building`): Karten ohne `mode` zählen mit (Wahrnehmen nicht); nur testen.

### Schnitte (ersetzt die Tabelle oben; je Schnitt ein Durchgang, höchstens 250 Zeilen App-Code)
| Schnitt | Inhalt | App-Code |
|---|---|---|
| 1 | Vertrag, Prüfer, Dienst, Rückblick und Zustimmungstext vollständig; App sendet Gewohnheiten mit Antworten und Wochenstand (Skala, Notiz, Bestand), Uhr, Größenkappe; Kettenprobe Karte und 3 von 3, Zurücknehmen, Ändern | ~230 |
| 2 | Auslöser nach Antwort und nach Sitzung, Folgedurchlauf, Hintergrundzeit, monotone Zeit; Kettenprobe ohne Neustart | ~100 |
| 3 | Stufenpläne, Ziel-Stufen, selbstfüllende Karten (gemeinsames Laden der Quellen); Kettenprobe bis zum letzten Tag | ~230 |
