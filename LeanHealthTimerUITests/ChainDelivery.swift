//
//  ChainDelivery.swift
//  LeanHealthTimerUITests
//
//  #177 (S9/11), Spec DOCS/specs/features/feature-177-karte-woche.md, Abschnitt "Kette".
//  Liest eine Paar-Datei unter Contracts/deliveries/vertrag/ (Pfad aus #filePath) und gibt `delivery`,
//  `variants[name].delivery`, `update.delivery` bzw. `withdraw.delivery` als JSON-Text fuer
//  `UITEST_CLAUDE_DELIVERY` weiter. Kein UI-Test baut eine Lieferung von Hand.
//
//  Einzige Aenderungen gegenueber der Datei: `deliveryId` bekommt je Aufruf eine frische Kennung (wie die vorhandenen
//  UI-Tests; die App darf eine schon verarbeitete Lieferung nicht als Duplikat ueberspringen) und `startDate` wird in
//  Geraetezeit gesetzt (#233, E3: `startDaysAgo` oder der Versatz der Datei ab heute). `itemId`, Inhalt und
//  Revision bleiben, wie der Dienst sie erzeugt. Fehlt etwas, scheitert der Test mit klarer Meldung.
//

import Foundation

struct ChainError: Error, CustomStringConvertible {
    let description: String
    init(_ text: String) { description = "ChainDelivery: " + text }
}

struct ChainDelivery {
    /// Eine einspeisbare Lieferung samt der Kennung ihres ersten Eintrags (`delivery.items[0].itemId`).
    struct Item {
        let json: String
        let itemId: String

        /// #233 (E10, AC-G-39): Ruecknahme dieses Eintrags zum Aufraeumen, als JSON-Text: `withdraw.delivery` des Paares,
        /// sonst aus `delivery` abgeleitet (Fassung `/1`, `kind: withdrawal`, gleiche `itemId`).
        /// Geprueft von `KetteGeruestUITests/testAbgeleiteteRuecknahmeGleichtDemDienst`.
        var withdrawalJSON: String = ""
    }

