//
//  CardTestSupport.swift
//  LeanHealthTimerTests
//
//  #173 (S6): Gemeinsame Helfer fuer Karten-Tests. Karten-Tracker entstehen nie von Hand,
//  sondern aus den Beispieldateien in Contracts/deliveries/valid/ ueber den echten Annahme-Weg
//  (ClaudeDelivery.read -> ClaudeStore.apply -> ClaudeTrackerGateway).
//
//  Angenommene API (Spec feature-173-checkin.md, Entscheidungen 1, 3, 6):
//    ClaudeOrigin.card: ClaudeCard?   (Tracker.claudeOrigin?.card)
//    ClaudeCard { text: String, answer: Answer { type: .scale/.note, note: Bool? }, fulfilled: Fulfilled? { rule } }
//

import XCTest
import SwiftData
@testable import Lean_Health_Timer

@MainActor
enum CardTestSupport {

    static let schlafCheck = "tracker-schlaf-check.json"
    static let dankbarkeit = "tracker-dankbarkeit.json"

    static func rawDelivery(_ file: String, dir: String = "valid", from sourceFile: StaticString = #filePath) throws -> [String: Any] {
        let url = URL(fileURLWithPath: "\(sourceFile)").deletingLastPathComponent()
            .appendingPathComponent("../Contracts/deliveries/\(dir)/\(file)").standardized
        let data = try Data(contentsOf: url)
        let root = try XCTUnwrap(try JSONSerialization.jsonObject(with: data) as? [String: Any], file)
        return try XCTUnwrap(root["delivery"] as? [String: Any], "\(file): delivery fehlt")
    }

    /// Nimmt die Beispieldatei ueber den echten Weg an und liefert den entstandenen Tracker.
    @discardableResult
    static func applyExample(_ file: String, context: ModelContext, deliveryId: String? = nil,
                             now: Date = Date(timeIntervalSince1970: 1_800_000_000)) throws -> Tracker {
        var raw = try rawDelivery(file)
        if let deliveryId { raw["deliveryId"] = deliveryId }
        let delivery = try ClaudeDelivery.read(try JSONSerialization.data(withJSONObject: raw))
        let suite = "CardTestSupport.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        let result = ClaudeStore.apply(delivery, in: defaults, lastSnapshotAt: nil, now: now,
                                       center: NotificationCenter(),
                                       trackerGateway: ClaudeTrackerGateway(context: context))
        XCTAssertEqual(result, .applied, "\(file) muss angenommen werden")
        defaults.removePersistentDomain(forName: suite)
        let id = (raw["items"] as? [[String: Any]])?.first?["itemId"] as? String
        let all = try context.fetch(FetchDescriptor<Tracker>())
        return try XCTUnwrap(all.first { $0.claudeOrigin?.itemId == id }, "\(file): Tracker fehlt")
    }

    static func makeContainer() throws -> ModelContainer {
        try ModelContainer(for: Schema([Tracker.self, TrackerLog.self]),
                           configurations: [ModelConfiguration(isStoredInMemoryOnly: true)])
    }
}
