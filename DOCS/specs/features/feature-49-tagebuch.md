---
entity_id: feature-49-tagebuch
type: feature
created: 2026-11-28
updated: 2026-11-28
status: draft
workflow: feat-49-tagebuch
issue: 49
epic: 44
---

# A3: Tagebuch der Einheiten und Rückmeldung „Passte das Programm?“ (#49)

## Approval

- [ ] Approved

Freigabe dieser Rundenspec durch den PO. Der Entwurf (Rückmeldung im bestehenden Anstrengungs-Blatt, Variante C) ist im Issue #49 freigegeben (Kommentar „Entwurf freigegeben“, 2026-11-28); Entwurfsseite im Repo: `DOCS/artifacts/feat-49-tagebuch/entwurf.html`.

## Purpose

Die App führt ein lokales Tagebuch aller Einheiten (Meditation, Atemübung, geführtes Workout-Programm, freies Workout) mit Beginn, Art, Programm-Kennung, tatsächlicher Dauer und „beendet oder abgebrochen“, 90 Tage lang. Nach einem Workout fragt sie zusätzlich „Passte das Programm?“ (zu leicht, passt, zu schwer, dazu optional ein Satz). Das Tagebuch ist die Datenbasis für den späteren Rückblick an Claude (B3, #58/#59); in dieser Runde wird nichts exportiert und nichts angezeigt.

Sichtbar für Henning: In dem Blatt, das heute schon „Wie anstrengend war das?“ zeigt (geführtes Programm und freies Workout), erscheint unter einer Trennlinie die Frage „Passte das Programm?“. Sonst nichts.

## Source

- Kontext und Analyse: `DOCS/context/feat-49-tagebuch.md` (verbindlich: „Analysis“, Variante C)
- Zielformat: `openspec/specs/integrations/claude-rueckblick.md` Abschnitt 2 (`sessions[]`, `kind`, `programId`, `durationSeconds`, `completed`, `feedback`)
- Kennungsregel: `Meditationstimer iOS/Models/TranscriptBuilder.swift` (`meta`, Zeile 108 bis 116: `own.<uuid klein>`, sonst `claude.*`)
- Sitzungsuhr: `Meditationstimer iOS/Workout/WorkoutSessionClock.swift` (#35 S1/S2, geliefert; `activeDuration`, `meetsMinimum`, `EndReason`)
- Entwurf: `DOCS/artifacts/feat-49-tagebuch/entwurf.html`, Kommentar im Issue #49

## Architektur-Entscheidung (ADR)

- **ADR-Nr.:** keine
- **Rationale:** Lokale Entscheidung, kippt keine bestehende ADR. Ablage als Codable-JSON-Feld in UserDefaults (`sessionDiary`) wie `workoutProgramSets`; ein SwiftData-Modell würde Schemaänderung und Migrationstest (`TrackerMigrationTests`) erzwingen, ohne Nutzen (Umfang etwa 45 KB für 90 Tage, `TranscriptBuilder` liest synchron aus UserDefaults).

Alternativen, verworfen für diese Runde:
- **SwiftData-Modell:** sauberere Abfragen, aber Schemaänderung, Migration, Container-Verdrahtung; sprengt Dateizahl und Umfang.
- **Rückmeldung ersetzt den Anstrengungsregler** (Entwurf-Alternative): kürzer, aber Apple Health bekäme keinen Anstrengungswert mehr; vom PO verworfen.
- **Variante D (Rückmeldung auch ohne Health-Workout):** 220 bis 250 Zeilen, eigener Weg für das Blatt; PO: nicht in dieser Runde, Folgerunde möglich.
- **Variante A (nur Workouts ins Tagebuch):** ~130 Zeilen, aber Atem und Meditation fehlten später im Rückblick und im Streak-Bild.

## Scope

App-Code (Grenze 250 Zeilen gilt nur für App-Code; Tests zählen nicht; jede Funktion höchstens 50 Zeilen; höchstens 5 Dateien plus `Localizable.xcstrings`):

| Datei | Änderung | Inhalt | ca. Zeilen |
|---|---|---|---|
| `Meditationstimer iOS/Models/SessionDiary.swift` | neu | `SessionDiaryEntry`, `SessionDiary` (Speicher, `record`, `setFeedback`, Bereinigung, Dedupe, Notiztext, `programId`-Regel), `SessionFeedbackSection` (SwiftUI), DEBUG-Anzeige `diaryReadout` | 110 bis 125 |
| `Meditationstimer iOS/Tabs/WorkoutProgramsView.swift` | ändern | `record` in `endSession` hinter `sessionEnded`-Wächter; Rückmeldeblock im Anstrengungs-Blatt; Save/Skip | 25 bis 30 |
| `Meditationstimer iOS/Tabs/WorkoutTab.swift` | ändern | `record` in `endSession(completed:)`; Rückmeldeblock im Anstrengungs-Blatt; DEBUG-Anzeige einhängen | 28 bis 35 |
| `Meditationstimer iOS/Tabs/AtemView.swift` | ändern | `record` Art `breath` in `endSession(manual:)` | 8 |
| `Meditationstimer iOS/Tabs/MeditationTab.swift` | ändern | `record` Art `meditation` in `endSession(manual:)` | 8 |
| `Meditationstimer iOS/Localizable.xcstrings` | ändern | neue Texte DE/EN (keine Logik) | - |

Summe App-Code etwa 180 bis 205 Zeilen, Grenze 250. Überschreitet die Umsetzung 250: STOP, Grenze nie selbst anheben, Rückfrage mit Schätzung; Rückfall: DEBUG-Anzeige verkleinern, danach Meditation/Atem in eine Folgerunde.

`Meditationstimer iOS/` und `LeanHealthTimerTests/` sind synchronisierte Gruppen: kein Eingriff in `project.pbxproj`. Ob die neue Datei fälschlich ins Watch-Ziel gelangt, belegt der Watch-Build (wie #35 S1, AC-8). Kein Eingriff in Watch, Widget, Info.plist, Entitlements. Neuer UserDefaults-Schlüssel: `sessionDiary` (Safety-Hinweis: kein bestehender Schlüssel ändert sich).

Tests (zählen nicht zum Budget):

| Datei | Änderung |
|---|---|
| `LeanHealthTimerTests/SessionDiaryTests.swift` | neu |
| `LeanHealthTimerUITests/SessionFeedbackUITests.swift` | neu |

## Dependencies

| Abhängigkeit | Art | Hinweis |
|---|---|---|
| `WorkoutSessionClock` (`activeDuration`, `meetsMinimum`, `start`) | genutzt, unverändert | Dauer und Mindestdauer des geführten Programms |
| `ClaudeOrigin.itemId` (`ClaudeApply.swift`) | genutzt, unverändert | Kennung `claude.*` |
| `TranscriptBuilder` Kennungsregel | Vorbild, unverändert | `own.` plus UUID kleingeschrieben |
| Anstrengungs-Blatt in `WorkoutProgramsView` und `WorkoutTab` | erweitert | Rückmeldeblock unter Trennlinie |
| `HealthSheetHelper.swift` (UI-Tests) | genutzt | Health-Freigabe auf dem Programm-Weg |
| B3 / #59 (Export) | nachgelagert | liest das Tagebuch; nicht Teil dieser Runde |
| #122 (Health-Schreibfreigabe) | getrennt | erklärt, warum im Simulator ohne Freigabe kein Anstrengungs-Blatt erscheint |

## Expected Behavior

### `SessionDiaryEntry` (Codable, Sendable)

Felder: `id: UUID`, `startedAt: Date`, `kind` (`meditation`, `workout`, `breath`; Rohwerte wie B3), `programId: String?`, `durationSeconds: Int` (0 bis 86 400, begrenzt), `completed: Bool`, `rating: Rating?` (`too_easy`, `right`, `too_hard`; Rohwerte wie B3), `note: String?`. Keine weiteren Felder (Datenschutzgrenze des Konzepts: kein Puls, keine Kalorien).

### `SessionDiary` (Speicher in UserDefaults, Schlüssel `sessionDiary`)

- `init(defaults: UserDefaults = .standard, now: @escaping () -> Date = Date.init)`: Speicher und Uhr injizierbar (Tests nutzen eine eigene Suite).
- `record(kind:programId:startedAt:durationSeconds:completed:) -> UUID`: hängt den Eintrag an und liefert dessen `id`. **Dedupe:** existiert schon ein Eintrag mit gleichem (`kind`, `startedAt`), ändert `record` nichts und liefert die vorhandene `id`. Danach **Bereinigung:** Einträge mit `startedAt` älter als 90 Tage vor `now` entfallen; bleiben mehr als 1000, bleiben die neuesten 1000. Dauer wird auf 0 bis 86 400 begrenzt.
- `setFeedback(id:rating:note:)`: setzt Bewertung und Notiz am Eintrag; nur bei `kind == workout` wirksam, bei unbekannter `id` wirkungslos. Notiztext: Zeilenumbrüche und Tabs werden zu einem Leerzeichen, Anfang und Ende werden getrimmt, auf 200 Zeichen gekürzt; leer wird `nil`.
- `entries() -> [SessionDiaryEntry]`: lesen, neueste zuletzt; ein nicht lesbarer Speicherinhalt ergibt eine leere Liste und überschreibt nichts, bevor ein neuer Eintrag kommt.
- `static func programId(claudeItemId: String?, uuid: UUID) -> String`: `claudeItemId` falls vorhanden, sonst `"own." + uuid.uuidString.lowercased()` (dieselbe Regel wie `TranscriptBuilder.meta`).
- Das Tagebuch schreibt nie nach HealthKit und liest nie daraus; Fehler beim Schreiben werden still verworfen (Tagebuch ist Beiwerk, kein Abbruchgrund).

### Eintrag je Endpfad (unabhängig vom Erfolg des HealthKit-Schreibens)

1. **Geführtes Programm** (`WorkoutProgramsView.endSession`): hinter dem `sessionEnded`-Wächter, nach `clock.end(...)`, **vor** `logSession()`. Nur wenn `clock.meetsMinimum`. `kind` workout, `startedAt = clock.start`, `durationSeconds = Int(clock.activeDuration.rounded())`, `completed = !manual`, `programId = programId(claudeItemId: set.claude?.itemId, uuid: set.id)`. Die zurückgegebene `id` wird in einem `@State` der Karte gehalten, damit das Blatt Rückmeldung anhängen kann. `onDisappear` und X-Knopf laufen durch denselben Wächter: ein Eintrag je Sitzung.
2. **Freies Workout** (`WorkoutTab.endSession(completed:)`): `kind` workout, `programId` nil, `startedAt = workoutStart`, Dauer = Wandzeit minus bisher aufgelaufene Pausen (`pausedSessionAccum`, nie unter 0), nur wenn Dauer größer als 3 s, `completed` = Parameter. Auch wenn die Sitzung als Achtsamkeit nach Health geht (dann ohne Rückmeldung, da kein Blatt).
3. **Atemübung** (`AtemView.endSession(manual:)`): `kind` breath, `programId` nach derselben Regel aus dem laufenden Preset (`preset.claude?.itemId`, `preset.id`), `startedAt = sessionStart`, Dauer = Ende minus Start, nur wenn größer als 3 s (wie die bestehende Health-Schwelle), `completed = !manual`. Gibt es für die Sitzung kein Preset, bleibt `programId` nil (lokal gespeichert, der Export in #59 nimmt nur Einträge mit Kennung).
4. **Meditation** (`MeditationTab.endSession(manual:)`): `kind` meditation, **keine** `programId`, `startedAt = sessionStart`, Dauer = `min(now, phase1End) − start` (tatsächlich gelaufene Phase 1), nur wenn größer als 5 s (wie die bestehende Health-Schwelle), `completed = !manual`. Die Gesamtdauer inklusive Phase 2 zählt nicht; Phase 2 ist Nachklang.

### Rückmeldeblock `SessionFeedbackSection`

- Ein geteilter SwiftUI-Block, eingesetzt im Anstrengungs-Blatt von `WorkoutProgramsView` und von `WorkoutTab`, direkt unter dem Anstrengungs-Regler und dessen Skala, getrennt durch eine Trennlinie (`Divider`), oberhalb des Speichern-Knopfs.
- Inhalt (Texte wörtlich aus dem freigegebenen Entwurf): Frage **„Passte das Programm?“** (EN „Did the workout fit?“); Dreierauswahl **„Zu leicht“ · „Passt“ · „Zu schwer“** (EN „Too easy“ · „Just right“ · „Too hard“); Eingabefeld, eine Zeile, höchstens 200 Zeichen, Platzhalter **„Ein Satz dazu (optional)“** (EN „One sentence (optional)“).
- **Keine Vorauswahl.** Antippen wählt, erneutes Antippen derselben Option hebt die Wahl auf.
- Bedienung und Schriftbild folgen dem bestehenden Blatt (Farben, `.headline`/`.subheadline`, gerundete Knöpfe); die gewählte Option nimmt die Anstrengungsfarbe des Blatts nicht an, sondern `.orange` wie im Entwurf. Dunkel und Hell wie bisher.
- Bedienkennungen für UI-Tests: `feedbackRating.too_easy`, `feedbackRating.right`, `feedbackRating.too_hard`, `feedbackNote`.
- Blatthöhe: Beide Anstrengungs-Blätter öffnen in voller Höhe (`.presentationDetents([.large])` statt `[.medium]`), weil Regler, Rückmeldeblock und Knöpfe in halber Höhe nicht Platz finden und „Speichern“ abgeschnitten wäre. Der freigegebene Entwurf legt keine Höhe fest; die volle Höhe ist die Voraussetzung, dass sein Inhalt vollständig sichtbar ist (Befund F001 im Adversary-Dialog, 2026-11-28).
- Der Block ist verfügbar, wo das Blatt heute erscheint: nur mit geschriebenem Health-Workout (iOS 18+). Ohne Health-Workout erscheint er nicht (PO-Entscheidung, Variante C).

### Speichern und Überspringen

- **Speichern:** Anstrengungswert wie bisher nach Health (unverändert). Wurde eine Bewertung gewählt, ruft das Blatt `setFeedback(id:rating:note:)` mit der Notiz auf. Wurde keine Bewertung gewählt, wird auch eine eingetippte Notiz nicht gespeichert (kein Eintrag ohne Bewertung; im Format ist `note` ohne `rating` zulässig, aber der Entwurf fragt zuerst nach der Wahl).
- **Überspringen:** speichert weder Anstrengung noch Rückmeldung (wie bisher für die Anstrengung). Der Tagebuch-Eintrag der Einheit selbst bleibt.
- Rückmeldung erscheint auch nach vorzeitigem Beenden (Blatt erscheint heute schon dort), nur für `kind` workout.

### DEBUG-Anzeige für UI-Tests

Nur in DEBUG-Bauten und nur mit Startargument `uitest-diary-readout`: `WorkoutTab` legt unauffällig ein Element mit Kennung `diaryReadout` ein, dessen Beschriftung den jüngsten Tagebuch-Eintrag in einer Zeile ausgibt (`count=<n>;kind=<k>;programId=<id oder ->;completed=<0|1>;rating=<r oder ->;note=<n oder ->`). Sie aktualisiert sich über eine Benachrichtigung, die `record` und `setFeedback` senden. In Release-Bauten ist der Code nicht enthalten (`#if DEBUG`). Für die UI-Tests lohnt sich dieser Weg gegenüber einem Dateizugriff, weil der UI-Test den App-Speicher nicht lesen kann und kein neues Startargument im App-Delegate nötig ist.

## Acceptance Criteria

„Unit“ = `LeanHealthTimerTests/SessionDiaryTests.swift` (XCTest, `@testable import Lean_Health_Timer`, deutsche `testXyz`-Namen, eigene `UserDefaults`-Suite je Test, feste Zeitbasis). „UI“ = `LeanHealthTimerUITests/SessionFeedbackUITests.swift`, Aufruf nur mit `./Scripts/run-uitests.sh Klasse/Methode`; Nachweis nur mit `Executed N tests`, N ≥ 1.

- AC-1 (Unit): Eintrag anlegen. Given ein leeres Tagebuch, When `record(kind: .workout, programId: "own.x", startedAt: t0, durationSeconds: 600, completed: true)`, Then `entries()` enthält genau diesen Eintrag mit allen Feldern, die zurückgegebene `id` passt, `rating` und `note` sind nil. Test: `testRecordLegtEintragAn`.
- AC-2 (Unit): Dedupe. Given ein Eintrag (workout, t0), When `record` mit gleicher Art und gleichem `startedAt`, Then bleibt es ein Eintrag und die `id` ist dieselbe. Gleicher `startedAt` bei anderer Art zählt als eigener Eintrag. Tests: `testGleicheArtUndStartWirdNichtDoppeltGespeichert`, `testGleicherStartAndereArtIstEigenerEintrag`.
- AC-3 (Unit): Bereinigung nach Alter. Given Einträge bei `now − 89 Tage` und `now − 91 Tage`, When ein neuer Eintrag aufgenommen wird, Then bleibt der 89-Tage-Eintrag, der 91-Tage-Eintrag entfällt. Test: `testEintraegeAelterAls90TageEntfallen`.
- AC-4 (Unit): Bereinigung nach Anzahl. Given 1000 Einträge und ein neuer, Then enthält das Tagebuch 1000 Einträge, der älteste entfällt, der neue bleibt. Test: `testHoechstens1000EintraegeNeuesteBleiben`.
- AC-5 (Unit): Notiztext. Given Notizen „  Nach der Planke\nwar Schluss.  “, nur Leerzeichen, 250 Zeichen lang, „a\tb\r\nc“, When `setFeedback`, Then Ergebnis „Nach der Planke war Schluss.“, nil, genau 200 Zeichen, „a b c“ (kein Zeilenumbruch, kein Tab im Ergebnis). Tests: `testNotizWirdGetrimmtUndEinzeilig`, `testLeereNotizWirdNil`, `testNotizWirdAuf200Zeichenbegrenzt`.
- AC-6 (Unit): Rückmeldung setzen. Given ein workout-Eintrag, When `setFeedback(id, .too_hard, "Zu viel")`, Then trägt der Eintrag `rating == too_hard` und die Notiz; unbekannte `id` ändert nichts; bei `kind` meditation oder breath bleibt `rating` nil. Rohwerte der Bewertung sind `too_easy`, `right`, `too_hard` (Kodierung geprüft). Tests: `testSetFeedbackSchreibtBewertungUndNotiz`, `testSetFeedbackIgnoriertUnbekannteIdUndNichtWorkout`, `testBewertungRohwerteEntsprechenB3`.
- AC-7 (Unit): Kennungsregel. `programId(claudeItemId: "claude.ruecken-a-7hq2mz", uuid: u)` ergibt `claude.ruecken-a-7hq2mz`; ohne Claude-Kennung `own.` plus `u` in Kleinbuchstaben (Vergleich gegen die Kennung aus `TranscriptBuilder` für denselben Satz). Test: `testProgrammKennungFolgtTranscriptBuilderRegel`.
- AC-8 (Unit): Speicherformat und Robustheit. Eine Kodierung und Dekodierung über `UserDefaults` bewahrt Daten bei neuer `SessionDiary`-Instanz; beschädigter Inhalt unter `sessionDiary` ergibt `entries() == []` ohne Absturz. Dauer unter 0 oder über 86 400 wird begrenzt. Tests: `testTagebuchUeberlebtNeueInstanz`, `testBeschaedigterSpeicherErgibtLeereListe`, `testDauerWirdBegrenzt`.
- AC-9 (UI): Rückmeldeblock im Blatt. Given Start mit `enable-testing`, `uitest-diary-readout`, Health freigegeben (`HealthSheetHelper`), When ein geführtes Programm gestartet und nach mehr als 3 s über den X-Knopf beendet wird, Then erscheint das Blatt „Wie anstrengend war das?“ und darunter „Passte das Programm?“ mit den drei Optionen (`feedbackRating.*`) und dem Feld `feedbackNote`; keine Option ist ausgewählt. Test: `testBlattZeigtRueckmeldungOhneVorauswahl`.
- AC-10 (UI): Speichern schreibt Rückmeldung. When „Zu schwer“ gewählt, Notiz „Nach der Planke war Schluss“ eingegeben und „Speichern“ getippt wird, Then zeigt `diaryReadout` nach dem Schließen `kind=workout`, `completed=0`, `rating=too_hard`, `note=Nach der Planke war Schluss`, `programId` beginnt mit `builtin.`, `own.` oder `claude.`. Test: `testSpeichernSchreibtRueckmeldungInsTagebuch`.
- AC-11 (UI): Überspringen speichert nur die Einheit. When das Blatt mit „Überspringen“ geschlossen wird, Then zeigt `diaryReadout` einen Eintrag mit `rating=-` und `note=-`, und der Eintrag zählt `count` eins höher. Test: `testUeberspringenLaesstRueckmeldungLeer`.
- AC-12 (UI/Simulator): Natürliches Ende. Ein kurzes Programm läuft bis zum Ende; Then zeigt `diaryReadout` `completed=1`. Falls kein ausreichend kurzes Programm ohne Eingriff in `WorkoutProgramsView` verfügbar ist, wird dieser Fall im Simulator-Durchlauf (siehe Test Plan) belegt und im Bericht begründet. Test: `testNatuerlichesEndeIstBeendet`.
- AC-13 (Struktur): Umfang und Pfade. Der Diff berührt nur die fünf App-Dateien oben (plus Tests, plus `Localizable.xcstrings`); `SessionDiary.swift` enthält kein `HealthKit`; die Datei enthält `#if DEBUG` für die Anzeige; kein `project.pbxproj`-Eingriff; Produktiv-Diff höchstens 250 Zeilen, keine Funktion über 50 Zeilen. Nachweis: Diff-Sicht und Zeilenzählung.
- AC-14 (Texte): `Localizable.xcstrings` enthält DE und EN für „Did the workout fit?“, „Too easy“, „Just right“, „Too hard“, „One sentence (optional)“ mit `"extractionState": "manual"` und `"state": "translated"` (kein Großschreibungs-Artefakt im Debug-Bau, Memory Bug 38). Nachweis: Screenshot im Simulator (Deutsch) zeigt „Passte das Programm?“, „Zu leicht“, „Passt“, „Zu schwer“, „Ein Satz dazu (optional)“.
- AC-15 (Regression): Bestehende Unit-Suite grün; bestehende Workout-UI-Tests (`WorkoutCountdownUITests`, `ProgrammFreigabeUITests`, Fälle mit `startFirstWorkoutSession`) bleiben grün; Build grün für iOS (`iPhone 17 Pro`, iOS 27.2), Watch und Widget.
- AC-16 (Durchlauf): Live-Durchlauf im Simulator (siehe Test Plan) mit Screenshots vor der Übergabe.

## Test Plan

Unit (TDD RED zuerst, dann implementieren):

- `SessionDiaryTests`: AC-1 bis AC-8. GIVEN eigene `UserDefaults`-Suite und feste Uhr WHEN record, setFeedback, Bereinigung, Kodierung THEN Einträge, Ids, Notiztext, Kennungen wie beschrieben.
- RED-Beleg: Die Tests scheitern zuerst am Übersetzungsfehler „cannot find `SessionDiary`“ im Testziel; Ausgabe im RED-Bericht.

UI (TDD RED zuerst; die Tests scheitern zunächst, weil `feedbackRating.*` und `diaryReadout` fehlen):

- `SessionFeedbackUITests`: AC-9 bis AC-12. Aufbau: Startargumente `enable-testing`, `uitest-diary-readout`, Sprache Deutsch. Workout-Tab öffnen, Programm starten (Vorbild `WorkoutCountdownUITests.startPreset`), Health-Fenster über `HealthSheetHelper.handleProgramStartHealthPrompts()` und `allowHealthSheetCompletely()` freigeben (Allow zweisprachig), nach etwa 5 s per X-Knopf beenden (deterministisch, `completed=0`). Danach das Blatt prüfen und Wahl, Notiz, Speichern bzw. Überspringen ausführen; `diaryReadout` über `app.staticTexts["diaryReadout"].label` lesen.
- Der einfachste Testweg: DEBUG-Anzeige `diaryReadout` im Workout-Tab (siehe oben), denn der UI-Test kann den App-Speicher nicht lesen und das Gerät von Henning ist nicht beteiligt. Risiko dazu unter Risiken.

Bestand:

- Vollständige Unit-Suite (Aufruf wie in `CLAUDE.md`), Workout-UI-Tests wie in AC-15; jeweils `Executed N tests` mit N ≥ 1.
- Build iOS, Watch, Widget; Diff- und Zeilenzählung (AC-13).

Pflicht-Durchlauf im Simulator `iPhone 17 Pro` (iOS 27.2), vor der Übergabe, kein Gerät von Henning:

1. App starten (Deutsch, mit Health-Freigabe), Workout-Tab, Programm starten, kurz laufen lassen, per X beenden: Blatt mit Anstrengung und „Passte das Programm?“ prüfen (Screenshot Hell und Dunkel), „Zu schwer“ plus Notiz, Speichern; Tagebuch-Eintrag über `diaryReadout` prüfen.
2. Kurzes Programm bis zum natürlichen Ende laufen lassen: `completed=1`.
3. Freies Workout: kurz laufen lassen, beenden, Blatt, Überspringen: Eintrag ohne Rückmeldung.
4. Atemübung (mehr als 3 s) und Meditation (mehr als 5 s Phase 1) je beenden: Eintrag mit Art und Kennung wie festgelegt (Meditation ohne Kennung).
5. Sitzung unter 3 s bzw. 5 s: kein Eintrag.
Erwartet: kein Absturz, Rückmeldeblock nur bei Workout, Anstrengungswert wird weiter nach Health geschrieben (Blatt Speichern wie bisher). Screenshots in den Bericht.

## Nicht in Scope

- Export des Tagebuchs in die Abschrift und Fassung 2 des Formats (`history`): #59.
- Eigener Bildschirm oder Anzeige des Tagebuchs in der App.
- Rückmeldung ohne Health-Workout (Variante D) und Rückmeldung für Atem oder Meditation.
- Änderung des Anstrengungswerts, der Health-Schreibwege, der Streak-Logik, der Schwellen für Health.
- Löschen oder Bearbeiten einzelner Tagebuch-Einträge, Tagebuch in iCloud/Watch.
- Programm-Kennung für freies Workout (bleibt nil; Vertrag B3 unverändert, der Export nimmt nur Einträge mit Kennung).
- Neue Berechtigungen, Info.plist, Entitlements, Änderung bestehender AppStorage-Schlüssel.

## Risiken

- **Vier Endpfade berührt.** Jede Stelle bekommt einen eigenen Eintrag nach den oben genannten Regeln; Doppelaufrufe (`onDisappear` nach X) fängt der bestehende `sessionEnded`-Wächter beim Programm, das Dedupe (Art, `startedAt`) beim Rest. Der Health-Schreibweg bleibt unverändert und ist vom Tagebuch entkoppelt.
- **Blatt im Simulator.** Das Anstrengungs-Blatt erscheint nur mit geschriebenem Health-Workout (#122). Läuft der UI-Test ohne vollständige Freigabe, erscheint es nicht. Vorbeugung: `HealthSheetHelper.allowHealthSheetCompletely`; Fallback bei instabilem Freigabedialog: DEBUG-Startargument `uitest-effort-sheet`, das das Blatt ohne Health-Workout zeigt (erst nach Rückfrage mit Schätzung, da es Umfang kostet; zählt dann zum Budget).
- **DEBUG-Anzeige im Produktionscode.** Eng gefasst (`#if DEBUG` plus Startargument), wenige Zeilen; kein Einfluss auf Release.
- **Dauer im freien Workout.** Wandzeit minus aufgelaufene Pausen; eine beim Ende offene Pause wird nicht abgezogen (Näherung, keine Rückwirkung auf Health).
- **Umfang.** Zielwert 180 bis 205, Grenze 250; Überschreitung heißt STOP.
- **Zielmitgliedschaft.** Neue Datei in `Meditationstimer iOS/Models/`; Watch-Build belegt, dass sie dort nicht landet (wie #35).
- **Speicherwachstum.** 1000 Einträge etwa 150 KB; gelesen und geschrieben wird bei jedem `record`, einmal je Sitzung, unkritisch.

## Definition of Done

- [ ] AC-1 bis AC-16 nachgewiesen, im Protokoll `Executed N tests` mit N ≥ 1
- [ ] Vollständige Unit-Suite und bestehende Workout-UI-Tests grün; neue UI-Tests grün
- [ ] Build grün für iOS (`iPhone 17 Pro`, iOS 27.2), Watch und Widget
- [ ] Zeilenzählung: Produktiv-Diff ≤ 250, Funktionen ≤ 50, nur die genannten Dateien
- [ ] Durchlauf im Simulator (alle fünf Schritte) mit Screenshots vor der Übergabe
- [ ] Adversary-Prüfung: Verdict VERIFIED
- [ ] Änderungen am Gerät von Henning: keine, kein Start auf seinen Geräten

## Changelog

- 2026-11-28: Angelegt als Spec für #49 (Variante C: Tagebuch für vier Sitzungsarten, Rückmeldung im bestehenden Anstrengungs-Blatt der beiden Workout-Wege; Export folgt in #59).
- 2026-11-28: Blatthöhe ergänzt (volle Höhe, damit der freigegebene Inhalt samt Speichern-Knopf sichtbar ist; F001).
