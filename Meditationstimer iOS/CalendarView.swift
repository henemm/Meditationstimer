//
//  CalendarView.swift
//  Meditationstimer iOS
//
//  Created by AI Assistant on 20.10.2025.
//

import SwiftUI
import SwiftData
import HealthKit

struct CalendarView: View {
    enum ActivityType {
        case mindfulness
        case workout
        case both
    }

    /// When true, hides NavigationView wrapper and toolbar (for embedded use in ErfolgeTab)
    var isEmbedded: Bool = false

    /// StreakManager for Joker-based streak calculation
    @EnvironmentObject var streakManager: StreakManager

    /// SwiftData query for NoAlc tracker (Generic Tracker System)
    @Query(filter: #Predicate<Tracker> { $0.name == "NoAlc" })
    private var noAlcTrackers: [Tracker]

    /// Aktive Tracker für die Tagesansicht (#47)
    @Query(filter: #Predicate<Tracker> { $0.isActive }, sort: \Tracker.displayOrder)
    private var activeTrackers: [Tracker]

    /// The NoAlc tracker from SwiftData
    private var noAlcTracker: Tracker? {
        noAlcTrackers.first
    }

    @State private var activityDays: [Date: ActivityType] = [:]
    @State private var dailyMinutes: [Date: (mindfulnessMinutes: Double, workoutMinutes: Double)] = [:]
    @State private var alcoholDays: [Date: TrackerLevel] = [:]
    @State private var isLoading = false
    @State private var errorMessage: String?
    @Environment(\.dismiss) private var dismiss

    @AppStorage("meditationGoalMinutes") private var meditationGoalMinutes: Double = 10.0
    @AppStorage("workoutGoalMinutes") private var workoutGoalMinutes: Double = 30.0
    @AppStorage("calendarFilterEnabled") private var calendarFilterEnabled: Bool = false

    private let hk = HealthKitManager.shared
    private let calendar = Calendar.current

    @State private var showMeditationInfo = false
    @State private var showWorkoutInfo = false
    @State private var showNoAlcInfo = false
    @State private var scrollProxy: ScrollViewProxy?
    /// Ausgewählte Karte der Gewohnheiten-Leiste (#50), nur View-Zustand
    @State private var selectedHabitID: UUID?

    // NoAlc streak calculation: ALWAYS use HealthKit data (alcoholDays)
    // Per spec: "Same HealthKit query for calendar display AND streak calculation"
    private var noAlcStreakResult: StreakResult {
        TrackerManager.calculateNoAlcStreakFromHealthKit(alcoholDays: alcoholDays, calendar: calendar)
    }

    private var noAlcStreak: Int {
        return noAlcStreakResult.currentStreak
    }

    private var noAlcStreakPoints: Int {
        return noAlcStreakResult.availableRewards
    }

    /// Meditation streak using Joker-based calculation from StreakManager
    private var meditationStreak: Int {
        streakManager.meditationStreak.currentStreakDays
    }

    /// Meditation rewards (Jokers) available
    private var meditationRewards: Int {
        streakManager.meditationStreak.availableRewards
    }

    /// Workout streak using Joker-based calculation from StreakManager
    private var workoutStreak: Int {
        streakManager.workoutStreak.currentStreakDays
    }

    /// Workout rewards (Jokers) available
    private var workoutRewards: Int {
        streakManager.workoutStreak.availableRewards
    }

    var body: some View {
        if isEmbedded {
            calendarContent
        } else {
            NavigationView {
                calendarContent
                    .navigationTitle("Calendar")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("Done") {
                                dismiss()
                            }
                        }
                    }
            }
        }
    }

