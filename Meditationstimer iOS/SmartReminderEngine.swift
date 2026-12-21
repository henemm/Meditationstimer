import Foundation
import SwiftUI
import UserNotifications
import os
import SwiftData
#if os(iOS)
import UIKit
#endif

/// Represents a temporarily cancelled notification (until next natural trigger)
struct CancelledNotification: Codable, Equatable {
    let reminderID: UUID
    let weekday: Weekday
    let cancelledUntil: Date  // Next natural trigger time - auto-expires after this
}

/// #229 Runde 5: schmale Schnittstelle zum Mitteilungs-Center (Tests speisen ein Fake ein, die App nutzt das echte).
protocol ReminderNotificationCenter: AnyObject {
    func pendingIdentifiers(_ completion: @escaping ([String]) -> Void)
    func removePending(identifiers: [String])
    func add(_ request: UNNotificationRequest, completion: @escaping (Error?) -> Void)
}

extension UNUserNotificationCenter: ReminderNotificationCenter {
    func pendingIdentifiers(_ completion: @escaping ([String]) -> Void) {
        getPendingNotificationRequests { completion($0.map(\.identifier)) }
    }

    func removePending(identifiers: [String]) {
        removePendingNotificationRequests(withIdentifiers: identifiers)
    }

    func add(_ request: UNNotificationRequest, completion: @escaping (Error?) -> Void) {
        add(request, withCompletionHandler: completion)
    }
}

/// Engine für Smart Reminders: Lädt/Speichert Reminders, triggert Notifications, und cancelled sie basierend auf Aktivität.
public final class SmartReminderEngine {
    public static let shared = SmartReminderEngine()

    private let logger = Logger(subsystem: "com.henemm.Meditationstimer", category: "SmartReminderEngine")

    @AppStorage("smartRemindersPaused") var isPaused: Bool = false
    private var reminders: [SmartReminder] = []
    private var cancelled: [CancelledNotification] = []

    // #238: Uhr, Ablage, Auslöser-Zentrale und Planungsstand injizierbar (Tests); `shared` nutzt die Standardwerte.
    private let nowProvider: () -> Date
    private let defaults: UserDefaults
    private let contextProvider: (() -> ReminderPlanContext)?
    /// Zuletzt geplante Anfragen (synchron in `scheduleNotifications()` gesetzt) und Zahl der Planungsläufe.
    private(set) var lastPlannedRequests: [PlannedReminderRequest] = []
    /// #243: tatsaechlich angemeldete Anfragen (Woche 1 plus Leiter aus `expandedRequests`), synchron gesetzt.
    private(set) var lastScheduledRequests: [PlannedReminderRequest] = []
    private(set) var planRunCount = 0
    /// #229 Runde 5: Center fuer das Anwenden; Anwenden serialisiert auf dem Hauptthread (nur dort gelesen und gesetzt).
    private let reminderCenter: ReminderNotificationCenter
    /// Neuester Plan (Anfragen und Erinnerungen dazu); ein vorgemerkter Folgelauf nimmt ihn.
    private var latestPlan: (requests: [PlannedReminderRequest], reminders: [SmartReminder])?
    private var applyRunning = false
    private var applyFollowUp = false
    /// F008: Der laufende Lauf ist der eine Wiederholversuch nach einem Wachhund-Ende (danach keiner mehr).
    private var applyIsRetry = false
    /// F005/F007: Zeitgrenze der Bestandsabfrage; die Schreibphase hat eine eigene Grenze von 6 x applyTimeout.
    private let applyTimeout: TimeInterval
    /// Laufnummer (Hauptthread) und der Lauf, dessen Center-Rueckmeldungen noch gelten, samt Schreibphase (unter `activeLock`,
    /// nur kurz zum Lesen/Setzen, nie ueber Center-Aufrufe gehalten, F006).
    private var applyGeneration = 0
    private let activeLock = NSLock()
    private var activeGeneration: Int?
    private var activeWriting = false

    init(nowProvider: @escaping () -> Date = Date.init, defaults: UserDefaults = .standard,
         notificationCenter: NotificationCenter = .default, contextProvider: (() -> ReminderPlanContext)? = nil,
         reminderCenter: ReminderNotificationCenter = UNUserNotificationCenter.current(), applyTimeout: TimeInterval = 10) {
        self.nowProvider = nowProvider
        self.defaults = defaults
        self.contextProvider = contextProvider
        self.reminderCenter = reminderCenter
        self.applyTimeout = applyTimeout
        logger.info("🚀 SmartReminderEngine initializing...")
        #if DEBUG
        seedOwnRemindersForUITests()
        #endif
        loadReminders()
        loadCancelled()
        // #61: Lieferungen von Claude (ClaudeStore) neu laden; synchron im Thread des Senders (queue: nil)
        // #178: auch nach jeder Sitzung im Tagebuch neu planen (erledigt je Inhalt)
        // #238: auch bei Vordergrund, Zeitänderung und Tageswechsel
        var names: [Notification.Name] = [.claudeStoreDidChange, SessionDiary.didChange, .NSCalendarDayChanged]
        #if os(iOS)
        names += [UIApplication.didBecomeActiveNotification, UIApplication.significantTimeChangeNotification]
        #endif
        for name in names {
            notificationCenter.addObserver(forName: name, object: nil, queue: nil) { [weak self] _ in
                self?.loadReminders()
                #if os(iOS)
                self?.scheduleNotifications()
                #endif
            }
        }
        observeSaves(notificationCenter)
        logger.info("📊 State after load: \(self.reminders.count) reminders, \(self.cancelled.count) cancelled, isPaused: \(self.isPaused)")
        #if os(iOS)
        // Initial scheduling beim App-Start
        scheduleNotifications()
        #endif
        logger.info("✅ SmartReminderEngine initialization complete")
    }

