//
//  LiveActivityController.swift
//  Meditationstimer
//
//  Centralized wrapper for ActivityKit used by all tabs (Offen, Atem, Workouts).
//  Provides start/update/end with robust guards for availability and previews.
//

import Foundation

/// #169: Schritt-Felder fuer Sperrbildschirm und Dynamic Island (nil = heutige Darstellung).
struct LiveStepFields: Equatable {
    var stepLabel: String?
    var stepKind: String?
    var stepReps: Int?
    var stepStartDate: Date?
    var stepElapsed: Int?
    var totalOpen: Bool?

    static let none = LiveStepFields()

    /// Fortsetzen nach Pause: der Aufwaertszaehler laeuft ab dem eingefrorenen Wert weiter.
    static func resumedStart(now: Date, elapsed: Int) -> Date { now.addingTimeInterval(-TimeInterval(elapsed)) }
}

#if os(iOS)
import ActivityKit
import SwiftUI

@MainActor
final class LiveActivityController: ObservableObject {
    private var activity: Activity<MeditationAttributes>?
    /// Optional owner identifier for the current activity (e.g. "OffenTab", "AtemTab").
    /// If set, the controller will prefer to keep ownership and will log/handle attempts
    /// from a different owner deterministically (end+start).
    private(set) var ownerId: String?
    /// Optional human-readable title for the current activity (e.g. "Meditation").
    private(set) var ownerTitle: String?

    /// Whether there is currently an active Live Activity managed by this controller.
    var isActive: Bool {
        return activity != nil
    }

    /// Result of a start request which can indicate a conflict with an existing activity.
    enum StartResult {
        case started
        case conflict(existingOwnerId: String, existingTitle: String)
        case failed(Error)
    }

    private var isPreview: Bool {
        #if DEBUG
        return ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"
        #else
        return false
        #endif
    }

    /// Serial queue to ensure Live Activity updates are processed sequentially
    private let updateQueue = DispatchQueue(label: "com.meditationstimer.liveactivity.updates")

    /// Start a Live Activity. Pass an optional `ownerId` to identify the caller.
    /// When another owner already holds the activity, this will end the previous activity and start a new one.
    func start(title: String, phase: Int, endDate: Date, phaseEndDate: Date? = nil, ownerId: String? = nil, step: LiveStepFields = .none) {
        guard !isPreview else { 
            print("🔍 [LiveActivity] PREVIEW MODE - start skipped")
            return 
        }
        // Ownership guard: if an activity exists and the owner differs, end it deterministically.
        if let existing = activity, let existingOwner = self.ownerId, existingOwner != ownerId {
            print("🔄 [LiveActivity] CONFLICT: \(ownerId ?? "nil") wants to start, but \(existingOwner) owns current activity. Ending previous...")
            Task { @MainActor in
                await existing.end(nil, dismissalPolicy: .immediate)
            }
            // reset local state — we'll set it again when new request succeeds
            activity = nil
            self.ownerId = nil
        }
        if #available(iOS 16.1, *), ActivityAuthorizationInfo().areActivitiesEnabled {
            let attributes = MeditationAttributes(title: title)
            let state = Self.contentState(endDate: endDate, phase: phase, ownerId: ownerId, isPaused: false,
                                          phaseEndDate: phaseEndDate, step: step)
            // Small retry loop for transient visibility/entitlement errors when requesting an Activity.
            var lastError: Error?
            for attempt in 1...2 {
                do {
                    print("🚀 [LiveActivity] START attempt \(attempt): owner=\(ownerId ?? "nil"), title='\(title)', phase=\(phase), ends=\(endDate), stepKind=\(step.stepKind ?? "nil"), stepLabel=\(step.stepLabel ?? "nil"), totalOpen=\(step.totalOpen.map { "\($0)" } ?? "nil")")
                    activity = try Activity.request(
                        attributes: attributes,
                        content: ActivityContent(state: state, staleDate: nil)
                    )
                    // record successful owner and title
                    self.ownerId = ownerId
                    self.ownerTitle = title
                    lastError = nil
                    print("✅ [LiveActivity] START SUCCESS: owner=\(ownerId ?? "nil") now owns activity")
                    break
                } catch {
                    lastError = error
                    print("❌ [LiveActivity] START attempt \(attempt) FAILED: \(error)")
                    // short backoff before retry
                    if attempt < 2 {
                        Thread.sleep(forTimeInterval: 0.12)
                    }
                }
            }
            if let err = lastError {
                print("💥 [LiveActivity] START ULTIMATE FAILURE: \(err)")
            }
        } else {
            print("🚫 [LiveActivity] CANNOT START: iOS version or activities not enabled")
        }
    }

    /// Request to start a Live Activity. If another owner holds the activity, returns `.conflict`.
    /// The caller (UI) should prompt the user and call `forceStart` if the user confirms.
    func requestStart(title: String, phase: Int, endDate: Date, phaseEndDate: Date? = nil, ownerId: String?, step: LiveStepFields = .none) -> StartResult {
        print("📋 [LiveActivity] REQUEST START: owner=\(ownerId ?? "nil"), currentOwner=\(self.ownerId ?? "nil"), hasActivity=\(activity != nil)")
        // If there's an existing active activity owned by someone else, report conflict
        if let existingOwner = self.ownerId, existingOwner != ownerId, activity != nil {
            print("⚠️ [LiveActivity] CONFLICT DETECTED: \(existingOwner) owns activity, \(ownerId ?? "nil") wants to start")
            return .conflict(existingOwnerId: existingOwner, existingTitle: self.ownerTitle ?? "")
        }
        // No conflict — invoke the existing start path asynchronously
        print("✅ [LiveActivity] NO CONFLICT: starting activity for owner=\(ownerId ?? "nil")")
        Task { @MainActor in
            self.start(title: title, phase: phase, endDate: endDate, phaseEndDate: phaseEndDate, ownerId: ownerId, step: step)
        }
        return .started
    }

    /// Forcefully end any existing activity and start a new one for `ownerId`.
    func forceStart(title: String, phase: Int, endDate: Date, phaseEndDate: Date? = nil, ownerId: String?, step: LiveStepFields = .none) {
        Task { @MainActor in
            #if DEBUG
            print("[LiveActivity] forceStart requested by owner=\(ownerId ?? "nil") title=\(title) phase=\(phase)")
            #endif
            if let current = self.activity {
                #if DEBUG
                print("[LiveActivity] forceStart: ending existing activity owner=\(self.ownerId ?? "nil") title=\(self.ownerTitle ?? "")")
                #endif
                await current.end(nil, dismissalPolicy: .immediate)
                self.activity = nil
                self.ownerId = nil
                self.ownerTitle = nil
            }
            self.start(title: title, phase: phase, endDate: endDate, phaseEndDate: phaseEndDate, ownerId: ownerId, step: step)
        }
    }

    func update(phase: Int, endDate: Date, phaseEndDate: Date? = nil, isPaused: Bool = false, step: LiveStepFields = .none) async {
        guard !isPreview else { 
            print("🔍 [LiveActivity] PREVIEW MODE - update skipped")
            return 
        }
        if #available(iOS 16.1, *) {
            // Defensive: only update if we have an active activity
            guard activity != nil else {
                print("⚠️ [LiveActivity] UPDATE called but NO ACTIVE ACTIVITY (ignored)")
                return
            }
            let state = Self.contentState(endDate: endDate, phase: phase, ownerId: self.ownerId, isPaused: isPaused,
                                          phaseEndDate: phaseEndDate, step: step)
            // For background updates, set staleDate to ensure the update is processed
            // staleDate tells the system when this content becomes stale and needs updating
            // #169: offene (reps) oder pausierte Schritte haben kein Ende -> nil
            let staleDate = Self.staleDate(step: step, isPaused: isPaused, now: Date())
            print("🔄 [LiveActivity] UPDATE: phase=\(phase), ends=\(endDate), paused=\(isPaused), owner=\(self.ownerId ?? "nil"), staleDate=\(staleDate.map { "\($0)" } ?? "nil"), stepKind=\(step.stepKind ?? "nil"), stepLabel=\(step.stepLabel ?? "nil"), totalOpen=\(step.totalOpen.map { "\($0)" } ?? "nil")")
            await activity?.update(ActivityContent(state: state, staleDate: staleDate))
        }
    }

    func end(immediate: Bool = true) async {
        guard !isPreview else { 
            activity = nil
            print("🔍 [LiveActivity] PREVIEW MODE - end skipped, reset local state")
            return 
        }
        if #available(iOS 16.1, *) {
            // Avoid double-ending
            guard let currentActivity = activity else {
                print("⚠️ [LiveActivity] END called but NO ACTIVE ACTIVITY (ignored), owner=\(self.ownerId ?? "nil")")
                return
            }

            print("🛑 [LiveActivity] END(immediate=\(immediate)) called, owner=\(self.ownerId ?? "nil"), title='\(self.ownerTitle ?? "nil")'")
            Thread.callStackSymbols.prefix(8).forEach { print("📍 [LiveActivity] stack: \($0)") }

            // Use non-deprecated API
            if immediate {
                await currentActivity.end(nil, dismissalPolicy: .immediate)
            } else {
                await currentActivity.end(nil, dismissalPolicy: .default)
            }

            // Ensure complete removal by ending all activities for this app
            if #available(iOS 16.1, *) {
                for activity in Activity<MeditationAttributes>.activities {
                    await activity.end(nil, dismissalPolicy: .immediate)
                }
            }

            activity = nil
            ownerId = nil
            ownerTitle = nil
            print("✅ [LiveActivity] END COMPLETE: activity cleaned up")
        }
    }
    
    /// Beendet uebrig gebliebene Live Activities einer frueheren App-Sitzung (#15).
    static func endStale(_ stale: [Activity<MeditationAttributes>]) async {
        for activity in stale {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }

    /// #235: Zustand fuer ActivityKit; `start` und `update` bauen nur hierueber.
    nonisolated static func contentState(endDate: Date, phase: Int, ownerId: String?, isPaused: Bool,
                                         phaseEndDate: Date?, step: LiveStepFields) -> MeditationAttributes.ContentState {
        MeditationAttributes.ContentState(endDate: endDate, phase: phase, ownerId: ownerId, isPaused: isPaused,
                                          phaseEndDate: phaseEndDate, stepLabel: step.stepLabel, stepKind: step.stepKind,
                                          stepReps: step.stepReps, stepStartDate: step.stepStartDate,
                                          stepElapsed: step.stepElapsed, totalOpen: step.totalOpen)
    }

    /// #169: staleDate nil bei offenen (reps, #202 hold) oder pausierten Schritten, sonst jetzt + 15 s.
    nonisolated static func staleDate(step: LiveStepFields, isPaused: Bool, now: Date) -> Date? {
        isPaused || step.stepKind == "reps" || step.stepKind == "hold" ? nil : now.addingTimeInterval(15)
    }

    // Watchdog removed — automatic auto-stop disabled
}

