# Adversary Dialog — feat-169-sperrbildschirm
Spec: DOCS/specs/features/feature-169-sperrbildschirm.md
Datum: 2026-12-05 08:39

## Checkliste
- [ ] Input: Ein Workout-Programm (`WorkoutProgramsView`) läuft; Schritte wechseln, Seiten wechseln, „Fertig“, Pause, Weiter.
- [ ] Output: Sperrbildschirm und aufgeklappte Dynamic Island zeigen die farbige Zeile und die Zeiten nach W1 bis W3; ohne Wiederholungs-Übung im Programm und ohne beidseitige Übung sieht es bis auf die farbige Namenszeile aus wie heute.
- [ ] Side effects: sechs optionale Felder im `ContentState` (nur über die Prozessgrenze App ↔ Widget, nicht gespeichert); zwei neue Schlüssel im String-Katalog; keine neuen Permissions, keine neuen AppStorage-Keys, keine neuen Audio-Dateien, Health unverändert.
- [ ] **AC-1 (Unit-C): Alte JSON bleibt gültig.** Given JSON eines `ContentState` ohne die neuen Felder (mit und ohne `phaseEndDate`), When dekodiert, Then sind alle sechs neuen Felder `nil`, die übrigen unverändert. Test: `testContentState_decode_withoutStepFields_backwardCompatible`.
- [ ] **AC-2 (Unit-C): Round-Trip.** Given ein `ContentState` mit allen sechs Feldern, When kodiert und dekodiert, Then sind sie gleich; Given alle `nil`, Then enthält das JSON keinen der sechs Schlüssel. Test: `testContentState_stepFields_roundTrip`.
- [ ] **AC-3 (Unit-C): Beide Attribut-Kopien gleich.** Given die Quelltexte der App-Kopie und der Widget-Kopie, When die `ContentState`-Felddeklarationen (alle `var`-Zeilen innerhalb von `ContentState`, ohne Kommentare und Leerraum) verglichen werden, Then sind sie gleich und enthalten die sechs Namen. Test: `testAttributeCopiesDeclareIdenticalContentStateFields`.
- [ ] **AC-4 (Unit-B): Zeit-Schritt einseitig.** Given eine Übung ohne `reps`, ohne `bothSides`, Phase `work`, Then `stepKind == "timed"`, `stepLabel == Name`, `stepReps == nil`, `stepStartDate == nil`. Test: `testTimedWorkStepHasNameLabel`.
- [ ] **AC-5 (Unit-B): Seite rechts und links.** Given eine beidseitige Zeitübung „Ausfallschritt“, When `.right` bzw. `.left`, Then `stepLabel` ist „Ausfallschritt · Rechts“ bzw. „Ausfallschritt · Links“ (DE-Bundle) und „… · Right“/„… · Left“ (EN-Bundle), `stepKind == "timed"`. Test: `testBothSidesStepLabelsContainSide`.
- [ ] **AC-6 (Unit-B): Wiederholungs-Schritt.** Given eine Übung `reps = 12`, einseitig, nicht pausiert, Schrittbeginn T, Then `stepKind == "reps"`, `stepReps == 12`, `stepStartDate == T`, `stepElapsed == nil`, `stepLabel == Name`. Test: `testRepsStepCarriesCountAndStart`.
- [ ] **AC-7 (Unit-B): Wiederholungs-Schritt mit Seite.** Given beidseitige Wiederholungs-Übung auf `.right` und `.left`, Then `stepKind == "reps"`, `stepReps == 12` und `stepLabel` mit Seitenzusatz. Test: `testBothSidesRepsStepKeepsCountAndSide`.
- [ ] **AC-8 (Unit-B): Wechsel-Fenster.** Given `.switching` (Zeit und Wiederholungen), Then `stepKind == "switch"`, `stepLabel == "⇄ Seite wechseln"` (DE) bzw. `"⇄ Switch sides"` (EN), `stepReps == nil`, `stepStartDate == nil`. Test: `testSwitchWindowHasSwitchKindAndLabel`.
- [ ] **AC-9 (Unit-B): Pause und Weiter bei Wiederholungen.** Given Wiederholungs-Schritt, 42 s seit Beginn, pausiert, Then `stepElapsed == 42` und `stepStartDate == nil`; Given dieselbe Übung nach Weiter bei Zeitpunkt N, Then `stepStartDate == N − 42 s` und `stepElapsed == nil`. Test: `testPausedRepsStepFreezesElapsedAndResumeRebasesStart`.
- [ ] **AC-10 (Unit-B): Erholung.** Given `rest(i)`, Then `stepKind == nil`, `stepLabel == nil` (heutige Darstellung). Test: `testRestStepHasNoStepLabel`.
- [ ] **AC-11 (Unit-B): `totalOpen`-Regel.** Given Programme: (a) nur Zeit-Übungen → `totalOpen` false/nil; (b) Reps-Übung ist die aktuelle → true; (c) Reps-Übung kommt später in derselben Runde → true; (d) Reps-Übung liegt nur davor in der letzten Runde → false; (e) Reps-Übung liegt davor, aber Runde < Gesamtrunden → true; (f) beidseitige Reps-Übung im Wechsel-Fenster oder auf `.left` → true; (g) Erholung nach der letzten Reps-Übung der letzten Runde → false. Test: `testTotalOpenFollowsRemainingRepsSteps` (Tabelle der sieben Fälle).
- [ ] **AC-12 (Unit-B): `staleDate`-Regel.** Given ein Aufruf mit `stepKind == "reps"` oder `isPaused == true`, Then ist das berechnete `staleDate` nil; Given `stepKind` `timed`/`switch`/nil und nicht pausiert, Then jetzt + 15 s. Der Entscheidungs-Helfer im Controller ist rein (`LiveActivityController.staleDate(step:isPaused:now:)`). Test: `testStaleDateIsNilForOpenOrPausedSteps`.
- [ ] **AC-13 (Unit-B): `LiveStep` löst bei Rundenwechsel aus.** Given zwei `LiveStep` mit gleicher Phase und gleichem Seitenanteil, aber `round` 1 und 2, Then sind sie ungleich. Test: `testLiveStepDiffersByRound`.
- [ ] **AC-14 (UI): Kette im Simulator.** Given Start mit `enable-testing`, ein Programm mit einer beidseitigen Wiederholungsübung (12×) und einer Zeitübung (Health-Blätter über `HealthSheetHelper`), When gestartet, App in den Hintergrund (Sperrbildschirm-Bild als Anhang), zurück, „Fertig“ rechts (nach > 1 s), Wechsel abwarten, „Fertig“ links, Then läuft die Kette ohne Absturz durch (`workout.training.repsCount` erscheint, `workout.training.switchLabel` erscheint, danach `repsCount` weg, Zeitübung läuft) und die App-Konsole enthält für jeden Schritt eine Zeile `[LiveActivity] UPDATE` mit `stepKind=reps` / `switch` / `timed`. Der Inhalt des Sperrbildschirms selbst ist im Simulator nicht per UI-Test auslesbar (Widget-Prozess); er wird beim Durchlauf (Test Plan) per Bildschirmfoto belegt. Test: `testWorkoutRepsAndSidesRunWithLiveActivityUpdates`.
- [ ] **AC-15 (UI): Kein Fehlverhalten bei einseitigem Zeitprogramm.** Given Programm nur mit einseitigen Zeitübungen (kurz, z. B. 4 s), When gestartet, Then läuft es bis zum Ende durch (Ende-Zustand sichtbar); in der Konsole steht `stepKind=timed` und nie `reps` oder `switch`. Test: `testTimedProgramKeepsTimedStepKindOnly`.
- [ ] **AC-16 (Build, Budget): Reinheit, Build, Budget.** iOS, Watch und Widget bauen; `Tabs/MeditationTab.swift`, `Tabs/AtemView.swift`, `Tabs/WorkoutTab.swift`, Watch unverändert (Diff leer); App-Diff höchstens 250 Zeilen (erwartet 170–200), keine Funktion über 50 Zeilen; neue Texte DE und EN vorhanden; Protokoll `Executed N tests` mit N ≥ 1; Bestand (`LiveActivityContentStateTests`, `WorkoutRepsUITests`, `WorkoutSidesUITests`, `testWorkoutLiveActivityDualTimerOnLockScreen`, `testWorkoutLiveActivityDynamicIslandExpanded`, `FlowSpecBridgeTests`) grün.

