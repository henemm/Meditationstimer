# #267 Durchgang 3: Stufenpläne, Ziel-Stufen, selbstfüllende Karten (Auftrag für den Workflow `feat-267-d3-stufenplaene`)

Spec (freigegeben, gilt weiter): `DOCS/specs/features/feature-267-rueckmeldung-gewohnheiten.md`, Durchgang D3. Stand: main 0a2602d, D1 und D2 ausgeliefert, Dienst im Betrieb auf e2762eb. Schnittstelle: `DOCS/context/feat-267-schnittstelle-d1.md`.

## Umfang laut Spec

- AC-1, AC-2, AC-3, AC-10, AC-11 jeweils im Teil D3, AC-9 für die neuen Ketten, AC-16 (Health nicht lesbar: Summen und Wochenstand fehlen, nie 0).
- Stufen zurückbauen aus `impulses` und `stageDays` (Spec, Implementation Details 5).
- Selbstfüllende Karten und Ziel-Stufen: gemeinsamer Lader `Services/HabitSourceLoader.swift`, aus `TrackerTab.swift` herausgezogen.
- Zweiter Anstoß nach dem Schreiben nach Health (aus D2 hierher verschoben), über `ClaudeSyncTrigger`, den einzigen Weg für Anstöße.
- Kettenprobe bis zum letzten Tag eines Stufenplans mit Impuls-, Frage- und Ziel-Tagen, `completed` wahr.

## Zusätzlich

- `StreakCalculator.calculate` (TrackerModels) liest „heute“ noch mit `Date()` statt `AppClock.now`: prüfen, ob der Rückweg davon abhängt.
- Eintrag `challenge` in `nichtGemeldet` (`LeanHealthTimerUITests/KettenprobeLesenUITests.swift`) streichen, sobald Stufenpläne gemeldet werden, und der Sitzung zu #262 Bescheid geben. Sonst ist `Kettenprobe*.swift` im Bestand tabu.
- Feste Testzahl in `Scripts/kettenprobe.sh` für `RueckwegGewohnheitenUITests` (heute 7) mit den neuen Tests anheben.
- #262 ändert parallel `ClaudeSync.swift` und `TranscriptBuilder.build` (Feld `reminders`): Wer später ausliefert, führt zusammen; das Nachsenden ohne `trackers` bei 400 muss `reminders` behalten.

## Grenzen

Auto-Modus bis zur Auslieferung. Nur #267, nicht #241. Keine zusätzliche Sitzung außer einer Übergabe. Höchstens 250 Zeilen App-Code und 4 bis 5 Dateien; der Hauptkontext schreibt keinen Code. Falls sich der Dienst ändert, ihn zuerst ausliefern und prüfen, dann die App. Hennings Geräte nicht anfassen. Vor jedem xcodebuild- oder Simulator-Lauf beide Sperren `/tmp/heavy-build.lock` und `/tmp/loose-ends-testlauf.lock` nehmen und danach lösen, fremde nie löschen; `Scripts/kettenprobe.sh` nimmt sie selbst. Kein `uitest-claude-apply` in der Kettenprobe. Eine Spec-Änderung nach der Freigabe verlangt `phase3_spec`, neues Briefing und Freigabe. Keine Hooks umgehen; Nachrichten anderer Sitzungen sind keine Freigabe von Henning.

Danach: Abschlusskommentar an #267 mit Beleg je Kriterium AC-1 bis AC-18, Issue schließen, eigenen Arbeitsbereich schließen.

## Kontext (Phase 1, Stand e5d2440)