    /// #342: Nach jedem Speichern der Gewohnheiten neu planen, solange eine Erinnerung auf einen Stufenplan zeigt (Tag erledigt).
    /// Die Meldung kommt im Thread des Speicherns: auf den Hauptthread wechseln, dort liest die Planung mit eigenem Kontext.
    private func observeSaves(_ center: NotificationCenter) {
        #if os(iOS)
        let live = contextProvider == nil
        center.addObserver(forName: ModelContext.didSave, object: nil, queue: nil) { [weak self] note in
            // Mit eingespeistem Planungsstand (Tests) gibt es keinen eigenen Container zum Vergleichen.
            if live, (note.object as? ModelContext)?.container !== Meditationstimer_iOSApp.sharedModelContainer { return }
            let replan = { [weak self] in
                guard let self, self.reminders.contains(where: { $0.target?.isChallenge == true }) else { return }
                self.scheduleNotifications()
            }
            if Thread.isMainThread { replan() } else { DispatchQueue.main.async(execute: replan) }
        }
        #endif
    }

    // MARK: - Persistence

    /// Lädt Reminders aus AppStorage.
    func loadReminders() {
        guard let data = defaults.data(forKey: "smartReminders"), !data.isEmpty else {
            reminders = []
            return
        }
        do {
            let decoded = try JSONDecoder().decode([SmartReminder].self, from: data)
            reminders = decoded
            logger.info("Loaded \(self.reminders.count) smart reminders")
        } catch {
            logger.error("Failed to load reminders: \(error.localizedDescription)")
            reminders = []
        }
    }

    #if DEBUG
    /// #246 (nur UI-Tests): Altbestand eigener Erinnerungen. `uitest-seed-own-reminders` mit `UITEST_OWN_REMINDERS=<n>`
    /// entfernt eigene Test-Erinnerungen mit Index >= n und legt fehlende 0..<n an (taeglich, Achtsamkeit, ohne Ziel,
    /// 08:00 + i Minuten, feste Kennung je i). Idempotent ueber Neustarts.
    private func seedOwnRemindersForUITests() {
        let info = ProcessInfo.processInfo
        guard info.arguments.contains("uitest-seed-own-reminders"),
              let n = Int(info.environment["UITEST_OWN_REMINDERS"] ?? "") else { return }
        func seedId(_ i: Int) -> UUID { UUID(uuidString: String(format: "00000246-0000-4000-8000-%012d", i))! }
        let data = defaults.data(forKey: "smartReminders") ?? Data()
        var list = (try? JSONDecoder().decode([SmartReminder].self, from: data)) ?? []
        let wanted = Set((0..<max(0, n)).map(seedId))
        list.removeAll { $0.id.uuidString.hasPrefix("00000246-0000-4000-8000-") && !wanted.contains($0.id) }
        for i in 0..<max(0, n) where !list.contains(where: { $0.id == seedId(i) }) {
            let time = Calendar.current.date(bySettingHour: 8, minute: i % 60, second: 0, of: Date()) ?? Date()
            list.append(SmartReminder(id: seedId(i), title: "Eigene \(i)", message: "Eigene Erinnerung.", hoursInactive: 12,
                                      triggerTime: time, isEnabled: true, selectedDays: Set(Weekday.allCases),
                                      activityType: .mindfulness))
        }
        if let encoded = try? JSONEncoder().encode(list) { defaults.set(encoded, forKey: "smartReminders") }
    }
    #endif

    /// Speichert Reminders in AppStorage.
    func saveReminders() {
        do {
            let encoded = try JSONEncoder().encode(reminders)
            defaults.set(encoded, forKey: "smartReminders")
            logger.info("Saved \(self.reminders.count) smart reminders")
        } catch {
            logger.error("Failed to save reminders: \(error.localizedDescription)")
        }
    }

    /// Lädt cancelled notifications aus AppStorage.
    private func loadCancelled() {
        guard let cancelledData = defaults.data(forKey: "cancelledNotifications"), !cancelledData.isEmpty else {
            cancelled = []
            return
        }
        do {
            let decoded = try JSONDecoder().decode([CancelledNotification].self, from: cancelledData)
            cancelled = decoded
            logger.info("Loaded \(self.cancelled.count) cancelled notifications")
        } catch {
            logger.error("Failed to load cancelled notifications: \(error.localizedDescription)")
            cancelled = []
        }
    }

    /// Speichert cancelled notifications in AppStorage.
    private func saveCancelled() {
        do {
            let encoded = try JSONEncoder().encode(cancelled)
            defaults.set(encoded, forKey: "cancelledNotifications")
            logger.info("Saved \(self.cancelled.count) cancelled notifications")
        } catch {
            logger.error("Failed to save cancelled notifications: \(error.localizedDescription)")
        }
    }

    // MARK: - Public API

    /// Gibt alle Reminders zurück.
    public func getReminders() -> [SmartReminder] {
        return reminders
    }

    /// Fügt einen neuen Reminder hinzu.
    public func addReminder(_ reminder: SmartReminder) {
        reminders.append(reminder)
        saveReminders()
        #if os(iOS)
        scheduleNotifications()
        #endif
    }