## Dialog

### Runde 1
**Adversary:** Beweise je Punkt (Code gelesen, Unit-Lauf adversary-unit-output.txt: `Executed 19 tests, with 0 failures`, TEST SUCCEEDED).

Code reference: Meditationstimer iOS/MeditationActivityAttributes.swift:28
Code reference: MeditationstimerWidget/MeditationActivityAttributes.swift:23
Code reference: Meditationstimer iOS/LiveActivityController.swift:219
Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:2173
Code reference: MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift:29

Confirmation: AC-1, AC-2 (Synthesized Codable, sechs Optionals am Ende, App-Kopie :28, Widget-Kopie :23) CONFIRMED durch Unit-Test.
Confirmation: AC-3 (beide Kopien zeichengleich im Diff, +7 Zeilen je Kopie) CONFIRMED.
Confirmation: AC-4 bis AC-10 (Builder `LiveStepFields.workout`, WorkoutProgramsView.swift:2173; Rest -> guard isWork, kein Kind/Label) CONFIRMED durch Unit-Tests (alle bestanden).
Confirmation: AC-11 (repsOpen, WorkoutProgramsView.swift:2197) CONFIRMED fuer die Faelle a-g.
Confirmation: AC-12 (staleDate rein, LiveActivityController.swift:219; Atem/Meditation: step=.none, nicht pausiert -> +15 s wie heute) CONFIRMED.
Confirmation: AC-13 (LiveStep.round, WorkoutProgramsView.swift:2131, onChange nutzt currentRound) CONFIRMED.
Confirmation: AC-16 Budget: App-Zeilen hinzugefuegt 34+7+59+7+129 = 236 (<= 250); Tabs/MeditationTab, AtemView, WorkoutTab, Watch, Services ohne Diff (git status); neue Funktionen <= 25 Zeilen; Schluessel Right/Left DE+EN vorhanden; Bauen implizit durch Unit-Lauf (iOS); Widget/Watch-Build nicht separat gelaufen.

