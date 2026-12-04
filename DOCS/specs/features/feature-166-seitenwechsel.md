---
entity_id: feature-166-seitenwechsel
type: feature
created: 2026-12-04
updated: 2026-12-04
status: draft
workflow: feat-166-seitenwechsel
issue: 166
epic: 160
parent: workouts
---

# Workout-Übung „Beide Seiten“ mit Seitenwechsel (#166, Epic #160 G6)

## Approval

- [ ] Approved

Freigabe dieser Spec durch den PO.

## Purpose

Eine Workout-Übung kann als „Beide Seiten“ gekennzeichnet werden. Sie läuft dann als ein Eintrag im Programm: erst die rechte Seite, nach einer kurzen Wechselzeit die linke Seite, danach die normale Pause. Heute müssen einseitige Übungen (Seitstütz, Ausfallschritt, Dehnungen) als zwei getrennte Übungen „… links“ und „… rechts“ angelegt werden.

Was Henning merkt: Im Bearbeiten-Blatt einer Übung gibt es den Schalter „Beide Seiten“. Beim Abspielen steht unter dem Übungsnamen „Rechte Seite“ bzw. „Linke Seite“; dazwischen zeigt die Ringmitte 5 Sekunden „Seite wechseln“ mit der Ansage „Seite wechseln“.

## Source

- Analyse und PO-Freigabe des Entwurfs 2026-12-04: `DOCS/context/feat-166-seitenwechsel.md` (Abschnitte „Analysis“ und „PO-Freigabe Entwurf“); Entwurfsseite `DOCS/artifacts/feat-166-seitenwechsel/entwurf.html`
- Basis: `DOCS/specs/features/feature-165-wiederholungen.md` (in main: `WorkoutPhase.reps`, `stepSeconds(isWork:)`, `RepsFinishGate`, Fertig-Knopf, `FlowStep.reps`/`untilTap`)
- Design-Grundlage: `DOCS/adr/0001-inhaltsmodell-grundformen.md` (Grundform Ablauf)
- Bestehende Spec: `openspec/specs/features/workouts.md`

## PO-Entscheidungen (verbindlich)

Ablauf einer beidseitigen Übung:

- Arbeit „Rechte Seite“ (Zeit oder Wiederholungen mit „Fertig“) → 5 s Wechselzeit → Arbeit „Linke Seite“ → normale Pause (Erholung der Übung) → nächste Übung.
- Mit Wiederholungen: „Fertig“ rechts → Wechselzeit, „Fertig“ links → Pause.
- Keine Pause zwischen den Seiten außer der 5-s-Wechselzeit (Varianten „ohne Wechselzeit“ und „normale Pause dazwischen“ verworfen).

Anzeige (die Ringe bleiben wie bei allen Übungen, nur die Mitte ändert sich):

- Während der Arbeit: unter dem Übungsnamen steht violett „Rechte Seite“ bzw. „Linke Seite“ statt „Übung“ (bzw. „Wiederholungen“). Mit Wiederholungen: „12×“ / Name ⓘ / „Rechte Seite“.
- Während der Wechselzeit (Ringmitte): Symbol ⇄ (`arrow.left.arrow.right`), „Seite wechseln“, „als Nächstes: Linke Seite“, Restsekunden. Der innere Ring zählt die 5 s.
- Alternative „Seite im Namen“ (Name plus Seite in einer Zeile) verworfen.

Ansage:

- „Seite wechseln“ (EN „Switch sides“) zu Beginn der Wechselzeit; sie folgt der Einstellung „Übungsnamen ansagen“ (`@AppStorage speakExerciseNames`), ist also nur bei eingeschalteter Einstellung zu hören.

Editor (`PhaseEditorView`):

- Schalter „Beide Seiten“ im Abschnitt „Belastung“ (Überschrift im Code `Work`), unter Dauer bzw. Anzahl; Fußzeile „Erst rechts, dann links.“
- Gesamtdauer der Übung: „30s je Seite + 15s“ bzw. „12× je Seite + 15s“.
- Übungsliste (Phasenzeile): „30s je Seite“ / „12× je Seite“.