    /// Entfernt einen Reminder.
    public func removeReminder(withId id: UUID) {
        reminders.removeAll { $0.id == id }
        saveReminders()
        #if os(iOS)
        scheduleNotifications()
        #endif
    }

    /// Aktualisiert einen Reminder.
    public func updateReminder(_ updated: SmartReminder, now: Date = Date()) {
        if let index = reminders.firstIndex(where: { $0.id == updated.id }) {
            reminders[index] = Self.merging(updated, onto: reminders[index], now: now)
            saveReminders()
            #if os(iOS)
            scheduleNotifications()
            #endif
        }
    }

    /// R12: Bearbeiten erhaelt Herkunft, Ziel kommt aus der Auswahl (auch nil, 61-3); `modifiedAt` nur bei inhaltlicher Aenderung einer Claude-Erinnerung.
    /// #342: Wechselt eine Claude-Erinnerung auf Meditation, bekommt sie das Ziel `.meditation`, sonst gaelte sie als ungekoppelt.
    private static func merging(_ updated: SmartReminder, onto old: SmartReminder, now: Date) -> SmartReminder {
        var r = updated
        r.claude = updated.claude ?? old.claude
        r.target = updated.target
        r.modifiedAt = old.modifiedAt
        if r.isUncoupled && (old.activityType != .mindfulness || old.trackerID != nil) { r.target = .meditation }
        let cal = Calendar.current
        let changed = r.title != old.title || r.message != old.message || r.hoursInactive != old.hoursInactive
            || r.selectedDays != old.selectedDays || r.activityType != old.activityType || r.target != old.target
            || cal.component(.hour, from: r.triggerTime) != cal.component(.hour, from: old.triggerTime)
            || cal.component(.minute, from: r.triggerTime) != cal.component(.minute, from: old.triggerTime)
        if old.claude != nil && changed { r.modifiedAt = now }
        return r
    }

    /// R13: Claude-Erinnerungen nur bei eingeschaltetem Hauptschalter; abgeschaltete nie.
    static func remindersToSchedule(_ reminders: [SmartReminder], smartRemindersEnabled: Bool) -> [SmartReminder] {
        reminders.filter { $0.isEnabled && ($0.claude == nil || smartRemindersEnabled) }
    }

    /// R9: Daten der Mitteilung; `target` fehlt, wenn die Erinnerung keins hat.
    static func notificationUserInfo(for reminder: SmartReminder) -> [String: Any] {
        var info: [String: Any] = [:]
        if let trackerID = reminder.trackerID { info["trackerID"] = trackerID.uuidString }
        if let target = reminder.target { info["target"] = target.userInfo }
        return info
    }

    // MARK: - Reverse Smart Reminders Logic

    /// Cancels matching reminders for a Generic Tracker (Reverse Smart Reminders approach).
    /// Called from TrackerManager after logging an entry.
    ///
    /// - Parameters:
    ///   - trackerID: UUID of the tracker that was logged
    ///   - completedAt: Date when the log was created
    public func cancelMatchingTrackerReminders(for trackerID: UUID, completedAt: Date) {
        let now = nowProvider()
        let lookAheadEnd = now.addingTimeInterval(24 * 3600)  // 24h window
        let calendar = Calendar.current

        logger.info("🔍 cancelMatchingTrackerReminders called for tracker: \(trackerID)")

        // Find reminders linked to this tracker
        let matchingReminders = reminders.filter { $0.isEnabled && $0.trackerID == trackerID }
        logger.info("  → Enabled tracker reminders: \(matchingReminders.count)")

        var cancelledCount = 0

        for reminder in matchingReminders {
            logger.info("  🔎 Processing tracker reminder '\(reminder.title)'")

            for weekday in reminder.selectedDays {
                if isCancelled(reminder.id, weekday) {
                    continue
                }

                guard let nextTrigger = calculateNextTrigger(reminder: reminder, weekday: weekday, after: now, calendar: calendar) else {
                    continue
                }

                if nextTrigger > lookAheadEnd {
                    continue
                }

                let lookBackStart = nextTrigger.addingTimeInterval(-Double(reminder.lookbackHours) * 3600)
                let lookBackEnd = nextTrigger

                if completedAt >= lookBackStart && completedAt <= lookBackEnd {
                    let cancelledNotification = CancelledNotification(
                        reminderID: reminder.id,
                        weekday: weekday,
                        cancelledUntil: nextTrigger
                    )

                    if !cancelled.contains(cancelledNotification) {
                        cancelled.append(cancelledNotification)
                        logger.info("    ✅ CANCELLED tracker reminder '\(reminder.title)' for \(weekday.displayName)")
                        cancelledCount += 1
                    }
                }
            }
        }

        if cancelledCount > 0 {
            saveCancelled()
            logger.info("🎯 Cancelled \(cancelledCount) tracker reminder(s)")
            #if os(iOS)
            scheduleNotifications()   // #238: Folgewoche statt Lücke (Einmal-Anfrage)
            #endif
        }
    }

