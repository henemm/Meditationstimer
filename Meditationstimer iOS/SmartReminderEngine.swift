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

/// Engine für Smart Reminders: Lädt/Speichert Reminders, triggert Notifications, und cancelled sie basierend auf Aktivität.
public final class SmartReminderEngine {
    public static let shared = SmartReminderEngine()

    private let logger = Logger(subsystem: "com.henemm.Meditationstimer", category: "SmartReminderEngine")

    @AppStorage("smartRemindersPaused") var isPaused: Bool = false
    @AppStorage("cancelledNotifications") private var cancelledData: Data = Data()

    private var reminders: [SmartReminder] = []
    private var cancelled: [CancelledNotification] = []

    private init() {
        logger.info("🚀 SmartReminderEngine initializing...")
        loadReminders()
        loadCancelled()
        // #61: Lieferungen von Claude (ClaudeStore) neu laden; synchron im Thread des Senders (queue: nil)
        // #178: auch nach jeder Sitzung im Tagebuch neu planen (erledigt je Inhalt)
        for name in [Notification.Name.claudeStoreDidChange, SessionDiary.didChange] {
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: nil) { [weak self] _ in
                self?.loadReminders()
                #if os(iOS)
                self?.scheduleNotifications()
                #endif
            }
        }
        logger.info("📊 State after load: \(self.reminders.count) reminders, \(self.cancelled.count) cancelled, isPaused: \(self.isPaused)")
        #if os(iOS)
        // Initial scheduling beim App-Start
        scheduleNotifications()
        #endif
        logger.info("✅ SmartReminderEngine initialization complete")
    }

    // MARK: - Persistence

    /// Lädt Reminders aus AppStorage.
    func loadReminders() {
        guard let data = UserDefaults.standard.data(forKey: "smartReminders"), !data.isEmpty else {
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

    /// Speichert Reminders in AppStorage.
    func saveReminders() {
        do {
            let encoded = try JSONEncoder().encode(reminders)
            UserDefaults.standard.set(encoded, forKey: "smartReminders")
            logger.info("Saved \(self.reminders.count) smart reminders")
        } catch {
            logger.error("Failed to save reminders: \(error.localizedDescription)")
        }
    }

    /// Lädt cancelled notifications aus AppStorage.
    private func loadCancelled() {
        guard !cancelledData.isEmpty else {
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
            cancelledData = encoded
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
    private static func merging(_ updated: SmartReminder, onto old: SmartReminder, now: Date) -> SmartReminder {
        var r = updated
        r.claude = updated.claude ?? old.claude
        r.target = updated.target
        r.modifiedAt = old.modifiedAt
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
        let now = Date()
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

                        #if os(iOS)
                        let identifier = "activity-reminder-\(reminder.id.uuidString)-\(weekday.rawValue)"
                        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [identifier])
                        logger.info("    ✅ CANCELLED tracker reminder '\(reminder.title)' for \(weekday.displayName)")
                        #endif

                        cancelledCount += 1
                    }
                }
            }
        }

        if cancelledCount > 0 {
            saveCancelled()
            logger.info("🎯 Cancelled \(cancelledCount) tracker reminder(s)")
        }
    }

    /// Cancels matching reminders based on completed activity (Reverse Smart Reminders approach).
    /// Called from HealthKitManager after logging activity.
    ///
    /// - Parameters:
    ///   - activityType: Type of activity that was completed (mindfulness, workout, noalc)
    ///   - completedAt: Date when activity was completed
    public func cancelMatchingReminders(for activityType: ActivityType, completedAt: Date) {
        let now = Date()
        let lookAheadEnd = now.addingTimeInterval(24 * 3600)  // 24h window
        let calendar = Calendar.current

        logger.info("🔍 cancelMatchingReminders called:")
        logger.info("  → activityType: \(activityType.rawValue)")
        logger.info("  → completedAt: \(completedAt)")
        logger.info("  → now: \(now)")
        logger.info("  → lookAheadEnd: \(lookAheadEnd)")

        // #178: Erinnerungen an einen bestimmten Inhalt entfallen nur ueber diesen Inhalt (plannedRequests), nicht nach Art
        let matchingReminders = reminders.filter { $0.isEnabled && $0.activityType == activityType && Self.targetItemId($0) == nil }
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

                        // Bug 33 Fix: Remove the pending notification from iOS immediately
                        #if os(iOS)
                        let identifier = "activity-reminder-\(reminder.id.uuidString)-\(weekday.rawValue)"
                        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [identifier])
                        logger.info("    ✅ CANCELLED reminder '\(reminder.title)' for \(weekday.displayName) (notification removed)")
                        #else
                        logger.info("    ✅ CANCELLED reminder '\(reminder.title)' for \(weekday.displayName)")
                        #endif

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
        let now = Date()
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

        // 1. Clean up expired cancellations
        cleanupExpiredCancellations()

        let context = Self.liveContext()   // #178: Tagebuch, Karten-Eintraege, vorhandene Inhalte; im Thread des Aufrufers
        // 2. Cancel all existing activity reminder notifications
        UNUserNotificationCenter.current().getPendingNotificationRequests { requests in
            let reminderIdentifiers = requests
                .filter { $0.identifier.hasPrefix("activity-reminder-") }
                .map { $0.identifier }

            if !reminderIdentifiers.isEmpty {
                UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: reminderIdentifiers)
                self.logger.info("🗑️ Removed \(reminderIdentifiers.count) pending activity reminder(s)")
            }

            // 3. #178: je geplanter Anfrage (Ziel geloescht: keine; heute erledigt: heute keine), Liste "cancelled" beachten
            let requests = Self.plannedRequests(self.reminders, context: context, now: Date(), calendar: .current)
            self.logger.info("🔄 Scheduling \(requests.count) planned request(s)...")
            for request in requests where !request.cancelledToday && !self.isCancelled(request.reminderId, request.weekday) {
                guard let reminder = self.reminders.first(where: { $0.id == request.reminderId }) else { continue }
                self.schedule(request, for: reminder)
            }
            self.logger.info("✅ Smart reminder scheduling complete")
        }
    }

    /// Eine wiederholende Mitteilung je Erinnerung und Wochentag (Kennung `activity-reminder-<uuid>-<weekday>`).
    private func schedule(_ planned: PlannedReminderRequest, for reminder: SmartReminder) {
        let content = UNMutableNotificationContent()
        content.title = planned.title
        content.body = planned.body
        content.sound = .default
        if reminder.activityType == .noalc { content.categoryIdentifier = "NOALC_LOG_CATEGORY" }
        content.userInfo = Self.notificationUserInfo(for: reminder)
        let when = DateComponents(hour: planned.hour, minute: planned.minute, weekday: planned.weekday.calendarWeekday)
        let identifier = "activity-reminder-\(reminder.id.uuidString)-\(planned.weekday.rawValue)"
        let request = UNNotificationRequest(identifier: identifier, content: content,
                                            trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: true))
        UNUserNotificationCenter.current().add(request) { error in
            if let error { self.logger.error("❌ Failed to schedule '\(reminder.title)': \(error.localizedDescription)") }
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
}

