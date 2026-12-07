//
//  ChainDelivery.swift
//  LeanHealthTimerUITests
//
//  #177 (S9/11), Spec DOCS/specs/features/feature-177-karte-woche.md, Abschnitt "Kette".
//  Liest eine Paar-Datei unter Contracts/deliveries/vertrag/ (Pfad aus #filePath) und gibt `delivery`,
//  `variants[name].delivery`, `update.delivery` bzw. `withdraw.delivery` als JSON-Text fuer
//  `UITEST_CLAUDE_DELIVERY` weiter. Kein UI-Test baut eine Lieferung von Hand.
//
//  Einzige Aenderung gegenueber der Datei: `deliveryId` bekommt je Aufruf eine frische Kennung (wie die vorhandenen
//  UI-Tests; die App darf eine schon verarbeitete Lieferung nicht als Duplikat ueberspringen). `itemId`, Inhalt und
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
    /// #233 Schnitt 1 (E3), Platzhalter der roten Phase: Wert wird nur gemerkt, noch nicht auf `startDate` angewendet.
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

    private func item(from value: Any?, at path: String) throws -> Item {
        guard var delivery = value as? [String: Any] else {
            throw ChainError("\(fileName): Schluessel \(path) fehlt oder ist kein Objekt")
        }
        guard let items = delivery["items"] as? [[String: Any]], let first = items.first,
              let itemId = first["itemId"] as? String, !itemId.isEmpty else {
            throw ChainError("\(fileName): \(path).items[0].itemId fehlt")
        }
        delivery["deliveryId"] = UUID().uuidString.lowercased()
        guard let data = try? JSONSerialization.data(withJSONObject: delivery) else {
            throw ChainError("\(fileName): \(path) laesst sich nicht als JSON schreiben")
        }
        return Item(json: String(decoding: data, as: UTF8.self), itemId: itemId)
    }
}