Finding:
  ID: F001
  Severity: HIGH
  Category: spec_violation
  Code reference: MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift:29
  Description: Die Widget-Weiche (Sperrbildschirm :29, Dynamic Island Trailing :114) geht nur bei `stepKind != nil` in `WorkoutStepContent`, das `totalOpen` auswertet (:393). In der Erholung setzt der Builder `stepKind = nil` (WorkoutProgramsView.swift:2176), aber `totalOpen` = true; die alte Ansicht (`LockScreenView`, Dual-Timer in Expanded) liest `totalOpen` nirgends (grep: einzige Nutzung :393).
  Spec requirement: Purpose und Darstellung "Pause-Phase (Erholung): ... die Programm-Restzeit entfaellt auch hier, solange noch eine Wiederholungs-Uebung kommt"; AC-10/Festlegung 2 "totalOpen wird trotzdem gesetzt".
  Conflict: In der Erholung zwischen Uebungen eines Programms mit offenen Wiederholungen zeigt der Sperrbildschirm weiter die Programm-Restzeit (endDate) und laeuft auf 0:00 vor Programmende, genau das Problem aus dem Purpose. Das gesetzte `totalOpen` bleibt dort wirkungslos.
  Remediation: Weiche auf `stepKind != nil || totalOpen == true` erweitern (WorkoutStepContent mit stepLabel nil rendert nur Werte) oder LockScreenView/Expanded-Trailing um `totalOpen` ergaenzen; Widget-Preview fuer Erholung mit totalOpen ergaenzen.

Finding:
  ID: F002
  Severity: MEDIUM
  Category: edge_case
  Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:2173
  Description: AC-15-UI-Test (`testTimedProgramKeepsTimedStepKindOnly`, LiveActivityStepUITests.swift:209) wartet 4 s, prueft Abwesenheit von repsCount/sideLabel/switchLabel und `xmark`; er laeuft nicht bis zum Ende und liest keine Konsole. AC-14/AC-15 verlangen `[LiveActivity] UPDATE ... stepKind=` in der Konsole; das ist nur durch den Code-Pfad (LiveActivityController.swift: print mit stepKind) belegt, nicht durch einen Lauf.
  Spec requirement: AC-15 — "laeuft bis zum Ende durch (Ende-Zustand sichtbar); Konsole nie reps oder switch".
  Conflict: AC-15 ist nur schwach belegt (negatives Teilkriterium); Ende und Konsole bleiben fuer den Simulator-Durchlauf offen.
  Remediation: Im Simulator-Durchlauf Konsole mitschneiden (stepKind=reps/switch/timed) und einseitiges Zeitprogramm bis zum Ende laufen lassen.

**Implementierer:** (kein Bericht, Prueferseite)