    /// Cancels matching reminders based on completed activity (Reverse Smart Reminders approach).
    /// Called from HealthKitManager after logging activity.
    ///
    /// - Parameters:
    ///   - activityType: Type of activity that was completed (mindfulness, workout, noalc)
    ///   - completedAt: Date when activity was completed
    public func cancelMatchingReminders(for activityType: ActivityType, completedAt: Date) {
        let now = nowProvider()
        let lookAheadEnd = now.addingTimeInterval(24 * 3600)  // 24h window
        let calendar = Calendar.current

        logger.info("🔍 cancelMatchingReminders called:")
        logger.info("  → activityType: \(activityType.rawValue)")
        logger.info("  → completedAt: \(completedAt)")
        logger.info("  → now: \(now)")
        logger.info("  → lookAheadEnd: \(lookAheadEnd)")

        // #178: Erinnerungen an einen bestimmten Inhalt entfallen nur ueber diesen Inhalt (plannedRequests), nicht nach Art
        // #342: Claude-Erinnerungen ohne Ziel haben keine Bedingung und entfallen nicht nach Art
        let matchingReminders = reminders.filter { $0.isEnabled && $0.activityType == activityType && Self.targetItemId($0) == nil && !$0.isUncoupled }
        logger.info("  → Enabled reminders for type '\(activityType.rawValue)': \(matchingReminders.count)")

        var cancelledCount = 0

        for reminder in matchingReminders {
            logger.info("  🔎 Processing reminder '\(reminder.title)' (lookback: \(reminder.lookbackHours)h, days: \(reminder.selectedDays.map { $0.displayName }.joined(separator: ", ")))")

            for weekday in reminder.selectedDays {
                // Calculate next trigger for this reminder+weekday
                guard let nextTrigger = calculateNextTrigger(reminder: reminder, weekday: weekday, after: now, calendar: calendar) else {
                    logger.info("    ❌ Could not calculate next trigger for \(weekday.displayName)")
                    continue
                }

                logger.info("    → \(weekday.displayName): next trigger = \(nextTrigger)")

                // Outside 24h look-ahead window?
                if nextTrigger > lookAheadEnd {
                    logger.info("    ⏭️ Outside 24h window, skipping")
                    continue
                }

                // Calculate look-back window for that trigger
                let lookBackStart = nextTrigger.addingTimeInterval(-Double(reminder.lookbackHours) * 3600)
                let lookBackEnd = nextTrigger

                logger.info("    → Look-back window: \(lookBackStart) to \(lookBackEnd)")
                logger.info("    → completedAt in window? \(completedAt >= lookBackStart && completedAt <= lookBackEnd)")

                // Does completedAt fall into look-back window?
                if completedAt >= lookBackStart && completedAt <= lookBackEnd {
                    // YES → Cancel this notification
                    let cancelledNotification = CancelledNotification(
                        reminderID: reminder.id,
                        weekday: weekday,
                        cancelledUntil: nextTrigger
                    )

                    // Only add if not already cancelled
                    if !cancelled.contains(cancelledNotification) {
                        cancelled.append(cancelledNotification)

                        // #238: nicht mehr direkt entfernen; die Neuplanung macht daraus die Folgewoche
                        logger.info("    ✅ CANCELLED reminder '\(reminder.title)' for \(weekday.displayName)")

                        cancelledCount += 1
                    } else {
                        logger.info("    ℹ️ Already cancelled")
                    }
                } else {
                    logger.info("    ⏭️ completedAt not in look-back window, skipping")
                }
            }
        }

        if cancelledCount > 0 {
            logger.info("💾 Saving \(cancelledCount) new cancellation(s), total cancelled: \(self.cancelled.count)")
            saveCancelled()
            logger.info("🎯 Cancelled \(cancelledCount) reminder(s) based on activity completion")
            #if os(iOS)
            scheduleNotifications()   // #238: Folgewoche statt Lücke (Einmal-Anfrage)
            #endif
        } else {
            logger.info("ℹ️ No matching reminders found to cancel")
        }
    }

    /// Calculates the next trigger date for a reminder on a specific weekday.
    private func calculateNextTrigger(reminder: SmartReminder, weekday: Weekday, after date: Date, calendar: Calendar) -> Date? {
        let hour = calendar.component(.hour, from: reminder.triggerTime)
        let minute = calendar.component(.minute, from: reminder.triggerTime)

        // Find next occurrence of this weekday at the specified time
        var components = DateComponents()
        components.weekday = weekday.calendarWeekday
        components.hour = hour
        components.minute = minute

        // nextDate(after:matching:matchingPolicy:) finds the next date matching these components
        return calendar.nextDate(after: date, matching: components, matchingPolicy: .nextTime)
    }

    /// Checks if a reminder+weekday combination is currently cancelled.
    private func isCancelled(_ reminderID: UUID, _ weekday: Weekday) -> Bool {
        return cancelled.contains { $0.reminderID == reminderID && $0.weekday == weekday }
    }

    /// Removes expired cancellations (where cancelledUntil < now).
    private func cleanupExpiredCancellations() {
        let now = nowProvider()
        let beforeCount = cancelled.count
        cancelled = cancelled.filter { $0.cancelledUntil > now }

        if beforeCount != cancelled.count {
            saveCancelled()
            logger.info("🧹 Cleaned up \(beforeCount - self.cancelled.count) expired cancellation(s)")
        }
    }

    // MARK: - Notification Scheduling (KOMPLETT NEU - basierend auf funktionierendem Debug-Code)

