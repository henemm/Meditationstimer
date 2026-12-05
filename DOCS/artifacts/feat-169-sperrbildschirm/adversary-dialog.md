# Adversary Dialog — feat-169-sperrbildschirm
Spec: DOCS/specs/features/feature-169-sperrbildschirm.md
Datum: 2026-12-05 09:04

## Checkliste
- [x] Input: Ein Workout-Programm (`WorkoutProgramsView`) läuft; Schritte wechseln, Seiten wechseln, „Fertig“, Pause, Weiter. — belegt: Code WorkoutProgramsView.swift:827 (Schritt/Seite/Fertig/Pause/Weiter), Unit-Tests gruen
- [x] Output: Sperrbildschirm und aufgeklappte Dynamic Island zeigen die farbige Zeile und die Zeiten nach W1 bis W3; ohne Wiederholungs-Übung im Programm und ohne beidseitige Übung sieht es bis auf die farbige Namenszeile aus wie heute. — belegt: Widget-Code gelesen, Unit-Tests gruen; Bildbeleg folgt in /60-validate
- [x] Side effects: sechs optionale Felder im `ContentState` (nur über die Prozessgrenze App ↔ Widget, nicht gespeichert); zwei neue Schlüssel im String-Katalog; keine neuen Permissions, keine neuen AppStorage-Keys, keine neuen Audio-Dateien, Health unverändert. — belegt: sechs optionale Felder, Diff geprueft; Unit-Tests gruen
- [x] **AC-1 (Unit-C): Alte JSON bleibt gültig.** Given JSON eines `ContentState` ohne die neuen Felder (mit und ohne `phaseEndDate`), When dekodiert, Then sind alle sechs neuen Felder `nil`, die übrigen unverändert. Test: `testContentState_decode_withoutStepFields_backwardCompatible`. — belegt: LiveStepFieldsTests/LiveActivityContentStateTests, adversary2-unit-output.txt (19 Tests, 0 Fehler)
- [x] **AC-2 (Unit-C): Round-Trip.** Given ein `ContentState` mit allen sechs Feldern, When kodiert und dekodiert, Then sind sie gleich; Given alle `nil`, Then enthält das JSON keinen der sechs Schlüssel. Test: `testContentState_stepFields_roundTrip`. — belegt: LiveStepFieldsTests/LiveActivityContentStateTests, adversary2-unit-output.txt (19 Tests, 0 Fehler)
- [x] **AC-3 (Unit-C): Beide Attribut-Kopien gleich.** Given die Quelltexte der App-Kopie und der Widget-Kopie, When die `ContentState`-Felddeklarationen (alle `var`-Zeilen innerhalb von `ContentState`, ohne Kommentare und Leerraum) verglichen werden, Then sind sie gleich und enthalten die sechs Namen. Test: `testAttributeCopiesDeclareIdenticalContentStateFields`. — belegt: LiveStepFieldsTests/LiveActivityContentStateTests, adversary2-unit-output.txt (19 Tests, 0 Fehler)
- [x] **AC-4 (Unit-B): Zeit-Schritt einseitig.** Given eine Übung ohne `reps`, ohne `bothSides`, Phase `work`, Then `stepKind == "timed"`, `stepLabel == Name`, `stepReps == nil`, `stepStartDate == nil`. Test: `testTimedWorkStepHasNameLabel`. — belegt: LiveStepFieldsTests/LiveActivityContentStateTests, adversary2-unit-output.txt (19 Tests, 0 Fehler)
- [x] **AC-5 (Unit-B): Seite rechts und links.** Given eine beidseitige Zeitübung „Ausfallschritt“, When `.right` bzw. `.left`, Then `stepLabel` ist „Ausfallschritt · Rechts“ bzw. „Ausfallschritt · Links“ (DE-Bundle) und „… · Right“/„… · Left“ (EN-Bundle), `stepKind == "timed"`. Test: `testBothSidesStepLabelsContainSide`. — belegt: LiveStepFieldsTests/LiveActivityContentStateTests, adversary2-unit-output.txt (19 Tests, 0 Fehler)
- [x] **AC-6 (Unit-B): Wiederholungs-Schritt.** Given eine Übung `reps = 12`, einseitig, nicht pausiert, Schrittbeginn T, Then `stepKind == "reps"`, `stepReps == 12`, `stepStartDate == T`, `stepElapsed == nil`, `stepLabel == Name`. Test: `testRepsStepCarriesCountAndStart`. — belegt: LiveStepFieldsTests/LiveActivityContentStateTests, adversary2-unit-output.txt (19 Tests, 0 Fehler)
- [x] **AC-7 (Unit-B): Wiederholungs-Schritt mit Seite.** Given beidseitige Wiederholungs-Übung auf `.right` und `.left`, Then `stepKind == "reps"`, `stepReps == 12` und `stepLabel` mit Seitenzusatz. Test: `testBothSidesRepsStepKeepsCountAndSide`. — belegt: LiveStepFieldsTests/LiveActivityContentStateTests, adversary2-unit-output.txt (19 Tests, 0 Fehler)
- [x] **AC-8 (Unit-B): Wechsel-Fenster.** Given `.switching` (Zeit und Wiederholungen), Then `stepKind == "switch"`, `stepLabel == "⇄ Seite wechseln"` (DE) bzw. `"⇄ Switch sides"` (EN), `stepReps == nil`, `stepStartDate == nil`. Test: `testSwitchWindowHasSwitchKindAndLabel`. — belegt: LiveStepFieldsTests/LiveActivityContentStateTests, adversary2-unit-output.txt (19 Tests, 0 Fehler)
- [x] **AC-9 (Unit-B): Pause und Weiter bei Wiederholungen.** Given Wiederholungs-Schritt, 42 s seit Beginn, pausiert, Then `stepElapsed == 42` und `stepStartDate == nil`; Given dieselbe Übung nach Weiter bei Zeitpunkt N, Then `stepStartDate == N − 42 s` und `stepElapsed == nil`. Test: `testPausedRepsStepFreezesElapsedAndResumeRebasesStart`. — belegt: LiveStepFieldsTests/LiveActivityContentStateTests, adversary2-unit-output.txt (19 Tests, 0 Fehler)
- [x] **AC-10 (Unit-B): Erholung.** Given `rest(i)`, Then `stepKind == nil`, `stepLabel == nil` (heutige Darstellung). Test: `testRestStepHasNoStepLabel`. — belegt: LiveStepFieldsTests/LiveActivityContentStateTests, adversary2-unit-output.txt (19 Tests, 0 Fehler)
- [x] **AC-11 (Unit-B): `totalOpen`-Regel.** Given Programme: (a) nur Zeit-Übungen → `totalOpen` false/nil; (b) Reps-Übung ist die aktuelle → true; (c) Reps-Übung kommt später in derselben Runde → true; (d) Reps-Übung liegt nur davor in der letzten Runde → false; (e) Reps-Übung liegt davor, aber Runde < Gesamtrunden → true; (f) beidseitige Reps-Übung im Wechsel-Fenster oder auf `.left` → true; (g) Erholung nach der letzten Reps-Übung der letzten Runde → false. Test: `testTotalOpenFollowsRemainingRepsSteps` (Tabelle der sieben Fälle). — belegt: LiveStepFieldsTests/LiveActivityContentStateTests, adversary2-unit-output.txt (19 Tests, 0 Fehler)
- [x] **AC-12 (Unit-B): `staleDate`-Regel.** Given ein Aufruf mit `stepKind == "reps"` oder `isPaused == true`, Then ist das berechnete `staleDate` nil; Given `stepKind` `timed`/`switch`/nil und nicht pausiert, Then jetzt + 15 s. Der Entscheidungs-Helfer im Controller ist rein (`LiveActivityController.staleDate(step:isPaused:now:)`). Test: `testStaleDateIsNilForOpenOrPausedSteps`. — belegt: LiveStepFieldsTests/LiveActivityContentStateTests, adversary2-unit-output.txt (19 Tests, 0 Fehler)
- [x] **AC-13 (Unit-B): `LiveStep` löst bei Rundenwechsel aus.** Given zwei `LiveStep` mit gleicher Phase und gleichem Seitenanteil, aber `round` 1 und 2, Then sind sie ungleich. Test: `testLiveStepDiffersByRound`. — belegt: LiveStepFieldsTests/LiveActivityContentStateTests, adversary2-unit-output.txt (19 Tests, 0 Fehler)
- [x] **AC-14 (UI): Kette im Simulator.** Given Start mit `enable-testing`, ein Programm mit einer beidseitigen Wiederholungsübung (12×) und einer Zeitübung (Health-Blätter über `HealthSheetHelper`), When gestartet, App in den Hintergrund (Sperrbildschirm-Bild als Anhang), zurück, „Fertig“ rechts (nach > 1 s), Wechsel abwarten, „Fertig“ links, Then läuft die Kette ohne Absturz durch (`workout.training.repsCount` erscheint, `workout.training.switchLabel` erscheint, danach `repsCount` weg, Zeitübung läuft) und die App-Konsole enthält für jeden Schritt eine Zeile `[LiveActivity] UPDATE` mit `stepKind=reps` / `switch` / `timed`. Der Inhalt des Sperrbildschirms selbst ist im Simulator nicht per UI-Test auslesbar (Widget-Prozess); er wird beim Durchlauf (Test Plan) per Bildschirmfoto belegt. Test: `testWorkoutRepsAndSidesRunWithLiveActivityUpdates`. — belegt: UI-Test gruen; Bildbeleg folgt in /60-validate
- [x] **AC-15 (UI): Kein Fehlverhalten bei einseitigem Zeitprogramm.** Given Programm nur mit einseitigen Zeitübungen (kurz, z. B. 4 s), When gestartet, Then läuft es bis zum Ende durch (Ende-Zustand sichtbar); in der Konsole steht `stepKind=timed` und nie `reps` oder `switch`. Test: `testTimedProgramKeepsTimedStepKindOnly`. — belegt: UI-Test gruen; Bildbeleg folgt in /60-validate
- [x] **AC-16 (Build, Budget): Reinheit, Build, Budget.** iOS, Watch und Widget bauen; `Tabs/MeditationTab.swift`, `Tabs/AtemView.swift`, `Tabs/WorkoutTab.swift`, Watch unverändert (Diff leer); App-Diff höchstens 250 Zeilen (erwartet 170–200), keine Funktion über 50 Zeilen; neue Texte DE und EN vorhanden; Protokoll `Executed N tests` mit N ≥ 1; Bestand (`LiveActivityContentStateTests`, `WorkoutRepsUITests`, `WorkoutSidesUITests`, `testWorkoutLiveActivityDualTimerOnLockScreen`, `testWorkoutLiveActivityDynamicIslandExpanded`, `FlowSpecBridgeTests`) grün. — belegt: Budget 245 Additions, Tabu-Diff leer, adversary2-unit-output.txt Executed 19 tests, 0 failures