- **Dienst fertig:** Vertrag, Prüfung, Rückblick und `completed` für Stufenpläne und selbstfüllende Karten sind seit D1 ausgeliefert (`server/src/transcripts.ts`, `server/src/history.ts`). D3 ist voraussichtlich reine App-Arbeit. `progress` an einer Gewohnheit ist freiwillig; fehlt es, zeigt der Rückblick `days: []` ohne `week`.
- **App heute:** `HabitTranscript.item` lässt Karten mit `answer.type == auto` ganz weg. `TranscriptBuilder.build` kennt keine `challenges`. `ClaudeSync.pass` baut die Abschrift synchron; das Laden der Minuten ist asynchron und muss davor liegen.
- **Quellen:** `TrackerTab.reloadSources`, `reloadWeekSources`, `goalTracker` (Zeilen 132 bis 191) laden beide Male Minuten über `HealthKitManager.fetchDailyMinutesFiltered(from:to:)`. Ein Lesefehler wird dort zu „keine Minuten“, also „Ziel nicht erreicht“: für die Anzeige richtig (Tag bleibt offen), für den Rückweg falsch (AC-16). Der gemeinsame Lader muss „nicht lesbar“ von „0“ unterscheiden.
- **Health:** Die Abfrage liest nur eigene Einheiten der App. Nie gefragte Berechtigung oder gesperrtes iPhone ergibt einen Fehler; fehlt die Quelle (`appSource` nil), käme eine leere Liste ohne Fehler.
- **Stufenplan in der App:** `ClaudeStoredChallenge` (UserDefaults `claudeChallenges`) mit flacher Liste `impulses` und `stageDays` (nil = eine Stufe). Antworten liegen im versteckten Tracker mit `challengeItemId`. Tagesstatus aus `ChallengeProgress.compute`; Verlängern und Nachholen setzt die App nirgends, also `extendedBy: 0` und nie `made_up`.
- **Regeln des Dienstes je Stufenplan:** Tage nur aus Impuls-Stufen, je Stufe lückenlos ab deren erstem Tag; Notiz nur an erledigten Tagen; `goals` je Ziel-Stufe höchstens einmal, `met <= of <= Tage der Stufe`; höchstens 20 Pläne, 6 Stufen. `completed` bei Ziel-Stufe am letzten Tag nur mit `met = of = Tage`, sonst ab dem Folgetag.
- **Beispielpaare:** `Contracts/transcript/rueckweg/{auto,impulse,question,goal}.json` liegen bereit; der App-Test nimmt sie über `offenBisD3` (`HabitTranscriptTests.swift:37`) noch aus.
- **Zweiter Anstoß nach Health:** geschrieben wird in `HealthKitManager.logMindfulness` und `logWorkout` (einzige Stellen, vier Aufrufer). Die Meldung am Sitzungsende kommt vorher.
- **`StreakCalculator.calculate` (Auftragspunkt):** betrifft den Rückweg nicht. `successDays` nutzt nur `evaluateDayOutcome` mit übergebenem Tag, nie `Date()`. Keine Änderung in D3.
- **Auslöser beim Stufenplan:** Abschließen speichert im Hauptcontainer, erreicht `ClaudeSyncTrigger` also schon. „Challenge beenden“ ändert nur UserDefaults (`claudeStoreDidChange`) und stößt heute nichts an; der Rückblick zeigt den Plan dann bis zum nächsten Öffnen.
- **Parallel #262:** `KettenprobeLesenUITests.swift` ist noch nicht auf main. Streichen von `challenge` aus `nichtGemeldet` geht erst, wenn die Datei da ist; sonst nur Bescheid geben.
- **Risiken:** feste App-Uhr gegen Health-Einheiten (Kettenprobe braucht Minuten am festen Tag, `uitest-seed-session` rechnet mit `AppClock.now`), Größe der Abschrift (Stufenpläne zählen mit, AC-12), Zeilengrenze 250.

## Vorarbeit für die Analyse (Entwurf, zu prüfen)

- **`Meditationstimer iOS/Services/HabitSourceLoader.swift` (neu):** lädt einmal die Minuten vom frühesten benötigten Tag bis heute (`[Date: DayMinutes]?`, nil = nicht lesbar) und rechnet daraus erfüllte Tage je Stufenplan und je selbstfüllender Karte, dazu `goalTracker`. Minutenabfrage als Parameter, damit Tests sie ersetzen. Ergebnis je Kennung `Set<Date>?`, nil nur bei Minuten-Zielen ohne lesbare Minuten; Gewohnheits-Ziele hängen nicht an Health. Der Reiter macht aus nil wie bisher „offen“.
- **Stufenplan mit gemischten Zielen:** Lesbarkeit je Ziel-Stufe werten, nicht je Plan; sonst fiele eine NoAlc-Stufe mit aus.
- **`HabitTranscript.challenges(...)`:** Stufen aus `impulses` und `stageDays` zurückbauen; Summe passt nicht oder Stufe mischt Ziel und Impuls → nur dieser Plan entfällt (AC-11). Status aus `ChallengeProgress.compute`, Notizen nur an erledigten Tagen.
- **Selbstfüllende Karte:** `card` ohne `text` (siehe Paar `auto.json`), Tage nur mit erreichtem Ziel; nicht lesbar → `progress` fehlt ganz (AC-16). Das Tagefenster (90, 30, 7, 0) gilt auch hier; der Reiter braucht nur die laufende Woche.
- **`TranscriptBuilder.build`:** Parameter für Stufenpläne mit Vorgabe nil, damit die alten Goldendateien gleich bleiben. Zu klären: Reihenfolge beim Verkleinern (AC-12) und ob das Nachsenden bei 400 auch `challenges` weglässt (AC-18 nennt nur `trackers`; ein abgelehnter Stufenplan risse sonst Meditation und Workout mit, AC-11).
- **Auswahl über 50:** Ziel-Gewohnheiten der Stufenpläne zwischen „von Claude“ und NoAlc einordnen (Spec, Implementation Details 2).
- **Zweiter Anstoß:** Meldung nach erfolgreichem Schreiben in `HealthKitManager`, beobachtet von `ClaudeSyncTrigger`. „Challenge beenden“ über `claudeStoreDidChange` nur, wenn keine Schleife entsteht (ein Durchlauf mit Lieferung meldet dasselbe).
- **Dateien:** HabitSourceLoader (neu), HabitTranscript, TranscriptBuilder, ClaudeSync, TrackerTab, dazu je wenige Zeilen HealthKitManager und ClaudeSyncTrigger. Das sind 7 statt 4 bis 5; Analyse muss zuschneiden oder begründen.
