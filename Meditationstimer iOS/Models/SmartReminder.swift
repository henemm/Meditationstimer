import Foundation

public enum ActivityType: String, Codable {
    case mindfulness = "mindfulness"
    case workout = "workout"
    case noalc = "noalc"
}

public enum Weekday: String, CaseIterable, Codable {
    case sunday, monday, tuesday, wednesday, thursday, friday, saturday

    public var displayName: String {
        switch self {
        case .sunday: return NSLocalizedString("Sunday", comment: "Weekday name")
        case .monday: return NSLocalizedString("Monday", comment: "Weekday name")
        case .tuesday: return NSLocalizedString("Tuesday", comment: "Weekday name")
        case .wednesday: return NSLocalizedString("Wednesday", comment: "Weekday name")
        case .thursday: return NSLocalizedString("Thursday", comment: "Weekday name")
        case .friday: return NSLocalizedString("Friday", comment: "Weekday name")
        case .saturday: return NSLocalizedString("Saturday", comment: "Weekday name")
        }
    }

    /// Calendar weekday value (1=Sunday, 2=Monday, ..., 7=Saturday)
    public var calendarWeekday: Int {
        switch self {
        case .sunday: return 1
        case .monday: return 2
        case .tuesday: return 3
        case .wednesday: return 4
        case .thursday: return 5
        case .friday: return 6
        case .saturday: return 7
        }
    }
}

/// Ziel einer Erinnerung (#61): Kennung des Bausteins (Claude-itemId oder `own.<uuid-klein>`), nicht die interne UUID.
enum ReminderTarget: Codable, Equatable {
    case meditation
    case workout(programId: String?)
    case breath(breathId: String)
    case noalc
    case card(itemId: String)   // #178: Karte unter "Heute" (Claude-itemId des Trackers)
    case challenge(itemId: String)   // #342: Stufenplan unter "Heute" (Claude-itemId des Plans)

    /// Darstellung fuer `userInfo["target"]` der Mitteilung (R9).
    var userInfo: [String: String] {
        switch self {
        case .meditation: return ["type": "meditation"]
        case .workout(let id): return id.map { ["type": "workout", "id": $0] } ?? ["type": "workout"]
        case .breath(let id): return ["type": "breath", "id": id]
        case .noalc: return ["type": "noalc"]
        case .card(let id): return ["type": "card", "id": id]
        case .challenge(let id): return ["type": "challenge", "id": id]
        }
    }

    var isChallenge: Bool { if case .challenge = self { true } else { false } }
}

public struct SmartReminder: Identifiable, Codable, Equatable {
    public let id: UUID
    public var title: String
    public var message: String
    public var hoursInactive: Int
    public var triggerTime: Date
    public var isEnabled: Bool
    public var selectedDays: Set<Weekday>
    public var activityType: ActivityType

    // MARK: - Generic Tracker System Support

    /// Optional: Links to a Tracker.id for generic tracker reminders
    /// When set, this reminder is for a custom tracker instead of built-in activity types
    public var trackerID: UUID?

    /// Tracker name for display (only set when trackerID is set)
    public var trackerName: String?

    // MARK: - Claude-Lieferung (#61), alle optional: alte Daten lesen sich unveraendert

    var target: ReminderTarget? = nil
    var claude: ClaudeOrigin? = nil
    var modifiedAt: Date? = nil

    /// Returns true if this reminder is for a generic tracker
    public var isTrackerReminder: Bool {
        trackerID != nil
    }

    /// #342: Claude-Erinnerung ohne Ziel und ohne Bedingung (so legt `applyReminder` sie an); einzige Definition.
    var isUncoupled: Bool {
        claude != nil && target == nil && trackerID == nil && activityType == .mindfulness
    }

    // MARK: - Computed Properties

    // Computed properties für Engine-Kompatibilität
    public var triggerHour: Int {
        Calendar.current.component(.hour, from: triggerTime)
    }
    
    public var windowMinutes: Int {
        60 // 1 Stunde Fenster
    }
    
    public var lookbackHours: Int {
        hoursInactive
    }
    
    public var checkType: ActivityType {
        activityType
    }

    public var description: String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        let timeString = formatter.string(from: triggerTime)

