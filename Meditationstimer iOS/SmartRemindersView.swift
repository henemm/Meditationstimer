//
//  SmartRemindersView.swift
//  Meditationstimer
//
//  Created by Henning Emmrich on 27.09.25.
//

import SwiftUI
import SwiftData
import UserNotifications
import HealthKit
#if canImport(UIKit)
import UIKit
#endif

/// View für die Verwaltung von Smart Reminders mit Permission-Handling
struct SmartRemindersView: View {
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("smartRemindersEnabled") private var smartRemindersEnabled: Bool = false

    @State private var reminders: [SmartReminder] = []
    @State private var editingReminder: SmartReminder?
    @State private var pendingDelete: SmartReminder?

    // Permission States
    @State private var notificationsGranted: Bool = false
    @State private var backgroundRefreshEnabled: Bool = false
    @State private var healthKitGranted: Bool = false
    @State private var allPermissionsGranted: Bool = false

    // Deleted reminders blacklist (verhindert automatisches Wieder-Hinzufügen durch Migration)
    @AppStorage("deletedSampleReminderTypes") private var deletedTypesData: Data = Data()

    private let engine = SmartReminderEngine.shared

    /// R6 (61-3): UI-Tests sehen die Liste trotz fehlender Rechte (Simulator); nur DEBUG.
    private var listUnlockedForUITest: Bool {
        #if DEBUG
        return ProcessInfo.processInfo.arguments.contains("uitest-reminders-list")
        #else
        return false
        #endif
    }

    init() {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("uitest-reminders-list") {
            UserDefaults.standard.set(true, forKey: "smartRemindersEnabled")
        }
        #endif
    }

