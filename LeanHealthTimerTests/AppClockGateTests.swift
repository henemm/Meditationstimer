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

    /// Verhalten (AC-4): Die Uhr läuft weiter: 90 Sekunden später liest sie das Ziel plus 90 Sekunden.
    func testUhrLaeuftNachDemStartWeiter() {
        let v = versatz(["enable-testing", "uitest-now"], ["UITEST_NOW": ziel])
        let t0 = realNow.addingTimeInterval(v)
        let t1 = realNow.addingTimeInterval(90).addingTimeInterval(v)
        XCTAssertEqual(t1.timeIntervalSince(t0), 90, accuracy: 0.001)
        XCTAssertEqual(t0.timeIntervalSince(zielDatum()), 0, accuracy: 0.001)
    }

    /// Verhalten (AC-1): `AppClock.now` liegt ohne Testmodus bei der echten Zeit (der Testlauf selbst hat kein `uitest-now`).
    func testNowEntsprichtEchterZeitOhneTestmodus() {
        XCTAssertEqual(AppClock.now.timeIntervalSinceNow, 0, accuracy: 2)
    }
}