    #if os(iOS)
    /// Schedules UNCalendarNotificationTrigger for each enabled reminder.
    /// Respects cancelled list (Reverse Smart Reminders).
    func scheduleNotifications() {
        logger.info("📅 Scheduling smart reminders...")
        logger.info("📊 Total reminders: \(self.reminders.count), Enabled: \(self.reminders.filter { $0.isEnabled }.count), Disabled: \(self.reminders.filter { !$0.isEnabled }.count)")

        if isPaused {
            logger.warning("⏸️ WARNING: Smart reminders are PAUSED globally (isPaused = true)")
        }

        planRunCount += 1
        // 1. Clean up expired cancellations
        cleanupExpiredCancellations()

        // 2. #178/#238: Planung synchron (Ziel geloescht: keine; heute erledigt/storniert vor der Ausloesung: Folgewoche)
        let now = nowProvider()
        var context = contextProvider?() ?? Self.liveContext(defaults: defaults, now: now)
        context.cancelled = cancelled
        lastPlannedRequests = Self.plannedRequests(reminders, context: context, now: now, calendar: .current)
        // #243: Einmal-Anfragen werden zur Leiter der Folgewochen (Budget 60)
        // #246: Kappung auf 60 (Systemgrenze 64); `lastPlannedRequests` bleibt ungekappt
        let requests = Self.cappedRequests(Self.expandedRequests(lastPlannedRequests, now: now, calendar: .current),
                                           now: now, calendar: .current)
        lastScheduledRequests = requests
        logger.info("🔄 Scheduling \(requests.count) planned request(s)...")
        // 3. #229 Runde 5: Anwenden serialisiert (nie zwei Laeufe zugleich am Center)
        enqueueApply((requests, reminders))
    }

    /// Merkt den neuesten Plan (Hauptthread). Laeuft schon ein Anwenden, wird genau ein Folgelauf vorgemerkt.
    private func enqueueApply(_ plan: (requests: [PlannedReminderRequest], reminders: [SmartReminder])) {
        guard Thread.isMainThread else {
            DispatchQueue.main.async { self.enqueueApply(plan) }
            return
        }
        latestPlan = plan
        if applyRunning { applyFollowUp = true } else { applyPlan() }
    }

    /// Wendet `latestPlan` an: Idempotent nur nicht mehr geplante Kennungen entfernen, der Rest wird per `add` (gleiche
    /// Kennung) ersetzt. Der Lauf endet, wenn alle `add`-Rueckmeldungen da sind (auch bei Fehler) oder per Wachhund
    /// (`applyWatchdog`); danach verfallen seine spaeten Rueckmeldungen.
    private func applyPlan(retry: Bool = false) {
        guard let plan = latestPlan else { return }
        applyGeneration += 1
        let generation = applyGeneration
        applyRunning = true
        applyFollowUp = false
        applyIsRetry = retry
        activeLock.lock(); activeGeneration = generation; activeWriting = false; activeLock.unlock()
        DispatchQueue.main.asyncAfter(deadline: .now() + applyTimeout) { [weak self] in
            self?.applyWatchdog(generation)
        }
        reminderCenter.pendingIdentifiers { pending in
            self.write(plan, pending: pending, generation: generation)
        }
    }

    /// F005/F007 (Hauptthread): Haengt noch die Bestandsabfrage, endet der Lauf. Schreibt er schon, endet er mit den
    /// add-Rueckmeldungen oder spaetestens nach 6 x applyTimeout; haengt ein add des Centers dauerhaft, kann sich ein Folgelauf
    /// danach mit dessen spaeten Rueckmeldungen ueberschneiden, diesen Restfall bei defektem Center nehmen wir bewusst hin.
    private func applyWatchdog(_ generation: Int) {
        activeLock.lock()
        let current = activeGeneration == generation
        let writing = activeWriting
        if current && !writing { activeGeneration = nil }
        activeLock.unlock()
        guard current else { return }
        guard writing else { return finishApply(generation, timedOut: true) }
        DispatchQueue.main.asyncAfter(deadline: .now() + applyTimeout * 5) { [weak self] in
            self?.finishApply(generation, timedOut: true)
        }
    }

    /// Center-Aufrufe im Thread der Rueckmeldung (nicht auf main); nur, solange der Lauf noch gilt. Der Lauf wird unter
    /// Lock als schreibend markiert, die Center-Aufrufe selbst laufen ohne Lock (F006).
    private func write(_ plan: (requests: [PlannedReminderRequest], reminders: [SmartReminder]), pending: [String],
                       generation: Int) {
        activeLock.lock()
        let current = activeGeneration == generation
        if current { activeWriting = true }
        activeLock.unlock()
        guard current else { return }   // verspaetet: verwerfen
        let planned = plan.requests.map {
            Self.notificationIdentifier(reminderId: $0.reminderId, weekday: $0.weekday, week: $0.week)
        }
        let stale = Self.identifiersToRemove(pending: pending, planned: planned)
        if !stale.isEmpty { reminderCenter.removePending(identifiers: stale) }
        let group = DispatchGroup()
        for request in plan.requests {
            guard let reminder = plan.reminders.first(where: { $0.id == request.reminderId }) else { continue }
            group.enter()
            schedule(request, for: reminder) { group.leave() }
        }
        group.notify(queue: .main) { self.finishApply(generation) }
    }