    var body: some View {
        List {
            // Toggle Section (#285: immer bedienbar, holt das Mitteilungsrecht selbst)
            Section {
                Toggle("Enable Smart Reminders", isOn: $smartRemindersEnabled)
                    .accessibilityIdentifier("reminders.enableToggle")
                    .help("Activates smart reminders that are automatically cancelled when you have already completed the activity.")
                    .onChange(of: smartRemindersEnabled) { _, newValue in
                        if newValue {
                            requestNotificationPermissions()
                        } else {
                            #if os(iOS)
                            SmartReminderEngine.shared.scheduleNotifications()
                            #endif
                        }
                    }
            }

            // Permission Hint Banner (#285: nur Hinweis, sperrt nichts)
            if !(notificationsGranted && backgroundRefreshEnabled && healthKitGranted) {
                Section {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.orange)
                                .font(.title2)
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Permission notes")
                                    .font(.headline)
                                    .fontWeight(.semibold)
                                Text("Reminders only need notifications. With Health and Background Refresh, they are skipped once you have already practiced.")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }
                        }

                        // Permission Checklist
                        VStack(alignment: .leading, spacing: 8) {
                            PermissionRow(
                                icon: "bell.fill",
                                title: "Notifications",
                                granted: notificationsGranted
                            )
                            PermissionRow(
                                icon: "arrow.clockwise",
                                title: "Background Refresh",
                                granted: backgroundRefreshEnabled
                            )
                            PermissionRow(
                                icon: "heart.fill",
                                title: "HealthKit (Read Mindfulness)",
                                granted: healthKitGranted
                            )
                        }
                        .padding(.top, 4)

                        Button(action: openSettings) {
                            HStack {
                                Text("Open Settings")
                                    .fontWeight(.medium)
                                Spacer()
                                Image(systemName: "arrow.up.forward.app")
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.regular)
                    }
                    .padding(.vertical, 8)
                } header: {
                    Text("")
                } footer: {
                    Text("Go to: Settings → Lean Health Timer\n• Notifications: Allow\n• Background Refresh: Enable\n• Health → Mindfulness: Allow Read Access")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            // Reminders List (nur wenn aktiviert)
            if smartRemindersEnabled && (allPermissionsGranted || listUnlockedForUITest) {
                Section(header: Text("Reminders")) {
                    if reminders.isEmpty {
                        Text("No Smart Reminders configured")
                            .foregroundColor(.secondary)
                            .italic()
                    } else {
                        ForEach(reminders) { reminder in
                            ReminderRow(reminder: reminder) {
                                editingReminder = reminder
                            }
                            .swipeActions {
                                Button(role: .destructive) {
                                    pendingDelete = reminder
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                                .accessibilityIdentifier("reminder.delete")
                            }
                        }
                    }
                }

                Section(header: Text("Info")) {
                    Text("Smart Reminders send notifications at the configured time, but are automatically cancelled if you've already completed the activity during the look-back period.")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
            }
        }
        #if DEBUG
        // Als Overlay statt Listenzeile: die faule List erzeugt Zeilen unterhalb des Sichtbaren nicht (#178).
        .overlay(alignment: .top) {
            if ProcessInfo.processInfo.arguments.contains("uitest-notifications-diag") { ReminderDiagnosis() }
        }
        #endif
        .navigationTitle("Smart Reminders")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .confirmationDialog(Text("„\(pendingDelete?.title ?? "")“ löschen?"),
                            isPresented: Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } }),
                            titleVisibility: .visible, presenting: pendingDelete) { reminder in
            Button("Delete", role: .destructive) { deleteReminder(reminder) }
                .accessibilityIdentifier("reminder.deleteConfirm")
        } message: { _ in Text("Das lässt sich nicht rückgängig machen.") }
        .onAppear {
            loadReminders()
            // AC-11 (#285): gespeichert an, Recht nie erfragt → hier fragen. wasOn von vor der Prüfung: Umschalten fragt selbst.
            let wasOn = smartRemindersEnabled && !listUnlockedForUITest
            Task {
                let access = await refreshPermissions()
                if wasOn && smartRemindersEnabled && access == .askable { requestNotificationPermissions() }
            }
        }
        .onChange(of: scenePhase) { _, newPhase in
            // User kommt aus Settings zurück → Permissions neu prüfen
            if newPhase == .active {
                checkAllPermissions()
            }
        }
        .sheet(item: $editingReminder) { reminder in
            ReminderEditorView(reminder: reminder) { updatedReminder in
                updateReminder(updatedReminder)
                editingReminder = nil
            }
        }
    }

    // MARK: - Reminders Management

    private func loadReminders() {
        reminders = engine.getReminders()

        // Migration: NoAlc Reminder hinzufügen falls nicht vorhanden UND nicht gelöscht
        let hasNoAlcReminder = reminders.contains { $0.activityType == .noalc }
        if !hasNoAlcReminder && !isDeleted(.noalc) {
            let samples = SmartReminder.sampleData()
            if let noAlcSample = samples.first(where: { $0.activityType == .noalc }) {
                engine.addReminder(noAlcSample)
                reminders = engine.getReminders()
            }
        }
    }

    private func updateReminder(_ updatedReminder: SmartReminder) {
        engine.updateReminder(updatedReminder)
        loadReminders()
    }

    private func deleteReminder(_ reminder: SmartReminder) {
        engine.removeReminder(withId: reminder.id)

        // Mark activity type as deleted (prevents auto-re-adding by migration)
        markAsDeleted(reminder.activityType)

        loadReminders()
    }

    // MARK: - Deleted Types Blacklist

    private func loadDeletedTypes() -> Set<ActivityType> {
        guard !deletedTypesData.isEmpty else { return [] }
        do {
            let decoded = try JSONDecoder().decode(Set<ActivityType>.self, from: deletedTypesData)
            return decoded
        } catch {
            print("Failed to load deleted types: \(error)")
            return []
        }
    }

    private func saveDeletedTypes(_ types: Set<ActivityType>) {
        do {
            let encoded = try JSONEncoder().encode(types)
            deletedTypesData = encoded
        } catch {
            print("Failed to save deleted types: \(error)")
        }
    }

    private func isDeleted(_ type: ActivityType) -> Bool {
        return loadDeletedTypes().contains(type)
    }

    private func markAsDeleted(_ type: ActivityType) {
        var deleted = loadDeletedTypes()
        deleted.insert(type)
        saveDeletedTypes(deleted)
    }

    // MARK: - Permission Checks

    /// Prüft die Rechte; nur Mitteilungen sind Pflicht, Health und Hintergrund sind Hinweis (#285).
    private func checkAllPermissions() {
        Task { await refreshPermissions() }
    }

    @discardableResult
    private func refreshPermissions() async -> NotificationAccess.Status {
        // 1. Notifications
        let notificationSettings = await UNUserNotificationCenter.current().notificationSettings()
        let access = NotificationAccess.evaluate(notificationSettings.authorizationStatus)
        let notificationsOK = access == .granted

        // 2. Background Refresh
        #if os(iOS)
        let backgroundOK = UIApplication.shared.backgroundRefreshStatus == .available
        #else
        let backgroundOK = true
        #endif

        // 3. HealthKit (Mindfulness Read)
        let healthStore = HKHealthStore()
        let mindfulnessType = HKObjectType.categoryType(forIdentifier: .mindfulSession)!
        let healthOK = healthStore.authorizationStatus(for: mindfulnessType) == .sharingAuthorized

        await MainActor.run {
            notificationsGranted = notificationsOK
            backgroundRefreshEnabled = backgroundOK
            healthKitGranted = healthOK
            allPermissionsGranted = notificationsOK

            // Toggle nur ausschalten, wenn Mitteilungen verweigert sind
            if access == .denied && smartRemindersEnabled && !listUnlockedForUITest {
                smartRemindersEnabled = false
            }
        }
        return access
    }

    /// Mitteilungen (Frage nur bei notDetermined) und Health getrennt anfragen; danach immer Neuprüfung und Neuplanung.
    private func requestNotificationPermissions() {
        Task {
            await NotificationAccess.requestAll(
                notifications: {
                    let center = UNUserNotificationCenter.current()
                    let status = await center.notificationSettings().authorizationStatus
                    switch NotificationAccess.evaluate(status) {
                    case .askable: return try await center.requestAuthorization(options: [.alert, .sound, .badge])
                    case .granted: return true
                    case .denied: return false
                    }
                },
                health: { try await HealthKitManager.shared.requestAuthorization() },
                recheck: { await refreshPermissions() },
                reschedule: {
                    #if os(iOS)
                    await MainActor.run { SmartReminderEngine.shared.scheduleNotifications() }
                    #endif
                }
            )
        }
    }

    private func openSettings() {
        #if os(iOS)
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
        #endif
    }
}

