# Context: feat-49-tagebuch (#49, A3 Tagebuch der Einheiten und Rückmeldung)

## Request Summary
Nach einem Workout fragt die App kurz „zu leicht / passt / zu schwer“ (überspringbar, optional ein Satz).
Die App führt ein lokales Tagebuch der Einheiten (Datum, Art, Programm-Kennung, Dauer, beendet/abgebrochen,
Rückmeldung), 90 Tage Rückblick. Speist später den Rückblick für Claude (B3, #58/#59); bis dahin nur lokal.
PO 2026-11-28: #35 verworfen, Dauer-Genauigkeit wie bisher reicht. Sitzungsangaben stellt #49 selbst bereit.

## Related Files
- `Meditationstimer iOS/Tabs/WorkoutProgramsView.swift` — `WorkoutProgramSessionCard` (l.423), `clock: WorkoutSessionClock?` (l.440),
  Start `beginSessionAfterCountdown()` (l.690), natürliches Ende `goToNextPhase()` (l.1243–1265 → `endSession(manual:false)`, l.480),
  Abbruch X-Knopf (l.517) und `onDisappear` (l.577) → `endSession(manual:true)`; `endSession` (l.717) → `logSession()` (l.752);
  Anstrengungs-Blatt (l.580–686, Skip/Save → `close()`), Speicherfehler-Hinweis #122 (l.585–591), ohne Workout direkt `close()` (l.735–742).
  `WorkoutSet` (l.173, `id: UUID`, `claude: ClaudeOrigin?`), Speicher UserDefaults `workoutProgramSets` (l.337).
- `Meditationstimer iOS/Workout/WorkoutSessionClock.swift` — aus #35 Schnitt 1 (bereits geliefert): `EndReason .natural/.manual`,
  `wallDuration`, `activeDuration`, `meetsMinimum` (>3 s), `WorkoutLogging`-Protokoll.
- `Meditationstimer iOS/Tabs/WorkoutTab.swift` — freies Workout: `endSession(completed:)` (l.778), Anstrengungs-Blatt (~l.632–690).
- `Meditationstimer iOS/Tabs/AtemView.swift` — `endSession(manual:)` (l.732), kein End-Blatt.
- `Meditationstimer iOS/Tabs/MeditationTab.swift` — `endSession(manual:)` (l.410), kein End-Blatt.
- `Meditationstimer iOS/Models/TranscriptBuilder.swift` (l.109) — Abbildung eigener Programme auf `own.<uuid-lowercase>`.
- `Meditationstimer iOS/Models/ClaudeApply.swift` (l.11, l.131) — `ClaudeOrigin.itemId` (`claude.*`), UUID bleibt bei Neulieferung.
- `Meditationstimer iOS/Meditationstimer_iOSApp.swift` (l.26–84) — `ModelContainer`, Schema `[Tracker, TrackerLog]` (l.57), Startargumente.
- `Meditationstimer iOS/Localizable.xcstrings` — vorhandene Schlüssel „How hard was that?“, „Skip“.

## Existing Patterns
- Persistenz: SwiftData nur für Tracker; Programme und Einstellungen in UserDefaults. Neues `@Model` = Schemaänderung + Migrationstest
  (`TrackerMigrationTests.swift`). Alternative: kleine JSON-Ablage in UserDefaults/Datei wie `workoutProgramSets`.
- Programm-Kennungen: `builtin.*`, `own.<uuid>`, `claude.*` (Lieferformat `openspec/specs/integrations/claude-lieferformat.md`).
- End-of-session: Anstrengungs-Blatt „How hard was that?“ existiert bereits auf Programm- und freiem Workout-Weg (iOS 18, nur mit Health-Workout).

## Dependencies
- Upstream: #48 A2 (feste Kennungen, geschlossen), #35 Schnitt 1 (Sitzungsuhr, geliefert; Rest verworfen).
- Downstream: B3 `openspec/specs/integrations/claude-rueckblick.md` legt das Zielformat fest:
  `sessions[]`: `startedAt` (UTC), `kind` (meditation|workout|breath), `programId` (Pflicht bei workout/breath, verboten bei meditation),
  `durationSeconds` (0–86400), `completed` (bool); `feedback` nur bei workout: `rating` too_easy|right|too_hard, `note` 1–200 Zeichen einzeilig.
  Max. 1000 Einträge, 90 Tage vor `generatedAt`.
- Konzept `DOCS/konzept-claude-verbindung.md` §2 Nachtrag 13.11. (l.30–39), §7 (l.181–192), §13 Stufe 2 (l.317), §16 (l.356).

## Existing Specs
- `openspec/specs/features/workouts.md` (endSession-Wächter l.244, Logging l.304, Health-Gate l.310)
- `openspec/specs/features/breathing.md`, `meditation-timer.md`, `openspec/specs/integrations/healthkit.md`
- `DOCS/specs/features/feature-35-workout-session-clock.md` (nennt #49-Felder als Schnitt 3)
- Tests: `WorkoutSessionClockTests`, `WorkoutEffortScoreTests`, `StableDefaultIdsTests`, `TranscriptBuilderTests`;
  UI: `WorkoutCountdownUITests`, `ProgrammFreigabeUITests`, `HealthSheetHelper.swift`.

## Risks
- Vier Sitzungsarten mit je eigenem Endpfad (Programm, freies Workout, Atem, Meditation) → Umfang kann 250 Zeilen App-Code sprengen;
  ggf. Schnitt: zuerst Tagebuch + Rückmeldung für Workouts, Atem/Meditation folgen.
- Rückmeldung soll das Anstrengungs-Blatt ergänzen oder ersetzen? (Doppelte Abfrage vermeiden — PO-Frage mit Entwurf.)
- Programm-Weg ohne Health-Workout schließt direkt → Rückmeldung braucht eigenen Weg.
- `onDisappear` zählt als Abbruch (`completed:false`) — gewollt?
- Freies Workout hat keine feste Programm-Kennung; `programId` ist laut B3 für workout Pflicht → Kennung festlegen (z. B. `builtin.free`?) oder Spec B3 anpassen.
- Doppelte Erfassung vermeiden (`onDisappear` nach X-Knopf).

## Analysis

**Type:** Feature

### Affected Files (Variante C, empfohlen)
| Datei | Change | Grund |
|---|---|---|
| `Meditationstimer iOS/Models/SessionDiary.swift` | CREATE | Codable-Eintrag + Speicher in UserDefaults (`sessionDiary`), `record` → ID, `setFeedback(id, rating, note)`, Bereinigung 90 Tage / 1000 Einträge, Dedupe (kind, startedAt), Notiz trimmen/einzeilig/≤200, leer → nil (~60 LoC) |
| `Meditationstimer iOS/Tabs/WorkoutProgramsView.swift` | MODIFY | `record` in `endSession` hinter `sessionEnded`-Wächter (completed = !manual, Dauer `clock.activeDuration`, nur `meetsMinimum`, programId `claude?.itemId` sonst `own.<uuid>`); geteilter Rückmeldeblock im Effort-Blatt; Save schreibt Feedback (~25) |
| `Meditationstimer iOS/Tabs/WorkoutTab.swift` | MODIFY | `record` in `endSession(completed:)`, programId nil; Rückmeldeblock im Effort-Blatt (~25) |
| `Meditationstimer iOS/Tabs/AtemView.swift` | MODIFY | `record` kind breath, programId wie TranscriptBuilder, Schwelle >3 s (~8) |
| `Meditationstimer iOS/Tabs/MeditationTab.swift` | MODIFY | `record` kind meditation, Dauer `min(now, phase1End) − start`, Schwelle >5 s (~8) |
| `Meditationstimer iOS/Localizable.xcstrings` | MODIFY | neue Texte DE/EN |
Geteilter Block `SessionFeedbackSection` (~35 LoC) liegt in `SessionDiary.swift` oder eigener Datei (dann 6 Dateien inkl. xcstrings → in SessionDiary.swift legen).

### Scope / Risk
- Variante A (nur Workouts) ~130 LoC · C (+Atem, Meditation) ~160 LoC · D (C + Rückmeldung auch ohne Health-Workout) ~220–250 LoC.
- Risiko mittel: Endpfade aller vier Sitzungsarten werden berührt; Health-Schreibweg bleibt unverändert.

### Technical Approach
- Speicher: JSON in UserDefaults statt SwiftData (kein Schema-/Migrationsaufwand, TranscriptBuilder liest synchron aus UserDefaults; ~45 KB für 90 Tage).
- Rückmeldung als Block im bestehenden Anstrengungs-Blatt (keine zweite Abfrage; Effort 1–10 bleibt für Apple Health).
- `programId` im Tagebuch optional; freies Workout ohne Kennung bleibt lokal, B3-Export nimmt nur Einträge mit Kennung (Vertrag B3 unverändert).
- Rückmeldung nur bei kind workout; auch nach Abbruch (Blatt erscheint heute schon nach X ab Mindestdauer).
- Alternative: Variante D (Blatt immer, Slider nur mit Health-Workout); Alternative UI: Slider durch Dreierwahl ersetzen (Verlust Health-Anstrengung).

### Dependencies
- B3 `openspec/specs/integrations/claude-rueckblick.md` (Format), `TranscriptBuilder` (Export folgt in #59, nicht hier).

### Open Questions (PO) — beantwortet 2026-11-28: 1 = beide Fragen in einem Blatt (Empfehlung); 2 = vorerst nein (Variante C). Freigabe-Kommentar im Issue #49.
1. Entwurf: Rückmeldung zusätzlich im bestehenden Blatt (empfohlen) oder Anstrengungsregler ersetzen? Entwurf: `docs/artifacts/feat-49-tagebuch/entwurf.html`.
2. Rückmeldung auch, wenn heute kein Anstrengungs-Blatt erscheint (Workouts als Achtsamkeit gespeichert, Health aus/verweigert)? Empfehlung: nein in dieser Runde (C); D als Folgerunde.
