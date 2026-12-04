# RED #165 – von den Tests festgelegte Schnittstellen (für /50-implement)

- `WorkoutPhase(name:workDuration:restDuration:exerciseId:hint:reps:)`, `reps: Int?` zuletzt; `exerciseId`/`hint` brauchen Default-Werte.
- `WorkoutPhase.stepSeconds(isWork:) -> Int` (Arbeitsschritt mit reps → 0, Erholung in Sekunden).
- `FlowStep(cue:seconds:text:say:untilTap:reps:)`, `reps: Int? = nil`.
- `RepsFinishGate.isAllowed(stepElapsed: Double, isPaused: Bool) -> Bool` (≥ 1,0 s, nie in Pause).
- `RepsStepTiming(isRepsWork: Bool, stepSeconds: Int)` mit `countdownBeepDue(elapsed:) -> Bool` (Rest ≤ 3 s und > 0, nie bei reps) und `isFinished(elapsed:) -> Bool` (`elapsed >= stepSeconds`, nie bei reps).
- AC-5: `totalSeconds` = Summe (work bzw. 0 bei reps + rest) × Runden – entspricht bestehender Formel.
- UI-Tests nutzen Vorgabe „Core Circuit“, erster Schritt per Editor auf 12×; Segmente „Zeit“/„Wiederholungen“ in `workout.phaseEditor.modePicker`, Rad `workout.phaseEditor.repsPicker` mit Wert „12ד; Pause-Knopf „Pause“/„Weiter“.
- RED-Art: Kompilierfehler (fehlende Symbole) in Unit- und UI-Lauf; AC-12 ist Regressionsabsicherung (heute schon grün erwartet).