    @ViewBuilder
    private var calendarContent: some View {
        // Einmal je Aufbau gruppieren, nicht je Tageszelle (#47)
        let habitRows = TrackerDayEntries.group(trackers: activeTrackers, calendar: calendar)
        // Gewohnheiten-Leiste (#50): markierte Tage einmal je Aufbau, nicht je Tageszelle
        let stripTrackers = HabitStrip.trackers(from: activeTrackers)
        let highlightedDays = stripTrackers.first { $0.id == selectedHabitID }
            .map { HabitStrip.entryDays(for: $0, calendar: calendar) } ?? []
        return VStack {
            if !stripTrackers.isEmpty {
                HabitStripView(trackers: stripTrackers, selectedID: $selectedHabitID)
                    .padding(.horizontal)
            }

            // Scrollbare Monatsliste
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 20) {
                        ForEach(-6...6, id: \.self) { monthOffset in
                            let monthDate = calendar.date(byAdding: .month, value: monthOffset, to: AppClock.now)!
                            MonthView(month: monthDate, activityDays: activityDays, dailyMinutes: dailyMinutes, alcoholDays: alcoholDays, meditationGoalMinutes: meditationGoalMinutes, workoutGoalMinutes: workoutGoalMinutes, habitRows: habitRows, highlightedDays: highlightedDays)
                                .id(monthOffset) // Für ScrollViewReader
                        }
                    }
                    .padding(.horizontal)
                }
                .onAppear {
                    scrollProxy = proxy
                    // Aktuellen Monat sofort zeigen, auch wenn das Laden der Daten ausbleibt (#47)
                    DispatchQueue.main.async { proxy.scrollTo(0, anchor: .center) }
                }
            }

            // Streaks Footer
            VStack(spacing: 12) {
                // Meditation Streaks
                HStack {
                    Button(action: { showMeditationInfo = true }) {
                        Image(systemName: "info.circle")
                            .font(.system(size: 18, weight: .regular))
                            .frame(width: 32, height: 32)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Meditation Streak Info")

                    Text("Meditation: Streak \(meditationStreak) Day", comment: "Meditation streak count")
                        .font(.callout)
                        .textCase(nil)
                    Spacer()
                    rewardsView(for: meditationRewards, icon: "leaf.fill", color: .blue)
                }
                .sheet(isPresented: $showMeditationInfo) {
                    NavigationStack {
                        ScrollView {
                            VStack(alignment: .leading, spacing: 16) {
                                Text("Get a reward every 7 days in a row of meditation (at least 2 minutes per day).")
                                    .font(.body)

                                VStack(alignment: .leading, spacing: 8) {
                                    Text("Example:")
                                        .font(.headline)
                                    Text("• Days 1-7: Earn 1 reward")
                                    Text("• Days 8-14: Earn 2 rewards")
                                    Text("• Days 15-21: Earn 3 rewards")
                                }

                                VStack(alignment: .leading, spacing: 8) {
                                    Text("If you miss a day:")
                                        .font(.headline)
                                    Text("• Lose 1 reward, but keep your streak")
                                    Text("• If you have no rewards left and miss again, streak resets to 0")
                                }
                            }
                            .padding()
                        }
                        .navigationTitle("Meditation Streak")
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar {
                            ToolbarItem(placement: .topBarTrailing) {
                                Button("Done") {
                                    showMeditationInfo = false
                                }
                            }
                        }
                    }
                }
                
                // Workout Streaks
                HStack {
                    Button(action: { showWorkoutInfo = true }) {
                        Image(systemName: "info.circle")
                            .font(.system(size: 18, weight: .regular))
                            .frame(width: 32, height: 32)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Workout Streak Info")

                    Text("Workouts: Streak \(workoutStreak) Day", comment: "Workout streak count")
                        .font(.callout)
                        .textCase(nil)
                    Spacer()
                    rewardsView(for: workoutRewards, icon: "flame.fill", color: .purple)
                }
                .sheet(isPresented: $showWorkoutInfo) {
                    NavigationStack {
                        ScrollView {
                            VStack(alignment: .leading, spacing: 16) {
                                Text("Get a reward every 7 days in a row of workouts (at least 2 minutes per day).")
                                    .font(.body)

                                VStack(alignment: .leading, spacing: 8) {
                                    Text("Example:")
                                        .font(.headline)
                                    Text("• Days 1-7: Earn 1 reward")
                                    Text("• Days 8-14: Earn 2 rewards")
                                    Text("• Days 15-21: Earn 3 rewards")
                                }

                                VStack(alignment: .leading, spacing: 8) {
                                    Text("If you miss a day:")
                                        .font(.headline)
                                    Text("• Lose 1 reward, but keep your streak")
                                    Text("• If you have no rewards left and miss again, streak resets to 0")
                                }
                            }
                            .padding()
                        }
                        .navigationTitle("Workout Streak")
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar {
                            ToolbarItem(placement: .topBarTrailing) {
                                Button("Done") {
                                    showWorkoutInfo = false
                                }
                            }
                        }
                    }
                }

                // NoAlc Streak
                HStack {
                    Button(action: { showNoAlcInfo = true }) {
                        Image(systemName: "info.circle")
                            .font(.system(size: 18, weight: .regular))
                            .frame(width: 32, height: 32)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("NoAlc Streak Info")

                    Text("NoAlc: Streak \(noAlcStreak) Day", comment: "NoAlc streak count")
                        .font(.callout)
                        .textCase(nil)
                    Spacer()
                    rewardsView(for: noAlcStreakPoints, icon: "drop.fill", color: .green)
                }
                .sheet(isPresented: $showNoAlcInfo) {
                    NavigationStack {
                        ScrollView {
                            VStack(alignment: .leading, spacing: 16) {
                                Text("Track your alcohol consumption daily.")
                                    .font(.body)

                                VStack(alignment: .leading, spacing: 8) {
                                    Text("Levels:")
                                        .font(.headline)
                                    Text("• Steady (💧): 0-1 drinks")
                                    Text("• Easy (✨): 2-5 drinks")
                                    Text("• Wild (💥): 6+ drinks")
                                }

                                VStack(alignment: .leading, spacing: 8) {
                                    Text("Rewards:")
                                        .font(.headline)
                                    Text("Get a reward every 7 days of logging:")
                                    Text("• Days 1-7: Earn 1 reward")
                                    Text("• Days 8-14: Earn 2 rewards")
                                    Text("• Days 15-21: Earn 3 rewards")
                                }

                                VStack(alignment: .leading, spacing: 8) {
                                    Text("If you miss a day:")
                                        .font(.headline)
                                    Text("• Lose 1 reward, but keep your streak")
                                    Text("• If you have no rewards left and miss again, streak resets to 0")
                                }
                            }
                            .padding()
                        }
                        .navigationTitle("NoAlc Streak")
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar {
                            ToolbarItem(placement: .topBarTrailing) {
                                Button("Done") {
                                    showNoAlcInfo = false
                                }
                            }
                        }
                    }
                }
            }
            .padding()
            .background(Color.white.opacity(0.1))
            .cornerRadius(10)
            .padding(.top)

            if isLoading {
                ProgressView("Loading Data...")
            }

            if let error = errorMessage {
                Text(String(format: NSLocalizedString("Error: %@", comment: ""), error))
                    .foregroundColor(.red)
                    .padding()
            }
        }
        .onAppear {
            Task {
                let authorized = await hk.isAuthorized()
                if !authorized {
                    do {
                        try await hk.requestAuthorization()
                        loadActivityDays()
                        await streakManager.updateStreaks()
                    } catch {
                        errorMessage = "HealthKit-Berechtigung erforderlich: \(error.localizedDescription)"
                    }
                } else {
                    loadActivityDays()
                    await streakManager.updateStreaks()
                }
            }
        }
    }

    private func rewardsView(for count: Int, icon: String, color: Color) -> some View {
        HStack(spacing: 2) {
            if count == 0 {
                Text("0")
                    .font(.subheadline)
                    .foregroundColor(color)
                Image(systemName: icon)
                    .foregroundColor(color)
            } else {
                ForEach(0..<count, id: \.self) { _ in
                    Image(systemName: icon)
                        .foregroundColor(color)
                }
            }
        }
    }

    private func generateDays(for month: Date) -> [Date?] {
        let startOfMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: month))!
        let endOfMonth = calendar.date(byAdding: DateComponents(month: 1, day: -1), to: startOfMonth)!

        let startWeekday = calendar.component(.weekday, from: startOfMonth) - 1 // 0 = Sonntag, aber wir starten mit Montag
        let adjustedStartWeekday = (startWeekday + 6) % 7 // Montag = 0

        var days: [Date?] = Array(repeating: nil, count: adjustedStartWeekday)

        var currentDate = startOfMonth
        while currentDate <= endOfMonth {
            days.append(currentDate)
            currentDate = calendar.date(byAdding: .day, value: 1, to: currentDate)!
        }

        return days
    }

    private func monthYearString(from date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: date)
    }

    private func loadActivityDays() {
        isLoading = true
        errorMessage = nil
        Task {
            var allActivityDays = [Date: ActivityType]()
            var allDailyMinutes = [Date: (mindfulnessMinutes: Double, workoutMinutes: Double)]()
            var allAlcoholDays = [Date: TrackerLevel]()
            for monthOffset in -6...6 {
                let monthDate = calendar.date(byAdding: .month, value: monthOffset, to: AppClock.now)!
                do {
                    let days = try await hk.fetchActivityDaysDetailedFiltered(forMonth: monthDate)
                    let minutes = try await hk.fetchDailyMinutesFiltered(forMonth: monthDate)
                    // Merge dictionaries, preferring .both if both types exist
                    for (date, type) in days {
                        let calendarType: ActivityType
                        switch type {
                        case .mindfulness:
                            calendarType = .mindfulness
                        case .workout:
                            calendarType = .workout
                        case .both:
                            calendarType = .both
                        }
                        if let existing = allActivityDays[date] {
                            if existing != calendarType {
                                allActivityDays[date] = .both
                            }
                        } else {
                            allActivityDays[date] = calendarType
                        }
                    }
                    // Merge minutes
                    for (date, mins) in minutes {
                        var current = allDailyMinutes[date] ?? (0, 0)
                        current.mindfulnessMinutes += mins.mindfulnessMinutes
                        current.workoutMinutes += mins.workoutMinutes
                        allDailyMinutes[date] = current
                    }

                    // Fetch NoAlc data for each day in the month
                    let monthDays = generateDays(for: monthDate).compactMap { $0 }
                    for day in monthDays {
                        if let level = await TrackerManager.shared.fetchNoAlcLevelFromHealthKit(for: day) {
                            allAlcoholDays[calendar.startOfDay(for: day)] = level
                        }
                    }
                } catch {
                    errorMessage = error.localizedDescription
                    break
                }
            }
            activityDays = allActivityDays
            dailyMinutes = allDailyMinutes
            alcoholDays = allAlcoholDays
            isLoading = false
            
            // Filter if enabled
            if calendarFilterEnabled {
                var filteredActivityDays = [Date: ActivityType]()
                var filteredDailyMinutes = [Date: (mindfulnessMinutes: Double, workoutMinutes: Double)]()
                for (date, type) in allActivityDays {
                    let mins = allDailyMinutes[date] ?? (0, 0)
                    var hasValid = false
                    if mins.mindfulnessMinutes >= 2.0 { hasValid = true }
                    if mins.workoutMinutes >= 2.0 { hasValid = true }
                    if hasValid {
                        filteredActivityDays[date] = type
                        filteredDailyMinutes[date] = mins
                    }
                }
                activityDays = filteredActivityDays
                dailyMinutes = filteredDailyMinutes
            }
            
            // Scrolle zum aktuellen Monat nach dem Laden der Daten
            DispatchQueue.main.async {
                withAnimation {
                    scrollProxy?.scrollTo(0, anchor: .center)
                }
            }
        }
    }
}

