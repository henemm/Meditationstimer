# API-Festlegungen aus den RED-Tests (#163)
Von den Tests vorausgesetzt, in der Spec nicht namentlich festgelegt:
- `AtemView.holdElapsedSeconds(phaseStart: Date, now: Date) -> Int` — ganze Sekunden, ≥ 0
- `AtemView.holdTapAccepted(phaseStart: Date, now: Date) -> Bool` — false unter 1,0 s
- `AtemView.stepIsFinished(_ step: FlowStep, phaseStart: Date, now: Date) -> Bool` — Tipp-Schritt nie
- `BreathSection(inhale:holdIn:exhale:holdOut:rounds:untilTap:)`, `untilTap: Bool? = nil` (letztes Feld)
- `FlowStep(cue:seconds:text:say:untilTap:)`, `untilTap` Standard nil, bei nil nicht kodiert
- `SessionDiaryEntry.holdSeconds: [Int]?` (var); `record(kind:programId:startedAt:durationSeconds:completed:holdSeconds:)`, negativ → 0, leer → nil
- `liveActivityEndDate(start:preset:held:)` mit `held: Int = 0`
- `AtemView.Preset.cardSummary: String` — Kartenzeile der Vorgaben-Karte (AC-17); ohne Halten wie bisher `\(rhythmString) · \(repetitions)x · ≈ \(totalDurationString)`
Hinweis: `run-uitests.sh` baut auch das Unit-Target — UI-Tests laufen erst, wenn die Unit-Tests kompilieren.
