# Kontext: feat-61-erinnerung-baustein (#61, B4b, Teil von Epic #44)

## Request Summary
„Montag 18 Uhr, falls heute noch kein Workout: Rücken A" – Antippen der Mitteilung öffnet genau dieses Programm.
Smarte Erinnerung bekommt ein Ziel (auch für eigene Erinnerungen), Claude-Erinnerungen (Lieferart `reminder`) werden über den
Annahme-Kern angenommen, gekennzeichnet, als Paket zurücknehmbar, Obergrenze sechs aktive Claude-Erinnerungen.
Fertig: alle Tests grün, UI-Test öffnet das Programm aus der Erinnerung.

## Vorarbeit (erledigt)
- #60 B4a: Vertrag `reminder` + `reminderTarget` in `Contracts/schema/delivery-v1.schema.json:489/560`, Spec
  `openspec/specs/integrations/claude-erinnerung.md` (Felder §2, Abschrift §3 `reminders`, Fehlercodes `TARGET_UNKNOWN`,
  `REMINDER_LIMIT` — Grenze über mehrere Lieferungen prüft die App beim Anwenden).
- Beispiele: `Contracts/deliveries/valid/reminder-*.json` (8), `invalid/reminder-*.json` (~20).
- Konzept: `DOCS/konzept-claude-verbindung.md:158-168` (Abschnitt 6.6).
- `reminderTarget.type`: `meditation` | `workout` (`programId?`) | `breath` (`breathId`, Pflicht) | `noalc`.
  Abschrift kennt zusätzlich `{type: tracker, name}` für eigene Tracker-Erinnerungen.