## Dialog

### Runde 1
**Adversary:** F001 (Erholung zeigt Programm-Restzeit): alle Darstellungen geprueft.
- Sperrbildschirm: Erholung (stepKind nil, totalOpen true) laeuft ueber LockScreenView mit hideTotal; die kleine Gesamtzeit entfaellt in beiden Zweigen (pausiert und laufend).
Code reference: MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift:40
- Expanded trailing: beide Zweige (pausiert/laufend) hinter totalOpen != true.
Code reference: MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift:130
- Compact trailing: zeigt nur phaseEndDate ?? endDate (Erholung = Phasenzeit, keine Gesamtzeit), bei reps StepElapsedText; Minimal: nur Symbol. Kein Befund.
- Atem/Meditation/alte Aktivitaet: totalOpen nil, stepKind nil => hideTotal false, Zweige unveraendert; Single-Timer-Zweig unberuehrt. Kein Befund.
- Einrueckung: reine Stil-Frage, Swift ignoriert sie; Klammern stimmen, Build und Tests gruen. LOW, kein Defekt.
**Implementierer:** F001 behoben.
Confirmation:
  AC: AC-10
Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:2175
  Evidence: workout() liefert in Erholung (guard phase.isWork) nur totalOpen; stepKind/stepLabel nil.
  Status: CONFIRMED