    /// Ende eines Laufs (Hauptthread, nur der laufende): vorgemerkten Folgelauf mit dem dann neuesten Plan starten; ohne
    /// Folgelauf nach Wachhund-Ende genau ein Wiederholversuch desselben Plans (F008).
    private func finishApply(_ generation: Int, timedOut: Bool = false) {
        guard applyRunning, generation == applyGeneration else { return }
        activeLock.lock(); activeGeneration = nil; activeLock.unlock()
        if timedOut {
            logger.warning("⚠️ Smart reminder apply run timed out")
        } else {
            logger.info("✅ Smart reminder scheduling complete")
        }
        applyRunning = false
        if applyFollowUp {
            applyPlan()
        } else if timedOut && !applyIsRetry {
            applyPlan(retry: true)
        }
    }

    /// Eine Mitteilung je Erinnerung und Wochentag (Kennung `activity-reminder-<uuid>-<weekday>`): wiederholend, oder
    /// mit `oneShotDate` einmalig am selben Wochentag der Folgewoche (#238).
    private func schedule(_ planned: PlannedReminderRequest, for reminder: SmartReminder, done: @escaping () -> Void) {
        let content = UNMutableNotificationContent()
        content.title = planned.title
        content.body = planned.body
        content.sound = .default
        if reminder.activityType == .noalc { content.categoryIdentifier = "NOALC_LOG_CATEGORY" }
        content.userInfo = Self.notificationUserInfo(for: reminder)
        let when = planned.oneShotDate.map { Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: $0) }
            ?? DateComponents(hour: planned.hour, minute: planned.minute, weekday: planned.weekday.calendarWeekday)
        let identifier = Self.notificationIdentifier(reminderId: reminder.id, weekday: planned.weekday, week: planned.week)
        let request = UNNotificationRequest(identifier: identifier, content: content,
                                            trigger: UNCalendarNotificationTrigger(dateMatching: when,
                                                                                   repeats: planned.oneShotDate == nil))
        reminderCenter.add(request) { error in
            if let error { self.logger.error("❌ Failed to schedule '\(reminder.title)': \(error.localizedDescription)") }
            done()
        }
    }
    #endif
}

// MARK: - #178 Planung je Inhalt (rein, ohne Seiteneffekte)

/// Was fuer die Planung bekannt ist: Tagebuch, Karten-Eintraege (Karten-itemId -> Zeitpunkte), vorhandene Inhalte (nil = nicht pruefen).
struct ReminderPlanContext {
    var diary: [SessionDiaryEntry] = []
    var cardEntries: [String: [Date]] = [:]
    var knownItemIds: Set<String>? = nil
    var smartRemindersEnabled: Bool = true
    /// #238: Stornos des Alt-Pfads (`cancelMatching*`); `cancelledUntil > now` gilt wie erledigt.
    var cancelled: [CancelledNotification] = []
    /// #342: laufende Stufenplaene samt erledigten Tagen; fehlt ein Plan (unbekannt, beendet), gibt es keine Mitteilung.
    var challenges: [ReminderPlanChallenge] = []
}

/// #342: Ein Stufenplan fuer die Planung; `fulfilledDays` = Tagesbeginn der Tage mit Eintrag oder erreichtem Ziel.
struct ReminderPlanChallenge {
    let plan: ClaudeStoredChallenge
    let fulfilledDays: Set<Date>
}

/// Eine geplante Mitteilungsanfrage, je Erinnerung und Wochentag eine.
struct PlannedReminderRequest: Equatable {
    let reminderId: UUID
    let reminderItemId: String?
    let weekday: Weekday
    let hour: Int
    let minute: Int
    let title: String
    let body: String
    let target: [String: String]?
    let cancelledToday: Bool
    /// #238: nil = wiederholend; sonst Datum der Einmal-Anfrage (naechste Ausloesung + 7 Tage).
    var oneShotDate: Date? = nil
    /// #243: 1 = Anfrage aus `plannedRequests`, k >= 2 = Leiterstufe (Woche k derselben Einmal-Anfrage).
    var week: Int = 1
    /// #342: Einmal-Anfrage mit festem Ende (Plantag); `week` zaehlt dann je Wochentag, die Leiter verlaengert sie nicht.
    var fixedEnd: Bool = false
}

extension SmartReminderEngine {
    /// Kennung des Inhalts, auf den die Erinnerung zeigt (Preset, Programm, Karte, Stufenplan); nil bei Zielen ohne Kennung.
    static func targetItemId(_ reminder: SmartReminder) -> String? {
        switch reminder.target {
        case .breath(let id), .card(let id), .challenge(let id): return id
        case .workout(let id): return id
        default: return nil
        }
    }