## Related Files
| Datei | Rolle |
|---|---|
| `Meditationstimer iOS/Models/SmartReminder.swift:38-55` | Modell (UUID, title, message, hoursInactive, triggerTime, isEnabled, selectedDays, activityType mindfulness/workout/noalc, trackerID?/trackerName?); synthetisches Codable → neue optionale Felder abwärtskompatibel |
| `Meditationstimer iOS/SmartReminderEngine.swift` | Ablage `@AppStorage("smartReminders")` JSON (l.20/44/56); `scheduleNotifications()` l.322, `scheduleNotification(for:)` l.359, Kennung `activity-reminder-<uuid>-<weekday>` l.411, userInfo nur `trackerID` l.407; Abbruch-Logik l.137/203/301 |
| `Meditationstimer iOS/Meditationstimer_iOSApp.swift:151-280` | `AppDelegate` als `UNUserNotificationCenterDelegate`; `didReceive` (l.201) nur NoAlc/Tracker-Aktionen, normaler Tipp tut nichts; UI-Test-Lieferung DEBUG l.110-125 (`uitest-claude-apply`, `UITEST_CLAUDE_DELIVERY`, `UITEST_CLAUDE_DELAY`) |
| `Meditationstimer iOS/ContentView.swift:36,57,129-146` | `AppTab`, `selectedTab`, `.onOpenURL` → `ShortcutHandler`, onReceive für Start-Notifications (nur Tabwechsel) |
| `Meditationstimer iOS/ShortcutHandler.swift:32-215` | URL-Weg `tab=`; postet `.startWorkoutSession`/`.startBreathingSession(presetName)` – wird nirgends bis zum konkreten Programm ausgewertet |
| `Meditationstimer iOS/Tabs/WorkoutTab.swift:32,41,380` | `startProgram(set)` → `runningSet` bzw. `pendingProgramSet` (Health-Freigabe #122) |
| `Meditationstimer iOS/Tabs/AtemView.swift` | Atem-Presets (`atemPresets`), SessionCard via `runningPreset` |
| `Meditationstimer iOS/Models/ClaudeDelivery.swift:36-42,79,131` | `ClaudeItem`; `reminder` → `.unsupported` → ganze Lieferung `KIND_NOT_SUPPORTED` |
| `Meditationstimer iOS/Models/ClaudeApply.swift:11,44,52-76,86,129,154,171` | reiner Annahme-Kern: `ClaudeOrigin`, `ClaudeApplyState{sets,presets,exercises,log}`, alles-oder-nichts, Revision/`CHANGED_ON_IPHONE`, `applyWithdrawal` über sets/presets/exercises |
| `Meditationstimer iOS/Models/ClaudeStore.swift:18,41-44,109,115-131` | lädt/schreibt UserDefaults-Listen, `badgeText` „von Claude (· angepasst)", postet `.claudeStoreDidChange` |
| `Meditationstimer iOS/Claude/ClaudeSync.swift:52-81` | Abholen → `ClaudeDelivery.read` → `ClaudeStore.apply` |
| `Meditationstimer iOS/Models/TranscriptBuilder.swift:38,136-144` | Kennungen `own.<uuid>` bzw. Claude-`itemId`; `reminders` in Abschrift (§3) prüfen, ob schon gebaut |
| `Meditationstimer iOS/Models/SessionDiary.swift:76` | `programId(claudeItemId:uuid:)` = gleiche Kennungslogik |
| `Meditationstimer iOS/SmartRemindersView.swift:111,159,165,327,360,379,520-547` | Liste, `ReminderRow`, Editor `ReminderEditorView` mit `ReminderSource` (Aktivität/Tracker); keine Zielwahl, keine Claude-Kennzeichnung |

## Existing Patterns
- Claude-Kennzeichnung: `claude: ClaudeOrigin?` + `modifiedAt: Date?` an `WorkoutSet` (WorkoutProgramsView.swift:178-188) und `AtemView.Preset` (AtemView.swift:44-54); Abzeichen über `ClaudeStore.badgeText`.
- Annahme: `applyProgram`/`applyBreath` – Treffer über `claude.itemId`, `revision <= alt` → `.noEffect`, iPhone-Änderung → `CHANGED_ON_IPHONE`.
- Kennungen: `own.<uuid-lowercase>` für eigene, `itemId` für Claude-Bausteine – gleiche Funktion für Ziel-Auflösung nutzbar.

## Dependencies / Dependents
- Hängt an: B1a (#51), B4a (#60), B1c (#53) Brücke, B2d (#57) Dienst-Abgleich — alle geschlossen.
- Abhängig davon: Abschrift §3 `reminders` (Claude sieht seine Erinnerungen), Dienst-Grenze sechs.

## Existing Tests
- `LeanHealthTimerTests/SmartReminderEngineTests.swift` (CRUD, Abbruch-Logik, Persistenz).
- `LeanHealthTimerTests/ClaudeDeliveryDecodingTests.swift:20,67,77` – erwartet `KIND_NOT_SUPPORTED` für `reminder` → muss angepasst werden (nur noch challenge/tracker).
- `ClaudeApplyTests`, `ClaudeStoreTests`, `ClaudeSyncTests` (ohne Erinnerungen).
- UI: `ClaudeKennzeichenUITests`, `ClaudeSpeichernUITests` (Lieferung per Startargument, tearDown zieht zurück). Keiner berührt Erinnerungen.

## Risks
- **Umfang:** Lesen + Annehmen + Grenze + Zurücknehmen + Mitteilungs-userInfo + Tipp-Weg bis zum Programm/Atem + Editor-Zielwahl + Kennzeichnung in der Liste übersteigt wahrscheinlich 250 Zeilen/5 Dateien → Schnitt nötig (Analyse).
- **Tipp-Weg:** heute keine Route „bestimmtes Programm/Atemübung öffnen"; `startProgram` läuft über Health-Freigabe (#122). „Öffnen" = Programm-Startkarte vs. nur hinscrollen ist Produktentscheidung.
- **UI-Test des Tipps:** Mitteilung im Simulator antippen ist in XCUITest nur über Springboard möglich (wacklig); Alternative: Tipp-Weg über denselben Einstieg (userInfo → Route) per Startargument auslösen.
- **Ablage:** Erinnerungen liegen in `@AppStorage` der Engine, nicht in `ClaudeStore` – Annahme-Kern muss sie zusätzlich laden/schreiben und danach neu planen.
- **Grenze sechs:** zählt aktive Claude-Erinnerungen über alle Lieferungen; Überschreitung → ganze Lieferung `REMINDER_LIMIT`.
- **Ziel fehlt** (Programm gelöscht): Tipp darf nicht abstürzen → Tab öffnen ohne Programm.

## Analysis

**Type:** Feature (B4b, Teil von Epic #44)

### Schnitt (Scoping 4–5 Dateien / ±250 LoC App-Code je Runde)
Alles in einer Runde wären ca. 420–480 LoC in 9–10 Dateien. Deshalb drei Runden unter #61, jede mit eigenem spürbaren Ergebnis:

| Runde | Inhalt | Dateien (Change) | App-LoC ca. | Spürbar |
|---|---|---|---|---|
| **61-1 (diese)** | Modell `target`/`claude`/`modifiedAt`; Lieferart `reminder` lesen; Annehmen inkl. Revision, `CHANGED_ON_IPHONE`, `TARGET_UNKNOWN`, `REMINDER_LIMIT` (>6 aktive Claude-Erinnerungen nach Einfügen → ganze Lieferung abgelehnt); Zurücknehmen inkl. Erinnerungen; Speichern in `smartReminders` + Engine neu laden/planen; Ziel in `userInfo` der Mitteilung | `Models/SmartReminder.swift` (MODIFY), `Models/ClaudeDelivery.swift` (MODIFY), `Models/ClaudeApply.swift` (MODIFY), `Models/ClaudeStore.swift` (MODIFY), `SmartReminderEngine.swift` (MODIFY) | ~160 | Claudes Erinnerung erscheint in der Liste und meldet sich zur Zeit; Zurücknehmen entfernt sie |
| 61-2 | Tipp auf die Mitteilung öffnet Programm / Atemübung (Route, Kaltstart-`pending`, Tabwechsel, Auflösung über Kennung, Ziel fehlt → nur Tab) + DEBUG-Startargument für UI-Test | `ReminderRoute.swift` (CREATE), `Meditationstimer_iOSApp.swift`, `ContentView.swift`, `Tabs/WorkoutTab.swift`, `Tabs/MeditationTab.swift` (MODIFY) | ~100 | „Rücken A“ antippen → Programm |
| 61-3 | Abzeichen „von Claude“ in der Erinnerungsliste, Zielwahl (Programm/Atemübung) im Editor für eigene Erinnerungen, `modifiedAt` beim Bearbeiten | `SmartRemindersView.swift` (MODIFY) | ~100 | eigene Erinnerung auf Programm zeigen lassen |

### Technical Approach (Runde 61-1)
- `enum ReminderTarget: Codable, Equatable { meditation, workout(programId: String?), breath(breathId: String), noalc }`; `SmartReminder` + `target: ReminderTarget?`, `claude: ClaudeOrigin?`, `modifiedAt: Date?` (optional → alte JSON-Daten lesbar; Test dafür).
- Abbildung: `time`→`triggerTime` (hh:mm), `weekdays`→`selectedDays`, `lookbackHours`→`hoursInactive`, target meditation/breath→`.mindfulness`, workout→`.workout`, noalc→`.noalc`; `isEnabled` neu = true, beim Ersetzen bleiben `id` und `isEnabled`.
- `ClaudeDelivery.readItem`: `reminder` → `.reminder(...)`; `challenge`/`tracker` bleiben `.unsupported`.
- `ClaudeApplyState.reminders`; `applyReminder` nach Muster `applyBreath`; Zielauflösung: `programId`/`breathId` gegen Claude-`itemId` bzw. `own.<uuid>` (wie `SessionDiary.programId`) in Zustand **oder** derselben Lieferung, sonst `TARGET_UNKNOWN` (Vertrag §2; die App erzeugt für Programme/Atemübungen keine `builtin.*`-Kennungen, Abschrift nennt Vorgaben als `own.<uuid>`).
- `REMINDER_LIMIT`: nach allen Einfügungen im Arbeitszustand Claude-Erinnerungen mit `isEnabled` zählen; > 6 → `.rejected`, alles-oder-nichts.
- `applyWithdrawal`: Treffer zusätzlich in `reminders` (über `itemId`/`packageId`), gleiche Sperrprüfung.
- `ClaudeStore.apply`: `smartReminders` (gleicher Schlüssel wie Engine-`@AppStorage`) laden/schreiben; nach Schreiben `.claudeStoreDidChange` → Engine lädt neu und plant (Observer in der Engine, `ClaudeStore` bleibt rein).
- Engine: `userInfo["target"]` = `{type, id?}` (Grundlage für 61-2).
- Tests: `ClaudeDeliveryDecodingTests` (`unsupportedKinds` ohne `reminder`, die 8 `valid/reminder-*.json` lesbar), `ClaudeApplyTests` (Annahme, Revision, Grenze an beiden Rändern 6/7, Ziel unbekannt, Zurücknehmen Paket), `ClaudeStoreTests` (Schreiben + Engine sieht sie), `SmartReminderEngineTests` (userInfo, alte Daten). UI-Test: Lieferung per `uitest-claude-apply` → Erinnerung „Rücken A“ in der Erinnerungsliste sichtbar; Zurücknahme entfernt sie.

### Scope / Risk
- 5 Dateien, ~160 LoC App-Code. Risiko **mittel**: berührt den zentralen Annahme-Kern (alles-oder-nichts) und die Mitteilungsplanung.
- Zwei Wahrheiten: Engine hält Erinnerungen im Speicher → nach Annahme zwingend neu laden, sonst überschreibt der nächste `saveReminders()` die Lieferung.
- Ein/Aus-Schalter ist keine inhaltliche Änderung (setzt `modifiedAt` nicht), sonst blockiert Abschalten jedes Update.

### Befunde
- Sitzungskarte startet das Programm sofort (`WorkoutProgramSessionCard` onAppear → Countdown, WorkoutProgramsView.swift:~541). „Öffnen“ über `startProgram` hieße also: Workout startet direkt. → PO-Frage für Runde 61-2.
- Abschrift §3 `reminders` ist in der App nicht gebaut (`TranscriptBuilder.swift` ohne `reminders`): Claude sieht seine Erinnerungen nicht. Nicht Teil von #61; dem PO genannt.
- Kein echter Mitteilungstipp im XCUITest (Springboard wacklig): 61-2 prüft denselben Weg per DEBUG-Startargument; den echten Tipp spielt Claude im Simulator selbst durch (`xcrun simctl push` mit userInfo), kein Handtest für den PO.

### Entscheidungen PO
- 2026-11-29 (61-2): Antippen **stellt bereit** – App springt zu den Workouts bzw. zur Atemübung und zeigt das Ziel hervorgehoben/mit Info; gestartet wird erst auf Henning's Tipp auf Start. Kein Sofortstart.

### Open Questions
- keine
