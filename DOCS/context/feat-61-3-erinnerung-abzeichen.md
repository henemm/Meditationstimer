# Context: feat-61-3-erinnerung-abzeichen (#61, Runde 61-3)

## Request Summary
Letzte Runde von #61 (B4b). In „Smart Reminders“ (Einstellungen) zeigt jede von Claude gelieferte Erinnerung das
Abzeichen „von Claude“ (bzw. „von Claude, geändert“), wie Programme und Atemübungen. Im Editor kann Henning für
**eigene** Erinnerungen ein Ziel wählen (Programm oder Atemübung, oder kein Ziel), damit das Antippen der Mitteilung
dorthin führt (Weg aus 61-2). Der Editor führt `target`, `claude`, `modifiedAt` selbst; die R12-Zielwiederherstellung
in der Engine wird ersetzt, damit sich ein Ziel auch entfernen lässt.

Plan aus 61-1 (`DOCS/context/feat-61-erinnerung-baustein.md:70`): nur `SmartRemindersView.swift`, ~100 LoC.

## Related Files
| Datei | Stelle | Rolle |
|---|---|---|
| `Meditationstimer iOS/SmartRemindersView.swift` | 113-140 Liste, 330-358 `ReminderRow`, 382-546 `ReminderEditorView`, 522 `saveReminder` | Abzeichen in der Zeile; Zielwahl im Editor; Editor baut heute `SmartReminder` ohne `target/claude/modifiedAt` |
| `Meditationstimer iOS/SmartRemindersView.swift` | 29, 113, 246-275 | Liste nur bei `smartRemindersEnabled && allPermissionsGranted` – im Simulator nie erfüllt → DEBUG-Ausnahme für UI-Test nötig (Entscheid 61-1, Spec feature-61-erinnerung-annehmen.md Risiken) |
| `Meditationstimer iOS/SmartReminderEngine.swift` | 128-153 `updateReminder`/`merging` (R12) | `r.target = updated.target ?? old.target` verhindert „kein Ziel“; `claude`-Erhalt und `modifiedAt` bleiben (nicht doppelt bauen) |
| `Meditationstimer iOS/Models/SmartReminder.swift` | 38-80 | `ReminderTarget` (.meditation, .workout(programId?), .breath(breathId), .noalc); `target/claude/modifiedAt` optional |
| `Meditationstimer iOS/Models/ReminderRoute.swift` | 62-66 `ReminderRouting.ids` | Kennungen der Programme/Atemübungen (`claude.*` oder `own.<uuid-klein>`) – für die Zielauswahl wiederverwenden |
| `Meditationstimer iOS/Views/ExerciseDetailSheet.swift` | 144-156 `ClaudeOriginBadge` | vorhandenes Abzeichen (Kapsel, `.ultraThinMaterial`, `ClaudeStore.badgeText`) |
| `Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:1329`, `AtemView.swift:189` | Verwendung des Abzeichens | Muster |
| `LeanHealthTimerUITests/ReminderTapUITests.swift` | | 61-2-Tests, nutzen `uitest-reminder-tap`, `uitest-disk-store` |

## Existing Patterns
- Abzeichen: `ClaudeOriginBadge(modifiedAt:identifier:)` neben dem Titel.
- Kennung eines Bausteins: `SessionDiary.programId(claudeItemId:uuid:)`.
- Programme/Atemübungen liegen in UserDefaults (`WorkoutSet`, `AtemView.Preset`), Laden wie in `ContentView`/Tabs.
- Editor-Quelle `ReminderSource` (activity/tracker) bestimmt, was „inaktiv“ heißt; Ziel ist davon getrennt.

## Dependencies / Dependents
- Upstream: 61-1 (Annahme, R12), 61-2 (Antippen öffnet Ziel, Rahmen).
- Downstream: keine weiteren Runden; mit 61-3 ist #61 fertig (Ticket-Fertig: UI-Test öffnet Programm aus Erinnerung – in 61-2 erfüllt; Abzeichen hier).

## Existing Specs
- `DOCS/specs/features/feature-61-erinnerung-annehmen.md` (61-1, Risiken „Ziel entfernen erst ab 61-3“, „Vorgezogenes modifiedAt“)
- `DOCS/specs/features/feature-61-2-erinnerung-antippen.md`

## Risks
- **Ziel ↔ Aktivität:** Ziel Programm passt fachlich zu Aktivität Workout, Atemübung zu Meditation. Ob die Zielwahl an die Aktivität gekoppelt ist, ist eine PO-/Entwurfsfrage.
- **Claude-Erinnerung bearbeiten:** Darf Henning das Ziel einer Claude-Erinnerung ändern? Nach 61-1 setzt eine Änderung `modifiedAt` → Abzeichen „geändert“, spätere Lieferung wird blockiert (`CHANGED_ON_IPHONE`). Konsistent mit Programmen.
- **Rechte-Schranke im Simulator:** UI-Test braucht DEBUG-Startargument, das die Liste trotz fehlender Rechte zeigt.
- **Ziel zeigt ins Leere** (Programm gelöscht): Editor muss ein unbekanntes Ziel anzeigen können, ohne abzustürzen.
- `ReminderEditorView.body` ist schon > 50 Zeilen; Zielwahl als eigene Teil-View auslagern.
- Sichtbare Änderung → Entwurf (Heute/Entwurf, Hell/Dunkel) vor der Spec, Freigabe als Issue-Kommentar.

