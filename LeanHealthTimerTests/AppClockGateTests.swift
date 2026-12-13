// #229 AC-33 / AC-1 bis AC-4: Die einstellbare App-Uhr ist nur im Testmodus aktiv und läuft nach dem Start weiter.

import XCTest
@testable import Lean_Health_Timer

final class AppClockGateTests: XCTestCase {

    private let realNow = Date(timeIntervalSince1970: 1_800_000_000)
    private let ziel = "2026-12-08T20:00:00+01:00"

    private func zielDatum() -> Date { ISO8601DateFormatter().date(from: ziel)! }

    private func versatz(_ args: [String], _ env: [String: String]) -> TimeInterval {
        AppClock.offset(arguments: args, environment: env, realNow: realNow)
    }

    /// Verhalten (AC-1): Ohne Startargumente läuft die App mit der echten Zeit.
    func testOhneArgumenteVersatzNull() {
        XCTAssertEqual(versatz([], ["UITEST_NOW": ziel]), 0)
    }

    /// Verhalten (AC-2): `uitest-now` allein, ohne `enable-testing`, ändert die Uhr nicht.
    func testUitestNowOhneEnableTestingVersatzNull() {
        XCTAssertEqual(versatz(["uitest-now"], ["UITEST_NOW": ziel]), 0)
    }

    /// Verhalten (AC-2): `enable-testing` allein, ohne `uitest-now`, ändert die Uhr nicht.
    func testEnableTestingOhneUitestNowVersatzNull() {
        XCTAssertEqual(versatz(["enable-testing"], ["UITEST_NOW": ziel]), 0)
    }

    /// Verhalten (AC-3): Fehlt die Umgebungsvariable, bleibt die echte Zeit.
    func testUitestNowFehlendVersatzNull() {
        XCTAssertEqual(versatz(["enable-testing", "uitest-now"], [:]), 0)
    }

    /// Verhalten (AC-3): Eine leere Umgebungsvariable lässt die echte Zeit.
    func testUitestNowLeerVersatzNull() {
        XCTAssertEqual(versatz(["enable-testing", "uitest-now"], ["UITEST_NOW": ""]), 0)
    }

    /// Verhalten (AC-3): Kein gültiges Datum lässt die echte Zeit (ohne Absturz).
    func testUitestNowUngueltigVersatzNull() {
        XCTAssertEqual(versatz(["enable-testing", "uitest-now"], ["UITEST_NOW": "morgen früh"]), 0)
    }

    /// Verhalten (AC-3): Ein Datum ohne Zeitzone ist mehrdeutig und gilt nicht.
    func testUitestNowOhneZeitzoneVersatzNull() {
        XCTAssertEqual(versatz(["enable-testing", "uitest-now"], ["UITEST_NOW": "2026-12-08T20:00:00"]), 0)
    }

    /// Verhalten (AC-4): Mit allen Bedingungen ist der Versatz Ziel minus echte Zeit.
    func testGueltigerVersatzIstZielMinusEchteZeit() {
        let v = versatz(["enable-testing", "uitest-now"], ["UITEST_NOW": ziel])
        XCTAssertEqual(v, zielDatum().timeIntervalSince(realNow), accuracy: 0.001)
        XCTAssertNotEqual(v, 0)
    }

    /// Verhalten (AC-4, #229 Runde 8 AC-9): Die Uhr läuft weiter: 90 Sekunden später liest `AppClock.now(realNow:offset:)`
    /// das Ziel plus 90 Sekunden (dieselbe Funktion, auf die `AppClock.now` zurückgreift).
    func testUhrLaeuftNachDemStartWeiter() {
        let v = versatz(["enable-testing", "uitest-now"], ["UITEST_NOW": ziel])
        let t0 = AppClock.now(realNow: realNow, offset: v)
        let t1 = AppClock.now(realNow: realNow.addingTimeInterval(90), offset: v)
        XCTAssertEqual(t1.timeIntervalSince(t0), 90, accuracy: 0.001)
        XCTAssertEqual(t0.timeIntervalSince(zielDatum()), 0, accuracy: 0.001)
    }

    /// Verhalten (#229 Runde 8 AC-9): `now(realNow:offset:)` mit festem `realNow`: positiver Versatz verschiebt nach vorn,
    /// Versatz null lässt die echte Zeit, ein ungültiger Start ergibt Versatz 0 und damit die echte Zeit.
    func testNowMitFestemRealNowUndVersatz() {
        XCTAssertEqual(AppClock.now(realNow: realNow, offset: 3_600), realNow.addingTimeInterval(3_600))
        XCTAssertEqual(AppClock.now(realNow: realNow, offset: 0), realNow)
        let ungueltig = versatz(["enable-testing", "uitest-now"], ["UITEST_NOW": "morgen früh"])
        XCTAssertEqual(ungueltig, 0)
        XCTAssertEqual(AppClock.now(realNow: realNow, offset: ungueltig), realNow)
    }

    /// Verhalten (AC-1, #229 Runde 8 AC-9): `AppClock.now` weicht ohne `uitest-now` (der Testlauf hat es nicht) höchstens 1 s
    /// von `Date()` ab.
    func testNowEntsprichtEchterZeitOhneTestmodus() {
        XCTAssertEqual(AppClock.now.timeIntervalSince(Date()), 0, accuracy: 1)
    }