struct MonthView: View {
    let month: Date
    let activityDays: [Date: CalendarView.ActivityType]
    let dailyMinutes: [Date: (mindfulnessMinutes: Double, workoutMinutes: Double)]
    let alcoholDays: [Date: TrackerLevel]
    let meditationGoalMinutes: Double
    let workoutGoalMinutes: Double
    var habitRows: [Date: [TrackerDayEntries.Row]] = [:]
    /// Tage der ausgewählten Gewohnheit (#50), leer ohne Auswahl
    var highlightedDays: Set<Date> = []
    private let calendar = Calendar.current

    @State private var selectedDate: Date? = nil

    // Custom shape for filled sectors (quarters)
    struct Sector: Shape {
        let startAngle: Angle
        let endAngle: Angle
        
        func path(in rect: CGRect) -> Path {
            var path = Path()
            let center = CGPoint(x: rect.midX, y: rect.midY)
            path.move(to: center)
            path.addArc(center: center, radius: rect.width / 2, startAngle: startAngle, endAngle: endAngle, clockwise: false)
            return path
        }
    }

    var body: some View {
        VStack {
            Text(monthYearString(from: month))
                .font(.title2)
                .bold()
                .padding(.bottom, 10)

            // Wochentage
            HStack {
                ForEach(["Mo", "Di", "Mi", "Do", "Fr", "Sa", "So"], id: \.self) { day in
                    Text(day)
                        .frame(maxWidth: .infinity)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            // Kalender-Grid
            let days = generateDays(for: month)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 10) {
                ForEach(days.indices, id: \.self) { index in
                    if let date = days[index] {
                        dayView(for: date)
                    } else {
                        Color.clear
                            .frame(height: 40)
                    }
                }
            }
        }
        .padding(.vertical)
    }

    private func dayView(for date: Date) -> some View {
        let isToday = calendar.isDate(date, inSameDayAs: AppClock.now)
        let dayNumber = calendar.component(.day, from: date)
        let dayKey = calendar.startOfDay(for: date)
        let mins = dailyMinutes[dayKey] ?? (0, 0)
        let roundedMindfulness = round(mins.mindfulnessMinutes)
        let mindfulnessProgress = min(roundedMindfulness / meditationGoalMinutes, 1.0)
        let roundedWorkout = round(mins.workoutMinutes)
        let workoutProgress = min(roundedWorkout / workoutGoalMinutes, 1.0)
        let alcoholLevel = alcoholDays[dayKey]

        // Determine if day has any activity (for bold number)
        let dayHabitRows = habitRows[dayKey] ?? []
        let hasActivity = TrackerDayEntries.hasActivity(
            mindfulnessMinutes: mins.mindfulnessMinutes,
            workoutMinutes: mins.workoutMinutes,
            hasNoAlc: alcoholLevel != nil,
            hasTrackerEntries: !dayHabitRows.isEmpty
        )

        let isHighlighted = highlightedDays.contains(dayKey)

        return ZStack {
            // Markierung der ausgewählten Gewohnheit (#50), hinter Füllung und Ringen
            if isHighlighted {
                Circle()
                    .fill(Color.habitStrip.opacity(0.2))
                    .frame(width: 48, height: 48)
            }

            // NoAlc background fill
            if let level = alcoholLevel {
                Circle()
                    .fill(alcoholColor(for: level))
                    .frame(width: 28, height: 28)
            }

            // Workout circle (inner ring)
            if mins.workoutMinutes >= 2.0 {
                Circle()
                    .trim(from: 0, to: workoutProgress)
                    .stroke(Color.purple.opacity(0.8), lineWidth: 5)
                    .rotationEffect(.degrees(-90))
                    .frame(width: 32, height: 32)
            }

            // Mindfulness circle (outer ring)
            if mins.mindfulnessMinutes >= 2.0 {
                Circle()
                    .trim(from: 0, to: mindfulnessProgress)
                    .stroke(Color.blue.opacity(0.8), lineWidth: 5)
                    .rotationEffect(.degrees(-90))
                    .frame(width: 42, height: 42)
            }

            Text("\(dayNumber)")
                .font(.system(size: 16, weight: hasActivity ? .semibold : .regular))
                .foregroundColor(alcoholLevel != nil ? .alcoholText : .primary)
        }
        .frame(height: 40)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("calendar.day.\(dayIdentifier(for: date))")
        .accessibilityValue(isHighlighted ? Text("markiert") : Text(verbatim: ""))
        // Red tiny dot in the bottom-right to indicate TODAY
        .overlay(alignment: .bottomTrailing) {
            if isToday {
                Circle()
                    .fill(Color.red)
                    .frame(width: 6, height: 6)
                    .offset(x: 4, y: 4)
            }
        }
        .onTapGesture {
            // Only show sheet if day has activity
            if hasActivity {
                selectedDate = dayKey
            }
        }
        .sheet(isPresented: Binding(
            get: { selectedDate == dayKey },
            set: { if !$0 { selectedDate = nil } }
        )) {
            DayDetailSheet(
                date: dayKey,
                mindfulnessMinutes: mins.mindfulnessMinutes,
                workoutMinutes: mins.workoutMinutes,
                habitRows: dayHabitRows
            )
        }
    }

    /// yyyy-MM-dd (gregorianisch, POSIX) für die Tageszellen-Kennung
    private func dayIdentifier(for date: Date) -> String {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = calendar.timeZone
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }
    
    private func generateDays(for month: Date) -> [Date?] {
        let startOfMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: month))!
        let endOfMonth = calendar.date(byAdding: DateComponents(month: 1, day: -1), to: startOfMonth)!