## Analysis

**Type:** Feature (Runde 61-3 von #61)

### Affected Files (Change Type)
| Datei | Change | ca. LoC |
|---|---|---|
| `Meditationstimer iOS/SmartRemindersView.swift` | MODIFY: Abzeichen in `ReminderRow`; Editor-State `target`, `saveReminder` kopiert bestehende Erinnerung (`var r = reminder ?? SmartReminder(...)`) und überschreibt nur Felder; Picker einbinden; DEBUG-Argument `uitest-reminders-list` (Liste trotz Rechte-Schranke, keine Auto-Abschaltung) | +60 |
| `Meditationstimer iOS/Views/ReminderTargetPicker.swift` | CREATE (+ pbxproj, falls nicht synchronisierte Gruppe): Teil-View `Binding<ReminderTarget?>`, Aktivität, Listen | +90 |
| `Meditationstimer iOS/SmartReminderEngine.swift:134` | MODIFY: `r.target = updated.target` (ohne `?? old.target`) | ±1 |
| `LeanHealthTimerTests/SmartReminderEngineTests.swift:520-556` | Test anpassen: Bearbeiten startet als Kopie; zusätzlich Ziel entfernen → `nil`, `modifiedAt` gesetzt | Test |
| `LeanHealthTimerUITests/ReminderListUITests.swift` | CREATE: Abzeichen sichtbar, Ziel wählen/entfernen | Test |

Gesamt ~165 LoC App-Code in 3 Dateien (Plan 61-1 schätzte 100 nur für SmartRemindersView – zu knapp).

### Technical Approach (Empfehlung A + i)
- Zielwahl **an Aktivität gekoppelt**: Workout → „Kein Ziel“ + Programme; Meditation → „Kein Ziel“ + Atemübungen; NoAlc/Tracker → keine Zielwahl. Wechsel der Aktivität setzt Ziel auf „Kein Ziel“.
- Laden: `WorkoutSet.loadStored(from: .standard)` (`workoutProgramSets`), `AtemView.Preset.loadStored(from: .standard)` (`atemPresets`), Helfer in `Models/ClaudeStore.swift:23-60`; einmal beim Erscheinen. Kennung je Eintrag über `SessionDiary.programId(claudeItemId:uuid:)` (wie Routing 61-2); Name dazu.
- Ziel ins Leere (gelöschtes Programm) oder von Claude gesetztes `.meditation`/`.noalc`: feste Zusatzzeile mit gleichem Tag („Ziel nicht mehr vorhanden“), damit Bearbeiten es nicht stillschweigend löscht. `.meditation`/`.noalc` werden nicht neu angeboten.
- R12: `claude`-Erhalt und `modifiedAt` bleiben in der Engine (nicht doppelt bauen); Entfernen des Ziels einer Claude-Erinnerung setzt `modifiedAt` über den bestehenden `changed`-Vergleich.
- Abzeichen: `ClaudeOriginBadge(modifiedAt:identifier:)` neben dem Titel, nur bei `claude != nil`.

### Alternativen (verworfen, Begründung)
- B freie Zielwahl (~60 LoC): Tipp-Ziel kann der geprüften Aktivität widersprechen („Meditation fehlt“ → öffnet Workout-Programm). Mehr Erklärungsbedarf.
- R12 (ii) Flag `clearTarget`: neues Modellfeld, zusätzlicher Zustand.
- Kein Ziel-Editor, nur Abzeichen (~10 LoC): dann bleibt das Risiko „Ziel lässt sich nie entfernen“ offen und eigene Erinnerungen können nicht auf Programme zeigen (Ticket-Umfang „auch für eigene Erinnerungen nutzbar“).

### Dependencies
61-1 (Modell, R12, Annahme), 61-2 (Routing, Rahmen). Keine Downstream-Runde; danach #61 schließen.

### Open Questions (PO, über Entwurf)
- Zielwahl an Aktivität gekoppelt (Empfehlung) oder frei?
- Darf Henning das Ziel einer Claude-Erinnerung ändern (→ „geändert“, Claude kann sie nicht mehr aktualisieren)? Empfehlung: ja, wie bei Programmen.

### Entwurf (vor Spec, PO-Freigabe ausstehend)
- Seite: https://claude.ai/artifact/MuUY5wNikmbaYzW5yVn8PR
- Repo: docs/artifacts/feat-61-3-erinnerung-abzeichen/ (index.html + heute-*.png aus Simulator, Wegwerf-Kopie mit DEBUG-Einstieg)
- A (empfohlen): Zielwahl an Aktivität gekoppelt, Zeile „Beim Antippen öffnen“ im Zeitplan; B: freie Zielwahl.

### Korrektur PO 2026-11-30
Kein Abzeichen „von Claude“ (Grundsatz, siehe CLAUDE.md und Epic #44). `ReminderRow` bleibt unverändert; Runde 61-3 = nur Zielwahl + Ziel entfernen. Bestehende Hinweise an Programmen/Atemübungen: #149.
