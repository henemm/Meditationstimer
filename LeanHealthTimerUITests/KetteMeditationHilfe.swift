//
//  KetteMeditationHilfe.swift
//  LeanHealthTimerUITests
//
//  #235 (#229 Schnitt 3, Wirkungsnachweis Meditation). Spec: DOCS/specs/features/feature-229-3-wirkungsnachweis-meditation.md.
//  Gemeinsame Hilfen der Klassen `KetteMeditation…UITests`: Lieferungen kommen nur aus den Paar-Dateien unter
//  `Contracts/deliveries/vertrag/` (ueber `ChainDelivery`, unveraendert bis auf `deliveryId`); nur die Aufraeum-Ruecknahme
//  (`kind: withdrawal`) wird hier gebaut. Keine Pruefung auf festen sichtbaren Text (CI laeuft englisch): nur Kennungen,
//  `accessibilityValue` und Werte aus den Paar-Dateien.
//
//  Knoepfe ohne Kennung (Stand AtemView): Start-Knopf der Zeile (nur accessibilityLabel) und "Beenden" der laufenden
//  Sitzung. Beide werden ueber ihre Lage gefunden (siehe `meditationStartFrame`, `meditationEndFrame`).
//

import XCTest

typealias KetteJson = [String: Any]

// MARK: - Lage-Suche ohne Text (auch fuer MeditationSatzUITests und MeditationSperrbildschirmUITests)

extension XCUIApplication {
    /// Element mit Kennung, gleich welcher Art.
    func meditationElement(_ id: String) -> XCUIElement {
        descendants(matching: .any).matching(identifier: id).firstMatch
    }

    /// Alle Elemente des Baums als Schnappschuss (ein Abruf, schnell).
    private func meditationSnapshots() -> [XCUIElementSnapshot] {
        guard let root = try? snapshot() else { return [] }
        var out: [XCUIElementSnapshot] = []
        func walk(_ node: XCUIElementSnapshot) {
            out.append(node)
            node.children.forEach(walk)
        }
        walk(root)
        return out
    }

    /// Tippt auf die Mitte eines Rahmens (Bildschirmkoordinate).
    func meditationTap(_ frame: CGRect) {
        coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: frame.midX, dy: frame.midY)).tap()
    }

    /// Start-Knopf einer Zeile "Meditationen": hat keine eigene Kennung; XCUITest meldet als Kennung den Symbolnamen
    /// `play.fill` (oder leer). Kleiner runder Knopf rechts neben dem Titel derselben Zeile (Titel = gelieferter Name).
    func meditationStartFrame(rowTitle title: XCUIElement) -> CGRect? {
        let t = title.frame
        return meditationSnapshots()
            .filter { $0.elementType == .button && ($0.identifier.isEmpty || $0.identifier == "play.fill")
                && abs($0.frame.midY - t.midY) < 40 && $0.frame.minX >= t.maxX && $0.frame.width <= 80 && $0.frame.width > 0 }
            .max { $0.frame.minX < $1.frame.minX }?.frame
    }

    /// Diagnose: Knoepfe in Hoehe einer Zeile (Kennung, Rahmen), fuer Fehlermeldungen.
    func meditationButtonsNear(_ title: XCUIElement) -> String {
        let t = title.frame
        return meditationSnapshots().filter { $0.elementType == .button && abs($0.frame.midY - t.midY) < 80 }
            .map { "[\($0.identifier)|\(Int($0.frame.minX)),\(Int($0.frame.minY)) \(Int($0.frame.width))x\(Int($0.frame.height))]" }
            .joined(separator: " ") + " Titel \(t)"
    }

    /// Knopf "Beenden" der laufenden Sitzung: hat keine Kennung. Breiter Knopf ohne Kennung unmittelbar unter dem Ring
    /// (unter dem untersten Sitzungs-Element mit Kennung), horizontal mittig, oberhalb der Tab-Leiste.
    func meditationEndFrame() -> CGRect? {
        let all = meditationSnapshots()
        let anchorIds: Set<String> = ["atem.session.remaining", "atem.session.circle", "atem.session.phaseRing",
                                      "atem.session.holdTap", "atem.session.sectionText", "atem.session.roundLabel",
                                      "atem.session.heldLabel", "atem.session.phaseIcon", "atem.session.sectionLabel"]
        let anchors = all.filter { anchorIds.contains($0.identifier) }
        guard let bottom = anchors.map({ $0.frame.maxY }).max() else { return nil }
        let ring = anchors.first { ["atem.session.remaining", "atem.session.circle", "atem.session.phaseRing",
                                    "atem.session.holdTap"].contains($0.identifier) }?.frame ?? anchors[0].frame
        let tabTop = all.first { $0.elementType == .tabBar }?.frame.minY ?? .greatestFiniteMagnitude
        return all
            .filter { $0.elementType == .button && $0.identifier.isEmpty && $0.frame.width >= 50 && $0.frame.height >= 30
                && $0.frame.minY >= bottom - 2 && $0.frame.minY - bottom < 220 && abs($0.frame.midX - ring.midX) < 60
                && $0.frame.maxY <= tabTop }
            .min { $0.frame.minY < $1.frame.minY }?.frame
    }

    /// Wartet bis zu `timeout` Sekunden auf den Knopf "Beenden" (ueber die Lage) und gibt seinen Rahmen zurueck.
    func waitForMeditationEndFrame(timeout: TimeInterval) -> CGRect? {
        let end = Date().addingTimeInterval(timeout)
        repeat {
            if let frame = meditationEndFrame() { return frame }
            _ = meditationElement("atem.session.liveStep").waitForExistence(timeout: 0.5)
        } while Date() < end
        return nil
    }
}

