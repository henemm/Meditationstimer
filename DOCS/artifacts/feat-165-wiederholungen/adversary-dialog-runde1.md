# Adversary Dialog — feat-165-wiederholungen
Spec: DOCS/specs/features/feature-165-wiederholungen.md
Datum: 2026-12-04 15:08

## Checkliste
- [x] Input: Eine Phase mit `reps = n` (1…99) in einem Programm; Start des Programms.
- [ ] Output: Im Abspieler zeigt die Ringmitte „n×“, der Name nennt die Übung, „Fertig“ beendet die Übung nach frühestens 1 s; es folgen Erholung (zeitbasiert) und nächste Übung. Ohne `reps` verhält sich alles wie heute.
- [x] Side effects: Ein optionales Feld im JSON `workoutProgramSets`; Health-Eintrag mit gemessener Wanduhrdauer wie bisher. Keine neuen Permissions, keine neuen AppStorage-Keys, keine neuen Audio-Dateien, neue Texte in `Localizable.xcstrings` (DE/EN).
- [x] **AC-1 (Unit-M): Altdaten bleiben gültig.** Given gespeichertes JSON einer Phase ohne `reps`, When dekodiert, Then ist `reps == nil` und `workDuration`/`restDuration` unverändert. Test: `testLegacyPhaseWithoutRepsDecodes`.
- [x] **AC-2 (Unit-M): Round-Trip.** Given eine Phase mit `reps = 12`, When kodiert und dekodiert, Then ist `reps == 12`; Given `reps == nil`, Then enthält das JSON den Schlüssel `reps` nicht. Test: `testRepsRoundTripAndNilNotEncoded`.
- [x] **AC-3 (Unit-M): Gültigkeitsgrenze.** Given JSON mit `reps` 0, -3, 100, 500, When dekodiert, Then `reps == nil`; bei 1 und 99 bleibt der Wert. Test: `testRepsOutsideRangeBecomesNil`.
- [x] **AC-4 (Unit-M): Vorrang und Schrittdauer.** Given Phase mit `reps = 12`, `workDuration = 30`, `restDuration = 15`, Then `stepSeconds(isWork: true) == 0` und `stepSeconds(isWork: false) == 15`; ohne `reps` ist der Arbeitsschritt 30 s. Test: `testRepsTakesPrecedenceOverWorkDuration`.
- [x] **AC-5 (Unit-M): Gesamtdauer.** Given ein Set mit zeitbasierter Phase (30 s + 10 s) und einer Wiederholungsphase (`reps` 12, Erholung 15 s), 2 Runden, Then ist `totalSeconds` = Summe der zeitbasierten Anteile plus Erholung ohne Arbeitszeit der Wiederholungsphase. Test: `testTotalSecondsCountsRepsStepAsZero`.
- [x] **AC-6 (Unit-F): Golden-Test Brücke.** Given `WorkoutSet` mit einer Wiederholungsphase, When `FlowSpec(WorkoutSet)`, Then enthält der Arbeitsschritt `seconds == 0`, `untilTap == true`, `reps == n`, der Erholungsschritt `seconds == restDuration`, `reps == nil`, und `totalSeconds` zählt 0 für den Arbeitsschritt; zeitbasierte Sets liefern unverändert dieselbe Struktur wie bisher (Altgolden). Tests: `testWorkoutRepsPhaseBridgesToUntilTapStepWithReps`, `testTimedWorkoutBridgeUnchanged`.
- [x] **AC-7 (Unit-G): Fehltipp-Sperre.** Given Schrittbeginn, When `RepsFinishGate.isAllowed` bei 0,0 s, 0,99 s, 1,0 s, 5 s und jeweils pausiert/nicht pausiert, Then ist „Fertig“ nur bei ≥ 1,0 s und nicht pausiert erlaubt. Test: `testFinishGateRespectsOneSecondAndPause`.
- [x] **AC-8 (Unit-G): Kein Ton, kein Auto-Ende.** Given ein Wiederholungs-Arbeitsschritt (reiner Entscheidungshelfer des Abspielers), When 0, 3, 60, 3600 s vergangen sind, Then meldet der Helfer weder „Countdown-Ton fällig“ noch „Schritt beendet“; bei einem Erholungsschritt derselben Phase (15 s) meldet er Ton bei ≤ 3 s und Ende bei ≥ 15 s. Test: `testRepsWorkStepNeverAutoEndsOrBeeps`, `testRestStepOfRepsPhaseStaysTimed`.
- [x] **AC-9 (UI): Wiederholungsübung anlegen.** Given Start mit `enable-testing`, When in einem neuen Programm eine Phase angelegt, `workout.phaseEditor.modePicker` auf „Wiederholungen“ gestellt und die Anzahl 12 gewählt wird, Then zeigt die Phasenzeile „12×“ und nicht „30s“. Test: `testWiederholungsuebungAnlegenZeigt12x`.
- [x] **AC-10 (UI): Programm abspielen mit „Fertig“.** Given ein Programm mit Wiederholungsübung (12×, Erholung 5 s) und einer zweiten Übung, When gestartet (Health-Blätter über `HealthSheetHelper`), Then sind `workout.training.repsCount` mit „12×“ und `workout.training.repsLabel` sichtbar, `workout.training.doneButton` ist nach > 1 s tippbar, nach Tipp folgt die Erholung, und die Ringmitte zeigt nicht mehr „12×“; es springt nicht von selbst weiter (Beobachtung ≥ 6 s vor dem Tipp). Test: `testFertigBeendetWiederholungsuebungUndGehtWeiter`.
- [x] **AC-11 (UI): „Fertig“ gesperrt in Pause und in der ersten Sekunde.** Given AC-10 während der Wiederholungsübung, When „Pause“ getippt wird, Then ist `workout.training.doneButton` nicht aktiv (`isEnabled == false`); nach „Weiter“ wird er wieder aktiv. Test: `testFertigWaehrendPauseGesperrt`.
- [x] **AC-12 (UI): Zeitübung unverändert.** Given ein Programm nur mit zeitbasierten Phasen, When gestartet, Then gibt es weder `workout.training.repsCount` noch `workout.training.doneButton`. Test: `testZeitUebungZeigtKeinFertig`.
- [x] **AC-13 (Build, Budget): Reinheit, Build, Budget.** iOS, Watch und Widget bauen; Widget-Dateien unverändert (Diff leer); App-Diff höchstens 250 Zeilen (erwartet 120–160), keine Funktion über 50 Zeilen; neue Texte DE und EN vorhanden; Protokoll `Executed N tests` mit N ≥ 1; Bestand (`WorkoutCountdownUITests`, `WorkoutHintUITests`, `ProgrammFreigabeUITests`, `AtemSectionsUITests`, `WorkoutSessionClockTests`, `ClaudeApplyTests`, `ClaudeDeliveryDecodingTests`) grün.