// MARK: - Permission Row Component

struct PermissionRow: View {
    let icon: String
    let title: String
    let granted: Bool

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.body)
                .foregroundColor(granted ? .green : .secondary)
                .frame(width: 24)

            Text(title)
                .font(.subheadline)

            Spacer()

            Image(systemName: granted ? "checkmark.circle.fill" : "xmark.circle.fill")
                .foregroundColor(granted ? .green : .red)
        }
    }
}

// MARK: - Reminder Row

/// Zeile für einen einzelnen Reminder in der Liste
struct ReminderRow: View {
    let reminder: SmartReminder
    let onEdit: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(reminder.title)
                    .font(.headline)
                Spacer()
                Text(reminder.isEnabled ? "Active" : "Inactive")
                    .font(.caption)
                    .foregroundColor(reminder.isEnabled ? .green : .secondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(reminder.isEnabled ? Color.green.opacity(0.1) : Color.secondary.opacity(0.1))
                    .cornerRadius(4)
            }

            Text(reminder.description)
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .contentShape(Rectangle())
        .onTapGesture {
            onEdit()
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("reminder.row.\(reminder.claude?.itemId ?? reminder.id.uuidString)")   // #238
    }
}

// MARK: - Reminder Editor

/// Represents the reminder source: built-in activity or custom tracker
enum ReminderSource: Hashable {
    case activity(ActivityType)
    case tracker(UUID, String)  // trackerID, trackerName

    var displayName: String {
        switch self {
        case .activity(let type):
            switch type {
            case .mindfulness: return NSLocalizedString("Meditation", comment: "Reminder source")
            case .workout: return NSLocalizedString("Workout", comment: "Reminder source")
            case .noalc: return NSLocalizedString("NoAlc", comment: "Reminder source")
            }
        case .tracker(_, let name):
            return name
        }
    }
}

/// Editor-View für das Hinzufügen/Bearbeiten von Reminders
struct ReminderEditorView: View {
    @Environment(\.dismiss) private var dismiss

    // Query for active trackers (Generic Tracker System)
    @Query(filter: ChallengeTrackerFilter.visible, sort: \Tracker.name)
    private var trackers: [Tracker]

    @State private var title: String = ""
    @State private var message: String = ""
    @State private var hoursInactive: Int = 12  // Default: 12h look-back window
    @State private var triggerTime: Date = Date()
    @State private var isEnabled: Bool = true
    @State private var selectedDays: Set<Weekday> = Set(Weekday.allCases)
    @State private var activityType: ActivityType = .mindfulness

    // Tracker selection
    @State private var selectedSource: ReminderSource = .activity(.mindfulness)

    let reminder: SmartReminder?
    let onSave: (SmartReminder) -> Void