Texte (wörtlich, DE / EN):

| Ort | DE | EN |
|---|---|---|
| Schalter | Beide Seiten | Both sides |
| Fußzeile | Erst rechts, dann links. | Right first, then left. |
| Seitenzeile | Rechte Seite | Right side |
| Seitenzeile | Linke Seite | Left side |
| Wechselzeit Titel und Ansage | Seite wechseln | Switch sides |
| Wechselzeit Folgezeile | als Nächstes: Linke Seite | Next: Left side |
| Zusatz in Dauer und Liste | je Seite | per side |

Nicht im Umfang:

- Claude-Lieferformat mit Seite (eigenes Issue, analog #193), Umbau der Standardprogramme (Core Circuit „Seitliche Planke links/rechts“ bleibt), Watch, Widget.

## Architektur-Entscheidung (ADR)

**ADR-Nr.:** keine.

**Entscheidung:** Optionales Feld `bothSides: Bool?` an `WorkoutPhase` (nil oder false = einseitig wie heute). Kein neues Schema, keine Migration: das JSON in UserDefaults `workoutProgramSets` erhält ein optionales Feld, Altdaten bleiben gültig. Der Abspieler bekommt keine zusätzlichen `SessionPhase`-Fälle für jede Seite, sondern einen kleinen Zustand „Seitenanteil“ (rechts, Wechsel, links) neben `currentPhase`; die Phase `.work(i)` bleibt bis zum Ende der linken Seite bestehen, die Wechselzeit ist ein Unterschritt von `.work(i)`. Die Schrittdauer des Wechsels ist die Konstante 5 s.

**Health:** keine Änderung. `WorkoutSessionClock` misst nach Wanduhr; die zweite Seite und die Wechselzeit verlängern nur die gemessene Zeit.

## Alternativen (verworfen)

- **Wechsel ohne Wechselzeit (nur Ansage und sofort links):** vom PO verworfen; zu knapp für den Positionswechsel.
- **Normale Erholungszeit der Übung zwischen den Seiten:** vom PO verworfen; die Pause gehört ans Ende der Übung.
- **Zwei `SessionPhase`-Fälle je Seite (`.workRight`, `.workLeft`):** verworfen; vervielfacht jede Stelle, die heute `.work`/`.rest` unterscheidet (Live Activity, Pause, Ringe).
- **Zwei Phasen im Modell erzeugen („… rechts“, „… links“ automatisch):** verworfen; Henning würde wieder zwei Zeilen sehen und die Zählung „Übung n / m“ würde falsch.
- **Seite als Zusatz im Namen:** verworfen (siehe Anzeige).
- **Standardprogramme sofort umbauen:** verworfen; Altdaten und Katalog-Paare bleiben unangetastet, Budget.

## Dependencies

| Abhängigkeit | Art | Hinweis |
|---|---|---|
| #165 Wiederholungen und „Fertig“ | Basis, in main | `reps`, `stepSeconds`, `RepsFinishGate`, `RepsStepTiming`, Fertig-Knopf |
| #161 FlowSpec-Brücke | Bestand | Golden-Test Pflicht für neue Vorgaben |
| Live Activity (`phaseEndDate`) | Bestand | Phasenende je Seite bzw. Wechsel; Widget unverändert |
| `WorkoutSessionClock`, `HealthKitManager.logWorkout` | Bestand | unverändert |
| Claude-Lieferformat mit Seite | Folge | nicht Teil dieses Schritts |

## Affected Files

App-Code, erwartet **≈ 110–150 Zeilen** (Grenze 250; Tests zählen nicht). Funktionen ≤ 50 Zeilen; `advancePhase` ist bereits lang und bekommt die Seitenlogik in Hilfsfunktionen.

- `Meditationstimer iOS/Tabs/WorkoutProgramsView.swift` (MODIFY, ca. +95–130): `WorkoutPhase.bothSides` mit Codable, `stepSeconds`-nahe Helfer und `totalSeconds`; Abspieler (Seitenzustand, `checkProgress`, `advancePhase`/Wechselübergang, Ansage, Fertig-Sperre, Ringmitte, Live Activity); Editor (Schalter, Fußzeile, Gesamtdauer-Text); Phasenzeile.
- `Meditationstimer iOS/Models/FlowSpec.swift` (MODIFY, ca. +12): `StepSide` (`.right`, `.left`), `FlowStep.side: StepSide? = nil`; Brücke erzeugt bei `bothSides` zwei Arbeitsschritte und einen Wechselschritt.
- `Meditationstimer iOS/Localizable.xcstrings` (MODIFY): neue Texte DE und EN (`extractionState: manual`, `state: translated`, siehe Memory zu Großbuchstaben im Debug).
- `CLAUDE.md` (MODIFY, Doku, Abschnitt Ablauf-Modell: `FlowStep.side`) und `openspec/specs/features/workouts.md` (Doku) zählen nicht zum App-Code.

Tests (zählen nicht zum Budget):

- `LeanHealthTimerTests/WorkoutPhaseMigrationTests.swift` (MODIFY)
- `LeanHealthTimerTests/FlowSpecBridgeTests.swift` (MODIFY)
- `LeanHealthTimerTests/WorkoutSidesTests.swift` (CREATE): reine Entscheidungshelfer des Seitenablaufs
- `LeanHealthTimerUITests/WorkoutSidesUITests.swift` (CREATE, Vorbild `WorkoutRepsUITests`)

## Festlegungen (Tech Lead)

Verbindlich ist das beschriebene Verhalten; Namen dürfen nur mit Begründung im RED-Bericht abweichen.

1. **Modell:** `WorkoutPhase.bothSides: Bool?`. `decodeIfPresent`; Encoding mit `encodeIfPresent` und nur bei `true` (ein `false` wird als `nil` geführt und nicht kodiert). Komfort: `var isBothSides: Bool { bothSides == true }`.
2. **Wechselzeit:** `static let switchSeconds = 5` an `WorkoutPhase`.
3. **Dauer:** Neue Hilfsgröße „Arbeitsdauer der Übung“ je Seite bleibt `stepSeconds(isWork: true)`. `WorkoutSet.totalSeconds` zählt je Phase: einseitig `stepSeconds(true) + restDuration` wie heute; beidseitig `2 × stepSeconds(true) + switchSeconds + restDuration`. Bei Wiederholungen ist die Arbeit 0 s (wie #165), die Wechselzeit von 5 s zählt.
4. **Seitenzustand im Abspieler:** `enum SidePart { case right, switching, left }` als `@State`, Anfangswert `.right`. Einseitige Übungen bleiben immer `.right` und zeigen keine Seitenzeile. Beim Eintritt in `.work(i)` (Programmstart, nächste Übung, nächste Runde, Fortsetzung) wird `.right` gesetzt.
5. **Schrittlänge:** Ein reiner Entscheidungshelfer liefert für (Phase, Seitenanteil) die Schrittlänge: `.switching` = 5 s, sonst `stepSeconds(true)`. `RepsStepTiming` bekommt für `.switching` `isRepsWork == false` (Zeitbasiert mit Countdown-Ton und Auto-Ende nach 5 s); Countdown-Ton in der Wechselzeit entfällt (Schritt kürzer als 3 s Restzeit nach 2 s ist unerwünscht): ein eigener Parameter oder der Helfer meldet für `.switching` keinen Ton.
6. **Übergänge** (`advancePhase`, Fall `.work(i)` bei beidseitiger Übung):
   - `.right` endet (Zeit abgelaufen oder „Fertig“) → `.switching`, `phaseStart = Date()`, Ansage „Seite wechseln“ (nur wenn `speakExerciseNames`).
   - `.switching` endet nach 5 s → `.left`, `phaseStart = Date()`.
   - `.left` endet → wie bisher: Pause (`.rest(i)`) oder `goToNextPhase`, inklusive Ansage der nächsten Übung und Auftakt-Pre-Roll.
7. **„Fertig“:** `workout.training.doneButton` erscheint bei Wiederholungs-Arbeit auf `.right` und `.left`; während `.switching` ist es nicht sichtbar oder gesperrt (`disabled`, nicht antippbar). Die 1-s-Sperre `RepsFinishGate` gilt je Seite ab Beginn der Seite. Doppeltipp springt nicht über die Wechselzeit.
8. **Pause-Knopf:** wirkt in `.switching` wie sonst (Zeit angehalten, Pausenzeit ausgeklammert, danach Fortsetzung der Restzeit). Im pausierten Zustand zeigt die Ringmitte weiterhin die Wechselanzeige.
9. **Ringe:** Äußerer Ring (Programm) rechnet mit `totalSeconds` inkl. Wechselzeit. Innerer Ring zählt die jeweilige Schrittlänge (Seite oder 5 s); bei Wiederholungsarbeit voll wie in #165.
10. **Ringmitte:** Zeit-Arbeit beidseitig: Flamme, Name ⓘ, violette Zeile statt „Übung“ (`workout.training.sideLabel`). Wiederholungs-Arbeit beidseitig: „12×“, Name ⓘ, Zeile `sideLabel` statt „Wiederholungen“ (`workout.training.repsLabel` entfällt dann). Wechselzeit: `arrow.left.arrow.right` in Violett, „Seite wechseln“ (`workout.training.switchLabel`), „als Nächstes: Linke Seite“ (`workout.training.switchNext`), Restsekunden (`workout.training.switchCountdown`).
11. **Ansage:** Der Text kommt aus `Localizable.xcstrings` über `NSLocalizedString`; Sprechen nur bei `speakExerciseNames == true` über den bestehenden Weg (`sounds.speak`); ein reiner Helfer `switchSidesAnnouncement(speakExerciseNames:bundle:) -> String?` macht es testbar (nil bei ausgeschalteter Einstellung).
12. **Live Activity:** Zeit-Arbeit: `phaseEndDate` = Ende der aktuellen Seite bzw. der Wechselzeit; Phasenwert für Wechselzeit wie bei Pause (2). Bei Wiederholungs-Arbeit auf einer Seite `phaseEndDate = nil` wie in #165; in der Wechselzeit gesetzt (5 s). `SessionPhase.endDate(in:from:remaining:)` bekommt dafür den Seitenanteil.
13. **Editor:** `Toggle` „Beide Seiten“ im Abschnitt „Belastung“ unter Dauer/Anzahl mit Fußzeile. Ausschalten setzt `bothSides = nil`. Gesamtdauer-Text (`totalString`): „30s je Seite + 15s“ bzw. „12× je Seite + 15s“ bei beidseitig, sonst unverändert. Phasenzeile (`workLabel`-Verwendung in Liste): beidseitig „30s je Seite“ bzw. „12× je Seite“.
14. **FlowSpec:** `FlowStep.side: StepSide? = nil` (nil wird nicht kodiert; `StepSide: String, Codable, Equatable` mit `.right`, `.left`). Brücke `FlowSpec(WorkoutSet)`: beidseitige Phase wird zu `work(side: .right)`, `work(side: .left)` mit Wechselschritt dazwischen (`cue: .rest`, `seconds: 5`, `text` leer), danach `rest` bei Pause > 0. Beide Arbeitsschritte tragen Dauer bzw. `reps`/`untilTap` wie bei einseitig. Einseitige Phasen liefern exakt die Struktur wie heute (Altgolden).
15. **Health:** keine Codeänderung.

## Accessibility-Kennungen (neu)

| Kennung | Element |
|---|---|
| `workout.phaseEditor.bothSidesToggle` | Schalter „Beide Seiten“ im Phasen-Editor |
| `workout.training.sideLabel` | Zeile „Rechte Seite“ / „Linke Seite“ in der Ringmitte (Label = Text) |
| `workout.training.switchLabel` | „Seite wechseln“ in der Ringmitte |
| `workout.training.switchNext` | „als Nächstes: Linke Seite“ |
| `workout.training.switchCountdown` | Restsekunden der Wechselzeit |
| `workout.setEditor.phaseRow.<index>` | Bestand; Zeilentext „30s je Seite“ prüfbar |

Bestehende Kennungen (`workout.training.doneButton`, `workout.training.repsCount`, `workout.phaseEditor.modePicker`, `workout.programRow.<Name>.start` usw.) bleiben unverändert.

## Expected Behavior

- Input: Eine Phase mit `bothSides = true` in einem Programm; Start des Programms.
- Output: Rechte Seite (Zeit oder Wiederholungen mit „Fertig“), 5 s Wechselzeit mit Anzeige und Ansage, linke Seite, normale Pause, nächste Übung. Ohne `bothSides` verhält sich alles wie heute.
- Side effects: Ein optionales Feld im JSON `workoutProgramSets`; Health-Eintrag mit Wanduhrdauer wie bisher. Keine neuen Permissions, keine neuen AppStorage-Keys (nutzt `speakExerciseNames`), keine neuen Audio-Dateien, neue Texte in `Localizable.xcstrings`.

## Acceptance Criteria

„Unit-M“ = `WorkoutPhaseMigrationTests`, „Unit-F“ = `FlowSpecBridgeTests`, „Unit-S“ = `WorkoutSidesTests`, „UI“ = `WorkoutSidesUITests`.

- **AC-1 (Unit-M): Altdaten bleiben gültig.** Given gespeichertes JSON einer Phase ohne `bothSides`, When dekodiert, Then ist `bothSides == nil`, `isBothSides == false`, und alle übrigen Felder (inkl. `reps`) sind unverändert. Test: `testLegacyPhaseWithoutBothSidesDecodes`.
- **AC-2 (Unit-M): Round-Trip.** Given eine Phase mit `bothSides = true`, When kodiert und dekodiert, Then ist `bothSides == true`; Given `bothSides == nil` oder `false`, Then enthält das JSON den Schlüssel `bothSides` nicht. Test: `testBothSidesRoundTripAndNilNotEncoded`.
- **AC-3 (Unit-M): Gesamtdauer Zeit.** Given eine beidseitige Phase `workDuration = 30`, `restDuration = 15`, Then zählt `WorkoutSet.totalSeconds` (1 Runde) 30 + 5 + 30 + 15 = 80; die einseitige Variante unverändert 45. Test: `testTotalSecondsCountsBothSides`.
- **AC-4 (Unit-M): Gesamtdauer Wiederholungen.** Given beidseitige Phase mit `reps = 12`, `restDuration = 15`, Then ist der Beitrag 0 + 5 + 0 + 15 = 20; bei 2 Runden verdoppelt. Test: `testTotalSecondsBothSidesWithRepsCountsSwitchOnly`.
- **AC-5 (Unit-M): Programmdauer-Text.** Given ein Programm mit beidseitiger Zeitübung, Then enthält `totalDurationString` die doppelte Arbeitszeit (kein „+ Wdh.“); bei beidseitiger Wiederholungsübung erscheint „+ Wdh.“ weiterhin. Test: `testTotalDurationStringWithBothSides`.
- **AC-6 (Unit-F): Golden-Test Brücke Zeit.** Given `WorkoutSet` mit einer beidseitigen Zeitphase (30 s, Pause 15 s), When `FlowSpec(WorkoutSet)`, Then folgen die Schritte: `work` (30 s, `side == .right`), `rest` (5 s, `side == nil`), `work` (30 s, `side == .left`), `rest` (15 s); `totalSeconds` ist 80. Test: `testBothSidesPhaseBridgesToTwoWorkStepsAndSwitchStep`.
- **AC-7 (Unit-F): Golden-Test Brücke Wiederholungen.** Given beidseitige Phase mit `reps = 12`, Then tragen beide Arbeitsschritte `seconds == 0`, `untilTap == true`, `reps == 12`, mit `side` rechts bzw. links, dazwischen der Wechselschritt (5 s). Test: `testBothSidesRepsPhaseBridgesWithSides`.
- **AC-8 (Unit-F): Altgolden und Codable.** Given einseitige Phasen (Zeit und `reps`), Then ist die Brücke strukturgleich zu vorher (`side == nil` überall); `FlowStep.side == nil` wird nicht kodiert, `.right` kodiert als `"right"`. Tests: `testOneSidedBridgeUnchanged`, `testFlowStepSideCodable`.
- **AC-9 (Unit-S): Übergangslogik.** Given der reine Helfer des Seitenablaufs, When eine beidseitige Übung durchläuft, Then folgt auf Ende `.right` der Zustand `.switching`, auf Ende `.switching` der Zustand `.left`, auf Ende `.left` „Übung fertig“ (Pause oder nächste Übung); eine einseitige Übung meldet nach `.right` sofort „Übung fertig“. Tests: `testBothSidesSequenceRightSwitchLeftDone`, `testOneSidedSkipsSideLogic`.
- **AC-10 (Unit-S): Schrittlänge der Wechselzeit und kein Ton.** Given Zustand `.switching`, Then ist die Schrittlänge 5 s, der Schritt ist zeitbasiert (kein „Fertig“ nötig), endet bei ≥ 5 s und meldet keinen Countdown-Ton. Given `.right` bzw. `.left` einer Zeitübung (30 s), Then Schrittlänge 30 s, Ton wie bisher bei ≤ 3 s Rest. Tests: `testSwitchStepFiveSecondsNoBeep`, `testSideStepKeepsCountdownBeep`.
- **AC-11 (Unit-S): „Fertig“ je Seite.** Given beidseitige Wiederholungsübung, Then ist „Fertig“ erlaubt in `.right` und `.left` (jeweils erst ab 1,0 s seit Seitenbeginn und nicht pausiert) und nie in `.switching`. Test: `testFinishGateAppliesPerSideAndBlocksSwitch`.
- **AC-12 (Unit-S): Ansage.** Given `speakExerciseNames == true`, Then liefert der Ansagehelfer „Seite wechseln“ (DE) bzw. „Switch sides“ (EN-Bundle); bei `false` `nil`. Test: `testSwitchSidesAnnouncementFollowsSetting`.
- **AC-13 (Unit-S): Live-Activity-Phasenende.** Given Zeit-Arbeit auf `.right`, `.switching` und `.left`, Then ist das Phasenende jeweils Beginn + Restzeit des jeweiligen Schritts (nicht das Ende der ganzen Übung); bei Wiederholungs-Arbeit auf einer Seite `nil`, in der Wechselzeit gesetzt. Test: `testPhaseEndDatePerSideAndSwitch`.
- **AC-14 (UI): Beidseitige Übung anlegen.** Given Start mit `enable-testing`, When in einem neuen Programm eine Phase angelegt und `workout.phaseEditor.bothSidesToggle` eingeschaltet wird, Then zeigt die Gesamtdauer-Zeile des Editors „je Seite“, die Fußzeile „Erst rechts, dann links.“ ist sichtbar, und nach dem Speichern zeigt die Phasenzeile (`workout.setEditor.phaseRow.0`) „30s je Seite“. Test: `testBeideSeitenAnlegenZeigtJeSeite`.
- **AC-15 (UI): Zeitübung läuft rechts, Wechsel, links.** Given ein Programm mit einer beidseitigen Zeitübung (Arbeit 4 s, Pause 3 s) und einer zweiten Übung, When gestartet (Health-Blätter über `HealthSheetHelper`), Then zeigt `workout.training.sideLabel` zuerst „Rechte Seite“, nach ca. 4 s erscheinen `workout.training.switchLabel` („Seite wechseln“), `workout.training.switchNext` („als Nächstes: Linke Seite“) und `workout.training.switchCountdown`; `sideLabel` ist dann nicht mehr vorhanden; nach ca. 5 s zeigt `sideLabel` „Linke Seite“; danach Pause, dann die nächste Übung ohne `sideLabel`. Test: `testZeitUebungRechtsWechselLinks`.
- **AC-16 (UI): Wiederholungen mit „Fertig“ je Seite.** Given ein Programm mit beidseitiger Wiederholungsübung (12×), When gestartet, Then sind `repsCount` („12×“), Name und `sideLabel` („Rechte Seite“) sichtbar, `workout.training.repsLabel` nicht; nach „Fertig“ (nach > 1 s) erscheint der Wechsel (`switchLabel`, `doneButton` nicht antippbar bzw. nicht vorhanden), danach „Linke Seite“ mit „12×“; nach zweitem „Fertig“ folgt die Pause und `repsCount` ist weg; es springt nie von selbst weiter (Beobachtung ≥ 6 s je Seite). Test: `testWiederholungenFertigRechtsWechselFertigLinks`.
- **AC-17 (UI): Pause in der Wechselzeit.** Given AC-15 während der Wechselzeit, When „Pause“ getippt wird, Then bleibt die Wechselanzeige stehen (Restsekunden ändern sich über 3 s nicht, die Seite springt nicht auf „Linke Seite“); nach „Weiter“ läuft die Wechselzeit weiter. Test: `testPauseWaehrendWechselzeit`.
- **AC-18 (UI): Einseitige Übung unverändert.** Given ein Programm nur mit einseitigen Übungen, When gestartet, Then gibt es weder `workout.training.sideLabel` noch `workout.training.switchLabel`; die Zeile unter dem Namen bleibt „Übung“ bzw. „Wiederholungen“. Test: `testEinseitigeUebungZeigtKeineSeite`.
- **AC-19 (Build, Budget): Reinheit, Build, Budget.** iOS, Watch und Widget bauen; Widget- und Watch-Dateien unverändert (Diff leer); App-Diff höchstens 250 Zeilen (erwartet 110–150), keine Funktion über 50 Zeilen; neue Texte DE und EN vorhanden; Protokoll `Executed N tests` mit N ≥ 1; Bestand (`WorkoutRepsUITests`, `WorkoutCountdownUITests`, `WorkoutHintUITests`, `ProgrammFreigabeUITests`, `AtemSectionsUITests`, `WorkoutSessionClockTests`, `WorkoutRepsFinishGateTests`, `ClaudeApplyTests`, `ClaudeDeliveryDecodingTests`) grün.

## Randfälle

- **Letzte Übung der letzten Runde, beidseitig:** nach der linken Seite endet das Programm wie bisher (Ende-Gong, Health-Eintrag); es folgt keine Pause.
- **Pause 0 s bei beidseitiger Übung:** nach der linken Seite folgt sofort die nächste Übung; die Wechselzeit von 5 s bleibt zwischen den Seiten.
- **Beidseitige Übung als letzte Übung einer Runde:** die Erholung dient wie bisher als Pause zwischen den Runden.
- **Doppeltipp auf „Fertig“ rechts:** der zweite Tipp trifft die Wechselzeit (gesperrt) und springt nicht auf links.
- **Programmstart nach Countdown, Pause und Fortsetzung:** Seitenanteil bleibt erhalten; eine neue Übung beginnt immer mit rechts.
- **Rückschalten des Schalters:** `bothSides = nil`, übrige Werte bleiben.
- **Claude-Lieferung (heute):** liefert kein `bothSides`; unveränderte Lieferungen bleiben gültig; vorhandene beidseitige Übungen werden von einer Lieferung nicht verändert, soweit sie nicht überschrieben werden (Überschreibschutz wie bisher).
- **Zwei Übungen „… links“/„… rechts“ (Standardprogramme, Altdaten):** laufen unverändert als zwei Übungen.
- **Katalogname mit Suffix „ links“/„ rechts“ plus Schalter:** keine Sonderbehandlung; Henning legt einseitige Übungen ohne Suffix an.

## Test Plan

- [ ] Unit (`WorkoutPhaseMigrationTests`): AC-1 bis AC-5
- [ ] Unit (`FlowSpecBridgeTests`): AC-6 bis AC-8 Golden-Tests (Pflicht für neue Vorgaben)
- [ ] Unit (`WorkoutSidesTests`, neu): AC-9 bis AC-13
- [ ] UI (`LeanHealthTimerUITests/WorkoutSidesUITests.swift`, neu, Vorbild `WorkoutRepsUITests`): AC-14 bis AC-18; Aufruf `./Scripts/run-uitests.sh WorkoutSidesUITests/<Methode>` (immer mit Klasse); Startargument `enable-testing`; Health-Blätter über `HealthSheetHelper.swift` (`handleProgramStartHealthPrompts`); Tab-Knöpfe positionsbasiert; Nachweis nur mit `Executed N tests`, N ≥ 1
- [ ] Bestand grün (AC-19)
- [ ] RED-Beleg: neue Tests scheitern zuerst (Feld `bothSides`, `FlowStep.side`, Helfer und Kennungen fehlen)
- [ ] Durchlauf als Nutzer im Simulator vor Übergabe: beidseitige Zeitübung und beidseitige Wiederholungsübung anlegen, Programm starten, Seite, Wechselanzeige und „Fertig“ je Seite sehen, Screenshots Dunkel und Hell; Live Activity im Simulator per Konsolen-Diagnose belegen (kein Gerät von Henning)

## Risiken

- **Abspieler ist zentral und groß (~2000 Zeilen):** Seitenlogik in kleine Hilfsfunktionen und einen reinen Entscheidungshelfer; `advancePhase` darf nicht über 50 Zeilen wachsen. Bei Überschreitung von 250 App-Zeilen STOP.
- **Zusammenspiel mit „Fertig“ und `RepsStepTiming` (#165):** drei Zustände je Übung; AC-9 bis AC-11 und AC-16 sichern ab, dass nichts von selbst weiterspringt und die Wechselzeit zeitbasiert bleibt.
- **Gesamtring und Live Activity:** `totalSeconds` muss mit der gespielten Zeit übereinstimmen, sonst springt der Ring; AC-3, AC-4, AC-13.
- **Pause in der Wechselzeit:** `pausedPhaseAccum` gilt je Schritt; beim Seitenübergang wird er wie bei jedem Phasenwechsel zurückgesetzt (AC-17).
- **Texte in Großbuchstaben im Debug-Build:** neue Schlüssel mit DE und EN eintragen (`extractionState: manual`, `state: translated`).
- **Subagent-Hintergrundläufe und Sperrdatei der UI-Tests:** vor jedem UI-Lauf `/tmp/meditationstimer-uitest.lock` prüfen.

## Definition of Done

- [ ] Build grün für iOS, Watch und Widget
- [ ] AC-1 bis AC-19 nachgewiesen, im Protokoll `Executed N tests` mit N ≥ 1
- [ ] Vollständige Unit-Suite und die genannten UI-Tests grün
- [ ] App-Diff ≤ 250 Zeilen, Funktionen ≤ 50 Zeilen, Widget und Watch unverändert
- [ ] Adversary-Prüfung: Verdict VERIFIED
- [ ] `openspec/specs/features/workouts.md` um „Beide Seiten“ ergänzt; `CLAUDE.md` Abschnitt Ablauf-Modell um `FlowStep.side`
- [ ] Durchlauf als Nutzer im Simulator belegt
- [ ] Änderungen am Gerät von Henning: keine, kein Start auf seinen Geräten

## Changelog

- 2026-12-04: Initial spec created (G6, PO-Freigabe des Entwurfs 2026-12-04, Basis #165 in main).