    static let kraft = "s9-kraft-dreimal-die-woche.json"
    static let rueckblick = "zusatz-s9-wochenrueckblick-sonntag.json"
    static let dehnen = "zusatz-s9-dehnen-zweimal-die-woche.json"
    /// #229 Schnitt 0 (S0-3): alle Paar-Dateien des Ordners, die auf oberster Ebene ein Objekt `delivery` tragen,
    /// sortiert; liest bei jedem Zugriff neu (neue Paare kommen ohne Codeaenderung dazu).
    static var allFiles: [String] {
        let dir = directory()
        let names = (try? FileManager.default.contentsOfDirectory(atPath: dir.path)) ?? []
        return names.filter { name in
            guard name.hasSuffix(".json"), let data = try? Data(contentsOf: dir.appendingPathComponent(name)),
                  let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return false }
            return object["delivery"] is [String: Any]
        }.sorted()
    }

    let fileName: String
    /// #233 Schnitt 1 (E3): Start vor n Tagen (Geraetezeit) in `base`, `variant`, `update`, `withdraw`; `nil` = Versatz der Datei ab heute.
    let startDaysAgo: Int?
    private let root: [String: Any]

    static func directory(file: StaticString = #filePath) -> URL {
        URL(fileURLWithPath: "\(file)").deletingLastPathComponent()
            .appendingPathComponent("../Contracts/deliveries/vertrag").standardized
    }

    init(_ fileName: String, startDaysAgo: Int? = nil, file: StaticString = #filePath) throws {
        self.fileName = fileName
        self.startDaysAgo = startDaysAgo
        let url = ChainDelivery.directory(file: file).appendingPathComponent(fileName)
        guard let data = try? Data(contentsOf: url) else {
            throw ChainError("\(fileName): Datei fehlt unter \(url.path)")
        }
        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw ChainError("\(fileName): kein lesbares JSON-Objekt")
        }
        root = object
    }

    // MARK: - Zugriff

    /// Die Lieferung des Dienstes aus `input` (`delivery`).
    func base() throws -> Item { try item(from: root["delivery"], at: "delivery") }

    /// Lieferung einer Variante (`variants[name].delivery`).
    func variant(_ name: String) throws -> Item {
        guard let list = root["variants"] as? [[String: Any]] else {
            throw ChainError("\(fileName): Schluessel variants fehlt")
        }
        guard let entry = list.first(where: { $0["name"] as? String == name }) else {
            let names = list.compactMap { $0["name"] as? String }.joined(separator: ", ")
            throw ChainError("\(fileName): Variante \(name) fehlt (vorhanden: \(names))")
        }
        return try item(from: entry["delivery"], at: "variants[\(name)].delivery")
    }

    /// Aktualisierung (`update.delivery`, Revision 2).
    func update() throws -> Item {
        guard let update = root["update"] as? [String: Any] else { throw ChainError("\(fileName): Schluessel update fehlt") }
        return try item(from: update["delivery"], at: "update.delivery")
    }

    /// Ruecknahme (`withdraw.delivery`, `kind: withdrawal`).
    func withdraw() throws -> Item {
        guard let withdraw = root["withdraw"] as? [String: Any] else { throw ChainError("\(fileName): Schluessel withdraw fehlt") }
        return try item(from: withdraw["delivery"], at: "withdraw.delivery")
    }

    /// Namen aller Varianten (fuer die Pruefung der Paar-Dateien).
    var variantNames: [String] {
        (root["variants"] as? [[String: Any]])?.compactMap { $0["name"] as? String } ?? []
    }

    // MARK: - Aufbau

    /// #233 (E3): Startdatum in Geraetezeit. Mit `daysAgo` heute minus n Tage; ohne Angabe bleibt der Versatz der Datei
    /// (Tage zwischen dem Tag von `createdAt` und `startDate`) ab heute erhalten. Nicht lesbare Werte bleiben, wie sie sind.
    /// #229 AC-33: fester Zeitpunkt der App-Uhr (`uitest-now`); `nil` = echte Zeit. Setzt `KetteUITestCase.festeUhr`.
    static var referenzZeit: Date?

    private static func movedStart(_ start: String, createdAt: String?, daysAgo: Int?) -> String {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!
        let parse = DateFormatter()
        parse.calendar = utc
        parse.timeZone = utc.timeZone
        parse.locale = Locale(identifier: "en_US_POSIX")
        parse.dateFormat = "yyyy-MM-dd"
        var offset = -(daysAgo ?? 0)
        if daysAgo == nil {
            guard let created = createdAt.flatMap({ parse.date(from: String($0.prefix(10))) }),
                  let startDay = parse.date(from: start),
                  let days = utc.dateComponents([.day], from: created, to: startDay).day else { return start }
            offset = days
        }
        let cal = Calendar.current
        guard let day = cal.date(byAdding: .day, value: offset, to: cal.startOfDay(for: referenzZeit ?? Date())) else { return start }
        let c = cal.dateComponents([.year, .month, .day], from: day)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    private func item(from value: Any?, at path: String) throws -> Item {
        guard var delivery = value as? [String: Any] else {
            throw ChainError("\(fileName): Schluessel \(path) fehlt oder ist kein Objekt")
        }
        guard let items = delivery["items"] as? [[String: Any]], let first = items.first,
              let itemId = first["itemId"] as? String, !itemId.isEmpty else {
            throw ChainError("\(fileName): \(path).items[0].itemId fehlt")
        }
        delivery["deliveryId"] = UUID().uuidString.lowercased()
        let createdAt = delivery["createdAt"] as? String
        delivery["items"] = items.map { entry -> [String: Any] in
            guard let start = entry["startDate"] as? String else { return entry }
            var moved = entry
            moved["startDate"] = Self.movedStart(start, createdAt: createdAt, daysAgo: startDaysAgo)
            return moved
        }
        guard let data = try? JSONSerialization.data(withJSONObject: delivery) else {
            throw ChainError("\(fileName): \(path) laesst sich nicht als JSON schreiben")
        }
        return Item(json: String(decoding: data, as: UTF8.self), itemId: itemId,
                    withdrawalJSON: withdrawal(itemId: itemId, from: delivery))
    }

    /// #233 (E10): Ruecknahme zu `itemId` mit frischer `deliveryId`: `withdraw.delivery` des Paares, wenn sie dieser `itemId`
    /// gilt; sonst aus `delivery` abgeleitet (Fassung `/1`, `kind: withdrawal`, `source` und `createdAt` der Lieferung).
    private func withdrawal(itemId: String, from delivery: [String: Any]) -> String {
        var result: [String: Any]
        if let own = (root["withdraw"] as? [String: Any])?["delivery"] as? [String: Any],
           let first = (own["items"] as? [[String: Any]])?.first, first["itemId"] as? String == itemId {
            result = own
        } else {
            result = ["format": "hhhaven.delivery/1", "source": delivery["source"] ?? "claude",
                      "createdAt": delivery["createdAt"] ?? "", "why": "Aufraeumen nach dem UI-Test.",
                      "items": [["kind": "withdrawal", "itemId": itemId]]]
        }
        result["deliveryId"] = UUID().uuidString.lowercased()
        guard let data = try? JSONSerialization.data(withJSONObject: result) else { return "" }
        return String(decoding: data, as: UTF8.self)
    }

    /// #233 (AC-G-39): eine Ruecknahme aller `itemId` aller Paare mit `delivery` (Aufraeumen im Aufbau der UI-Tests): Umschlag
    /// wie `Item.withdrawalJSON` (Fassung `/1`, frische `deliveryId`), je `itemId` ein Eintrag `kind: withdrawal`.
    static func withdrawalOfAllPairsJSON() -> String {
        let ids = Array(Set(allFiles.compactMap { try? ChainDelivery($0) }.flatMap(\.allItemIds))).sorted()
        let delivery: [String: Any] = ["format": "hhhaven.delivery/1", "deliveryId": UUID().uuidString.lowercased(),
                                       "source": "claude", "createdAt": "2026-12-07T10:00:00Z", "why": "Aufraeumen vor dem UI-Test.",
                                       "items": ids.map { ["kind": "withdrawal", "itemId": $0] }]
        guard let data = try? JSONSerialization.data(withJSONObject: delivery) else { return "" }
        return String(decoding: data, as: UTF8.self)
    }

    /// #233 (AC-G-39): alle `itemId` eines Paares (Grundfassung, Varianten, Aktualisierung), z. B. zum Aufraeumen.
    var allItemIds: [String] {
        var deliveries: [Any?] = [root["delivery"], (root["update"] as? [String: Any])?["delivery"]]
        deliveries += ((root["variants"] as? [[String: Any]]) ?? []).map { $0["delivery"] }
        let ids = deliveries.compactMap { ($0 as? [String: Any])?["items"] as? [[String: Any]] }
            .flatMap { $0 }.compactMap { $0["itemId"] as? String }
        return Array(Set(ids)).sorted()
    }
}
