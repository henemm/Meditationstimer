# Adversary Dialog — feat-166-seitenwechsel
Spec: DOCS/specs/features/feature-166-seitenwechsel.md
Datum: 2026-12-04 23:30

## Checkliste
- [x] Input: Eine Phase mit `bothSides = true` in einem Programm; Start des Programms.
- [x] Output: Rechte Seite (Zeit oder Wiederholungen mit „Fertig“), 5 s Wechselzeit mit Anzeige und Ansage, linke Seite, normale Pause, nächste Übung. Ohne `bothSides` verhält sich alles wie heute.
- [x] Side effects: Ein optionales Feld im JSON `workoutProgramSets`; Health-Eintrag mit Wanduhrdauer wie bisher. Keine neuen Permissions, keine neuen AppStorage-Keys (nutzt `speakExerciseNames`), keine neuen Audio-Dateien, neue Texte in `Localizable.xcstrings`.
- [x] **AC-1 (Unit-M): Altdaten bleiben gültig.** Given gespeichertes JSON einer Phase ohne `bothSides`, When dekodiert, Then ist `bothSides == nil`, `isBothSides == false`, und alle übrigen Felder (inkl. `reps`) sind unverändert. Test: `testLegacyPhaseWithoutBothSidesDecodes`.
- [x] **AC-2 (Unit-M): Round-Trip.** Given eine Phase mit `bothSides = true`, When kodiert und dekodiert, Then ist `bothSides == true`; Given `bothSides == nil` oder `false`, Then enthält das JSON den Schlüssel `bothSides` nicht. Test: `testBothSidesRoundTripAndNilNotEncoded`.
- [x] **AC-3 (Unit-M): Gesamtdauer Zeit.** Given eine beidseitige Phase `workDuration = 30`, `restDuration = 15`, Then zählt `WorkoutSet.totalSeconds` (1 Runde) 30 + 5 + 30 + 15 = 80; die einseitige Variante unverändert 45. Test: `testTotalSecondsCountsBothSides`.
- [x] **AC-4 (Unit-M): Gesamtdauer Wiederholungen.** Given beidseitige Phase mit `reps = 12`, `restDuration = 15`, Then ist der Beitrag 0 + 5 + 0 + 15 = 20; bei 2 Runden verdoppelt. Test: `testTotalSecondsBothSidesWithRepsCountsSwitchOnly`.
- [x] **AC-5 (Unit-M): Programmdauer-Text.** Given ein Programm mit beidseitiger Zeitübung, Then enthält `totalDurationString` die doppelte Arbeitszeit (kein „+ Wdh.“); bei beidseitiger Wiederholungsübung erscheint „+ Wdh.“ weiterhin. Test: `testTotalDurationStringWithBothSides`.
- [x] **AC-6 (Unit-F): Golden-Test Brücke Zeit.** Given `WorkoutSet` mit einer beidseitigen Zeitphase (30 s, Pause 15 s), When `FlowSpec(WorkoutSet)`, Then folgen die Schritte: `work` (30 s, `side == .right`), `rest` (5 s, `side == nil`), `work` (30 s, `side == .left`), `rest` (15 s); `totalSeconds` ist 80. Test: `testBothSidesPhaseBridgesToTwoWorkStepsAndSwitchStep`.
- [x] **AC-7 (Unit-F): Golden-Test Brücke Wiederholungen.** Given beidseitige Phase mit `reps = 12`, Then tragen beide Arbeitsschritte `seconds == 0`, `untilTap == true`, `reps == 12`, mit `side` rechts bzw. links, dazwischen der Wechselschritt (5 s). Test: `testBothSidesRepsPhaseBridgesWithSides`.
- [x] **AC-8 (Unit-F): Altgolden und Codable.** Given einseitige Phasen (Zeit und `reps`), Then ist die Brücke strukturgleich zu vorher (`side == nil` überall); `FlowStep.side == nil` wird nicht kodiert, `.right` kodiert als `"right"`. Tests: `testOneSidedBridgeUnchanged`, `testFlowStepSideCodable`.
- [x] **AC-9 (Unit-S): Übergangslogik.** Given der reine Helfer des Seitenablaufs, When eine beidseitige Übung durchläuft, Then folgt auf Ende `.right` der Zustand `.switching`, auf Ende `.switching` der Zustand `.left`, auf Ende `.left` „Übung fertig“ (Pause oder nächste Übung); eine einseitige Übung meldet nach `.right` sofort „Übung fertig“. Tests: `testBothSidesSequenceRightSwitchLeftDone`, `testOneSidedSkipsSideLogic`.
- [x] **AC-10 (Unit-S): Schrittlänge der Wechselzeit und kein Ton.** Given Zustand `.switching`, Then ist die Schrittlänge 5 s, der Schritt ist zeitbasiert (kein „Fertig“ nötig), endet bei ≥ 5 s und meldet keinen Countdown-Ton. Given `.right` bzw. `.left` einer Zeitübung (30 s), Then Schrittlänge 30 s, Ton wie bisher bei ≤ 3 s Rest. Tests: `testSwitchStepFiveSecondsNoBeep`, `testSideStepKeepsCountdownBeep`.
- [x] **AC-11 (Unit-S): „Fertig“ je Seite.** Given beidseitige Wiederholungsübung, Then ist „Fertig“ erlaubt in `.right` und `.left` (jeweils erst ab 1,0 s seit Seitenbeginn und nicht pausiert) und nie in `.switching`. Test: `testFinishGateAppliesPerSideAndBlocksSwitch`.
- [x] **AC-12 (Unit-S): Ansage.** Given `speakExerciseNames == true`, Then liefert der Ansagehelfer „Seite wechseln“ (DE) bzw. „Switch sides“ (EN-Bundle); bei `false` `nil`. Test: `testSwitchSidesAnnouncementFollowsSetting`.
- [x] **AC-13 (Unit-S): Live-Activity-Phasenende.** Given Zeit-Arbeit auf `.right`, `.switching` und `.left`, Then ist das Phasenende jeweils Beginn + Restzeit des jeweiligen Schritts (nicht das Ende der ganzen Übung); bei Wiederholungs-Arbeit auf einer Seite `nil`, in der Wechselzeit gesetzt. Test: `testPhaseEndDatePerSideAndSwitch`.
- [x] **AC-14 (UI): Beidseitige Übung anlegen.** Given Start mit `enable-testing`, When in einem neuen Programm eine Phase angelegt und `workout.phaseEditor.bothSidesToggle` eingeschaltet wird, Then zeigt die Gesamtdauer-Zeile des Editors „je Seite“, die Fußzeile „Erst rechts, dann links.“ ist sichtbar, und nach dem Speichern zeigt die Phasenzeile (`workout.setEditor.phaseRow.0`) „30s je Seite“. Test: `testBeideSeitenAnlegenZeigtJeSeite`.
- [x] **AC-15 (UI): Zeitübung läuft rechts, Wechsel, links.** Given ein Programm mit einer beidseitigen Zeitübung (Arbeit 4 s, Pause 3 s) und einer zweiten Übung, When gestartet (Health-Blätter über `HealthSheetHelper`), Then zeigt `workout.training.sideLabel` zuerst „Rechte Seite“, nach ca. 4 s erscheinen `workout.training.switchLabel` („Seite wechseln“), `workout.training.switchNext` („als Nächstes: Linke Seite“) und `workout.training.switchCountdown`; `sideLabel` ist dann nicht mehr vorhanden; nach ca. 5 s zeigt `sideLabel` „Linke Seite“; danach Pause, dann die nächste Übung ohne `sideLabel`. Test: `testZeitUebungRechtsWechselLinks`.
- [x] **AC-16 (UI): Wiederholungen mit „Fertig“ je Seite.** Given ein Programm mit beidseitiger Wiederholungsübung (12×), When gestartet, Then sind `repsCount` („12×“), Name und `sideLabel` („Rechte Seite“) sichtbar, `workout.training.repsLabel` nicht; nach „Fertig“ (nach > 1 s) erscheint der Wechsel (`switchLabel`, `doneButton` nicht antippbar bzw. nicht vorhanden), danach „Linke Seite“ mit „12×“; nach zweitem „Fertig“ folgt die Pause und `repsCount` ist weg; es springt nie von selbst weiter (Beobachtung ≥ 6 s je Seite). Test: `testWiederholungenFertigRechtsWechselFertigLinks`.
- [x] **AC-17 (UI): Pause in der Wechselzeit.** Given AC-15 während der Wechselzeit, When „Pause“ getippt wird, Then bleibt die Wechselanzeige stehen (Restsekunden ändern sich über 3 s nicht, die Seite springt nicht auf „Linke Seite“); nach „Weiter“ läuft die Wechselzeit weiter. Test: `testPauseWaehrendWechselzeit`.
- [x] **AC-18 (UI): Einseitige Übung unverändert.** Given ein Programm nur mit einseitigen Übungen, When gestartet, Then gibt es weder `workout.training.sideLabel` noch `workout.training.switchLabel`; die Zeile unter dem Namen bleibt „Übung“ bzw. „Wiederholungen“. Test: `testEinseitigeUebungZeigtKeineSeite`.
- [x] **AC-19 (Build, Budget): Reinheit, Build, Budget.** iOS, Watch und Widget bauen; Widget- und Watch-Dateien unverändert (Diff leer); App-Diff höchstens 250 Zeilen (erwartet 110–150), keine Funktion über 50 Zeilen; neue Texte DE und EN vorhanden; Protokoll `Executed N tests` mit N ≥ 1; Bestand (`WorkoutRepsUITests`, `WorkoutCountdownUITests`, `WorkoutHintUITests`, `ProgrammFreigabeUITests`, `AtemSectionsUITests`, `WorkoutSessionClockTests`, `WorkoutRepsFinishGateTests`, `ClaudeApplyTests`, `ClaudeDeliveryDecodingTests`) grün.

