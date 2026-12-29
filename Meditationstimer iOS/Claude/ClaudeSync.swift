import Foundation
import OSLog
import SwiftData

/// Abgleich mit dem Claude-Dienst (#57 Schnitt 4): Lieferungen abholen, anwenden, melden, danach die Abschrift senden.
/// Jeder Fehler beendet den Durchlauf still; der nächste Auslöser ist die Wiederholung. Nie Token oder Körper im Log.
@MainActor final class ClaudeSync {
    enum Ending: Equatable, Sendable { case notSignedIn, busy, done, stopped }

    static let maxDeliveriesPerPass = 15
    static let lastSnapshotKey = "claudeLastSnapshotAt"
    private static let logger = Logger(subsystem: "com.henemm.Meditationstimer", category: "claude-sync")

    private let account: AccountState
    private let client: ServiceClient
    private let defaults: UserDefaults
    private let device: () throws -> UUID
    private let clock: () -> Date
    private let trackerGateway: ClaudeTrackerGateway?   // #65: aus `modelContainer.mainContext`, genutzt auf dem Hauptakteur
    private let habitSource: HabitSourceLoader   // #267: Minuten fuer Ziel-Stufen und selbstfuellende Karten
    private var running = false
    private var lastStamp: Date?   // #267: Zeitpunkt der zuletzt hinausgegangenen Abschrift, auch ohne Antwort

    init(account: AccountState, client: ServiceClient, defaults: UserDefaults = .standard,
         device: @escaping () throws -> UUID, clock: @escaping () -> Date = { AppClock.now },
         trackerGateway: ClaudeTrackerGateway? = nil, habitSource: HabitSourceLoader? = nil) {
        self.trackerGateway = trackerGateway
        self.habitSource = habitSource ?? .diary(defaults)   // #337: nie Health
        self.account = account
        self.client = client
        self.defaults = defaults
        self.device = device
        self.clock = clock
    }

    /// Zeitpunkt der zuletzt erfolgreich gesendeten Abschrift.
    var lastSnapshotAt: Date? { defaults.object(forKey: Self.lastSnapshotKey) as? Date }

    /// Unter Tests (Startargument oder Test-Host) läuft kein Abgleich.
    nonisolated static func isSilent(arguments: [String], environment: [String: String]) -> Bool {
        arguments.contains("enable-testing") || environment["XCTestConfigurationFilePath"] != nil
    }

    func run() async -> Ending {
        guard !running else { return .busy }
        running = true
        defer { running = false }
        do {
            return try await account.withSession { try await self.pass(token: $0) } ?? .notSignedIn
        } catch {
            Self.logger.info("sync stopped: \((error as? ServiceError).map { String(describing: $0) } ?? String(describing: type(of: error)), privacy: .public)")
            return .stopped
        }
    }

    private func pass(token: String) async throws -> Ending {
        let deviceId = try device()
        let snapshot = lastSnapshotAt
        for _ in 0..<Self.maxDeliveriesPerPass {
            guard let claimed = try await client.claimDelivery(token: token, device: deviceId) else { break }
            let body = Self.resultBody(deliveryId: claimed.deliveryId, result: apply(claimed.delivery, snapshot))
            do {
                try await client.reportResult(token: token, device: deviceId, body: body)
            } catch ServiceError.rejected(409) {
                continue
            }
        }
        let minutes = await loadMinutes()   // danach alles neu lesen und ohne weitere Pause bauen
        let now = clock()
        let input = TranscriptBuilder.readCurrent(defaults: defaults, now: now)
        guard !input.unreadable else { return .done }
        let habits = trackers(), plans = ClaudeStore.loadChallenges(from: defaults), stamp = nextStamp(now)
        let ended = ClaudeStore.loadEndedChallenges(from: defaults)   // #267 D5: beendete Plaene
        func transcript(withoutHabits: Bool, reminders: [SmartReminder]?) -> Data {
            TranscriptBuilder.build(sets: input.sets, presets: input.presets, claudeExercises: input.claudeExercises, log: input.log,
                                    diary: input.diary, streaks: input.streaks, trackers: habits, challenges: plans,
                                    ended: ended, minutes: minutes, withoutHabits: withoutHabits, reminders: reminders,
                                    meditationText: input.meditationText, now: stamp)
        }
        // #267 AC-18, #302: gestuft nach 400 erst ohne Gewohnheiten, dann auch ohne Erinnerungen; alle vor der Pause beim Senden.
        // Gleiche Stufen (nichts weggelassen, auch wegen der Größengrenze) entfallen.
        let bare = transcript(withoutHabits: true, reminders: input.reminders)
        var stages = [transcript(withoutHabits: false, reminders: input.reminders)]
        for next in [bare, (input.reminders ?? []).isEmpty ? bare : transcript(withoutHabits: true, reminders: nil)]
        where next != stages.last { stages.append(next) }
        for (index, data) in stages.enumerated() {
            do {
                try await client.sendTranscript(token: token, data: data)
                break
            } catch ServiceError.rejected(400) where index + 1 < stages.count {
                Self.logger.info("transcript rejected: 400, sent once more with less (stage \(index + 2, privacy: .public))")
            }
        }
        defaults.set(now, forKey: Self.lastSnapshotKey)
        return .done
    }