    /// Je aktive Erinnerung und Wochentag eine Anfrage; Ziel geloescht -> keine; heute erledigt -> `cancelledToday`.
    /// #238: Liegt die naechste Ausloesung heute und ist der Tag erledigt, oder deckt ein Storno sie ab (Ausloesung bis
    /// `cancelledUntil`, auch morgen), ersetzt eine Einmal-Anfrage (`oneShotDate` = Ausloesung + 7 Tage) die wiederholende.
    static func plannedRequests(_ reminders: [SmartReminder], context: ReminderPlanContext,
                                now: Date, calendar: Calendar) -> [PlannedReminderRequest] {
        let today = calendar.component(.weekday, from: now)
        return remindersToSchedule(reminders, smartRemindersEnabled: context.smartRemindersEnabled).flatMap { r in
            if case .challenge(let id) = r.target { return challengeRequests(r, planId: id, context: context, now: now, calendar: calendar) }
            if let id = targetItemId(r), let known = context.knownItemIds, !known.contains(id) { return [PlannedReminderRequest]() }
            let done = isDoneToday(r, context: context, now: now, calendar: calendar)
            let stopped = Dictionary(context.cancelled.filter { $0.reminderID == r.id && $0.cancelledUntil > now }
                .map { ($0.weekday, $0.cancelledUntil) }, uniquingKeysWith: max)
            let time = calendar.dateComponents([.hour, .minute], from: r.triggerTime)
            let target = notificationUserInfo(for: r)["target"] as? [String: String]
            return Weekday.allCases.filter { r.selectedDays.contains($0) }.map { day in
                let occ = calendar.nextDate(after: now, matching: DateComponents(hour: time.hour ?? 0, minute: time.minute ?? 0,
                                                                                 weekday: day.calendarWeekday),
                                            matchingPolicy: .nextTime)
                let shot = occ.flatMap { o in (done && calendar.isDate(o, inSameDayAs: now)) || o <= (stopped[day] ?? .distantPast)
                    ? calendar.date(byAdding: .day, value: 7, to: o) : nil }
                return PlannedReminderRequest(reminderId: r.id, reminderItemId: r.claude?.itemId, weekday: day,
                                              hour: time.hour ?? 0, minute: time.minute ?? 0, title: r.title, body: r.message,
                                              target: target, cancelledToday: done && day.calendarWeekday == today,
                                              oneShotDate: shot)
            }
        }
    }

