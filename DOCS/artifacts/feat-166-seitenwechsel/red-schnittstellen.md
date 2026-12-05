# RED #166 – von den Tests festgelegte Schnittstellen (für /50-implement)

Modell
- `WorkoutPhase.bothSides: Bool?` (Property, zuweisbar; `WorkoutPhase.init` bleibt unverändert, Feld per Zuweisung gesetzt), `var isBothSides: Bool`, `static let switchSeconds = 5`. Kodiert nur bei `true` (Schlüssel `bothSides`), Altdaten ohne Feld → nil.
- `WorkoutSet.totalSeconds`: beidseitig `2 × stepSeconds(isWork: true) + 5 + restDuration` je Phase (Wdh.: `0 + 5 + 0 + rest`). `totalDurationString`: „+ Wdh." nur bei Phase mit `reps` (beidseitige Zeit ergibt z. B. „1:20 min“, Wdh.+beidseitig „0:20 min + Wdh.“).

FlowSpec
- `enum StepSide: String, Codable, Equatable { case right, left }`; `FlowStep.side: StepSide? = nil`, Init `FlowStep(cue:seconds:text:say:untilTap:reps:side:)` (side zuletzt, Default nil), kodiert `"side":"right"|"left"`, nil nicht kodiert.
- `FlowSpec(WorkoutSet)` bei beidseitiger Phase: `[work(side .right), rest(5 s, side nil, reps nil), work(side .left), rest(Pause)]`; bei reps beide Arbeitsschritte `seconds 0, untilTap true, reps n`. Einseitig exakt wie bisher.

Seitenablauf (neue Top-Level-Typen, internal)
- `enum SidePart: Equatable { case right, switching, left }`
- `enum SideTransition: Equatable { case advance(to: SidePart), exerciseDone }`; `SideSequence.afterEnd(of: SidePart, bothSides: Bool) -> SideTransition` (right→switching→left→exerciseDone; einseitig right→exerciseDone).
- `SideStepTiming(phase: WorkoutPhase, part: SidePart)` mit `stepSeconds: Int` (switching = 5, sonst `phase.stepSeconds(isWork: true)`), `isTimeBased: Bool` (false nur bei reps-Arbeit auf einer Seite), `countdownBeepDue(elapsed: Double) -> Bool` (Rest ≤ 3 s und > 0; nie bei switching, nie bei reps), `isFinished(elapsed: Double) -> Bool` (`elapsed >= stepSeconds`; nie bei reps-Seite).
- `SideFinishGate.isAllowed(phase: WorkoutPhase, part: SidePart, stepElapsed: Double, isPaused: Bool) -> Bool`: nur reps-Phase, part right/left, `RepsFinishGate`-Regel (≥ 1,0 s, nicht pausiert).
- `WorkoutAnnouncement.switchSidesAnnouncement(speakExerciseNames: Bool, bundle: Bundle = .main) -> String?` („Seite wechseln“ / „Switch sides“, nil bei false).
- `WorkoutProgramsView.SessionPhase.endDate(in: WorkoutSet, part: SidePart, from: Date, remaining: Double) -> Date?` (nil nur bei Wdh.-Arbeit auf right/left; switching immer gesetzt).

UI-Kennungen und Texte (Spec, unverändert)
- `workout.phaseEditor.bothSidesToggle` (Schalter; `value` "1"/"0"; Tipp am rechten Rand toggelt), Fußzeile „Erst rechts, dann links.“, Gesamtdauer-Zeile enthält „je Seite“, Phasenzeile „30s je Seite“.
- `workout.training.sideLabel` (Label „Rechte Seite“/„Linke Seite“), `switchLabel` („Seite wechseln“), `switchNext` („als Nächstes: Linke Seite“), `switchCountdown` (Label ändert sich je Sekunde, in Pause eingefroren), `doneButton` in der Wechselzeit nicht vorhanden oder nicht aktiv; `repsLabel` entfällt bei beidseitig; `repsCount` „12×“.
- UI-Tests nutzen die Vorgabe „Core Circuit“ (Schritt 0 Planke 30 s/10 s), weil es keine Kennung für „Neues Programm“ gibt (Abweichung von AC-14/15 Wortlaut „neues Programm“, 4 s/3 s nicht einstellbar ohne geratene Kennungen; Wartezeiten auf 30 s Arbeit ausgelegt). Die Wechselzeit-Prüfung „nach ca. 5 s“ wird mit 5/10 s Toleranz geprüft.
- Setup/Teardown stellen Schritt 0 auf „Zeit“ und „Beide Seiten“ aus.

RED-Art: Kompilierfehler (fehlende Symbole) in Unit- und UI-Lauf (UI-Lauf baut das ganze Schema inkl. Unit-Target, daher 0 ausgeführte Tests; die UI-Datei selbst kompiliert).