    // MARK: #267 D1 (AC-8): Die neuen Uhr-Stellen laufen ueber `AppClock.now`

    private func quelle(_ pfad: String, file: StaticString = #filePath) throws -> String {
        let url = URL(fileURLWithPath: "\(file)").deletingLastPathComponent().appendingPathComponent("../\(pfad)").standardized
        return try String(contentsOf: url, encoding: .utf8)
    }

    /// Text von `anfang` bis zur naechsten schliessenden Klammer auf Einrueckung `einrueckung` (Rumpf einer Funktion).
    private func rumpf(_ text: String, ab anfang: String, einrueckung: String = "    ") throws -> String {
        let start = try XCTUnwrap(text.range(of: anfang), "Stelle fehlt: \(anfang)")
        let rest = text[start.lowerBound...]
        let ende = rest.range(of: "\n\(einrueckung)}\n")?.upperBound ?? rest.endIndex
        return String(rest[..<ende])
    }

    /// Kopf einer Funktion: alles bis zur oeffnenden Klammer des Rumpfs (Zeilenende nach `) {` oder `) -> Typ {`).
    private func kopf(_ funktion: String) throws -> String {
        let ende = try XCTUnwrap(funktion.range(of: #"\)\s*(->\s*\w+\s*)?\{\n"#, options: .regularExpression), "Kopf nicht gefunden")
        return String(funktion[..<ende.lowerBound])
    }

    /// Verhalten (AC-8): Mit fester App-Uhr tragen Karte, Stufenplan-Tag und Zaehler den Tag der festen Uhr. Der Testlauf hat keine
    /// feste Uhr; deshalb belegt dieser Test die Stellen im Quelltext: `logEntry` nimmt ohne Angabe `AppClock.now`, `submitCard`
    /// und `submitInline` lesen nie `Date()`, der Abgleich nutzt `AppClock.now` als Uhr. (Die Kettenprobe belegt es am Lauf.)
    func testSchreibstellenUndAbgleichNutzenAppClock() throws {
        let manager = try quelle("Services/TrackerManager.swift")
        let signatur = try kopf(try rumpf(manager, ab: "func logEntry("))
        XCTAssertTrue(signatur.contains("timestamp: Date = AppClock.now"), "logEntry: Standardzeitpunkt ist nicht AppClock.now")

        let karte = try quelle("Meditationstimer iOS/Tracker/ChallengeTodayCard.swift")
        for funktion in ["private func submitCard()", "private func submitInline()"] {
            let text = try rumpf(karte, ab: funktion)
            XCTAssertTrue(text.contains("AppClock.now"), "\(funktion): nutzt nicht AppClock.now")
            XCTAssertFalse(text.contains("Date()"), "\(funktion): liest noch die echte Zeit (Date())")
        }

        let sync = try quelle("Meditationstimer iOS/Claude/ClaudeSync.swift")
        let syncKopf = try kopf(try rumpf(sync, ab: "init(account:"))
        XCTAssertTrue(syncKopf.contains("AppClock.now"), "ClaudeSync: Vorgabe der Uhr ist nicht AppClock.now")
        XCTAssertFalse(syncKopf.contains("Date.init"), "ClaudeSync: Vorgabe der Uhr ist noch Date.init")
    }

    /// Verhalten (AC-8, F003): `todayLogs`, `todayTotal` und `quickLog` rechnen mit dem Tag der festen App-Uhr, nie mit `Date()`;
    /// `LevelSelectionView` liest die Zeit nur ueber `AppClock.now` (Vorgabe des Datums, Untertitel, Schreibweg der Stufe).
    func testTagesabfragenUndStufenAuswahlNutzenAppClock() throws {
        let manager = try quelle("Services/TrackerManager.swift")
        let heute = try rumpf(manager, ab: "func todayLogs(")
        XCTAssertTrue(heute.contains("AppClock.now"), "todayLogs: nutzt nicht AppClock.now")
        XCTAssertFalse(heute.contains("Date()"), "todayLogs: liest die echte Zeit (Date())")
        for funktion in ["func todayTotal(", "func quickLog("] {
            let text = try rumpf(manager, ab: funktion)
            XCTAssertFalse(text.contains("Date()"), "\(funktion): liest die echte Zeit (Date())")
            XCTAssertFalse(text.contains("Date.now"), "\(funktion): liest die echte Zeit (Date.now)")
        }
        XCTAssertTrue(try rumpf(manager, ab: "func todayTotal(").contains("todayLogs("), "todayTotal rechnet nicht ueber todayLogs")

        let stufen = try quelle("Meditationstimer iOS/Tracker/LevelSelectionView.swift")
        let schreiben = try rumpf(stufen, ab: "private func logLevel(")
        XCTAssertTrue(schreiben.contains("AppClock.now"), "LevelSelectionView.logLevel: schreibt nicht mit AppClock.now")
        XCTAssertFalse(schreiben.contains("Date()"), "LevelSelectionView.logLevel: liest die echte Zeit (Date())")
        XCTAssertFalse(stufen.contains("Date()"), "LevelSelectionView: liest irgendwo noch die echte Zeit (Date())")
    }
}