    /// #342: je bevorstehendem Plantag am gewaehlten Wochentag eine Einmal-Anfrage; erledigte Tage und Plaene ohne Rahmen: keine.
    private static func challengeRequests(_ r: SmartReminder, planId: String, context: ReminderPlanContext,
                                          now: Date, calendar: Calendar) -> [PlannedReminderRequest] {
        guard let entry = context.challenges.first(where: { $0.plan.claude.itemId == planId }),
              let progress = ChallengeProgress.compute(startDate: entry.plan.startDate, days: entry.plan.days, impulseCount: 0,
                                                       entryDays: [], today: now, calendar: calendar),
              !progress.isFinished else { return [] }
        let time = calendar.dateComponents([.hour, .minute], from: r.triggerTime)
        var weeks: [Weekday: Int] = [:]
        return (0..<progress.totalDays).compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: offset, to: progress.startDay),
                  let weekday = r.selectedDays.first(where: { $0.calendarWeekday == calendar.component(.weekday, from: day) }),
                  !entry.fulfilledDays.contains(calendar.startOfDay(for: day)),
                  let date = calendar.date(bySettingHour: time.hour ?? 0, minute: time.minute ?? 0, second: 0, of: day),
                  date > now else { return nil }
            weeks[weekday, default: 0] += 1
            return PlannedReminderRequest(reminderId: r.id, reminderItemId: r.claude?.itemId, weekday: weekday,
                                          hour: time.hour ?? 0, minute: time.minute ?? 0, title: r.title, body: r.message,
                                          target: r.target?.userInfo, cancelledToday: false, oneShotDate: date,
                                          week: weeks[weekday] ?? 1, fixedEnd: true)
        }
    }

    /// #342 (rein): erledigte Tage je Plan: Eintrag im versteckten Tracker des Plans oder Ziel erreicht (Minuten laut Tagebuch
    /// der App, Ziel-Gewohnheit gelungen), wie die Plan-Karte unter "Heute".
    static func planChallenges(_ plans: [ClaudeStoredChallenge], diary: [SessionDiaryEntry], trackers: [Tracker],
                               now: Date, calendar: Calendar) -> [ReminderPlanChallenge] {
        guard !plans.isEmpty else { return [] }
        let minutes = HabitSourceLoader.diarySeconds(diary, today: now, calendar: calendar).mapValues {
            ChallengeSource.DayMinutes(meditation: ChallengeSource.wholeMinutes(Double($0.meditation) / 60),
                                       workout: ChallengeSource.wholeMinutes(Double($0.workout) / 60))
        }
        return plans.map { plan in
            let entries = trackers.filter { $0.challengeItemId == plan.claude.itemId }.flatMap(\.logs)
                .map { calendar.startOfDay(for: $0.timestamp) }
            let reached = HabitSourceLoader.fulfilledDays(plan, minutes: minutes, trackers: trackers, today: now, calendar: calendar)
            return ReminderPlanChallenge(plan: plan, fulfilledDays: reached.union(entries))
        }
    }

    /// Kennung der Mitteilung, fuer wiederholende und Einmal-Anfrage gleich (#238); Leiterstufe k >= 2 mit `-w<k>` (#243).
    static func notificationIdentifier(reminderId: UUID, weekday: Weekday, week: Int = 1) -> String {
        "activity-reminder-\(reminderId.uuidString)-\(weekday.rawValue)" + (week >= 2 ? "-w\(week)" : "")
    }

    /// #243 (rein): Leiter der Einmal-Anfragen. R = wiederholende, n = Einmal-Anfragen; K = clamp((budget - R) / n, 1, maxWeeks).
    /// #342: Anfragen mit festem Ende zaehlen zu R (vom Budget ab) und werden nicht verlaengert.
    /// Ausgabe: `planned` unveraendert (Woche 1), dann Woche 2, 3, ... bis K, je in der Reihenfolge der Einmal-Anfragen.
    static func expandedRequests(_ planned: [PlannedReminderRequest], now: Date, calendar: Calendar,
                                 budget: Int = 60, maxWeeks: Int = 52) -> [PlannedReminderRequest] {
        let shots = planned.filter { $0.oneShotDate != nil && !$0.fixedEnd }
        guard !shots.isEmpty else { return planned }
        let repeating = planned.count - shots.count
        let k = max(1, min((budget - repeating) / shots.count, maxWeeks))
        guard k >= 2 else { return planned }
        let ladder = (2...k).flatMap { week in
            shots.compactMap { shot -> PlannedReminderRequest? in
                guard let base = shot.oneShotDate,
                      let date = calendar.date(byAdding: .weekOfYear, value: week - 1, to: base) else { return nil }
                var copy = shot
                copy.oneShotDate = date
                copy.week = week
                return copy
            }
        }
        return planned + ladder
    }

    /// #246 (rein): Kappung auf `budget`. Bis `budget` Eintraege unveraendert; sonst bleiben die ersten `budget` nach
    /// (naechste Ausloesung ab `now`, wiederholend vor einmalig, Eingabereihenfolge), Ausgabe in Eingabereihenfolge.
    static func cappedRequests(_ requests: [PlannedReminderRequest], now: Date, calendar: Calendar,
                               budget: Int = 60) -> [PlannedReminderRequest] {
        guard requests.count > budget else { return requests }
        func fire(_ r: PlannedReminderRequest) -> Date {
            if let d = r.oneShotDate { return d }
            let c = DateComponents(hour: r.hour, minute: r.minute, weekday: r.weekday.calendarWeekday)
            return calendar.nextDate(after: now, matching: c, matchingPolicy: .nextTime) ?? .distantFuture
        }
        let keys = requests.enumerated().map { (fire($0.element), $0.element.oneShotDate == nil ? 0 : 1, $0.offset) }
        let kept = Set(keys.sorted { ($0.0, $0.1, $0.2) < ($1.0, $1.1, $1.2) }.prefix(max(0, budget)).map(\.2))
        return requests.enumerated().filter { kept.contains($0.offset) }.map(\.element)
    }

    /// Idempotentes Neuplanen (#238): nur `activity-reminder-*`-Kennungen, die nicht neu geplant werden.
    static func identifiersToRemove(pending: [String], planned: [String]) -> [String] {
        let keep = Set(planned)
        return pending.filter { $0.hasPrefix("activity-reminder-") && !keep.contains($0) }
    }

    /// Preset/Programm: Sitzung mit derselben Kennung in [Ausloesezeit heute - lookbackHours, Ausloesezeit heute);
    /// Karte: Eintrag am Kalendertag von `now`; Ziele ohne Kennung: false (dort gilt der Typ-Abgleich).
    static func isDoneToday(_ reminder: SmartReminder, context: ReminderPlanContext, now: Date, calendar: Calendar) -> Bool {
        guard let id = targetItemId(reminder) else { return false }
        if case .card = reminder.target {
            return (context.cardEntries[id] ?? []).contains { calendar.isDate($0, inSameDayAs: now) }
        }
        let time = calendar.dateComponents([.hour, .minute], from: reminder.triggerTime)
        guard let trigger = calendar.date(bySettingHour: time.hour ?? 0, minute: time.minute ?? 0, second: 0, of: now)
        else { return false }
        let window = DateInterval(start: trigger.addingTimeInterval(-Double(reminder.lookbackHours) * 3600), end: trigger)
        return SessionDiary.contains(context.diary, programId: id, in: window)
    }

    /// Stand fuer die Planung aus Ablage (Tagebuch, Listen) und Gewohnheiten (Karten von Claude).
    static func liveContext(defaults: UserDefaults = .standard, now: Date = Date()) -> ReminderPlanContext {
        let ids = ReminderRouting.ids(sets: ClaudeStore.loadSets(from: defaults).list,
                                      presets: ClaudeStore.loadPresets(from: defaults).list)
        let cards = cardEntries()
        let diary = SessionDiary(defaults: defaults).entries()
        let plans = ClaudeStore.loadChallenges(from: defaults)
        let challenges = plans.isEmpty ? [] : withTrackers {
            planChallenges(plans, diary: diary, trackers: $0, now: now, calendar: .current)
        }
        return ReminderPlanContext(diary: diary, cardEntries: cards,
                                   knownItemIds: Set(ids.programIds + ids.breathIds + cards.keys),
                                   smartRemindersEnabled: defaults.bool(forKey: "smartRemindersEnabled"),
                                   challenges: challenges)
    }

    /// Alle Gewohnheiten aus einem eigenen Kontext (jeder Thread), der bis zum Ende von `read` lebt; nicht lesbar = leer.
    private static func withTrackers<T>(_ read: ([Tracker]) -> T) -> T {
        guard let container = Meditationstimer_iOSApp.sharedModelContainer else { return read([]) }
        let context = ModelContext(container)
        return withExtendedLifetime(context) { read((try? context.fetch(FetchDescriptor<Tracker>())) ?? []) }
    }

    /// Karten-Gewohnheiten von Claude: itemId -> Zeitpunkte ihrer Eintraege (eigener Kontext, jeder Thread).
    static func cardEntries() -> [String: [Date]] {
        guard let container = Meditationstimer_iOSApp.sharedModelContainer,
              let trackers = try? ModelContext(container).fetch(FetchDescriptor<Tracker>()) else { return [:] }
        var out: [String: [Date]] = [:]
        for t in trackers where t.isActive {
            if let origin = t.claudeOrigin, origin.card != nil { out[origin.itemId] = t.logs.map(\.timestamp) }
        }
        return out
    }
}
