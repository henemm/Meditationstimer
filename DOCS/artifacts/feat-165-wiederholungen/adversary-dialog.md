# Adversary Dialog — feat-165-wiederholungen
Spec: DOCS/specs/features/feature-165-wiederholungen.md
Datum: 2026-12-04 20:41

## Checkliste
- [x] Input: Eine Phase mit `reps = n` (1…99) in einem Programm; Start des Programms.
- [x] Output: Im Abspieler zeigt die Ringmitte „n×“, der Name nennt die Übung, „Fertig“ beendet die Übung nach frühestens 1 s; es folgen Erholung (zeitbasiert) und nächste Übung. Ohne `reps` verhält sich alles wie heute.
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
**Adversary:** F101 (Runde 2) wirklich behoben? Der neue Setup-/Teardown-Code in `LeanHealthTimerUITests/WorkoutRepsUITests.swift` (restoreTimeSteps) stellt Schritt 0 und 1 von "Core Circuit" ueber die Oberflaeche auf "Zeit" und meldet Misserfolg per XCTFail mit Ortsangabe. Maskiert er echte Fehler? Haengt WorkoutHintUITests noch von der Reihenfolge ab? F001-Fix noch da? Budget und Bestand?
**Implementierer:** (Pruefung durch Adversary selbst, kein Implementierer-Report gesehen.)
Befunde und Beweise der Runde 1:
- F101-Code gelesen: `restoreTimeSteps()` liefert nil nur nach Verifikation, dass die Zeile kein "×" mehr traegt (Schleife 5x, 1 s) und beide Dialoge/Programm-Editor wirklich schliessen (`waitUntilGone`). Jede Abweichung wird zu `XCTFail("Setup/Teardown ...")`: kein stilles Verschlucken. Das Aufraeumen laeuft in Setup UND Teardown, die Reihenfolge-Abhaengigkeit ist damit strukturell weg. Es aendert nur Testdaten (UserDefaults des Testlaufs), keine Pruefaussage der AC-Tests; die AC-Asserts (12×, Fertig, Pause) stehen unveraendert im Test.
- Eigener Lauf (Reihenfolge-Test): `WorkoutRepsUITests/testFertigWaehrendPauseGesperrt` danach direkt `WorkoutHintUITests/test_hintEnteredInEditor_visibleUnderRingInTraining` (der Test, der in Runde 2 rot war): beide gruen. Belege `adversary-r3-reps-pause.txt` (Executed 1 test, 0 failures) und `adversary-r3-hint-after-reps.txt` (Executed 1 test, 0 failures). Zusaetzlich vorhandene Belege: `f101-reps-class.txt` (Executed 5 tests, 0 failures), `f101-hint-class.txt` (Executed 9 tests, 1 failure = test_infoButton_forPresetPlanke_showsContent, laut PO-Entscheidung ausgenommen), `f101-red.txt` (Red ohne Fix: 3 Fehler).
- F001: `.onChange(of: phaseStart) { pausedPhaseAccum = 0 }` steht in WorkoutProgramsView.swift:573. Alle Schreibstellen von `phaseStart` (778 Start, 1313/1350/1358 advancePhase) laufen nur ausserhalb der Pause, `pausedPhaseAccum += delta` (899) nur beim Pausieren/Fortsetzen: kein Rennen. Test `testPauseInFruehererUebungSperrtFertigSpaeterNicht` gruen im Klassenlauf f101-reps-class.txt.
- Unit-Suite neu ueber qa_gate: 797 Tests, 0 Failures, 1 skipped (`TrackerSchemaMigrationTests.testGeneratorSchreibtFixture`, Generator ohne Umgebungsvariable, unabhaengig von #165); Beleg `adversary-r3-qagate.txt`, Stempel qa_run gesetzt. Die 10 #165-Unit-Tests (AC-1..AC-8) sind darin enthalten und bestanden.
**Ergebnis Runde 1:** keine neuen Befunde, F101 und F001 behoben.

### Runde 2
**Adversary:** Gegenprobe gegen Falsch-Gruen und Grenzen: Aeltere Gruenbelege der Bestandsklassen stammten teils von vor der letzten Aenderung an WorkoutProgramsView.swift (ProgrammFreigabe 14:55, Atem 15:33, ohne `Executed`-Zeile). Neu gelaufen, Klassen komplett:
- `WorkoutCountdownUITests/`: Executed 1 test, 0 failures (`adversary-r3-WorkoutCountdownUITests.txt`).
- `ProgrammFreigabeUITests/`: Executed 5 tests, 0 failures (`adversary-r3-ProgrammFreigabeUITests.txt`).
- `AtemSectionsUITests/`: Executed 13 tests, 0 failures (`adversary-r3-AtemSectionsUITests.txt`).
- `WorkoutHintUITests` (Klasse): f101-hint-class.txt, 9 Tests, einziger Fehler = vom PO ausgenommener Planke-Test (#196), nach Datei-Stand von WorkoutRepsUITests (19:32) und View (15:58) aktuell.
- WorkoutSessionClockTests, ClaudeApplyTests, ClaudeDeliveryDecodingTests: Teil der Unit-Suite 797/0 Failures.
Grenzfaelle im Code: Reps ausserhalb 1...99 -> nil (WorkoutProgramsView.swift:270); `progressTotal` teilt durch `max(1, totalSeconds)` (reiner Reps-Programm hat Gesamtdauer 0, kein Divide-by-0); Fertig gesperrt bei Pause und < 1 s (`RepsFinishGate`, 2017) und zusaetzlich Guard im `onChange(of: doneTaps)` (1102); Reps-Arbeitsschritt: kein Ton, kein Auto-Ende (`RepsStepTiming`, 2025); Live-Activity-Phasenende nil bei Reps (468-475); Erholung der Reps-Phase bleibt zeitbasiert; Rueckschalten auf Zeit setzt reps = nil, workDuration bleibt (repsMode-Binding).
AC-13 Budget (Befehl des Auftrags): numstat 4+0 (xcstrings), 12+1 (FlowSpec), 172+60 (WorkoutProgramsView) = 188 hinzugefuegt + 61 geloescht = 249 <= 250 (knapp, eine Zeile Luft; kein Kommentar-/Leerzeilen-Tricks erkennbar). Funktionen: neue/geaenderte Funktionen alle < 50 Zeilen (doneButton 12, repsCenter 14, stepSeconds 3, FlowSpec.init(WorkoutSet) ca. 15). Widget und Watch: `git diff ff053bd8 --stat -- MeditationstimerWidget "Meditationstimer Watch App"` leer. DE/EN: Done = Fertig/Done, Repetitions = Wiederholungen/Repetitions, Timed = Zeit/Time, Count = Anzahl/Count, "%@ + reps" = "%@ + Wdh.", "Work: %@  Rest: %llds" = Belastung/Pause bzw. Work/Rest. Keine neuen Permissions/AppStorage-Keys/Audiodateien (Diff).
**Implementierer:** (kein Implementierer-Beitrag; Prueffrage offen: der alte Schluessel "Work: %llds  Rest: %llds" bleibt unbenutzt in xcstrings; harmlos, LOW, kein Befund.)
**Ergebnis Runde 2:** nichts widerlegt. Hinweis: Planke-Test (`WorkoutHintUITests/test_infoButton_forPresetPlanke_showsContent`) bleibt wegen PO-Ausnahme (Ticket #196, vorbestehend auch auf ff053bd8 rot/wacklig) ausserhalb der Wertung.

## Bestaetigungen
Confirmation: AC-1 bis AC-8 (Unit), AC-9 bis AC-12 (UI), AC-13 (Build/Budget/Bestand) CONFIRMED; Einzelnachweise:
Code reference: Meditationstimer iOS/Models/FlowSpec.swift:77
Evidence: Bruecke `FlowSpec(WorkoutSet)` erzeugt fuer reps-Phase seconds 0, untilTap true, reps n; Erholung bleibt zeitbasiert (AC-6, Unit-Tests gruen); `FlowStep.reps` Zeile 33 wird nur bei Wert kodiert (AC-2/AC-6).
Status: CONFIRMED

Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:248
Evidence: `stepSeconds(isWork:)` gibt 0 fuer Reps-Arbeitsschritt, sonst workDuration/restDuration (AC-4, AC-5 ueber totalSeconds Zeile 200); Decoder 270 begrenzt auf 1...99 (AC-1, AC-3); encodeIfPresent (AC-2).
Status: CONFIRMED

Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:573
Evidence: F001-Fix: Pausenzaehler wird bei Schrittwechsel zurueckgesetzt; Test testPauseInFruehererUebungSperrtFertigSpaeterNicht gruen.
Status: CONFIRMED

Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:663
Evidence: Fertig-Knopf (workout.training.doneButton) nur bei Reps-Arbeitsschritt (551), gesperrt per RepsFinishGate (2017) in Pause und erster Sekunde; AC-7, AC-10, AC-11 (UI-Tests gruen, f101-reps-class.txt Executed 5 tests); AC-8 ueber RepsStepTiming (2025); AC-9 ueber modePicker (1889); AC-12 testZeitUebungZeigtKeinFertig gruen.
Status: CONFIRMED

Code reference: LeanHealthTimerUITests/WorkoutRepsUITests.swift:133
Evidence: restoreTimeSteps (F101-Fix) prueft Ausgangslage und meldet Misserfolg per XCTFail, statt ihn zu verschlucken; Reihenfolge-Test Reps -> Hint gruen (adversary-r3-*.txt).
Status: CONFIRMED

## Herkunft der Vorbedingungen

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`). Kein Verdachtsfall. Eigene Kontrolle: Das Feld `reps` wird in Produktion nur an einer Stelle gesetzt, im Editor-Binding `repsMode` (Bedingung davor: Nutzer waehlt Segment "Wiederholungen"; Test fuer diesen Weg: `WorkoutRepsUITests/testWiederholungsuebungAnlegenZeigt12x`) bzw. beim Dekodieren (Test `testRepsOutsideRangeBecomesNil`).

## Verdict
**VERIFIED**

Alle 16 Punkte belegt. F101 und F001 behoben, Reihenfolge-Abhaengigkeit weg (eigener Lauf Reps -> Hint gruen). AC-13 unter der PO-Ausnahme (Planke-Test, #196): Budget 249/250, Widget/Watch unveraendert, DE/EN vollstaendig, Unit-Suite 797 Tests/0 Failures/1 unabhaengig uebersprungen, Bestandsklassen Countdown (1), ProgrammFreigabe (5), Atem (13), Hint (9, nur Planke ausgenommen), Reps (5) gruen. Keine neuen Befunde.

## Geprüfte Dateien

- sha256:1e29c16aa368173c1de9d032044883e472064718d1cfef128656c84ff468ad51  LeanHealthTimerUITests/WorkoutRepsUITests.swift
- sha256:b3cc2cf601238a47a7f8e4b29743a075ccfc2bf48ae4e43997678ef7b557a297  Meditationstimer iOS/Models/FlowSpec.swift
- sha256:95703bcbb49dbb5ff3bad4bda7a90c4701b4ca0963d6ab60f2c3601acd88cc3a  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift

## Prüfbasis

- base: ff053bd89977b9de216161930073cb4b92b06050
- blob:e08cbda77fdd87aaff94a2d3d4c6c2400920d828  LeanHealthTimerUITests/WorkoutRepsUITests.swift
- blob:4c1f06e7ebf77ad9c8cd995ca0a444950b51d7fe  Meditationstimer iOS/Models/FlowSpec.swift
- blob:c47efe54b23e34a1f97b05219ce870385e20ead8  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- fp:5460a3819a58829b0435b5a20cf8a24486285de6f9c8ecac71b6e8dc85a6faf5  LeanHealthTimerUITests/WorkoutRepsUITests.swift
- fp:6c76c3a4b386b5d578a0b59ea151cc09794fc5e892fc3db5738328ea63810d01  Meditationstimer iOS/Models/FlowSpec.swift
- fp:c22f49e68aa5212532d4e87ff830bd66c6f3fb55b312a04e61e7f6e54df38629  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift

## Geprüfte Dateien

- sha256:1e29c16aa368173c1de9d032044883e472064718d1cfef128656c84ff468ad51  LeanHealthTimerUITests/WorkoutRepsUITests.swift
- sha256:b3cc2cf601238a47a7f8e4b29743a075ccfc2bf48ae4e43997678ef7b557a297  Meditationstimer iOS/Models/FlowSpec.swift
- sha256:95703bcbb49dbb5ff3bad4bda7a90c4701b4ca0963d6ab60f2c3601acd88cc3a  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift

## Prüfbasis

- base: ff053bd89977b9de216161930073cb4b92b06050
- blob:e08cbda77fdd87aaff94a2d3d4c6c2400920d828  LeanHealthTimerUITests/WorkoutRepsUITests.swift
- blob:4c1f06e7ebf77ad9c8cd995ca0a444950b51d7fe  Meditationstimer iOS/Models/FlowSpec.swift
- blob:c47efe54b23e34a1f97b05219ce870385e20ead8  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- fp:5460a3819a58829b0435b5a20cf8a24486285de6f9c8ecac71b6e8dc85a6faf5  LeanHealthTimerUITests/WorkoutRepsUITests.swift
- fp:6c76c3a4b386b5d578a0b59ea151cc09794fc5e892fc3db5738328ea63810d01  Meditationstimer iOS/Models/FlowSpec.swift
- fp:c22f49e68aa5212532d4e87ff830bd66c6f3fb55b312a04e61e7f6e54df38629  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