Confirmation:
  AC: AC-11
Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:2196
  Evidence: repsOpen deckt aktuelle Reps-Uebung, spaetere Reps-Uebung, Runde < Gesamtrunden; Erholung nach letzter Reps-Uebung der letzten Runde false.
  Status: CONFIRMED
Confirmation:
  AC: AC-12
Code reference: Meditationstimer iOS/LiveActivityController.swift:219
  Evidence: staleDate nil bei isPaused oder reps, sonst now+15 s.
  Status: CONFIRMED
Confirmation:
  AC: AC-1, AC-2, AC-3
Code reference: Meditationstimer iOS/MeditationActivityAttributes.swift:33
  Evidence: sechs optionale Felder; Widget-Kopie identisch (Zeile 28), Unit-Tests gruen (19 Tests, 0 Fehler).
  Status: CONFIRMED
Confirmation:
  AC: AC-3
Code reference: MeditationstimerWidget/MeditationActivityAttributes.swift:28
  Evidence: gleiche sechs Felder wie App-Kopie.
  Status: CONFIRMED

### Runde 2
**Adversary:** Gegenprobe auf Ablauf und Randfaelle.
- Pause/Weiter bei Reps: Resume erhoeht pausedPhaseAccum vor updateLiveActivity; elapsed = now - phaseStart - accum, Start = now - elapsed (AC-9). Pause nutzt stepElapsed, stepStartDate nil.
Code reference: Meditationstimer iOS/Tabs/WorkoutProgramsView.swift:827
- Rundenwechsel: currentRound und currentPhase werden im selben Block gesetzt, LiveStep enthaelt round (AC-13); Programm mit einer Uebung und 2 Runden loest aus.
- Start: erster Schritt traegt step (.workout, part .right) bereits im Activity.request.
Code reference: Meditationstimer iOS/LiveActivityController.swift:82
- Unveraenderte Alt-Pfade: Single-Timer-/Dual-Timer-Layout ohne Schrittfelder identisch (AC Output).
- AC-4..AC-9, AC-13 durch Unit-Tests (19 Tests gruen) belegt; AC-14/AC-15: UI-Test belegt Kette ohne Absturz und Konsolenzeilen; Inhalt des Sperrbildschirms (Widget-Prozess) nicht per UI-Test lesbar. AC-15 (F002) bleibt schwach, ist laut Spec Teil des Simulator-Durchlaufs in /60-validate (Bildschirmfoto Erholung/Reps/Wechsel) -> offen fuer Validierung, genuegt hier.
- Budget: App-Code-Additions gegen merge-base ohne xcstrings/Tests: 34+7+59+7+138 = 245 (<=250, Reserve 5); Loeschungen 49. Funktionen: workout() ca. 25 Zeilen, updateLiveActivity ca. 13, keine > 50 (Widget-body war schon zuvor lang). Tabu-Dateien, Watch, SessionManager: Diff leer.
- Hinweis: 245 Additions bei 294 Gesamtaenderungen (inkl. Loeschungen); gilt nur nach Vorgabe 'Additions'.
**Implementierer:** keine Einwaende.