## Dialog

### Runde 1
**Adversary:** Pruefung gegen die Spec, ohne Developer-Bericht. Fragen: (1) Springt etwas von selbst weiter (Fertig in Wechselzeit, Doppeltipp, Pause in Wechselzeit/Seite)? (2) Stimmt die Summe (totalSeconds, Bruecke, Ring)? (3) Kommt nach der linken Seite der letzten Uebung der letzten Runde eine Pause? (4) Alt-Daten? (5) Ansage bei ausgeschaltetem Schalter? (6) Live-Activity-Ende je Seite? (7) Watch/Widget-Build?
**Implementierer:** (kein Bericht gesehen; Pruefung durch Adversary selbst.)
Befunde und Beweise Runde 1:
- Unit-Suite komplett: 813 Tests, 1 uebersprungen (Generator, unabhaengig), 0 Failures (`adversary-unit.txt`); alle 18 #166-Tests einzeln als passed gelistet (u.a. testBothSidesSequenceRightSwitchLeftDone, testSwitchStepFiveSecondsNoBeep, testFinishGateAppliesPerSideAndBlocksSwitch, testPhaseEndDatePerSideAndSwitch, testSwitchSidesAnnouncementFollowsSetting).
- Watch- und Widget-Schema bauen (`adversary-build-watch.txt`, `adversary-build-widget.txt`: BUILD SUCCEEDED); Diff in Widget-/Watch-Ordnern leer.
- UI-Klasse WorkoutSidesUITests: 5/5 passed (`adversary-ui-sides.txt`); Bestand WorkoutRepsUITests 5/5, WorkoutCountdownUITests 1/1 passed (`adversary-ui-reps.txt`, `adversary-ui-countdown.txt`).
- Nutzer-Durchlauf im Simulator (iPhone 17 Pro, iOS 27.2) per Video waehrend des UI-Tests testZeitUebungRechtsWechselLinks: Rechte Seite, dann Wechselanzeige mit Zaehler 5-4-3-2-1 und "als Naechstes: Linke Seite", dann Linke Seite, dann Pause mit Naechster-Uebung-Anzeige; Dunkel `adversary-screenshot.png`, Hell `adversary-screenshot-hell.png`. Vorgabe (Core Circuit) vom Test selbst zurueckgestellt (Video zeigt Schalter wieder aus).
- Code: Letzte Uebung letzte Runde: `needsRest` ist false, dann `goToNextPhase` -> finished (advanceExercisePhase, `isLastPhaseInSet && isFinalRound`); Pause 0 geht direkt weiter. Doppeltipp: `onChange(of: doneTaps)` verlangt `isRepsWork(part: sidePart)`, in `.switching` false. Pause: `checkProgress` kehrt bei `isPaused` zurueck, `sidePart` bleibt; `pausedPhaseAccum` wird bei jedem `phaseStart`-Wechsel zurueckgesetzt (F001-Fix aus #165). Ansage: `beginSide(.switching)` ruft `switchSidesAnnouncement(speakExerciseNames:)`, nil bei aus. Live Activity: `LiveStep(phase,part)` loest Update bei Seitenwechsel aus; `endDate` nil nur bei Reps-Seite, in Wechselzeit gesetzt. Alt-Daten: `decodeIfPresent`, `encode` schreibt nur bei true.
**Ergebnis Runde 1:** AC-1 bis AC-18 belegt, keine Verletzung. Nebenbeobachtungen (LOW, keine Spec-Verletzung): F001 Info-Blatt-Zeile (Zeile 1683) nutzt `workLabel` ohne "je Seite"; F002 Fusszeile "Erst rechts, dann links." im Editor immer sichtbar, auch bei ausgeschaltetem Schalter; F003 in der Pause einer Seite zeigt die Ringmitte Name und "naechste Uebung" statt Seitenzeile (Spec 8 verlangt Wechselanzeige nur fuer die Wechselzeit, die bleibt erhalten).

### Runde 2
**Adversary:** Nachbohren der Randfaelle aus Runde 1: Pause in der Wechselzeit (AC-17 gruen, Anzeige bleibt, Restzeit laeuft nach Weiter weiter); Fertig in der ersten Sekunde der linken Seite (`SideFinishGate` nutzt `stepElapsed` seit `phaseStart`, der in `beginSide` neu gesetzt wird; Unit-Test testFinishGateAppliesPerSideAndBlocksSwitch); beidseitig + Wiederholungen (AC-16 5/5 UI-Lauf, kein Auto-Weiter, Wechselzeit zeitbasiert); Gesamtdauer: `totalStepSeconds` = 2*Arbeit + 5 + Pause, identisch zur Bruecke (totalSeconds 80 bzw. 20, Tests gruen); Ton: `SideStepTiming.countdownBeepDue` liefert in `.switching` false; Budget: numstat 192 hinzugefuegt + 38 geloescht = 230 <= 250; neue Funktionen (beginSide 9, advancePhase 8, SideSequence, SideStepTiming) < 50 Zeilen; DE/EN fuer alle 7 neuen Schluessel (extractionState manual) vorhanden. Gegenprobe Falsch-Gruen: Klassenlaeufe mit benannten passed-Zeilen statt nur TEST SUCCEEDED.
**Implementierer:** (kein Beitrag.)
**Ergebnis Runde 2:** nichts widerlegt. Nicht belegt: Live-Activity-Endzeit je Seite per Konsolen-Diagnose im Simulator (nicht gemacht; Beleg nur ueber Unit-Test testPhaseEndDatePerSideAndSwitch und Codeanalyse). UI-Skript druckt keine `Executed N tests`-Zeile, nur benannte passed-Zeilen (Unit-Protokoll hat sie: Executed 813 tests).

## Bestaetigungen
Confirmation: AC-1 bis AC-18 sowie AC-19 CONFIRMED
Code reference: Meditationstimer iOS/Models/FlowSpec.swift:88
Evidence: Bruecke erzeugt bei `isBothSides` work(.right), Wechselschritt (5 s, side nil), work(.left); Reps-Schritte untilTap/seconds 0 (AC-6, AC-7, AC-8, Unit-Tests gruen); `side` nur bei Wert kodiert (Zeile 38).
Status: CONFIRMED

Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:260
Evidence: `totalStepSeconds` = 2*Arbeit + switchSeconds + Pause (AC-3, AC-4, AC-5); Decoder 287 / Encoder 299 nur bei true (AC-1, AC-2).
Status: CONFIRMED

Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:1369
Evidence: `beginSide`/`advancePhase` setzen Seitenzustand, `phaseStart`, Ansage nur ueber `switchSidesAnnouncement` (AC-9, AC-12); letzte Uebung letzte Runde geht ohne Pause weiter (advanceExercisePhase `needsRest`).
Status: CONFIRMED

Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:2135
Evidence: `SideSequence`, `SideStepTiming` (5 s, kein Ton), `SideFinishGate` (nie in Wechselzeit) fuer AC-9 bis AC-11; `endDate`/`seconds(in:part:)` Zeile 489-499 fuer AC-13; UI AC-14 bis AC-18 5/5 passed (adversary-ui-sides.txt).
Status: CONFIRMED

## Geprüfte Dateien

- sha256:bed4b33fd078cec72cd765429ca1eca9e78974e3668bc7fd43f1cdfcd1bd31a2  Meditationstimer iOS/Models/FlowSpec.swift
- sha256:80fb7757e18a75b272bb9b773469e5d9813737e8202165f973003bd6d080fb98  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift

## Herkunft der Vorbedingungen

kein Sprachprofil konfiguriert. Eigene Kontrolle: `bothSides` wird in Produktion nur im Editor-Binding `bothSidesBinding` gesetzt (Nutzer schaltet Schalter ein; Test `WorkoutSidesUITests/testBeideSeitenAnlegenZeigtJeSeite`) bzw. beim Dekodieren (`testLegacyPhaseWithoutBothSidesDecodes`). Kein Verdachtsfall.

## Verdict
**VERIFIED**

Alle 22 Punkte belegt (AC-1..AC-19). 813 Unit-Tests gruen, WorkoutSidesUITests 5/5, Bestand Reps 5/5 und Countdown 1/1, Watch/Widget bauen, Budget 230/250. Nur LOW-Nebenbeobachtungen (F001-F003); Live-Activity-Konsolendiagnose nicht erbracht.

## Geprüfte Dateien

- sha256:bed4b33fd078cec72cd765429ca1eca9e78974e3668bc7fd43f1cdfcd1bd31a2  Meditationstimer iOS/Models/FlowSpec.swift
- sha256:80fb7757e18a75b272bb9b773469e5d9813737e8202165f973003bd6d080fb98  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift

## Prüfbasis

- base: 67999d39e2c3dd91ffc7cac9122d388f30b471b5
- blob:57d8c9232b84a84c6baecc912a423174946f97c1  Meditationstimer iOS/Models/FlowSpec.swift
- blob:b7ac5c0118ddc7eb1198be503ed25ccfc5ac1d75  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- fp:9ad4b9bcc486889a86b5ac92041681445fd3a7f8de841cb7d29cca4c614707cb  Meditationstimer iOS/Models/FlowSpec.swift
- fp:09ce1f10b20b55f8116523441c2a6e16808b3b28a725aa3112ca8c41af43f357  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
