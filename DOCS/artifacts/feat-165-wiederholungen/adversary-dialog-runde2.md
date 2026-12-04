# Adversary Dialog — feat-165-wiederholungen
Spec: DOCS/specs/features/feature-165-wiederholungen.md
Datum: 2026-12-04 16:42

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
- [ ] **AC-13 (Build, Budget): Reinheit, Build, Budget.** iOS, Watch und Widget bauen; Widget-Dateien unverändert (Diff leer); App-Diff höchstens 250 Zeilen (erwartet 120–160), keine Funktion über 50 Zeilen; neue Texte DE und EN vorhanden; Protokoll `Executed N tests` mit N ≥ 1; Bestand (`WorkoutCountdownUITests`, `WorkoutHintUITests`, `ProgrammFreigabeUITests`, `AtemSectionsUITests`, `WorkoutSessionClockTests`, `ClaudeApplyTests`, `ClaudeDeliveryDecodingTests`) grün.

## Dialog

### Runde 1
**Adversary:** Spec und Runde-1-Protokoll gelesen, Diff gegen ff053bd8 neu gezogen (drei App-Dateien), Belege aus Runde 1 nicht uebernommen sondern neu erzeugt: Unit-Gate `qa_gate.py --run` (`adversary-r2-qagate.txt`, `test-run-output.txt`: 798 Tests, 0 Fehler, 1 uebersprungen = `TrackerSchemaMigrationTests` XCTSkip "TRACKER_FIXTURE_GENERATE nicht gesetzt", unabhaengig von #165); F001-Test einzeln (`adversary-r2-f001.txt`: `testPauseInFruehererUebungSperrtFertigSpaeterNicht` passed, 156 s); `f001-red.txt` zeigt dieselbe Aussage an genau der Stelle "Fertig in Schritt 2 nach 3 s noch gesperrt" (Test unterscheidet also Fix und Nicht-Fix); `WorkoutCountdownUITests/` (`adversary-r2-countdown.txt`: 1 Test passed, 93 s) als Test fuer den Zeitpfad nach der Aenderung.
**Implementierer (Belege):**
Code reference: Meditationstimer iOS/Models/FlowSpec.swift:77
AC-6: Bruecke setzt fuer `phase.reps` den Arbeitsschritt `seconds: 0, untilTap: true, reps: n` (Zeilen 77-78), Erholung bleibt zeitbasiert (Zeile 81); `FlowStep.reps` (Zeile 32) und `FlowSpec.totalSeconds` (Zeile 52) sind additiv, nil wird nicht kodiert. `FlowSpecBridgeTests` im Unit-Lauf gruen (Altgolden unveraendert).
Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:270
AC-1 bis AC-3: `decodeIfPresent` mit Bereichsfilter 1...99 (Zeile 270), `encodeIfPresent` (Zeile 281); `WorkoutPhaseMigrationTests` im Unit-Lauf gruen.
Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:248
AC-4/AC-5: `stepSeconds(isWork:)` liefert 0 fuer Arbeitsschritt mit `reps`; `WorkoutSet.totalSeconds` (Zeile 201) nutzt ihn.
Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:2016
AC-7/AC-8: `RepsFinishGate.isAllowed` (`!isPaused && stepElapsed >= 1.0`) und `RepsStepTiming` (Zeile 2024ff): `countdownBeepDue`/`isFinished` sind bei `isRepsWork` immer false. `WorkoutRepsFinishGateTests` im Unit-Lauf gruen.
AC-9 bis AC-12: `test-green-ui-reps.txt` (Runde 1) und `f001-green-class.txt` (alle 5 Tests der Klasse `WorkoutRepsUITests`, `Executed 5 tests, with 0 failures`, 16:14). Eigener Neulauf nur fuer den F001-Test (s. o.).
AC-13 Diff: `git diff --numstat ff053bd8 -- . ':!DOCS' ':!LeanHealthTimerTests' ':!LeanHealthTimerUITests' ':!openspec' ':!*.md'` = 4+0 (xcstrings), 12+1 (FlowSpec), 172+60 (WorkoutProgramsView) = 188 + 61 = 249 <= 250 (eine Zeile Reserve, erwartet waren 120-160). Widget: `git diff --stat ff053bd8 -- "*Widget*"` leer; Builds `build-green.txt`, `build-watch.txt`, `build-widget.txt` je SUCCEEDED. Texte: "Timed" (Zeit/Time), "Count" (Anzahl/Count), "%@ + reps", "Work: %@  Rest: %llds" je DE und EN; "Repetitions" und "Done" waren schon vorhanden.

### Runde 2
**Adversary (F001-Fix bohren):**
Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:573
Der Fix ist `.onChange(of: phaseStart) { pausedPhaseAccum = 0 }`. Jeder Schrittwechsel setzt `phaseStart = Date()`: Arbeit->Erholung (Zeile 1313), Erholung->naechste Uebung (Zeile 1350), neue Runde (Zeile 1358), Sitzungsstart (Zeile 778). Alle drei geforderten Wechsel sind damit abgedeckt. `pausedPhaseAccum` wird sonst nur in `togglePause` (Zeile 899) erhoeht; Pause und Weiter liegen immer innerhalb eines Schritts, weil `checkProgress` in der Pause sofort zurueckkehrt (Zeile 1233) und `doneTaps` in der Pause verworfen wird.
Tick mit altem Zaehler: zwischen `phaseStart = Date()` und dem Zuruecksetzen liegt hoechstens ein Aktualisierungsdurchlauf; in dieser Zeit ist `elapsed = jetzt - neuerStart - alterZaehler` negativ, also nie zu gross: kein verfruehtes Ende, `RepsFinishGate` bleibt gesperrt. Eine Verzoegerung ist nur ein paar Millisekunden. Live Activity rechnet nicht mit dem Zaehler, sondern mit `newPhase.seconds(in:)` und `pausedSessionAccum` (Zeile 568-571, beide unberuehrt); in `togglePause` (Zeile 889/928) wird der Zaehler nach dem Zuruecksetzen konsistent gelesen. Pause genau im Moment des Wechsels: Wechsel und Pause laufen beide im Hauptthread, der Zuruecksetz-Durchlauf liegt vor dem naechsten Tipp-Ereignis; selbst bei umgekehrter Reihenfolge addiert "Weiter" danach die Pausendauer auf den dann frischen Zaehler (korrekt).
Zeitubungen: Der Zaehler wurde auf der Basis nie zurueckgesetzt (`git show ff053bd8:...` hat keine Zuruecksetzung). Dort verlaengerte eine Pause in Schritt N jeden Folgeschritt um die Pausendauer. Der Fix korrigiert das auch fuer Zeitschritte (gewollt richtig, aber eine Verhaltensaenderung im Bestand; `WorkoutCountdownUITests` bleibt gruen). Auch das Wiedereinplanen des Auftakt-Tons nach "Weiter" (Zeile 910) rechnet jetzt mit dem Schrittzaehler.
**Adversary (Basis-Vergleich F002 und Bestand):**
Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:1103
Doppeltipp auf "Fertig": der zweite Tipp trifft entweder die Sperre (neuer `phaseStart`, Schrittzeit < 1 s) oder einen schon entfernten Knopf; `onChange(of: doneTaps)` prueft `isRepsWork`. Aufeinanderfolgende Wiederholungsschritte ohne Erholung: Sperre greift pro Schritt neu. Alles nur Code-Lesung, kein Befund.
F002 (Info-Knopf-Test): `f002-base-1.txt` (3/3 Versuche rot, Basis), `f002-base-2.txt` (gruen, 1 Test), `f002-base-3.txt` (3/3 rot, Basis); Fehlerort identisch auf Branch und Basis (`WorkoutHintUITests.swift:415`, Info-Knopf nicht gefunden); Basis-Pfade liegen in einer Wegwerf-Kopie von ff053bd8 (Pfad `scratchpad/base/...` in den Fehlermeldungen). `f002-idle-base.txt`/`f002-idle-branch.txt` zeigen auf beiden Staenden dieselbe "App animations complete notification not received"-Meldung. Der Test ist also auf der Basis nachweislich wacklig (2 von 3 Basisläufen rot) und nicht durch #165 verursacht. Auch `test-green-ui-WorkoutHintUITests.txt` (3. Dez., Implementierungsstand) zeigt dasselbe Muster (rot, im Wiederholungsversuch gruen).
NEUER BEFUND beim Neulauf der ganzen Klasse `WorkoutHintUITests/` auf dem Branch (`adversary-r2-hint.txt`): vier von neun Tests scheitern 3/3 mit "Trainingsring mit Text 'Uebung' erscheint nicht" (`hintEnteredInEditor`, `hintField_limitsLengthAndLines`, `infoButton`, `pickedExercise_persistsAfterRelaunch`). Einzeln: `adversary-r2-hint-single.txt` und `adversary-r2-hint-single2.txt` rot, dieselbe Vorgabe auf der Basis (`adversary-r2-hint-single-base.txt`, `adversary-r2-limits-base.txt`) gruen. Ursachensuche: derselbe Branch-Code ohne F001-Zeile (`adversary-r2-limits-nofix.txt`) und mit F001-Zeile (`adversary-r2-limits-fix.txt`) laeuft gruen, der Fix ist also nicht die Ursache. Die Reihenfolge ist es: `adversary-r2-seq1-f001.txt` (F001-Test einzeln, passed) und danach sofort `adversary-r2-seq2-hint.txt` (`test_hintEnteredInEditor_visibleUnderRingInTraining`, 3/3 rot mit Meldung "Trainingsring ... nicht"). Die UI-Tests der Klasse `WorkoutRepsUITests` speichern ueber die Oberflaeche in den dauerhaften UserDefaults ("Core Circuit" auf Wiederholungen); der best-effort-Teardown (`guard ... else { return }`, Zeilen 29-45) hinterlaesst den Zustand offenbar, wenn der Test einzeln laeuft; der Ring zeigt dann "12x" statt "Uebung". Gesamtklasse `f001-green-class.txt` (16:14) lief danach sauber, weil der letzte Test (`testZeitUebungZeigtKeinFertig`) den Zustand zuruecksetzt.
**Implementierer:** Befunde siehe unten; kein Gegenbeleg vorgelegt.

Finding:
  ID: F101
  Severity: HIGH
  Category: regression
  Code reference: LeanHealthTimerUITests/WorkoutRepsUITests.swift:27
  Description: Der Teardown von `WorkoutRepsUITests` stellt "Core Circuit" ueber die Oberflaeche zurueck und bricht bei jedem fehlenden Element stillschweigend ab. Nach dem F001-Test (`testPauseInFruehererUebungSperrtFertigSpaeterNicht`) allein laeuft `WorkoutHintUITests/test_hintEnteredInEditor_visibleUnderRingInTraining` 3 von 3 rot ("Trainingsring mit Text 'Uebung' erscheint nicht"); dieselbe Vorgabe auf der Basis und auf dem Branch-Stand ohne vorherigen Reps-Test ist gruen.
  Spec requirement: AC-13 — Bestand (`WorkoutHintUITests`) gruen
  Conflict: Die neuen UI-Tests brechen die Bestandsklasse, sobald sie in anderer Reihenfolge als "ganze Klasse" laufen (z. B. CI in Einzelaufrufen, Wiederholung nach Fehlschlag). Reproduktion: `./Scripts/run-uitests.sh WorkoutRepsUITests/testPauseInFruehererUebungSperrtFertigSpaeterNicht`, danach `./Scripts/run-uitests.sh WorkoutHintUITests/test_hintEnteredInEditor_visibleUnderRingInTraining`.
  Remediation: Zustand nicht ueber die UI zuruecksetzen, sondern in setUp die Vorgaben per Startargument/UserDefaults auf Werkseinstellung stellen (oder Teardown hart pruefen mit XCTAssert statt `return`), und jede Reps-Test-Klasse in der Wiederholung gegen den Hint-Test pruefen.

Finding:
  ID: F102
  Severity: MEDIUM
  Category: edge_case
  Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:2016
  Description: AC-13 verlangt "Bestand ... WorkoutHintUITests gruen". `test_infoButton_forPresetPlanke_showsContent` ist auf der unveraenderten Basis ff053bd8 in 2 von 3 Laeufen 3/3 rot (`f002-base-1.txt`, `f002-base-3.txt`); er scheitert dort an derselben Zeile wie auf dem Branch. Wortlaut von AC-13 ist damit nicht verlaesslich erfuellbar, die Ursache liegt vor #165.
  Spec requirement: AC-13 — Bestand gruen
  Conflict: Nicht durch #165 verursacht, aber der Wortlaut ist nicht erfuellt; ein Ticket fuer den wackligen Test fehlt (nur zur Kenntnis).
  Remediation: Test stabilisieren (eigenes Ticket), fuer #165 per Ausnahme ausweisen.

Finding:
  ID: F103
  Severity: LOW
  Category: anti_pattern
  Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:874
  Description: `togglePause` ist 60 Zeilen lang (Basis 68, durch #165 gekuerzt). Der App-Diff liegt mit 249 von 250 Zeilen an der Grenze.
  Spec requirement: AC-13 — keine Funktion ueber 50 Zeilen, Diff <= 250
  Conflict: Wortlaut "keine Funktion ueber 50 Zeilen" gilt fuer neuen Code; die Funktion war vorher laenger. Diff-Grenze eingehalten, aber ohne Spielraum.
  Remediation: Keine; bei Nacharbeit nicht mehr Zeilen hinzufuegen.

Confirmation:
  AC: AC-1 bis AC-8
  Code reference: Meditationstimer iOS/Models/FlowSpec.swift:77
  Evidence: Unit-Lauf `test-run-output.txt` und `adversary-r2-qagate.txt`: 798 Tests, 0 Fehler, 1 uebersprungen (fremder Fixture-Skip); Code-Pfade wie in Runde 1 beschrieben.
  Status: CONFIRMED

Confirmation:
  AC: AC-9 bis AC-12 und F001-Fix
  Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:573
  Evidence: `f001-green-class.txt` (`Executed 5 tests, with 0 failures`), `adversary-r2-f001.txt` und `adversary-r2-seq1-f001.txt` (F001-Test passed), `f001-red.txt` (rot ohne Fix an der Zeile "nach 3 s noch gesperrt").
  Status: CONFIRMED

## Herkunft der Vorbedingungen

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`). Praktisch: `WorkoutPhase.reps` wird in Produktionscode nur durch die Oberflaeche (`repsMode`/`repsBinding` im Phasen-Editor) oder beim Dekodieren gesetzt; Bedingung davor: Nutzer waehlt "Wiederholungen" bzw. JSON enthaelt `reps` in 1...99. Test fuer diesen Weg: `testWiederholungsuebungAnlegenZeigt12x` (UI), `testRepsOutsideRangeBecomesNil` (Dekodierweg). Zusaetzliche Vorbedingung aus fremdem Zustand: UserDefaults `workoutProgramSets` bleibt zwischen UI-Testlaeufen erhalten (siehe F101).

## Verdict
**BROKEN**
F101 (HIGH): Der neue F001-UI-Test hinterlaesst bei Einzelaufruf Zustand in den UserDefaults und bricht danach 3/3 den Bestandstest `WorkoutHintUITests/test_hintEnteredInEditor_visibleUnderRingInTraining` (Reihenfolge-Reproduktion in `adversary-r2-seq1-f001.txt` + `adversary-r2-seq2-hint.txt`; Basis und Branch ohne vorherigen Reps-Test gruen). Das ist eine Testschuld im neuen Testcode, kein Produktfehler, verletzt aber AC-13 (Bestand gruen). Zusaetzlich F102: `test_infoButton_forPresetPlanke_showsContent` ist auf der Basis in 2 von 3 Laeufen rot, AC-13 ist dem Wortlaut nach daher nicht verlaesslich erfuellbar (Ursache vor #165). Der F001-Fix selbst ist fuer alle Schrittwechsel und Zeitschritte korrekt belegt (Fix-Test gruen, Red-Beleg vorhanden, Countdown-Test gruen, Unit 798/0 Fehler/1 fremder Skip). Budget 249/250, Widget unveraendert, Builds gruen, Texte DE/EN vorhanden. Offen zur Behebung: Teardown/Setup der Reps-Tests haerten (F101).

## Geprüfte Dateien

- sha256:094a42754aff495d1522f9a9b177703c3cd9f32ca56ea2bc856060b2ef4073d7  LeanHealthTimerUITests/WorkoutRepsUITests.swift
- sha256:b3cc2cf601238a47a7f8e4b29743a075ccfc2bf48ae4e43997678ef7b557a297  Meditationstimer iOS/Models/FlowSpec.swift
- sha256:95703bcbb49dbb5ff3bad4bda7a90c4701b4ca0963d6ab60f2c3601acd88cc3a  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift

## Prüfbasis

- base: ff053bd89977b9de216161930073cb4b92b06050
- blob:6f2ba8be0acd8cbb56ce4a43dd6b3a5793c1d58e  LeanHealthTimerUITests/WorkoutRepsUITests.swift
- blob:4c1f06e7ebf77ad9c8cd995ca0a444950b51d7fe  Meditationstimer iOS/Models/FlowSpec.swift
- blob:c47efe54b23e34a1f97b05219ce870385e20ead8  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- fp:9d2938d1a84af67eb895a71f9fcf7f2791535a6f264da717d96779ba303967ca  LeanHealthTimerUITests/WorkoutRepsUITests.swift
- fp:6c76c3a4b386b5d578a0b59ea151cc09794fc5e892fc3db5738328ea63810d01  Meditationstimer iOS/Models/FlowSpec.swift
- fp:c22f49e68aa5212532d4e87ff830bd66c6f3fb55b312a04e61e7f6e54df38629  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