### Runde 2
**Adversary:** Randfaelle/Gegenproben.
- Ein-Uebungs-Programm, mehrere Runden, Pause 0: `LiveStep.round` in onChange (WorkoutProgramsView.swift ~589) loest neues Update mit `stepStart: Date()` aus; getestet via testLiveStepDiffersByRound. Kein Bruch gefunden.
- Pause/Weiter mitten in reps: Pause nutzt `elapsedPhase = now - phaseStart - pausedPhaseAccum`, Weiter ruft `updateLiveActivity` erst NACH `pausedPhaseAccum += delta`; `resumedStart(now, Int(elapsed))` -> Zaehler laeuft ab eingefrorenem Wert (Sekundenabschneidung <1 s, unkritisch).
- Beidseitige reps im Wechsel: switch -> kein stepStartDate/-Reps, totalOpen true (Fall f); `.left` bekommt neues stepStart via onChange. OK.
- Letzte Uebung reps: totalOpen true bis zum Ende; Aktivitaet endet mit Programmende wie bisher. OK.
- Alte JSON: Optionals ohne Schluessel -> nil (Test AC-1). staleDate Atem/Meditation: `.none`, nicht pausiert -> +15 s wie vorher; pausiert wird jetzt nil (vorher 15 s), betrifft Atem/Meditation nur wenn sie isPaused uebergeben, Widget liest isStale nicht — kein sichtbarer Effekt (LOW, spec-konform: "isPaused == true -> nil").
- Widget: `stepKind == nil` bei Atem/Meditation/WorkoutTab -> alte Pfade unveraendert (Diff: nur Zusatzzweige).
- Konsolenzeile `UPDATE ... stepKind=` und `START ... stepKind=` im Code vorhanden (LiveActivityController.swift Zeilen im Diff).
- Keine Funktion > 50 Zeilen in neuem Code (updateLiveActivity 13, workout 23, repsOpen 6).
- Gegenprobe F001 bestaetigt: in `rest` bleibt `totalOpen` im Widget ungenutzt.
**Implementierer:** (kein Bericht, Prueferseite)

## Herkunft der Vorbedingungen

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`).

## Verdict

**BROKEN**

F001 (HIGH): Restzeit wird in der Erholung nicht ausgeblendet. F002 (MEDIUM): AC-15 schwach belegt, Konsole nur Code-Pfad.

## Geprüfte Dateien

- sha256:612c74bd224d78bec2e445aeaf0096a514eec9895b7b5970ec2b302f7ae02948  Meditationstimer iOS/LiveActivityController.swift
- sha256:a2be967f94d8c4682011b574e8632600fdd29c8d1459360be3fd97fa28df5475  Meditationstimer iOS/MeditationActivityAttributes.swift
- sha256:d2fc1beef63d2495f0fbd3ada25cbc3d5d83f108052ae408f9a6fb0a2537f928  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- sha256:e373aff194f473f3994416e3114e4f26ec686ba1036ff4abd9653b8302ec2b0c  MeditationstimerWidget/MeditationActivityAttributes.swift
- sha256:4b69b9ffa36d821899959fc92140ad1a8528f844cef89d1f5c9a566fe433189d  MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift

## Prüfbasis

- base: 3ab0a0b4ae404e2bfeb3ac345d72f81ac128320e
- blob:2d0c781d26e5698a6428f55d9eecb4271a60adf3  Meditationstimer iOS/LiveActivityController.swift
- blob:c52af13ac5cc00ea8c13abd29c1fa941ab0e0533  Meditationstimer iOS/MeditationActivityAttributes.swift
- blob:0ec0d5f518480d2820d3134db78e925cae068caf  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- blob:b303e604f1f5759440a993c7c4c42cbba02d2a83  MeditationstimerWidget/MeditationActivityAttributes.swift
- blob:87ca0c128d97bde145b91d08ece528ba9ad6fd30  MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift
- fp:2a040cda1e25875269625c8b17e8e48d7cdc923e54e837fb8224efd3913d7a68  Meditationstimer iOS/LiveActivityController.swift
- fp:5fe88b19f8ee43483c2cfdc5fdf2dd828cdd254cd3bc476dc0049428689b0213  Meditationstimer iOS/MeditationActivityAttributes.swift
- fp:88c363413e2a52dd2341157d5c90a9ca3375cc9fb1d6a7e90459190d1be12237  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- fp:5fe88b19f8ee43483c2cfdc5fdf2dd828cdd254cd3bc476dc0049428689b0213  MeditationstimerWidget/MeditationActivityAttributes.swift
- fp:c48582211181f63cb9cf649af741324c1d7e36e144a495a0b95aa33aad9dd18e  MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift
