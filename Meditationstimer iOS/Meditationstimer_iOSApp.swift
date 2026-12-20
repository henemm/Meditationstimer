//
//  Meditationstimer_iOSApp.swift
//  Meditationstimer iOS
//
//  Created by Henning Emmrich on 01.09.25.
//

import SwiftUI
import SwiftData
import HealthKit
import UserNotifications
import ActivityKit
// Dynamic Island / Live Activity removed

@main
struct Meditationstimer_iOSApp: App {
    let receiver = PhoneMindfulnessReceiver()
    @Environment(\.scenePhase) private var scenePhase

    // Shared Live Activity Controller for all tabs
    @StateObject private var sharedLiveActivity = LiveActivityController()
    @StateObject private var streakManager = StreakManager()

    // Notification delegate
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    // SwiftData ModelContainer for Custom Trackers
    let modelContainer: ModelContainer

    // Konto der Claude-Verbindung (#57), nil wenn abgeschaltet; der Abgleich nutzt dasselbe Konto, nil auch unter Tests
    let claudeAccount: AccountState?
    let claudeTrigger: ClaudeSyncTrigger?   // #267: einziger Weg, auf dem die App einen Abgleich anstößt

    @State private var asksForConsent = false   // #338: Blatt beim Start für schon Angemeldete

    // Static access for notification action handler (AppDelegate needs SwiftData access)
    static var sharedModelContainer: ModelContainer!

    init() {
        #if DEBUG
        ClaudeWiring.resetTestStateIfAsked(arguments: CommandLine.arguments, environment: ProcessInfo.processInfo.environment)
        #endif
        modelContainer = Self.makeModelContainer()
        Self.sharedModelContainer = modelContainer
        claudeAccount = ClaudeWiring.makeAccount(info: Bundle.main.infoDictionary, arguments: CommandLine.arguments)
        let context = modelContainer.mainContext
        let sync = ClaudeWiring.makeSync(account: claudeAccount, info: Bundle.main.infoDictionary, arguments: CommandLine.arguments,
                                         trackerGateway: ClaudeTrackerGateway(context: context))
        claudeTrigger = sync.map { sync in
            ClaudeSyncTrigger(context: context, beginBackground: ClaudeSyncTrigger.systemBackground) { _ = await sync.run() }
        }
        ClaudeWiring.syncOnConsent(account: claudeAccount, trigger: claudeTrigger)
        let stale = Activity<MeditationAttributes>.activities   // #15: Reste einer beendeten Sitzung
        Task { await LiveActivityController.endStale(stale) }
        _ = SmartReminderEngine.shared   // #61: Beobachter fuer gelieferte Erinnerungen steht ab App-Start
        #if DEBUG
        Self.applyUITestDeliveryAtStart(container: modelContainer)
        if let t = Self.uitestReminderTap(), t.delay <= 0 { ReminderRouter.shared.pending = t.target }
        #endif
    }

    /// Builds the SwiftData container. DEBUG-only UI-test switches:
    /// `uitest-disk-store` (separate on-disk store, wins over in-memory of `enable-testing`),
    /// `uitest-reset-store` (deletes that store's files before opening; UserDefaults: `ClaudeWiring.resetTestStateIfAsked`).
    private static func makeModelContainer() -> ModelContainer {
        #if DEBUG
        let args = CommandLine.arguments
        if args.contains("uitest-disk-store") {
            do {
                let dir = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                                      appropriateFor: nil, create: true)
                let storeURL = dir.appendingPathComponent("uitest.store")
                if args.contains("uitest-reset-store") {
                    for suffix in ["", "-wal", "-shm"] {
                        try? FileManager.default.removeItem(at: URL(fileURLWithPath: storeURL.path + suffix))
                    }
                }
                return try TrackerStore.makeContainer(configuration: ModelConfiguration(url: storeURL))
            } catch {
                fatalError("Failed to create UI-test disk ModelContainer: \(error)")
            }
        }
        let inMemory = args.contains("enable-testing")
        #else
        let inMemory = false
        #endif
        do {
            let config = ModelConfiguration(isStoredInMemoryOnly: inMemory)
            return try TrackerStore.makeContainer(configuration: config)
        } catch {
            fatalError("Failed to create ModelContainer: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(sharedLiveActivity)
                .environmentObject(streakManager)
                .modelContainer(modelContainer)
                .environment(\.claudeAccount, claudeAccount)
                .sheet(isPresented: $asksForConsent) {
                    if let claudeAccount { ClaudeConsentSheet(account: claudeAccount) }
                }
                .task { asksForConsent = ClaudeWiring.asksForConsentAtStart(account: claudeAccount, arguments: CommandLine.arguments) }
                #if DEBUG
                .task { await Self.applyUITestDeliveryDelayed(container: modelContainer) }
                .task { await Self.applyUITestReminderTapDelayed() }
                .task { await Self.seedUITestSession() }
                .task { await Self.requestUITestNotifications() }
                #endif
                .task { claudeTrigger?.request(immediately: true) }
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active { claudeTrigger?.request(immediately: true) }
                    if phase == .background { claudeTrigger?.enterBackground() }
                }
                .task {
                    // Generic Tracker System: Create default trackers on first launch
                    await runTrackerMigration()
                }
        }
        // Live Activity background cleanup removed
    }

    #if DEBUG
    /// DEBUG-only (#178): `uitest-notifications-diag` holt das Mitteilungsrecht und plant neu (Diagnose liest das System).
    private static func requestUITestNotifications() async {
        guard CommandLine.arguments.contains("uitest-notifications-diag"),
              (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) == true else { return }
        await MainActor.run { SmartReminderEngine.shared.scheduleNotifications() }
    }

    /// DEBUG-only test entry (until #57): `uitest-claude-apply` applies the delivery in `UITEST_CLAUDE_DELIVERY`;
    /// delay 0 (default) at app start before the first frame, otherwise after `UITEST_CLAUDE_DELAY` seconds.
    /// Unreadable input is ignored.
    private static func uitestDelivery() -> (delivery: ClaudeDelivery, delay: Double)? {
        guard CommandLine.arguments.contains("uitest-claude-apply") else { return nil }
        let env = ProcessInfo.processInfo.environment
        guard let text = env["UITEST_CLAUDE_DELIVERY"], let d = try? ClaudeDelivery.read(Data(text.utf8)) else { return nil }
        return (d, env["UITEST_CLAUDE_DELAY"].flatMap(Double.init) ?? 0)
    }

    @MainActor
    private static func applyUITestDeliveryAtStart(container: ModelContainer) {
        guard let t = uitestDelivery(), t.delay <= 0 else { return }
        // #177: same order as the real app (default trackers first, then the delivery)
        try? TrackerMigration.shared.createDefaultTrackersIfNeeded(context: container.mainContext)
        _ = ClaudeStore.apply(t.delivery, lastSnapshotAt: nil, now: AppClock.now,
                              trackerGateway: ClaudeTrackerGateway(context: container.mainContext))
    }

    @MainActor
    private static func applyUITestDeliveryDelayed(container: ModelContainer) async {
        guard let t = uitestDelivery(), t.delay > 0 else { return }
        try? await Task.sleep(for: .seconds(t.delay))
        _ = ClaudeStore.apply(t.delivery, lastSnapshotAt: nil, now: AppClock.now,
                              trackerGateway: ClaudeTrackerGateway(context: container.mainContext))
    }

    /// DEBUG-only (#213): `uitest-seed-session` writes real sessions of today after Health approval
    /// (`UITEST_SEED_KIND` meditation|workout, `UITEST_SEED_MINUTES` e.g. "4,5"); `UITEST_SEED_RESET=1` first deletes
    /// the app's own sessions since the start of the current week (#177, same week as `WeekRhythm`). Afterwards the
    /// "Heute" card reloads its sources. #337: units and reset also apply to the session diary (source of the transcript).
    /// #178: with `UITEST_SEED_ITEM` (e.g. `claude.zazen-25`) it instead records a diary session of that content (same
    /// write path as AtemView), which re-plans the reminders; no Health units then.
    private static func seedUITestSession() async {
        guard CommandLine.arguments.contains("uitest-seed-session") else { return }
        let env = ProcessInfo.processInfo.environment, hk = HealthKitManager.shared
        if let item = env["UITEST_SEED_ITEM"] {
            // #238: `UITEST_SEED_DAYS_AGO` gilt auch hier (erster Wert; > 0 = 12:00 Uhr Ortszeit jenes Tages)
            let d = max(0, Int(env["UITEST_SEED_DAYS_AGO"]?.split(separator: ",").first ?? "") ?? 0)
            await MainActor.run {
                _ = SessionDiary().recordSeed(itemId: item, presets: ClaudeStore.loadPresets(from: .standard).list,
                                              sets: ClaudeStore.loadSets(from: .standard).list,
                                              now: d > 0 ? seedEnd(daysAgo: d) : AppClock.now)
            }
            return
        }
        let minutes = (env["UITEST_SEED_MINUTES"] ?? "").split(separator: ",").compactMap { Int($0.trimmingCharacters(in: .whitespaces)) }
        do {
            try await hk.requestAuthorization()
            if env["UITEST_SEED_RESET"] == "1" {
                let weekStart = WeekRhythm.weekDays(today: AppClock.now, calendar: .current).first
                let predicate = NSCompoundPredicate(andPredicateWithSubpredicates: [
                    HKQuery.predicateForSamples(withStart: weekStart, end: AppClock.now.addingTimeInterval(86_400)),
                    HKQuery.predicateForObjects(from: HKSource.default())])
                for type in [HKObjectType.categoryType(forIdentifier: .mindfulSession), HKObjectType.workoutType()].compactMap({ $0 }) {
                    _ = try? await HKHealthStore().deleteObjects(of: type, predicate: predicate)
                }
                if let weekStart { resetSeedDiary(from: weekStart) }
            }
            // #229: `UITEST_SEED_DAYS_AGO` parallel zu den Minuten (fehlt = 0 = heute); je Tag eigene Folge.
            let daysAgo = (env["UITEST_SEED_DAYS_AGO"] ?? "").split(separator: ",").map { Int($0.trimmingCharacters(in: .whitespaces)) ?? 0 }
            var ends = [Int: Date]()
            for (i, m) in minutes.enumerated() {
                let d = i < daysAgo.count ? max(0, daysAgo[i]) : 0
                let end = ends[d] ?? seedEnd(daysAgo: d)
                let start = end.addingTimeInterval(-Double(m) * 60)
                let workout = env["UITEST_SEED_KIND"] == "workout"
                if workout { try await hk.logWorkout(start: start, end: end) }
                else { try await hk.logMindfulness(start: start, end: end) }
                _ = await MainActor.run {
                    SessionDiary(now: { AppClock.now }).record(kind: workout ? .workout : .meditation, programId: nil, startedAt: start,
                                                               durationSeconds: m * 60, completed: true)
                }
                ends[d] = start.addingTimeInterval(-60)
            }
        } catch {
            print("[uitest-seed-session] \(error)")
            return
        }
        await MainActor.run { NotificationCenter.default.post(name: .claudeStoreDidChange, object: nil) }
    }

    /// DEBUG-only (#337): entfernt Tagebuch-Eintraege im Zeitraum des Health-Resets.
    @MainActor
    private static func resetSeedDiary(from start: Date) {
        let end = AppClock.now.addingTimeInterval(86_400)
        let kept = SessionDiary().entries().filter { $0.startedAt < start || $0.startedAt >= end }
        UserDefaults.standard.set(try? JSONEncoder().encode(kept), forKey: SessionDiary.key)
        NotificationCenter.default.post(name: SessionDiary.didChange, object: nil)
    }

    /// DEBUG-only (#229): Ende der ersten Einheit eines Tages: heute eine Minute vor jetzt, sonst 12:00 Uhr Ortszeit.
    private static func seedEnd(daysAgo d: Int) -> Date {
        let cal = Calendar.current, now = AppClock.now
        guard d > 0, let day = cal.date(byAdding: .day, value: -d, to: cal.startOfDay(for: now)),
              let noon = cal.date(bySettingHour: 12, minute: 0, second: 0, of: day) else { return now.addingTimeInterval(-60) }
        return noon
    }

    /// DEBUG-only (#61 Runde 61-2): `uitest-reminder-tap` simuliert den Mitteilungstipp mit `UITEST_REMINDER_TARGET`
    /// (JSON wie `userInfo["target"]`); `UITEST_REMINDER_DELAY` Sekunden spaeter, Standard 0 = vor der Oberflaeche.
    private static func uitestReminderTap() -> (target: ReminderTarget?, delay: Double)? {
        guard CommandLine.arguments.contains("uitest-reminder-tap") else { return nil }
        let env = ProcessInfo.processInfo.environment
        let object = env["UITEST_REMINDER_TARGET"].flatMap { try? JSONSerialization.jsonObject(with: Data($0.utf8)) }
        return (object.flatMap { ReminderTarget(userInfo: ["target": $0]) },
                env["UITEST_REMINDER_DELAY"].flatMap(Double.init) ?? 0)
    }

    @MainActor
    private static func applyUITestReminderTapDelayed() async {
        guard let t = uitestReminderTap(), t.delay > 0 else { return }
        try? await Task.sleep(for: .seconds(t.delay))
        ReminderRouter.shared.pending = t.target
    }
    #endif

    /// Runs the Generic Tracker System migration on app launch
    @MainActor
    private func runTrackerMigration() async {
        let context = modelContainer.mainContext
        do {
            try TrackerMigration.shared.createDefaultTrackersIfNeeded(context: context)
            try TrackerMigration.shared.syncLevelsWithDefaults(context: context)
        } catch {
            print("[TrackerMigration] Failed: \(error)")
        }
    }
}

// MARK: - Live Activity cleanup
// Live Activity cleanup removed

// MARK: - AppDelegate for Notification Handling

@MainActor
class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        // Set notification delegate
        UNUserNotificationCenter.current().delegate = self

        // Register notification categories for NoAlc direct logging
        registerNotificationCategories()

        return true
    }

    /// Register notification actions for NoAlc reminders
    private func registerNotificationCategories() {
        // NoAlc actions: Steady, Easy, Wild
        let steadyAction = UNNotificationAction(
            identifier: "NOALC_STEADY",
            title: "💧 Steady",
            options: []
        )

        let easyAction = UNNotificationAction(
            identifier: "NOALC_EASY",
            title: "✨ Easy",
            options: []
        )

        let wildAction = UNNotificationAction(
            identifier: "NOALC_WILD",
            title: "💥 Wild",
            options: []
        )

        let noAlcCategory = UNNotificationCategory(
            identifier: "NOALC_LOG_CATEGORY",
            actions: [steadyAction, easyAction, wildAction],
            intentIdentifiers: [],
            options: []
        )

        UNUserNotificationCenter.current().setNotificationCategories([noAlcCategory])
    }

    // MARK: - UNUserNotificationCenterDelegate

    /// Called when user taps notification action button
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        // #61 Runde 61-2: Ziel des Standard-Tipps hier lesen (userInfo ist nicht Sendable)
        let target = ReminderRouting.shouldRoute(actionIdentifier: response.actionIdentifier)
            ? ReminderTarget(userInfo: response.notification.request.content.userInfo) : nil
        // Handle NoAlc direct logging via TrackerManager (unified logging)
        Task { @MainActor in
            let userInfo = response.notification.request.content.userInfo

            // Check if notification includes specific trackerID (Generic Tracker SmartReminder)
            if let trackerIDString = userInfo["trackerID"] as? String,
               let trackerID = UUID(uuidString: trackerIDString) {
                // Log to specific tracker (includes HealthKit via TrackerManager.logEntry)
                await logTrackerFromNotification(trackerID: trackerID, actionIdentifier: response.actionIdentifier)
            } else if let levelId = TrackerManager.levelIdForNotificationAction(response.actionIdentifier) {
                // Fallback: Legacy NoAlc notification without trackerID
                // Find NoAlc tracker by HealthKit type
                await logNoAlc(levelId: levelId)
            }
            if let target { ReminderRouter.shared.pending = target }

            completionHandler()
        }
    }

    /// Log to Generic Tracker (SwiftData) from notification action
    @MainActor
    private func logTrackerFromNotification(trackerID: UUID, actionIdentifier: String) async {
        // Map notification action → level ID (centralized in TrackerManager)
        guard let levelId = TrackerManager.levelIdForNotificationAction(actionIdentifier) else { return }

        guard let container = Meditationstimer_iOSApp.sharedModelContainer else { return }
        let context = container.mainContext

        let descriptor = FetchDescriptor<Tracker>(predicate: #Predicate { $0.id == trackerID })
        guard let tracker = try? context.fetch(descriptor).first else { return }

        let _ = TrackerManager.shared.logEntry(for: tracker, value: levelId, in: context)
        try? context.save()

        print("✅ Dual-logged Generic Tracker: level \(levelId) for tracker \(tracker.name)")
    }

    /// Log NoAlc consumption from notification action via TrackerManager
    @MainActor
    private func logNoAlc(levelId: Int) async {
        guard let container = Meditationstimer_iOSApp.sharedModelContainer else {
            print("❌ Failed to log NoAlc: No ModelContainer available")
            return
        }

        let context = container.mainContext

        // Find NoAlc tracker by healthKitType
        let descriptor = FetchDescriptor<Tracker>(predicate: #Predicate {
            $0.healthKitType == "HKQuantityTypeIdentifierNumberOfAlcoholicBeverages"
        })

        guard let noAlcTracker = try? context.fetch(descriptor).first else {
            print("❌ Failed to log NoAlc: No NoAlc tracker found")
            return
        }

        // Log entry via TrackerManager (handles HealthKit + SwiftData)
        let _ = TrackerManager.shared.logEntry(for: noAlcTracker, value: levelId, in: context)
        try? context.save()

        let levelLabel = TrackerLevel.noAlcLevels.first { $0.id == levelId }?.localizedLabel ?? "Unknown"
        print("✅ Logged NoAlc: \(levelLabel) via TrackerManager")
    }

    /// Called when notification arrives while app is in foreground
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        // Show notification even when app is in foreground
        completionHandler([.banner, .sound])
    }
}