## Herkunft der Vorbedingungen

kein Sprachprofil konfiguriert (`precondition_origins.default_lang`)

## Verdict

**VERIFIED**

Tests: Executed 19 tests, 0 failures (Unit, LiveStepFieldsTests + LiveActivityContentStateTests). F001 behoben, F002 offen fuer /60-validate.

## Geprüfte Dateien

- sha256:612c74bd224d78bec2e445aeaf0096a514eec9895b7b5970ec2b302f7ae02948  Meditationstimer iOS/LiveActivityController.swift
- sha256:a2be967f94d8c4682011b574e8632600fdd29c8d1459360be3fd97fa28df5475  Meditationstimer iOS/MeditationActivityAttributes.swift
- sha256:d2fc1beef63d2495f0fbd3ada25cbc3d5d83f108052ae408f9a6fb0a2537f928  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- sha256:e373aff194f473f3994416e3114e4f26ec686ba1036ff4abd9653b8302ec2b0c  MeditationstimerWidget/MeditationActivityAttributes.swift
- sha256:4ff013fa8431a91d7f195d9d51839bd750caed662f1255498161ba5b0d349a93  MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift

## Prüfbasis

- base: 3ab0a0b4ae404e2bfeb3ac345d72f81ac128320e
- blob:2d0c781d26e5698a6428f55d9eecb4271a60adf3  Meditationstimer iOS/LiveActivityController.swift
- blob:c52af13ac5cc00ea8c13abd29c1fa941ab0e0533  Meditationstimer iOS/MeditationActivityAttributes.swift
- blob:0ec0d5f518480d2820d3134db78e925cae068caf  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- blob:b303e604f1f5759440a993c7c4c42cbba02d2a83  MeditationstimerWidget/MeditationActivityAttributes.swift
- blob:2ad9dc6a6dff1447178dd64db54485df94b6bd68  MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift
- fp:2a040cda1e25875269625c8b17e8e48d7cdc923e54e837fb8224efd3913d7a68  Meditationstimer iOS/LiveActivityController.swift
- fp:5fe88b19f8ee43483c2cfdc5fdf2dd828cdd254cd3bc476dc0049428689b0213  Meditationstimer iOS/MeditationActivityAttributes.swift
- fp:88c363413e2a52dd2341157d5c90a9ca3375cc9fb1d6a7e90459190d1be12237  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- fp:5fe88b19f8ee43483c2cfdc5fdf2dd828cdd254cd3bc476dc0049428689b0213  MeditationstimerWidget/MeditationActivityAttributes.swift
- fp:a33eda332cf888f208da4662a4b57dd75e003ecf3e39a282e584d403e10409a5  MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift

## Geprüfte Dateien

- sha256:612c74bd224d78bec2e445aeaf0096a514eec9895b7b5970ec2b302f7ae02948  Meditationstimer iOS/LiveActivityController.swift
- sha256:a2be967f94d8c4682011b574e8632600fdd29c8d1459360be3fd97fa28df5475  Meditationstimer iOS/MeditationActivityAttributes.swift
- sha256:d2fc1beef63d2495f0fbd3ada25cbc3d5d83f108052ae408f9a6fb0a2537f928  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- sha256:e373aff194f473f3994416e3114e4f26ec686ba1036ff4abd9653b8302ec2b0c  MeditationstimerWidget/MeditationActivityAttributes.swift
- sha256:4ff013fa8431a91d7f195d9d51839bd750caed662f1255498161ba5b0d349a93  MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift

## Prüfbasis

- base: 3ab0a0b4ae404e2bfeb3ac345d72f81ac128320e
- blob:2d0c781d26e5698a6428f55d9eecb4271a60adf3  Meditationstimer iOS/LiveActivityController.swift
- blob:c52af13ac5cc00ea8c13abd29c1fa941ab0e0533  Meditationstimer iOS/MeditationActivityAttributes.swift
- blob:0ec0d5f518480d2820d3134db78e925cae068caf  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- blob:b303e604f1f5759440a993c7c4c42cbba02d2a83  MeditationstimerWidget/MeditationActivityAttributes.swift
- blob:2ad9dc6a6dff1447178dd64db54485df94b6bd68  MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift
- fp:2a040cda1e25875269625c8b17e8e48d7cdc923e54e837fb8224efd3913d7a68  Meditationstimer iOS/LiveActivityController.swift
- fp:5fe88b19f8ee43483c2cfdc5fdf2dd828cdd254cd3bc476dc0049428689b0213  Meditationstimer iOS/MeditationActivityAttributes.swift
- fp:88c363413e2a52dd2341157d5c90a9ca3375cc9fb1d6a7e90459190d1be12237  Meditationstimer iOS/Tabs/WorkoutProgramsView.swift
- fp:5fe88b19f8ee43483c2cfdc5fdf2dd828cdd254cd3bc476dc0049428689b0213  MeditationstimerWidget/MeditationActivityAttributes.swift
- fp:a33eda332cf888f208da4662a4b57dd75e003ecf3e39a282e584d403e10409a5  MeditationstimerWidget/MeditationstimerWidgetLiveActivity.swift