#if DEBUG
/// #247 AC-3: Pruefelement `liveactivity.held` (nur DEBUG, nur mit `enable-testing`). Wert = Zustand, den ActivityKit
/// wirklich haelt (`Activity<MeditationAttributes>.activities.first?.content.state`), Form
/// `kind=<stepKind|->|label=<stepLabel|->|paused=<0|1>|end=<s>|phaseEnd=<s|->` oder `none`; `end`/`phaseEnd` = ganze Sekunden
/// von jetzt bis `endDate` bzw. `phaseEndDate` (`-` ohne `phaseEndDate`, #229 Runde 6, AC-40). Liest alle 0,3 s neu.
struct LiveHeldProbe: ViewModifier {
    @State private var held = "none"

    func body(content: Content) -> some View {
        content.overlay(alignment: .topLeading) {
            if ProcessInfo.processInfo.arguments.contains("enable-testing") {
                Color.clear.frame(width: 1, height: 1)
                    .accessibilityElement()
                    .accessibilityIdentifier("liveactivity.held")
                    .accessibilityValue(held)
                    .task {
                        while !Task.isCancelled {
                            held = Self.heldValue()
                            try? await Task.sleep(for: .milliseconds(300))
                        }
                    }
            }
        }
    }

    static func heldValue() -> String {
        guard let state = Activity<MeditationAttributes>.activities.first?.content.state else { return "none" }
        let now = Date()
        let end = Int(state.endDate.timeIntervalSince(now))
        let phaseEnd = state.phaseEndDate.map { String(Int($0.timeIntervalSince(now))) } ?? "-"
        return "kind=\(state.stepKind ?? "-")|label=\(state.stepLabel ?? "-")|paused=\(state.isPaused ? 1 : 0)"
            + "|end=\(end)|phaseEnd=\(phaseEnd)"
    }
}

extension View {
    /// #247 AC-3: haengt das Pruefelement `liveactivity.held` an (nur DEBUG).
    func liveHeldProbe() -> some View { modifier(LiveHeldProbe()) }
}
#endif

#else
// Fallback no-op controller for non-iOS platforms
final class LiveActivityController: ObservableObject {
    func start(title: String, phase: Int, endDate: Date) {}
    func update(phase: Int, endDate: Date) async {}
    func end(immediate: Bool = true) async {}
}
#endif