// MARK: - Basis der Klassen KetteMeditation…UITests

class KetteMeditationBasis: XCTestCase {
    var app: XCUIApplication!
    /// Eingespeiste itemIds; der Teardown nimmt sie zurueck.
    var usedItemIds: [String] = []
    /// Zusaetzliche Startargumente (z. B. `uitest-disk-store`) fuer jeden Start dieser Klasse.
    var launchExtras: [String] = []
    private static var cleanedClasses: Set<String> = []

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        let key = String(describing: type(of: self))
        if !KetteMeditationBasis.cleanedClasses.contains(key) {
            KetteMeditationBasis.cleanedClasses.insert(key)
            let ids = Self.allMeditationItemIds()
            if !ids.isEmpty { withdraw(ids) }  // Reste frueherer Laeufe, damit Namen in der Liste eindeutig sind
        }
    }

    override func tearDown() {
        if !usedItemIds.isEmpty, app != nil {
            withdraw(usedItemIds)
            usedItemIds = []
        }
        super.tearDown()
    }

    // MARK: Paar-Dateien

    /// Inhalt einer Datei im Ordner der Paar-Dateien.
    static func pairObject(_ fileName: String) -> KetteJson? {
        let url = ChainDelivery.directory().appendingPathComponent(fileName)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return (try? JSONSerialization.jsonObject(with: data)) as? KetteJson
    }

    /// Alle Paar-Dateien der Meditation: Kopf `area: meditation` und Werkzeug `breath_create` (Erinnerungen sind
    /// ebenfalls `area: meditation`, aber `reminder_create`, und gehoeren nicht dazu).
    static func meditationPairFiles() -> [String] {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: ChainDelivery.directory().path)) ?? []
        return names.filter { name in
            guard name.hasSuffix(".json"), let object = pairObject(name) else { return false }
            return object["area"] as? String == "meditation" && object["tool"] as? String == "breath_create"
        }.sorted()
    }

    /// Alle itemIds, die in Meditations-Tests auftauchen koennen (Paare, Rasterbeispiele unter valid/, Bestandstests).
    static func allMeditationItemIds() -> [String] {
        var ids: [String] = []
        func add(_ delivery: Any?) {
            for item in ((delivery as? KetteJson)?["items"] as? [KetteJson]) ?? [] {
                if let id = item["itemId"] as? String, !ids.contains(id) { ids.append(id) }
            }
        }
        for name in meditationPairFiles() {
            guard let object = pairObject(name) else { continue }
            add(object["delivery"])
            add((object["update"] as? KetteJson)?["delivery"])
        }
        let valid = ChainDelivery.directory().deletingLastPathComponent().appendingPathComponent("valid")
        let files = (try? FileManager.default.contentsOfDirectory(atPath: valid.path)) ?? []
        for name in files where name.hasPrefix("breath") && name.hasSuffix(".json") {
            if let data = try? Data(contentsOf: valid.appendingPathComponent(name)),
               let object = (try? JSONSerialization.jsonObject(with: data)) as? KetteJson { add(object["delivery"]) }
        }
        for id in ["claude.wim-hof-sperrbildschirm-202", "claude.zazen-kurz-sperrbildschirm-202"] where !ids.contains(id) {
            ids.append(id)
        }
        return ids
    }

    /// Erstes Element einer Lieferung (Inhalt der Meditation).
    func content(_ item: ChainDelivery.Item, file: StaticString = #filePath, line: UInt = #line) throws -> KetteJson {
        let object = try XCTUnwrap(try JSONSerialization.jsonObject(with: Data(item.json.utf8)) as? KetteJson,
                                   file: file, line: line)
        return try XCTUnwrap((object["items"] as? [KetteJson])?.first, "Lieferung ohne items", file: file, line: line)
    }

    func itemName(_ item: ChainDelivery.Item, file: StaticString = #filePath, line: UInt = #line) throws -> String {
        try XCTUnwrap(try content(item)["name"] as? String, "Lieferung ohne name", file: file, line: line)
    }

    func sections(_ c: KetteJson) -> [KetteJson] { (c["sections"] as? [KetteJson]) ?? [] }

    /// Ausgerollte Abschnittszahl: Abschnitte x Folge-Runden; flache Uebung = 1.
    func resolvedCount(_ c: KetteJson) -> Int {
        let list = sections(c)
        return list.isEmpty ? 1 : list.count * max((c["rounds"] as? Int) ?? 1, 1)
    }

    /// Sekunden einer Atemrunde (flach: oberste Ebene; sonst Abschnitt `index`).
    func roundSeconds(_ c: KetteJson, section index: Int? = nil) -> Int {
        let source = index.map { sections(c)[$0] } ?? c
        return ["inhaleSeconds", "holdInSeconds", "exhaleSeconds", "holdOutSeconds"].reduce(0) { $0 + ((source[$1] as? Int) ?? 0) }
    }

    /// Erster Abschnitt, in dem sich `key` zwischen Basis und Variante unterscheidet.
    func firstDifference(_ base: KetteJson, _ variant: KetteJson, key: String) -> Int? {
        let a = sections(base), b = sections(variant)
        for i in 0..<max(a.count, b.count) {
            let x = i < a.count ? a[i][key] : nil, y = i < b.count ? b[i][key] : nil
            if !same(x, y) { return i }
        }
        return nil
    }

    func same(_ x: Any?, _ y: Any?) -> Bool {
        switch (x, y) {
        case (nil, nil): return true
        case let (a?, b?): return (a as AnyObject).isEqual(b)
        default: return false
        }
    }

    // MARK: Glocken (erwartet laut Paar-Datei)

    /// Glocken am Anfang eines Abschnitts: `bell.atStart` true -> ein `takt` (soft oder normal), sonst keine.
    func expectedStartBells(_ section: KetteJson) -> [String] {
        guard let bell = section["bell"] as? KetteJson, bell["atStart"] as? Bool == true else { return [] }
        return [bell["soft"] as? Bool == true ? "takt:soft" : "takt:normal"]
    }

    /// Zahl der Intervallglocken eines Stille-Abschnitts: k * everyMinutes * 60 < seconds, k >= 1.
    func intervalBellCount(_ section: KetteJson) -> Int {
        guard let bell = section["bell"] as? KetteJson, let every = bell["everyMinutes"] as? Int, every > 0,
              let seconds = section["seconds"] as? Int else { return 0 }
        return max(0, Int(ceil(Double(seconds) / Double(every * 60))) - 1)
    }

    /// Alle Glocken eines vollstaendigen Ablaufs in Reihenfolge.
    func expectedAllBells(_ c: KetteJson) -> [String] {
        var out: [String] = []
        for section in sections(c) {
            out += expectedStartBells(section)
            let soft = (section["bell"] as? KetteJson)?["soft"] as? Bool == true
            out += Array(repeating: soft ? "takt:soft" : "takt:normal", count: intervalBellCount(section))
        }
        return out
    }

    /// Gesamtdauer der Stille-Abschnitte in Sekunden.
    func silenceSeconds(_ c: KetteJson) -> Int { sections(c).reduce(0) { $0 + (($1["seconds"] as? Int) ?? 0) } }

    // MARK: Start, Lieferung, Ruecknahme

    func launch(delivery: String? = nil, dismissHealth: Bool = true, extra: [String] = []) {
        if app.state != .notRunning { app.terminate() }
        app.launchArguments = ["enable-testing"] + launchExtras + extra
        app.launchEnvironment = [:]
        if let delivery {
            app.launchArguments.append("uitest-claude-apply")
            app.launchEnvironment["UITEST_CLAUDE_DELIVERY"] = delivery
        }
        app.launch()
        if dismissHealth { app.dismissHealthSheetIfAny() }
    }

    func json(_ object: KetteJson) -> String {
        String(decoding: (try? JSONSerialization.data(withJSONObject: object)) ?? Data(), as: UTF8.self)
    }

    /// Aufraeumen: Ruecknahme per Lieferung (`kind: withdrawal`), App danach beendet.
    func withdraw(_ ids: [String]) {
        launch(delivery: json(["format": "hhhaven.delivery/1", "deliveryId": UUID().uuidString.lowercased(), "source": "claude",
                               "createdAt": "2026-12-07T10:00:00Z", "why": "UI-Test Ruecknahme",
                               "items": ids.map { ["kind": "withdrawal", "itemId": $0] as KetteJson }]),
               dismissHealth: false)
        _ = app.tabBars.firstMatch.waitForExistence(timeout: 30)
        app.terminate()
    }

    /// Speist `item` ein und oeffnet den Reiter mit der Liste "Meditationen".
    func deliver(_ item: ChainDelivery.Item, extra: [String] = [], file: StaticString = #filePath, line: UInt = #line) {
        if !usedItemIds.contains(item.itemId) { usedItemIds.append(item.itemId) }
        launch(delivery: item.json, extra: extra)
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 30), "Tab-Leiste erscheint nicht", file: file, line: line)
        app.tabBars.buttons.element(boundBy: 0).tap()
    }

    /// Wie `deliver`, vorher wird dieselbe itemId zurueckgenommen (Basis und Variante teilen die itemId).
    func deliverFresh(_ item: ChainDelivery.Item, file: StaticString = #filePath, line: UInt = #line) {
        withdraw([item.itemId])
        deliver(item, file: file, line: line)
    }

    // MARK: Liste

    func rowInfo(_ name: String) -> XCUIElement { app.meditationElement("atem.row.\(name).info") }
    func rowSymbol(_ name: String) -> XCUIElement { app.meditationElement("atem.row.\(name).symbol") }
    func rowInfoText(_ name: String) -> XCUIElement { app.meditationElement("atem.row.\(name).infoText") }

    /// Blaettert, bis `element` existiert und antippbar ist.
    @discardableResult
    func scrollTo(_ element: XCUIElement, timeout: TimeInterval = 20) -> Bool {
        _ = element.waitForExistence(timeout: timeout)
        for _ in 0..<12 where !(element.exists && element.isHittable) { app.swipeUp() }
        return element.exists && element.isHittable
    }

    /// Titel der Zeile (gelieferter Name); scheitert, wenn die Lieferung nicht angenommen wurde.
    @discardableResult
    func rowTitle(_ name: String, file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        let title = app.staticTexts[name].firstMatch
        XCTAssertTrue(scrollTo(title, timeout: 30), "Meditation '\(name)' fehlt in der Liste 'Meditationen'", file: file, line: line)
        return title
    }

    // MARK: Sitzung

    var liveStep: XCUIElement { app.meditationElement("atem.session.liveStep") }
    var sectionLabel: XCUIElement { app.meditationElement("atem.session.sectionLabel") }
    var sectionText: XCUIElement { app.meditationElement("atem.session.sectionText") }
    var remaining: XCUIElement { app.meditationElement("atem.session.remaining") }
    var roundLabel: XCUIElement { app.meditationElement("atem.session.roundLabel") }
    var bellMarks: XCUIElementQuery {
        app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'atem.session.bellMark.'"))
    }

    /// Startet die Meditation `name` (Start-Knopf ueber die Lage) und wartet auf die laufende Sitzung.
    func start(_ name: String, file: StaticString = #filePath, line: UInt = #line) throws {
        let title = rowTitle(name, file: file, line: line)
        let frame = try XCTUnwrap(app.meditationStartFrame(rowTitle: title), "Start-Knopf neben '\(name)' fehlt: \(app.meditationButtonsNear(title))",
                                  file: file, line: line)
        app.meditationTap(frame)
        app.handleProgramStartHealthPrompts()
        app.dismissHealthSheetIfAny(until: liveStep)
        XCTAssertTrue(liveStep.waitForExistence(timeout: 30), "Sitzung startet nicht (atem.session.liveStep fehlt)",
                      file: file, line: line)
    }

    /// Beendet die laufende Sitzung ueber den Knopf "Beenden" (Lage) und wartet, bis sie geschlossen ist.
    func endSession(file: StaticString = #filePath, line: UInt = #line) {
        guard let frame = app.waitForMeditationEndFrame(timeout: 10) else {
            XCTFail("Knopf 'Beenden' der Sitzung nicht gefunden", file: file, line: line)
            return
        }
        app.meditationTap(frame)
        XCTAssertTrue(waitUntilGone(liveStep, timeout: 15), "Sitzung bleibt nach 'Beenden' offen", file: file, line: line)
    }

    /// Wartet ohne Schlaf-Aufruf (umgekehrte Erwartung).
    func pause(_ seconds: TimeInterval) {
        guard seconds > 0 else { return }
        let never = XCTestExpectation(description: "Wartezeit")
        never.isInverted = true
        _ = XCTWaiter().wait(for: [never], timeout: seconds)
    }

    func waitUntilGone(_ element: XCUIElement, timeout: TimeInterval) -> Bool {
        let exp = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: element)
        return XCTWaiter().wait(for: [exp], timeout: timeout) == .completed
    }

    /// Label, sonst Wert eines Elements.
    func currentLabel(_ element: XCUIElement) -> String? {
        guard let snap = try? element.snapshot() else { return nil }
        if !snap.label.isEmpty { return snap.label }
        return snap.value as? String
    }

    /// Wartet, bis `condition` erfuellt ist; gibt die vergangene Zeit zurueck (nil bei Zeitablauf).
    func measure(timeout: TimeInterval, _ condition: () -> Bool) -> TimeInterval? {
        let begin = Date()
        repeat {
            if condition() { return Date().timeIntervalSince(begin) }
            pause(0.1)
        } while Date().timeIntervalSince(begin) < timeout
        return nil
    }

    /// Restzeit "m:ss" der Ringmitte in Sekunden.
    func remainingSeconds() -> Int? {
        guard let label = currentLabel(remaining),
              let match = label.range(of: #"\d{1,3}:\d{2}"#, options: .regularExpression) else { return nil }
        let parts = label[match].split(separator: ":").compactMap { Int($0) }
        return parts.count == 2 ? parts[0] * 60 + parts[1] : nil
    }

    /// Erste Zahl der Rundenzeile (laufende Runde), ohne festen Text.
    func roundNumber() -> Int? {
        guard let label = currentLabel(roundLabel), let r = label.range(of: #"\d+"#, options: .regularExpression) else { return nil }
        return Int(label[r])
    }

    // MARK: Pruefelement atem.session.liveStep

    func liveRaw() -> String? {
        guard liveStep.exists, let snap = try? liveStep.snapshot() else { return nil }
        return snap.value as? String
    }

    /// Felder des Pruefelements (`kind`, `section`, `total`, `ended`, neu `bells`); leere Werte bleiben erhalten.
    func liveFields() -> [String: String]? {
        guard let raw = liveRaw() else { return nil }
        var out: [String: String] = [:]
        for pair in raw.split(separator: "|", omittingEmptySubsequences: true) {
            let kv = pair.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false).map(String.init)
            if kv.count == 2 { out[kv[0]] = kv[1] }
        }
        return out
    }

    /// Klangprotokoll (`bells=`): nil, wenn das Feld fehlt; sonst die Glocken in Reihenfolge.
    func bells() -> [String]? {
        guard let value = liveFields()?["bells"] else { return nil }
        return value.split(separator: ",").map(String.init)
    }

    /// Wartet, bis das Pruefelement alle `expected`-Felder traegt.
    func expectLive(_ expected: [String: String], within timeout: TimeInterval, _ what: String,
                    file: StaticString = #filePath, line: UInt = #line) {
        let ok = measure(timeout: timeout) { liveFields().map { f in expected.allSatisfy { f[$0.key] == $0.value } } ?? false }
        if ok == nil {
            XCTFail("\(what): erwartet \(expected.sorted { $0.key < $1.key }), ist: \(liveRaw() ?? "Pruefelement fehlt")",
                    file: file, line: line)
        }
    }

    /// Wartet, bis das Klangprotokoll genau `expected` zeigt.
    func expectBells(_ expected: [String], within timeout: TimeInterval, _ what: String,
                     file: StaticString = #filePath, line: UInt = #line) {
        if measure(timeout: timeout, { bells() == expected }) == nil {
            XCTFail("\(what): Klangprotokoll soll bells=\(expected.joined(separator: ",")) sein, Pruefelement: "
                    + (liveRaw() ?? "fehlt"), file: file, line: line)
        }
    }

    /// Gesamtzahl der Abschnitte laut Pruefelement (`section=x/N`).
    func liveSectionTotal() -> Int? {
        guard let section = liveFields()?["section"], let total = section.split(separator: "/").last else { return nil }
        return Int(total)
    }
}