## Dialog

### Runde 1
**Adversary:** Spec komplett gelesen, drei App-Dateien per Diff gegen ff053bd8 geprueft, Unit-Klassen WorkoutPhaseMigrationTests, FlowSpecBridgeTests, WorkoutRepsFinishGateTests selbst gelaufen, AtemSectionsUITests selbst gelaufen, Info-Knopf-Wackler dreimal auf dem Branch und einmal auf der Basis nachgestellt.
**Implementierer:** Belege:
Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:229
AC-1 bis AC-3: `reps` optional, `decodeIfPresent` mit Bereichsfilter 1...99 (WorkoutProgramsView.swift:270), `encodeIfPresent` (Zeile 281). Unit-Lauf `adversary-unit.txt`: testLegacyPhaseWithoutRepsDecodes, testRepsRoundTripAndNilNotEncoded, testRepsOutsideRangeBecomesNil passed (18 Tests WorkoutPhaseMigrationTests, 0 Fehler).
Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:248
AC-4/AC-5: `stepSeconds(isWork:)` liefert 0 fuer Arbeitsschritt mit reps; `WorkoutSet.totalSeconds` (Zeile 200) nutzt ihn. testRepsTakesPrecedenceOverWorkDuration und testTotalSecondsCountsRepsStepAsZero passed.
Code reference: Meditationstimer iOS/Models/FlowSpec.swift:77
AC-6: Bruecke setzt `seconds: 0, untilTap: true, reps` (FlowSpec.swift:77-78), Erholungsschritt bleibt zeitbasiert (Zeile 81). testWorkoutRepsPhaseBridgesToUntilTapStepWithReps und testTimedWorkoutBridgeUnchanged passed (FlowSpecBridgeTests 25 Tests, 0 Fehler).
Code reference: Meditationstimer iOS/Models/FlowSpec.swift:32
`FlowStep.reps: Int? = nil`, Codable-Synthese, nil wird nicht kodiert (Altgolden testAC5_AltJsonAtem/testAC6_AltJsonWorkout passed).
Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:2013
AC-7/AC-8: `RepsFinishGate.isAllowed` (`!isPaused && stepElapsed >= 1.0`) und `RepsStepTiming` (Zeile 2022ff); WorkoutRepsFinishGateTests 3 Tests passed.
Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:1235
checkProgress nutzt `RepsStepTiming`: kein Ton, kein Auto-Ende beim Wiederholungs-Arbeitsschritt; Erholung bleibt zeitbasiert.
AC-9 bis AC-12: Beleg `test-green-ui-reps.txt` (WorkoutRepsUITests, 4 Test Case passed, heute 15:08). Code: Ringmitte repsCenter (WorkoutProgramsView.swift:1119), Fertig-Knopf doneButton (Zeile 662), innerer Ring voll (Zeile 997).
AC-13: `git diff --numstat ff053bd8 -- 'Meditationstimer iOS' Services 'Meditationstimer Watch'` = 4+0 (xcstrings) + 12+1 (FlowSpec) + 171+60 (WorkoutProgramsView) = 248 Zeilen inkl. Strings, 244 reiner Swift-Code, Grenze 250 knapp eingehalten. Widget- und Watch-Diff leer. Build: build-green.txt TEST BUILD SUCCEEDED, build-watch.txt und build-widget.txt BUILD SUCCEEDED. Keine neue Funktion ueber 50 Zeilen (groesste neue: checkProgress, rund 25 Zeilen). Texte DE/EN: Timed, Count, "%@ + reps", "Work: %@  Rest: %llds" neu in Localizable.xcstrings; "Repetitions" und "Done" bestanden schon. AtemSectionsUITests (adversary-ui-atem.txt): 13 Test Case passed, TEST SUCCEEDED. Unit-Gesamtsuite test-run-output.txt: 797 Tests, 0 Fehler.