        // Format selected days
        let dayString: String
        if selectedDays.count == 7 {
            dayString = NSLocalizedString("Daily", comment: "All days selected")
        } else if selectedDays.isEmpty {
            dayString = NSLocalizedString("No days", comment: "No days selected")
        } else {
            let sortedDays = Weekday.allCases.filter { selectedDays.contains($0) }
            let dayAbbreviations = sortedDays.map { day -> String in
                switch day {
                case .monday: return NSLocalizedString("Mon", comment: "Monday abbreviation")
                case .tuesday: return NSLocalizedString("Tue", comment: "Tuesday abbreviation")
                case .wednesday: return NSLocalizedString("Wed", comment: "Wednesday abbreviation")
                case .thursday: return NSLocalizedString("Thu", comment: "Thursday abbreviation")
                case .friday: return NSLocalizedString("Fri", comment: "Friday abbreviation")
                case .saturday: return NSLocalizedString("Sat", comment: "Saturday abbreviation")
                case .sunday: return NSLocalizedString("Sun", comment: "Sunday abbreviation")
                }
            }
            dayString = dayAbbreviations.joined(separator: ", ")
        }

        // #342: Claude reminders without a target have no condition
        if isUncoupled {
            return String(format: NSLocalizedString("%@ at %@", comment: "Reminder description format without condition: days, time"), dayString, timeString)
        }

        // Activity description
        let activityDescription: String

        // Card and plan reminders depend on an entry for the same day, not on a lookback in hours (#287, #342)
        var isCard: Bool { if case .card? = target { true } else { false } }
        if isCard || target?.isChallenge == true {
            activityDescription = NSLocalizedString("there is no entry for that day yet", comment: "Card reminder condition")
        } else if let name = trackerName {
            // Handle tracker reminders (generic tracker system)
            if hoursInactive == 1 {
                activityDescription = String(format: NSLocalizedString("no %@ logged in the last hour", comment: "Tracker reminder condition singular"), name)
            } else {
                activityDescription = String(format: NSLocalizedString("no %@ logged in the last %d hours", comment: "Tracker reminder condition plural"), name, hoursInactive)
            }
        } else if hoursInactive == 1 {
            // Singular: "in the last hour"
            switch activityType {
            case .mindfulness: activityDescription = NSLocalizedString("no meditation in the last hour", comment: "Mindfulness reminder condition singular")
            case .workout: activityDescription = NSLocalizedString("no workout in the last hour", comment: "Workout reminder condition singular")
            case .noalc: activityDescription = NSLocalizedString("no alcohol logged in the last hour", comment: "NoAlc reminder condition singular")
            }
        } else {
            // Plural: "in the last X hours"
            switch activityType {
            case .mindfulness: activityDescription = String(format: NSLocalizedString("no meditation in the last %d hours", comment: "Mindfulness reminder condition plural"), hoursInactive)
            case .workout: activityDescription = String(format: NSLocalizedString("no workout in the last %d hours", comment: "Workout reminder condition plural"), hoursInactive)
            case .noalc: activityDescription = String(format: NSLocalizedString("no alcohol logged in the last %d hours", comment: "NoAlc reminder condition plural"), hoursInactive)
            }
        }

        return String(format: NSLocalizedString("%@ at %@ if %@", comment: "Reminder description format: days, time, condition"), dayString, timeString, activityDescription)
    }

    static func sampleData() -> [SmartReminder] {
        return [
            SmartReminder(
                id: UUID(),
                title: "Morning Meditation",
                message: "Take a moment to breathe 🌿",
                hoursInactive: 24,
                triggerTime: Calendar.current.date(bySettingHour: 8, minute: 0, second: 0, of: Date()) ?? Date(),
                isEnabled: true,
                selectedDays: [.monday, .tuesday, .wednesday, .thursday, .friday, .saturday, .sunday],
                activityType: .mindfulness
            ),
            SmartReminder(
                id: UUID(),
                title: "Evening Workout",
                message: "Time for your daily workout! 💪",
                hoursInactive: 48,
                triggerTime: Calendar.current.date(bySettingHour: 18, minute: 0, second: 0, of: Date()) ?? Date(),
                isEnabled: true,
                selectedDays: [.monday, .tuesday, .wednesday, .thursday, .friday],
                activityType: .workout
            ),
            SmartReminder(
                id: UUID(),
                title: "NoAlc Check-In",
                message: "Log your drinks to keep your streak going 💧",
                hoursInactive: 24,
                triggerTime: Calendar.current.date(bySettingHour: 9, minute: 0, second: 0, of: Date()) ?? Date(),
                isEnabled: false,  // Disabled by default - user must enable
                selectedDays: [.monday, .tuesday, .wednesday, .thursday, .friday, .saturday, .sunday],
                activityType: .noalc
            )
        ]
    }
}