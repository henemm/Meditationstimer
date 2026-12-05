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

## Analysis

**Type:** Feature (Epic #160, S3). Ziel vor Ticket: Bereich quer (Meditation, Workout, Gewohnheiten); Baustein „Löschen/Beenden“ der Querregel ADR 0002. App kann schon: Löschen für Atemübung, Programm, Erinnerung (auch Geliefertes). Echter Unterschied: Challenge beenden fehlt; Mitgeliefertes zeigt fälschlich Löschen. Schritt damit kleiner als geplant.

**Von Claude lieferbar:** ja (Challenge-Lieferung per `challenge_create`, Beispieldatei `Contracts/deliveries/valid/challenge-handy-essen.json`, Validator 620/620 grün, kein neues Feld).

### Affected Files

| Datei | Change | Zweck |
|---|---|---|
| `Meditationstimer iOS/Models/ClaudeStore.swift` | MODIFY | `endChallenge(itemId:in:)`: Rahmen aus `claudeChallenges` entfernen; bei unlesbarem Speicher nichts schreiben; `.claudeStoreDidChange` posten |
| `Meditationstimer iOS/Tracker/ChallengeTodayCard.swift` | MODIFY | „…“-Menü (Kennung `challengeMenu_<itemId>`), Eintrag „Challenge beenden“, Rückruf `onEnd`; Knopf außerhalb der `onOpen`-Fläche |
| `Meditationstimer iOS/Tabs/TrackerTab.swift` | MODIFY | Zustand `pendingEnd`, `confirmationDialog` an der Section, Aufruf `endChallenge` |
| `Meditationstimer iOS/Tabs/MeditationTab.swift` | MODIFY | `onDelete: nil` für ids aus `defaultPresets` |
| `Meditationstimer iOS/Tabs/WorkoutTab.swift` | MODIFY | `onDelete: nil` für ids aus `defaultWorkoutSets` |
| `Meditationstimer iOS/Localizable.xcstrings` | MODIFY | neue Texte DE/EN |
| `Contracts/deliveries/valid/challenge-handy-essen.json` | CREATE (erledigt) | Lieferprobe |

**Scope/Risk:** ca. 55–80 Zeilen App-Code, 6 Dateien (eine davon Texte). Risiko mittel-niedrig: Löschen nur des Rahmens; SwiftData-Tracker und Einträge bleiben (Kalender unverändert, `Services/TrackerDayEntries.swift:40`, `Views/DayDetailSheet.swift:157` – nur Fragetext entfällt, wie bei Rücknahme). Leiste: `Services/HabitStrip.swift:21` schließt Challenges aus.

### Technical Approach

Variante A (Plan-Bewertung, Tabelle): „…“-Menü + Rückfrage, Rahmen entfernen. Verworfen: B langes Drücken (unsichtbar, ~40 LoC), C Wischen (keine List, fragil), D Grabstein-Liste (+50–90 LoC, neuer Speicher, nicht verlangt), E Tracker mitlöschen (verletzt AC-6). Mitgeliefert per id erkennen, nicht per Name (gelieferte Übung namens „Box Breathing“ behält Löschen). Issue nennt „Box 4-4-4-4“, im Code heißt die mitgelieferte Übung „Box Breathing“ (id e1d5a3c9-…) → Spec schärft.

### Tests (Plan)

- AC-1 UI: Lieferung (startDate = heute umgeschrieben), Menü → Beenden → Karte weg; Neustart mit `uitest-disk-store` OHNE erneute Lieferung → weiterhin weg; Leiste ohne Challenge.
- AC-2 UI: gelieferte Atemübung (`breath.json`), Programm (`exercise-and-program.json` o. ä.), Erinnerung (`reminder-*.json`) über vorhandene Wege löschen.
- AC-3 UI: Box Breathing-Editor ohne „Löschen“, eigenes Programm/Geliefertes bleiben bzw. verschwinden korrekt.
- Unit: `endChallenge` entfernt nur den Rahmen, unlesbarer Speicher bleibt unangetastet; Rücknahme danach = noEffect.
- Regression: ClaudeChallengeAnnahmeTests, ClaudeReminderApplyTests, ChallengeHeuteKarteUITests, UI-Dateien mit „Löschen“ im tearDown.

### Open Questions

- Wortlaut (PO, AC-4) – Entwurf im Issue-Kommentar 7440176286.
- Erneute Lieferung nach Löschen bringt Inhalt zurück (keine Grabstein-Liste); in Spec als Verhalten festhalten.

### PO-Entscheidung 05.12.2026 (Issue-Kommentar 7440213665)

- Beenden wie Entwurf (①/②). Zusätzlich: Löschen von Atemübung, Programm, Erinnerung fragt nach („„<Name>“ löschen?“ / „Das lässt sich nicht rückgängig machen.“ / „Löschen“).
- Dateischnitt angepasst (max. 5 Swift-Dateien): Rückfrage Beenden lebt in `ChallengeTodayCard.swift` (ruft `ClaudeStore.endChallenge` direkt; TrackerTab lädt per `.claudeStoreDidChange`), Mitgeliefert-Prüfung und Lösch-Rückfrage in den Editoren `AtemView.swift` / `WorkoutProgramsView.swift`, Wisch-Rückfrage in `SmartRemindersView.swift`. MeditationTab/WorkoutTab/TrackerTab bleiben unverändert. Dazu `Localizable.xcstrings`.