### Runde 2
**Adversary:** Nachgebohrt an Pause-Zustand ueber mehrere Schritte, Randfaellen und dem Info-Knopf-Wackler.
**Implementierer:** Befunde:
Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:658
F001 (HIGH): `stepElapsed` = `now - phaseStart - pausedPhaseAccum`. `pausedPhaseAccum` wird nur in `togglePause` addiert (Zeile 898) und nirgends zurueckgesetzt (grep: Zeilen 504, 538, 658, 888, 898, 909, 927, 946, 996, 1237, kein Reset; `goToNextPhase` setzt nur `phaseStart`, Zeile 1349/1357). Wer in irgendeinem frueheren Schritt N Sekunden pausiert hat, hat in jedem spaeteren Wiederholungsschritt "Fertig" erst nach N+1 s statt 1 s (RepsFinishGate bekommt negativen Wert). Bei 30 s Pause in Uebung 1 ist "Fertig" in allen folgenden Wiederholungsuebungen 31 s gesperrt. Die Wurzel (nie zurueckgesetzter Phasenzaehler) gibt es schon vorher (zeitbasierte Schritte werden dadurch laenger), #165 macht daraus eine harte Sperre eines Bedienknopfs, und AC-11 prueft nur die Pause im selben Schritt. Verstoss gegen Spec Output "Fertig beendet die Uebung nach frühestens 1 s" und Festlegung 4.
Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:1153
F002 (MEDIUM, ungeklaert): `WorkoutHintUITests/test_infoButton_forPresetPlanke_showsContent` scheitert im ersten Versuch auf dem Branch dreimal von dreimal (adversary-ui-hint.txt, adversary-ui-hint2.txt, frueherer Lauf): "Failed to tap workout.training.infoButton ... No matches found" nach 176 s, Wiederholung besteht in 56 s. Auf der Basis ff053bd8 (Wegwerf-Kopie) besteht derselbe Test im ersten Versuch (59 s). Zeitbasiertes Preset, repsCenter wird nicht genutzt; Ursache nicht gefunden (Verdacht Zeitverlauf: Info-Knopf verschwindet, wenn der 45-s-Schritt endet, weil der erste Versuch laenger braucht). Zusammenhang mit #165 nicht bewiesen, aber auch nicht ausgeschlossen. Der Implementierer muss die Ursache klaeren.
F003 (LOW): Programm nur mit Wiederholungsschritten ohne Erholung: totalSeconds 0, aeusserer Ring sofort voll (max(1, ...) in Zeile 991); Live-Activity-Restzeit 0. Laut Spec zulaessig.
F004 (LOW): `TranscriptBuilder.step` (Models/TranscriptBuilder.swift:122) meldet fuer eine Wiederholungsphase `workSeconds` aus dem alten Zeitwert; Claude sieht die Zahl, nicht die Wiederholungen. Gehoert zu #193, nur zur Kenntnis.
Randfaelle ohne Befund: reps 1 und 99 (Bereich 1...99 inklusiv, Rad Zeile 1896), Rueckschalten auf Zeit (`repsMode` setzt reps nil, workDuration bleibt, Zeile 1823), letzte Phase mit Wiederholungen in letzter Runde (advancePhase: needsRest false, goToNextPhase beendet, Zeile 1318ff), Doppeltipp (onChange prueft isRepsWork, Zeile 1101), Altdaten ohne Feld (testLegacyPhaseWithoutRepsDecodes), Health-Dauer (endSession nutzt `clock`, Zeile 811-826, nicht set.totalSeconds).

## Herkunft der Vorbedingungen

Keine Vorbedingung aus fremden Zustand; alle Laeufe gegen den Branchstand, Basisvergleich in einer Wegwerf-Kopie von ff053bd8 (danach entfernt).

## Verdict
**BROKEN**
Befund F001: "Fertig" bleibt nach einer Pause in einem frueheren Schritt unverhaeltnismaessig lange gesperrt (Zaehler pausedPhaseAccum nie zurueckgesetzt, WorkoutProgramsView.swift:658/898). Dazu F002 (Info-Knopf-Test scheitert im ersten Versuch nur auf dem Branch) ungeklaert. Alle anderen AC (1-13) sind belegt.