    /// #267 AC-14: Der Dienst verwirft still, was nicht jünger ist (ganze Sekunden); darum mindestens eine Sekunde später.
    /// Lag der letzte Zeitpunkt mehr als eine Minute in der Zukunft (verstellte Uhr), gilt wieder die Uhr.
    private func nextStamp(_ now: Date) -> Date {
        var stamp = now
        if let last = lastStamp, last.timeIntervalSince(now) <= 60 { stamp = max(now, last.addingTimeInterval(1)) }
        lastStamp = stamp
        return stamp
    }

    /// #267: Gewohnheiten der App; nil (Schluessel fehlt) ohne Zugang oder wenn sie nicht lesbar sind.
    private func trackers() -> [Tracker]? {
        trackerGateway.flatMap { try? $0.context.fetch(FetchDescriptor<Tracker>()) }
    }

    /// #267 AC-16: nil = nicht lesbar oder weder begonnener Plan noch Karte mit Minuten-Ziel (dann keine Abfrage).
    private func loadMinutes() async -> HabitSourceLoader.Minutes? {
        guard trackerGateway != nil else { return nil }   // ohne Zugang weder Abfrage noch Blick auf die Uhr (wie bisher)
        let now = clock(), calendar = Calendar.current
        guard let from = firstMinuteDay(now: now, calendar: calendar) else { return nil }
        return await habitSource.minutes(from: from, today: now, calendar: calendar)
    }

    /// Fruehester Tag aus Stufenplaenen und Karten; ohne Pause und nur als Wert, damit kein `Tracker` das Laden ueberdauert.
    private func firstMinuteDay(now: Date, calendar: Calendar) -> Date? {
        let ended = ClaudeStore.loadEndedChallenges(from: defaults).map(\.challenge)   // D5: auch beendete Plaene brauchen Minuten
        let plans = HabitTranscript.reportable(ClaudeStore.loadChallenges(from: defaults) + ended, now: now, calendar: calendar)
        return [HabitSourceLoader.firstMinuteDay(plans, today: now, calendar: calendar),
                HabitTranscript.firstMinuteDay(trackers() ?? [], now: now, calendar: calendar)].compactMap { $0 }.min()
    }

    private func apply(_ raw: Data, _ snapshot: Date?) -> ClaudeApplyResult {
        do {
            return ClaudeStore.apply(try ClaudeDelivery.read(raw), in: defaults, lastSnapshotAt: snapshot,
                                     trackerGateway: trackerGateway)
        } catch {
            return .rejected(code: error.code, reason: error.reason)
        }
    }

    /// Körper für `/app/deliveries/result` (Form: `server/src/app-routes.ts`, Längen in UTF-16-Einheiten).
    nonisolated static func resultBody(deliveryId: String, result: ClaudeApplyResult) -> Data {
        var body: [String: Any] = ["deliveryId": deliveryId, "outcome": "accepted"]
        if case .rejected(let code, let reason) = result {
            body["outcome"] = "rejected"
            body["errors"] = [["code": clamp(code, 100, "unknown"), "path": "",
                               "message": clamp(reason, 300, "no reason given")]]
        }
        return (try? JSONSerialization.data(withJSONObject: body)) ?? Data("{}".utf8)
    }

    /// Kürzt an Zeichengrenzen auf höchstens `limit` UTF-16-Einheiten; leer ergibt `fallback`.
    private nonisolated static func clamp(_ text: String, _ limit: Int, _ fallback: String) -> String {
        var out = "", units = 0
        for character in text {
            units += character.utf16.count
            if units > limit { break }
            out.append(character)
        }
        return out.isEmpty ? fallback : out
    }
}