        let startWeekday = calendar.component(.weekday, from: startOfMonth) - 1 // 0 = Sonntag, aber wir starten mit Montag
        let adjustedStartWeekday = (startWeekday + 6) % 7 // Montag = 0

        var days: [Date?] = Array(repeating: nil, count: adjustedStartWeekday)

        var currentDate = startOfMonth
        while currentDate <= endOfMonth {
            days.append(currentDate)
            currentDate = calendar.date(byAdding: .day, value: 1, to: currentDate)!
        }

        return days
    }

    private func monthYearString(from date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: date)
    }

    private func alcoholColor(for level: TrackerLevel) -> Color {
        switch level.key {
        case "steady":
            return .alcoholSteady
        case "easy":
            return .alcoholEasy
        case "wild":
            return .alcoholWild
        default:
            return .gray
        }
    }

    private func tooltipView(for mins: (mindfulnessMinutes: Double, workoutMinutes: Double), date: Date) -> AnyView? {
        var texts: [Text] = []
        if mins.mindfulnessMinutes > 0 {
            let rounded = Int(round(mins.mindfulnessMinutes))
            texts.append(Text("Meditation: \(rounded)/\(Int(meditationGoalMinutes)) Min").foregroundColor(Color.blue.opacity(0.8)))
        }
        if mins.workoutMinutes > 0 {
            let rounded = Int(round(mins.workoutMinutes))
            texts.append(Text("Workouts: \(rounded)/\(Int(workoutGoalMinutes)) Min").foregroundColor(Color.purple))
        }
        if let alcoholLevel = alcoholDays[date] {
            let label = "\(alcoholLevel.icon) \(alcoholLevel.localizedLabel)"
            texts.append(Text("NoAlc: \(label)").foregroundColor(.green))
        }
        if texts.isEmpty { return nil }
        return AnyView(VStack(alignment: .leading, spacing: 2) {
            ForEach(0..<texts.count, id: \.self) { index in
                texts[index]
            }
        }
        .padding(6)
        .background(Color.white.opacity(0.95))
        .cornerRadius(6)
        .shadow(radius: 3))
    }
}