extension SmartReminderEngine {
    /// Kennung des Inhalts, auf den die Erinnerung zeigt (Preset, Programm, Karte); nil bei Zielen ohne Kennung.
    static func targetItemId(_ reminder: SmartReminder) -> String? {
        switch reminder.target {
        case .breath(let id), .card(let id): return id
        case .workout(let id): return id
        default: return nil
        }
    }

    /// Je aktive Erinnerung und Wochentag eine Anfrage; Ziel geloescht -> keine; heute erledigt -> `cancelledToday`.
    static func plannedRequests(_ reminders: [SmartReminder], context: ReminderPlanContext,
                                now: Date, calendar: Calendar) -> [PlannedReminderRequest] {
        let today = calendar.component(.weekday, from: now)
        return remindersToSchedule(reminders, smartRemindersEnabled: context.smartRemindersEnabled).flatMap { r in
            if let id = targetItemId(r), let known = context.knownItemIds, !known.contains(id) { return [PlannedReminderRequest]() }
            let done = isDoneToday(r, context: context, now: now, calendar: calendar)
            let time = calendar.dateComponents([.hour, .minute], from: r.triggerTime)
            let target = notificationUserInfo(for: r)["target"] as? [String: String]
            return Weekday.allCases.filter { r.selectedDays.contains($0) }.map { day in
                PlannedReminderRequest(reminderId: r.id, reminderItemId: r.claude?.itemId, weekday: day, hour: time.hour ?? 0,
                                       minute: time.minute ?? 0, title: r.title, body: r.message, target: target,
                                       cancelledToday: done && day.calendarWeekday == today)
            }
        }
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
    static func liveContext(defaults: UserDefaults = .standard) -> ReminderPlanContext {
        let ids = ReminderRouting.ids(sets: ClaudeStore.loadSets(from: defaults).list,
                                      presets: ClaudeStore.loadPresets(from: defaults).list)
        let cards = cardEntries()
        return ReminderPlanContext(diary: SessionDiary(defaults: defaults).entries(), cardEntries: cards,
                                   knownItemIds: Set(ids.programIds + ids.breathIds + cards.keys),
                                   smartRemindersEnabled: defaults.bool(forKey: "smartRemindersEnabled"))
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