    init(reminder: SmartReminder? = nil, onSave: @escaping (SmartReminder) -> Void) {
        self.reminder = reminder
        self.onSave = onSave

        if let reminder = reminder {
            _title = State(initialValue: reminder.title)
            _message = State(initialValue: reminder.message)
            _hoursInactive = State(initialValue: reminder.hoursInactive)
            _triggerTime = State(initialValue: reminder.triggerTime)
            _isEnabled = State(initialValue: reminder.isEnabled)
            _selectedDays = State(initialValue: reminder.selectedDays)
            _activityType = State(initialValue: reminder.activityType)

            // Determine source from existing reminder
            if let trackerID = reminder.trackerID, let trackerName = reminder.trackerName {
                _selectedSource = State(initialValue: .tracker(trackerID, trackerName))
            } else {
                _selectedSource = State(initialValue: .activity(reminder.activityType))
            }
        }
    }

    /// Available sources: built-in activities + custom trackers
    private var availableSources: [ReminderSource] {
        var sources: [ReminderSource] = [
            .activity(.mindfulness),
            .activity(.workout),
            .activity(.noalc)
        ]
        // Add custom trackers
        for tracker in trackers {
            sources.append(.tracker(tracker.id, tracker.name))
        }
        return sources
    }

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("General")) {
                    TextField("Title", text: $title)
                    TextField("Message", text: $message, axis: .vertical)
                        .lineLimit(3...6)
                    Toggle("Enabled", isOn: $isEnabled)
                }

                Section(header: Text("Schedule")) {
                    // Activity/Tracker Picker
                    Picker("Activity", selection: $selectedSource) {
                        // Built-in activities
                        Section(header: Text("Built-in")) {
                            Text("Meditation").tag(ReminderSource.activity(.mindfulness))
                            Text("Workout").tag(ReminderSource.activity(.workout))
                                .accessibilityIdentifier("reminder.editor.activity.workout")  // #229 Runde 6 (F001)
                            Text("NoAlc").tag(ReminderSource.activity(.noalc))
                        }

                        // Custom Trackers (if any)
                        if !trackers.isEmpty {
                            Section(header: Text("Custom Trackers")) {
                                ForEach(trackers) { tracker in
                                    Text("\(tracker.icon) \(tracker.displayName)")
                                        .tag(ReminderSource.tracker(tracker.id, tracker.name))
                                }
                            }
                        }
                    }
                    .accessibilityIdentifier("reminder.editor.activity")

                    DatePicker("Time", selection: $triggerTime, displayedComponents: .hourAndMinute)

                    if showsLookback {
                        Picker("Look-back Period", selection: $hoursInactive) {
                            ForEach(1...24, id: \.self) { hours in
                                if hours == 1 {
                                    Text("1 hour").tag(hours)
                                } else {
                                    Text(String(format: "%d hours", hours)).tag(hours)
                                }
                            }
                        }
                        .accessibilityIdentifier("reminder.editor.lookback")

                        Text(String(format: "Reminder won't be sent if activity occurred in the last %dh before reminder time.", hoursInactive))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .accessibilityIdentifier("reminder.editor.lookbackHint")
                    }
                }

                Section(header: Text("Weekdays")) {
                    ForEach(Weekday.allCases, id: \.self) { day in
                        Toggle(day.displayName, isOn: Binding(
                            get: { selectedDays.contains(day) },
                            set: { isSelected in
                                if isSelected {
                                    selectedDays.insert(day)
                                } else {
                                    selectedDays.remove(day)
                                }
                            }
                        ))
                        .accessibilityIdentifier("reminder.editor.weekday.\(day.rawValue)")
                    }
                }
            }
            .navigationTitle(reminder == nil ? "New Reminder" : "Edit Reminder")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveReminder()
                    }
                    .disabled(title.isEmpty || message.isEmpty || selectedDays.isEmpty)
                    .accessibilityIdentifier("reminder.editor.save")
                }
            }
        }
    }

    /// #342: Ungekoppelt oder mit Stufenplan als Ziel: kein Rueckblick, solange die Art nicht umgestellt ist.
    private var showsLookback: Bool {
        !((reminder?.isUncoupled == true || reminder?.target?.isChallenge == true) && selectedSource == .activity(.mindfulness))
    }

    private func saveReminder() {
        // Determine trackerID and trackerName based on selected source
        let trackerID: UUID?
        let trackerName: String?
        let effectiveActivityType: ActivityType

        switch selectedSource {
        case .activity(let type):
            trackerID = nil
            trackerName = nil
            effectiveActivityType = type
        case .tracker(let id, let name):
            trackerID = id
            trackerName = name
            // Use mindfulness as default activity type for tracker reminders
            // (the trackerID is the real identifier)
            effectiveActivityType = .mindfulness
        }

        // Kopie der bestehenden Erinnerung: claude und modifiedAt bleiben unangetastet (61-3, R5)
        var r = reminder ?? SmartReminder(
            id: UUID(), title: title, message: message, hoursInactive: hoursInactive, triggerTime: triggerTime,
            isEnabled: isEnabled, selectedDays: selectedDays, activityType: effectiveActivityType)
        r.title = title
        r.message = message
        r.hoursInactive = hoursInactive
        r.triggerTime = triggerTime
        r.isEnabled = isEnabled
        r.selectedDays = selectedDays
        r.activityType = effectiveActivityType
        r.trackerID = trackerID
        r.trackerName = trackerName
        r.target = SmartReminder.targetAfterEdit(original: reminder, selectedSource: selectedSource)   // #238 AC-5
        onSave(r)
        dismiss()
    }
}

