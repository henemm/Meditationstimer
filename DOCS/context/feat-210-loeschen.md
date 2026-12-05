# Kontext: feat-210-loeschen (#210, S3/11 Epic #160)

## Request Summary

Alles, was Claude liefert (Challenge, Atemübung, Workout-Programm, Erinnerung), kann Henning in der App löschen bzw. beenden;
Eigenes und Mitgeliefertes bleibt unberührt. Lieferprobe: neue Challenge „Handy beim Essen weg“ (7 Tage, ein Impuls je Tag)
wird geliefert, in der App beendet und verschwindet aus „Heute“ und Leiste, auch nach Neustart. AC-1 bis AC-8 im Issue bindend.
Wortlaut (Löschen, Beenden, Rückfrage) ist PO-Frage → Entwurf vor Spec.

## Bestand je Art (aus Code gelesen, Pfade relativ zu `Meditationstimer iOS/`)

Herkunft: `ClaudeOrigin` (`Models/ClaudeApply.swift:12`), optional `claude` an WorkoutSet, Preset, SmartReminder,
ClaudeStoredChallenge. Geliefert = `claude != nil`. Mitgeliefert = in `MeditationTab.defaultPresets` (`Tabs/MeditationTab.swift:80`,
feste UUIDs, z. B. „Box Breathing“ e1d5a3c9-…) bzw. `defaultWorkoutSets` (`Tabs/WorkoutTab.swift:875`). Kein eigenes Flag.
Speicher: UserDefaults `atemPresets`, `workoutProgramSets`, `smartReminders`, `claudeChallenges` (`Models/ClaudeStore.swift:40-45`).

| Art | Löschweg heute | Lücke gegen AC |
|---|---|---|
| Atemübung | Bearbeiten (…-Knopf) → Editor → „Löschen“ (`Tabs/AtemView.swift:1084-1091`, onDelete aus `MeditationTab.swift:209`), für ALLE Presets | Mitgelieferte haben Löschen-Knopf (AC-3 verbietet); gelöscht kommen sie beim nächsten Laden zurück (`migratingPresets`) |
| Workout-Programm | Zeile `.edit` → SetEditor → „Löschen“ (`Tabs/WorkoutProgramsView.swift:1802-1808`, onDelete aus `WorkoutTab.swift:175`), für ALLE Sets | dito für mitgelieferte Programme |
| Erinnerung | Wischen → „Delete“ in Erinnerungsliste (`SmartRemindersView.swift:141-147`), für alle | keine; Rückfrage gibt es nicht |
| Challenge | **keiner** (Karte `Tracker/ChallengeTodayCard.swift` ohne Menü/Wischen; Tracker per `ChallengeTrackerFilter.visible` versteckt) | Beenden fehlt komplett |

Weitere Fakten:
- Challenges erscheinen nie in der Gewohnheitsleiste (`Services/HabitStrip.swift:21` schließt `challengeItemId != nil` aus) → AC-1 „aus der Leiste“ ist heute schon erfüllt, Test prüft Abwesenheit.
- „Heute“-Karten: `Tabs/TrackerTab.swift:44` `ChallengeTodaySection`, Rahmen aus `ClaudeStore.loadChallenges`, neu geladen bei `.claudeStoreDidChange` (`TrackerTab.swift:79-81,119`). Kennung `challengeCard_<itemId>`.
- Fortschritt: SwiftData-`Tracker` mit `challengeItemId` + `TrackerLog` (`Services/ChallengeProgress.swift:123`). Rücknahme (`applyWithdrawal`, `ClaudeApply.swift:207`) entfernt nur den Rahmen; Tracker und Einträge bleiben → vergangene Kalendertage bleiben (Querregel „Kalender bleibt unverändert“). DayDetailSheet-Filter noch zu bestätigen (Analyse).
- Kein Grabstein: Neue Lieferung derselben itemId legt Gelöschtes neu an (`ClaudeApply.swift:164,189,267,321`); gleiche deliveryId ist No-Op (Log, 50).
- Built-in heißt im Code „Box Breathing“, nicht „Box 4-4-4-4“ (Issue-Wortlaut) → Spec schärft.
- Beispieldatei „Handy beim Essen weg“ fehlt in `Contracts/deliveries/valid/` → neue Datei im bestehenden Format (`challenge-week.json` als Muster), kein neues Feld.

## Bestehende Muster

- Löschen im Editor: `Button(role: .destructive)` am Formularende, nur `!isNew && onDelete != nil`.
- Rückfrage: `confirmationDialog` (Apple-Sprechblase, ab iOS 26 ohne sichtbares Abbrechen gewollt; Memory „Rückfrage = Apple-Sprechblase“).
- Änderung am Store → `NotificationCenter.post(.claudeStoreDidChange)`.
- UI-Tests: `uitest-claude-apply` + `UITEST_CLAUDE_DELIVERY`, `uitest-disk-store`/`uitest-reset-store` für Neustart; Labels deutsch („Bearbeiten“, „Löschen“).

## Dependencies / Dependents

- ClaudeSync liefert den Zustand an den Dienst; entfernte Elemente fehlen danach im Abbild (keine Server-Änderung nötig, AC-5).
- Tests, die grün bleiben müssen: `ClaudeChallengeAnnahmeTests`, `ClaudeReminderApplyTests`, `ChallengeHeuteKarteUITests`, `ClaudeSpeichernUITests` (tearDown löscht per „Löschen“), `ReminderListUITests`, `StableDefaultIdsTests`.

## Existing Specs

- `DOCS/adr/0002-inhaltsmodell-drei-bereiche.md` (Querregel Löschen/Beenden, K1–K7)
- Epic #160, Rücknahme #51 (Spec Runde 2a-3)

## Risks

- Mitgelieferte zurückzuholen statt nicht löschbar → AC-3 verlangt: kein Löschen-Knopf an Mitgeliefertem; Bestandsverhalten für Eigenes darf sich nicht ändern.
- Beenden darf Einträge nicht löschen (Kalender).
- Erneute Lieferung derselben itemId nach Löschen: heute „kommt zurück“; Entscheidung in Analyse.
- UI-Sperrdatei bei parallelen Sitzungen (`/tmp/meditationstimer-uitest.lock`).
