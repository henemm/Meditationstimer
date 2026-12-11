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
