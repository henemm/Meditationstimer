// #229 AC-31 / AC-1: Der Testfühler ist nur mit dem Startargument "enable-testing" aktiv.

import XCTest
@testable import Lean_Health_Timer

final class TestProbeGateTests: XCTestCase {

    /// Verhalten: Ohne Startargument ist der Testfühler aus.
    func testOhneStartargumentNichtAktiv() {
        XCTAssertFalse(TestProbe.isActive(arguments: []))
        XCTAssertFalse(TestProbe.isActive(arguments: ["x"]))
    }

    /// Verhalten: Mit "enable-testing" ist der Testfühler an.
    func testMitEnableTestingAktiv() {
        XCTAssertTrue(TestProbe.isActive(arguments: ["a", "enable-testing"]))
    }

    /// Verhalten: Nur der exakte Name zählt.
    func testNurExakterName() {
        XCTAssertFalse(TestProbe.isActive(arguments: ["enable-testing-x"]))
    }
}
