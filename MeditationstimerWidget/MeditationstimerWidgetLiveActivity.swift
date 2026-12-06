//
//  STYLING BACKUP - MeditationstimerWidgetLiveActivity.swift
//  Sicherung des detaillierten Stylings vor Wiederherstellung
//  Erstellt am: 9. Oktober 2025
//

import ActivityKit
import WidgetKit
import SwiftUI

// MARK: - Timer Helper

private func timeString(from endDate: Date) -> String {
    let now = Date()
    let interval = max(Int(endDate.timeIntervalSince(now)), 0)
    let minutes = interval / 60
    let seconds = interval % 60
    return String(format: "%02d:%02d", minutes, seconds)
}

// Uses MeditationAttributes from the main app target

#if os(iOS)
struct MeditationstimerWidgetLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: MeditationAttributes.self) { context in
            // Sperrbildschirm / Banner – große, gut lesbare Anzeige
            Group {
                if context.state.stepKind != nil {  // #169: Workout-Schritt
                    WorkoutStepContent(state: context.state, bigSize: 40, smallSize: 24, stacked: false)
                        .frame(maxWidth: .infinity)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                } else {
                    LockScreenView(title: context.attributes.title,
                                   endDate: context.state.endDate,
                                   phase: context.state.phase,
                                   ownerId: context.state.ownerId,
                                   isPaused: context.state.isPaused,
                                   phaseEndDate: context.state.phaseEndDate, hideTotal: context.state.totalOpen == true)
                }
            }
            .activityBackgroundTint(.black.opacity(0.2))
            .activitySystemActionForegroundColor(.white)

        } dynamicIsland: { context in
            DynamicIsland {
                // Expanded: Links Icons, rechts Timer - alles auf einer Höhe
                DynamicIslandExpandedRegion(.leading) {
                    VStack {
                        if let owner = context.state.ownerId {
                            if owner == "AtemTab" {
                                let iconName: String = {
                                    if context.state.phase == 1 { return "arrow.up" }
                                    if context.state.phase == 2 { return "arrow.right" }
                                    if context.state.phase == 3 { return "arrow.down" }
                                    return "arrow.right"
                                }()
                                ZStack {
                                    Circle()
                                        .fill(Color.green.opacity(0.28))
                                        .frame(width: 52, height: 52)
                                    if context.state.stepKind == nil {  // #202: neue Atem-Anzeige ohne Pfeil
                                        Image(systemName: iconName)
                                            .font(.system(size: 16, weight: .semibold))
                                            .foregroundColor(.white)
                                    }
                                }
                            } else if owner == "OffenTab" {
                                ZStack {
                                    Circle()
                                        .fill(Color.green.opacity(0.28))
                                        .frame(width: 52, height: 52)
                                    Text(context.state.phase == 1 ? "🧘‍♂️" : "🍃")
                                        .font(.title3)
                                }
                            } else if owner == "WorkoutsTab" {
                                let iconName: String = {
                                    if context.state.stepKind == "switch" { return "arrow.left.arrow.right" }  // #169
                                    if context.state.phase == 1 { return "flame" } // work phase
                                    return "pause" // rest phase or default
                                }()
                                ZStack {
                                    Circle()
                                        .fill(Color.orange.opacity(0.28))
                                        .frame(width: 52, height: 52)
                                    Image(systemName: iconName)
                                        .font(.system(size: 16, weight: .semibold))
                                        .foregroundColor(.white)
                                }
                            } else {
                                ZStack {
                                    Circle()
                                        .fill(Color("AccentColor"))
                                        .frame(width: 52, height: 52)
                                    Image(systemName: "figure.mind.and.body")
                                        .font(.system(size: 14))
                                        .foregroundColor(.white)
                                }
                            }
                        } else {
                            ZStack {
                                Circle()
                                    .fill(Color("AccentColor"))
                                    .frame(width: 52, height: 52)
                                Image(systemName: "figure.mind.and.body")
                                    .font(.system(size: 14))
                                    .foregroundColor(.white)
                            }
                        }
                    }
                    .padding(.leading, 16)
                    .padding(.vertical, 12)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    if context.state.stepKind != nil {  // #169: wie Sperrbildschirm, untereinander
                        WorkoutStepContent(state: context.state, bigSize: 28, smallSize: 14, stacked: true)
                            .minimumScaleFactor(0.6)
                            .lineLimit(1)
                            .layoutPriority(1)
                            .padding(.trailing, 16)
                            .padding(.vertical, 12)
                            .padding(.top, 4)
                    } else if let phaseEnd = context.state.phaseEndDate {
                        // Dual Timer: Phase (groß) + Gesamt (klein)
                        VStack(alignment: .trailing, spacing: 2) {
                            if context.state.isPaused {
                                Text(timeString(from: phaseEnd))
                                    .font(.system(size: 28, weight: .semibold, design: .rounded))
                                    .monospacedDigit()
                                    .foregroundStyle(.white)
                                if context.state.totalOpen != true {  // #169
                                Text(timeString(from: context.state.endDate))
                                    .font(.system(size: 14, weight: .medium, design: .rounded))
                                    .monospacedDigit()
                                    .foregroundStyle(.white.opacity(0.6))
                                }
                            } else {
                                Text(phaseEnd, style: .timer)
                                    .font(.system(size: 28, weight: .semibold, design: .rounded))
                                    .monospacedDigit()
                                    .foregroundStyle(.white)
                                if context.state.totalOpen != true {  // #169
                                Text(context.state.endDate, style: .timer)
                                    .font(.system(size: 14, weight: .medium, design: .rounded))
                                    .monospacedDigit()
                                    .foregroundStyle(.white.opacity(0.6))
                                }
                            }
                        }
                        .minimumScaleFactor(0.6)
                        .lineLimit(1)
                        .layoutPriority(1)
                        .padding(.trailing, 16)
                        .padding(.vertical, 12)
                        .padding(.top, 4)
                    } else {
                        // Single Timer (bestehend)
                        VStack {
                            if context.state.isPaused {
                                Text(timeString(from: context.state.endDate))
                                    .font(.system(size: 36, weight: .semibold, design: .rounded))
                                    .monospacedDigit()
                                    .minimumScaleFactor(0.6)
                                    .lineLimit(1)
                                    .foregroundStyle(.white)
                                    .layoutPriority(1)
                                    .padding(.top, 4)
                                    .padding(.trailing, 16)
                            } else {
                                Text(context.state.endDate, style: .timer)
                                    .font(.system(size: 36, weight: .semibold, design: .rounded))
                                    .monospacedDigit()
                                    .minimumScaleFactor(0.6)
                                    .lineLimit(1)
                                    .foregroundStyle(.white)
                                    .layoutPriority(1)
                                    .padding(.top, 4)
                                    .padding(.trailing, 16)
                            }
                        }
                        .padding(.trailing, 16)
                        .padding(.vertical, 12)
                        .padding(.top, 4)
                    }
                }
            } compactLeading: {
                // Compact Leading: show phase icon instead of static app icon
                if let owner = context.state.ownerId {
                    if owner == "AtemTab" {
                        let iconName: String = {
                            if context.state.phase == 1 { return "arrow.up" }
                            if context.state.phase == 2 { return "arrow.right" }
                            if context.state.phase == 3 { return "arrow.down" }
                            return "arrow.right" // Phase 4: hold out
                        }()
                        ZStack {
                            Circle()
                                .fill(Color.green.opacity(0.28))
                                .frame(width: 20, height: 20)
                            if context.state.stepKind == nil {  // #202: neue Atem-Anzeige ohne Pfeil
                                Image(systemName: iconName)
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundColor(.white)
                            }
                        }
                    } else if owner == "OffenTab" {
                        ZStack {
                            Circle()
                                .fill(Color.green.opacity(0.28))
                                .frame(width: 20, height: 20)
                            Text(context.state.phase == 1 ? "🧘‍♂️" : "🍃")
                                .font(.system(size: 8))
                        }
                    } else if owner == "WorkoutsTab" {
                        let iconName: String = {
                            if context.state.stepKind == "switch" { return "arrow.left.arrow.right" }  // #169
                            if context.state.phase == 1 { return "flame" } // work phase
                            return "pause" // rest phase or default
                        }()
                        ZStack {
                            Circle()
                                .fill(Color.orange.opacity(0.28))
                                .frame(width: 20, height: 20)
                            Image(systemName: iconName)
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundColor(.white)
                        }
                    } else {
                        ZStack {
                            Circle()
                                .fill(Color("AccentColor"))
                                .frame(width: 20, height: 20)
                            Image(systemName: "figure.mind.and.body")
                                .font(.system(size: 10))
                                .foregroundColor(.white)
                        }
                    }
                } else {
                    ZStack {
                        Circle()
                            .fill(Color("AccentColor"))
                            .frame(width: 20, height: 20)
                        Image(systemName: "figure.mind.and.body")
                            .font(.system(size: 10))
                            .foregroundColor(.white)
                    }
                }
            } compactTrailing: {
                // Rechts: Timer mit OVERLAY-TRICK gegen Width-Bug
                // Bei Workout: Phase-Timer (relevanter), sonst Gesamt-Timer
                let timerDate = context.state.phaseEndDate ?? context.state.endDate
                Text("00:00")
                    .hidden()
                    .overlay(alignment: .leading) {
                        if context.state.stepKind == "reps" || context.state.stepKind == "hold" {  // #169/#202: Zeit seit Schrittbeginn
                            StepElapsedText(state: context.state)
                                .font(.system(size: 12, weight: .semibold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(.white)
                        } else if context.state.isPaused {
                            Text(timeString(from: timerDate))
                                .font(.system(size: 12, weight: .semibold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(.white)
                        } else {
                            Text(timerDate, style: .timer)
                                .font(.system(size: 12, weight: .semibold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(.white)
                        }
                    }
            } minimal: {
                // Minimal: show phase icon instead of static app icon
                if let owner = context.state.ownerId {
                    if owner == "AtemTab" {
                        let iconName: String = {
                            if context.state.phase == 1 { return "arrow.up" }
                            if context.state.phase == 2 { return "arrow.right" }
                            if context.state.phase == 3 { return "arrow.down" }
                            return "arrow.right" // Phase 4: hold out
                        }()
                        ZStack {
                            Circle()
                                .fill(Color.green.opacity(0.28))
                                .frame(width: 18, height: 18)
                            if context.state.stepKind == nil {  // #202: neue Atem-Anzeige ohne Pfeil
                                Image(systemName: iconName)
                                    .font(.system(size: 8, weight: .semibold))
                                    .foregroundColor(.white)
                            }
                        }
                    } else if owner == "OffenTab" {
                        ZStack {
                            Circle()
                                .fill(Color.green.opacity(0.28))
                                .frame(width: 18, height: 18)
                            Text(context.state.phase == 1 ? "🧘‍♂️" : "🍃")
                                .font(.system(size: 6))
                        }
                    } else if owner == "WorkoutsTab" {
                        let iconName: String = {
                            if context.state.stepKind == "switch" { return "arrow.left.arrow.right" }  // #169
                            if context.state.phase == 1 { return "flame" } // work phase
                            return "pause" // rest phase or default
                        }()
                        ZStack {
                            Circle()
                                .fill(Color.orange.opacity(0.28))
                                .frame(width: 18, height: 18)
                            Image(systemName: iconName)
                                .font(.system(size: 8, weight: .semibold))
                                .foregroundColor(.white)
                        }
                    } else {
                        ZStack {
                            Circle()
                                .fill(Color("AccentColor"))
                                .frame(width: 18, height: 18)
                            Image(systemName: "figure.mind.and.body")
                                .font(.system(size: 8))
                                .foregroundColor(.white)
                        }
                    }
                } else {
                    ZStack {
                        Circle()
                            .fill(Color("AccentColor"))
                            .frame(width: 18, height: 18)
                        Image(systemName: "figure.mind.and.body")
                            .font(.system(size: 8))
                            .foregroundColor(.white)
                    }
                }
            }
            .keylineTint(.accentColor)
        }
    }
}

// MARK: - Workout-Schritt (#169)

/// Zeit seit Schrittbeginn: laeuft ohne App-Updates aufwaerts, bei Pause eingefroren (m:ss).
private struct StepElapsedText: View {
    let state: MeditationAttributes.ContentState

    var body: some View {
        if !state.isPaused, let start = state.stepStartDate {
            Text(start, style: .timer)
        } else {
            let seconds = state.stepElapsed ?? 0
            Text(String(format: "%d:%02d", seconds / 60, seconds % 60))
        }
    }
}

/// Farbige Zeile, grosser Wert (Schrittzeit oder "12×"), kleine Zeit (Programm-Restzeit oder Zeit seit Beginn).
private struct WorkoutStepContent: View {
    let state: MeditationAttributes.ContentState
    let bigSize: CGFloat
    let smallSize: CGFloat
    let stacked: Bool  // Dynamic Island: untereinander; Sperrbildschirm: gross links, klein rechts

    var body: some View {
        VStack(alignment: stacked ? .trailing : .leading, spacing: 2) {
            if let label = state.stepLabel {
                Text(label)
                    .font(.system(size: stacked ? 13 : 16, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color.orange)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            if stacked {
                big
                small
            } else {
                HStack {
                    big
                    Spacer()
                    small
                }
            }
        }
    }

    private var big: some View {
        Group {
            if state.stepKind == "reps" {
                Text("\(state.stepReps ?? 0)×")
            } else if state.stepKind == "hold" {  // #202: Halten bis Tippen zaehlt hoch, klein leer (totalOpen)
                StepElapsedText(state: state)
            } else {
                countdown(to: state.phaseEndDate ?? state.endDate)
            }
        }
        .font(.system(size: bigSize, weight: .semibold, design: .rounded))
        .monospacedDigit()
        .foregroundStyle(.white)
    }

    private var small: some View {
        Group {
            if state.stepKind == "reps" {
                StepElapsedText(state: state)
            } else if state.totalOpen != true {
                countdown(to: state.endDate)
            }
        }
        .font(.system(size: smallSize, weight: .medium, design: .rounded))
        .monospacedDigit()
        .foregroundStyle(.white.opacity(0.6))
    }

    private func countdown(to date: Date) -> Text {
        state.isPaused ? Text(timeString(from: date)) : Text(date, style: .timer)
    }
}

// MARK: - Lock Screen View

private struct LockScreenView: View {
    let title: String
    let endDate: Date
    let phase: Int
    let ownerId: String?
    let isPaused: Bool
    let phaseEndDate: Date?
    var hideTotal = false  // #169: Erholung vor offener Wiederholungs-Uebung, keine Programm-Restzeit

    var body: some View {
        HStack {
            if let phaseEnd = phaseEndDate {
                // Dual Timer Layout (Workout): Phase links groß, Gesamt rechts klein
                // Kein Icon, kein Label — selbsterklärend
                if isPaused {
                    Text(timeString(from: phaseEnd))
                        .font(.system(size: 40, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                    Spacer()
                    if !hideTotal {
                    Text(timeString(from: endDate))
                        .font(.system(size: 24, weight: .medium, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.white.opacity(0.6))
                    }
                } else {
                    Text(phaseEnd, style: .timer)
                        .font(.system(size: 40, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                    Spacer()
                    if !hideTotal {
                    Text(endDate, style: .timer)
                        .font(.system(size: 24, weight: .medium, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.white.opacity(0.6))
                    }
                }
            } else {
                // Single Timer Layout (Meditation/Atem): Icon + Timer
                if let owner = ownerId {
                    if owner == "AtemTab" {
                        let iconName: String = {
                            if phase == 1 { return "arrow.up" }
                            if phase == 2 { return "arrow.right" }
                            if phase == 3 { return "arrow.down" }
                            return "arrow.right"
                        }()
                        ZStack {
                            Circle()
                                .fill(Color.green.opacity(0.28))
                                .frame(width: 40, height: 40)
                            Image(systemName: iconName)
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(.white)
                        }
                        .padding(.leading)
                    } else if owner == "OffenTab" {
                        ZStack {
                            Circle()
                                .fill(Color.green.opacity(0.28))
                                .frame(width: 40, height: 40)
                            Text(phase == 1 ? "🧘‍♂️" : "🍃")
                                .font(.title2)
                        }
                        .padding(.leading)
                    } else if owner == "WorkoutsTab" {
                        let iconName: String = {
                            if phase == 1 { return "flame" }
                            return "pause"
                        }()
                        ZStack {
                            Circle()
                                .fill(Color.orange.opacity(0.28))
                                .frame(width: 40, height: 40)
                            Image(systemName: iconName)
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(.white)
                        }
                        .padding(.leading)
                    } else {
                        ZStack {
                            Circle()
                                .fill(Color("AccentColor"))
                                .frame(width: 40, height: 40)
                            Image(systemName: "figure.mind.and.body")
                                .font(.system(size: 16))
                                .foregroundColor(.white)
                        }
                        .padding(.leading)
                    }
                } else {
                    ZStack {
                        Circle()
                            .fill(Color("AccentColor"))
                            .frame(width: 40, height: 40)
                        Image(systemName: "figure.mind.and.body")
                            .font(.system(size: 16))
                            .foregroundColor(.white)
                    }
                    .padding(.leading)
                }

                Spacer()
                if isPaused {
                    Text(timeString(from: endDate))
                        .font(.system(size: 40, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .multilineTextAlignment(.center)
                } else {
                    Text(endDate, style: .timer)
                        .font(.system(size: 40, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .multilineTextAlignment(.center)
                }
                Spacer()
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
// MARK: - Timer Helper

private func timeString(from endDate: Date) -> String {
    let now = Date()
    let interval = max(Int(endDate.timeIntervalSince(now)), 0)
    let minutes = interval / 60
    let seconds = interval % 60
    return String(format: "%02d:%02d", minutes, seconds)
}
}

// MARK: - Helpers

private func phaseLabel(_ phase: Int) -> String {
    phase == 1 ? "Meditation" : NSLocalizedString("Closing", comment: "Phase 2 session label")
}

// MARK: - Previews

#if DEBUG
extension MeditationAttributes {
    static var preview: MeditationAttributes {
        MeditationAttributes(title: "Healthy Habits")
    }
}

extension MeditationAttributes.ContentState {
    static var sampleP1: MeditationAttributes.ContentState {
        .init(endDate: Date().addingTimeInterval(75), phase: 1, ownerId: "AtemTab", isPaused: false)
    }
    static var sampleP2: MeditationAttributes.ContentState {
        .init(endDate: Date().addingTimeInterval(12), phase: 2, ownerId: nil, isPaused: false)
    }
    static var sampleWorkout: MeditationAttributes.ContentState {
        .init(endDate: Date().addingTimeInterval(734), phase: 1, ownerId: "WorkoutsTab", isPaused: false, phaseEndDate: Date().addingTimeInterval(28))
    }
    static var sampleReps: MeditationAttributes.ContentState {  // #169
        .init(endDate: Date().addingTimeInterval(734), phase: 1, ownerId: "WorkoutsTab", isPaused: false, phaseEndDate: nil, stepLabel: "Ausfallschritt · Rechts", stepKind: "reps", stepReps: 12, stepStartDate: Date().addingTimeInterval(-23), totalOpen: true)
    }
    static var sampleSwitch: MeditationAttributes.ContentState {
        .init(endDate: Date().addingTimeInterval(734), phase: 2, ownerId: "WorkoutsTab", isPaused: false, phaseEndDate: Date().addingTimeInterval(4), stepLabel: "⇄ Seite wechseln", stepKind: "switch", totalOpen: true)
    }
}

#Preview("Lock Screen – Phase 1", as: .content, using: MeditationAttributes.preview) {
    MeditationstimerWidgetLiveActivity()
} contentStates: {
    MeditationAttributes.ContentState.sampleP1
}

#Preview("Lock Screen – Phase 2", as: .content, using: MeditationAttributes.preview) {
    MeditationstimerWidgetLiveActivity()
} contentStates: {
    MeditationAttributes.ContentState.sampleP2
}

#Preview("Lock Screen – Workout", as: .content, using: MeditationAttributes.preview) {
    MeditationstimerWidgetLiveActivity()
} contentStates: {
    MeditationAttributes.ContentState.sampleWorkout
}

#Preview("Dynamic Island – Phase 1", as: .dynamicIsland(.compact), using: MeditationAttributes.preview) {
    MeditationstimerWidgetLiveActivity()
} contentStates: {
    MeditationAttributes.ContentState.sampleP1
}

#Preview("Dynamic Island – Workout Expanded", as: .dynamicIsland(.expanded), using: MeditationAttributes.preview) {
    MeditationstimerWidgetLiveActivity()
} contentStates: {
    MeditationAttributes.ContentState.sampleWorkout
}

#Preview("Dynamic Island – Workout Compact", as: .dynamicIsland(.compact), using: MeditationAttributes.preview) {
    MeditationstimerWidgetLiveActivity()
} contentStates: {
    MeditationAttributes.ContentState.sampleWorkout
}

#Preview("Lock Screen – Workout-Schritte", as: .content, using: MeditationAttributes.preview) {
    MeditationstimerWidgetLiveActivity()
} contentStates: {
    MeditationAttributes.ContentState.sampleReps
    MeditationAttributes.ContentState.sampleSwitch
}

#Preview("Dynamic Island – Workout-Schritte", as: .dynamicIsland(.expanded), using: MeditationAttributes.preview) {
    MeditationstimerWidgetLiveActivity()
} contentStates: {
    MeditationAttributes.ContentState.sampleReps
    MeditationAttributes.ContentState.sampleSwitch
}
#else
// Live Activities are not supported on non-iOS platforms
#endif
#endif