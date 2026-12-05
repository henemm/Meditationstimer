//
//  IntroTextTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #168: Einstiegstext, reine Logik. Spec: DOCS/specs/features/feature-168-einstiegstext.md (AC-1, AC-2).
//

import XCTest
@testable import Lean_Health_Timer

final class IntroTextTests: XCTestCase {

    // MARK: - AC-1 Normalisierung

    /// Verhalten: Leerzeichen und Zeilenumbrueche an den Raendern werden entfernt.
    func testNormalizedTrimsWhitespace() {
        XCTAssertEqual(IntroText.normalized("  Spüre den Atem.  "), "Spüre den Atem.")
        XCTAssertEqual(IntroText.normalized("\n Spüre den Atem.\n"), "Spüre den Atem.")
    }

    /// Verhalten: Leer, nur Leerzeichen oder nur Zeilenumbrueche ergibt keine Anzeige.
    func testNormalizedEmptyOrWhitespaceIsNil() {
        XCTAssertNil(IntroText.normalized(""))
        XCTAssertNil(IntroText.normalized("   "))
        XCTAssertNil(IntroText.normalized("\n\n"))
        XCTAssertNil(IntroText.normalized(" \n \n "))
    }

    /// Verhalten: Leerzeichen und Umbruch innerhalb des Satzes bleiben unveraendert.
    func testNormalizedKeepsInnerText() {
        XCTAssertEqual(IntroText.normalized("Spüre  den\nAtem."), "Spüre  den\nAtem.")
        XCTAssertEqual(IntroText.normalized("  Eins zwei\n\ndrei  "), "Eins zwei\n\ndrei")
    }

    // MARK: - AC-2 Zeichengrenze

    /// Verhalten: Die Grenze betraegt 140 Zeichen.
    func testMaxLengthIs140() {
        XCTAssertEqual(IntroText.maxLength, 140)
    }

    /// Verhalten: Genau 140 Zeichen bleiben unveraendert.
    func testNormalizedKeepsExactly140() {
        let text = String(repeating: "a", count: 140)
        XCTAssertEqual(IntroText.normalized(text), text)
    }

    /// Verhalten: 141 und 300 Zeichen werden auf genau 140 gekuerzt.
    func testNormalizedCutsTo140() {
        XCTAssertEqual(IntroText.normalized(String(repeating: "a", count: 141))?.count, 140)
        XCTAssertEqual(IntroText.normalized(String(repeating: "b", count: 300))?.count, 140)
        XCTAssertEqual(IntroText.normalized(String(repeating: "b", count: 300)), String(repeating: "b", count: 140))
    }

    /// Verhalten: Gezaehlt werden Zeichen, nicht Bytes; Emoji und Umlaute am Rand werden nicht zerschnitten.
    func testNormalizedCountsCharactersNotBytes() {
        let emoji = String(repeating: "🧘", count: 140)
        XCTAssertEqual(IntroText.normalized(emoji), emoji)
        let umlauts = String(repeating: "ü", count: 140)
        XCTAssertEqual(IntroText.normalized(umlauts), umlauts)
        let tooLong = String(repeating: "a", count: 139) + "🧘" + "xyz"
        let cut = IntroText.normalized(tooLong)
        XCTAssertEqual(cut?.count, 140)
        XCTAssertEqual(cut, String(repeating: "a", count: 139) + "🧘")
    }

    /// Verhalten: Beim Tippen bleibt ein endendes Leerzeichen stehen (nur die Laenge wird begrenzt).
    func testClampedKeepsTrailingSpace() {
        XCTAssertEqual(IntroText.clamped("Spüre "), "Spüre ")
        XCTAssertEqual(IntroText.clamped(" Spüre"), " Spüre")
        XCTAssertEqual(IntroText.clamped(String(repeating: "a", count: 200)).count, 140)
    }
}