extension SmartReminder {
    /// #238 (AC-5): Ziel nach dem Speichern im Editor; Art/Quelle gewechselt oder neu -> nil, sonst das bisherige Ziel.
    static func targetAfterEdit(original: SmartReminder?, selectedSource: ReminderSource) -> ReminderTarget? {
        guard let original else { return nil }
        let own: ReminderSource
        if let id = original.trackerID, let name = original.trackerName { own = .tracker(id, name) }
        else { own = .activity(original.activityType) }
        return own == selectedSource ? original.target : nil
    }
}

#if DEBUG
/// #178 (nur DEBUG, `uitest-notifications-diag`): beim System angemeldete Mitteilungen als Accessibility-Wert, je Anfrage
/// eine Zeile `<itemId> | <wochentag> | <HH:mm> | <Text> | target=<type>:<id>[ | cancelledToday] | next=<ISO>`;
/// `cancelledToday` bei Einmal-Anfrage (heute erledigt, Folgewoche, #238), `next=-` ohne naechste Ausloesung.
/// Nichts Sichtbares.
private struct ReminderDiagnosis: View {
    @State private var value: String?   // nil bis zur ersten Abfrage: Element fehlt, statt leer zu melden

    var body: some View {
        Color.clear.frame(height: 1).allowsHitTesting(false)
            .overlay { if let value { Color.clear.accessibilityElement(children: .ignore)
                .accessibilityIdentifier("reminder.diag.pending").accessibilityValue(value) } }
            .task { while !Task.isCancelled { value = await Self.text(); try? await Task.sleep(for: .seconds(1)) } }
    }

    static func text() async -> String {
        let reminders = SmartReminderEngine.shared.getReminders()
        let pending = await UNUserNotificationCenter.current().pendingNotificationRequests()
            .filter { $0.identifier.hasPrefix("activity-reminder-") }.sorted { $0.identifier < $1.identifier }
        let registered: [String] = pending.compactMap { p in
            var parts = p.identifier.dropFirst("activity-reminder-".count).split(separator: "-")
            // #243: Leiterstufe "-w<k>" abtrennen; Wochentag-Feld dann "<wochentag>+w<k>"
            let week = parts.last.flatMap { $0.hasPrefix("w") ? Int($0.dropFirst()) : nil }
            if week != nil { parts.removeLast() }
            guard let last = parts.last, let id = UUID(uuidString: parts.dropLast().joined(separator: "-")),
                  let trigger = p.trigger as? UNCalendarNotificationTrigger else { return nil }
            let itemId = reminders.first { $0.id == id }?.claude?.itemId
            let next = trigger.nextTriggerDate().map { ISO8601DateFormatter().string(from: $0) } ?? "-"
            let day = String(last) + (week.map { "+w\($0)" } ?? "")
            return line(itemId, day, trigger.dateComponents.hour ?? 0, trigger.dateComponents.minute ?? 0,
                        p.content.body, p.content.userInfo["target"] as? [String: String],
                        cancelled: !trigger.repeats, next: next)
        }
        return registered.joined(separator: "\n")
    }

    private static func line(_ itemId: String?, _ day: String, _ h: Int, _ m: Int, _ body: String,
                             _ target: [String: String]?, cancelled: Bool, next: String) -> String {
        let t = target.map { "target=" + ($0["type"] ?? "") + ($0["id"].map { ":" + $0 } ?? "") }
        return ([itemId ?? "-", day, String(format: "%02d:%02d", h, m), body, t]
                + [cancelled ? "cancelledToday" : nil, "next=" + next])
            .compactMap { $0 }.joined(separator: " | ")
    }
}
#endif

#Preview {
    NavigationView {
        SmartRemindersView()
    }
}
