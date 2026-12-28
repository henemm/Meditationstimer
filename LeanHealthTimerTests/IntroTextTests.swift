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

    /// Verhalten: Die Grenze betraegt seit #191 300 Zeichen.
    func testMaxLengthIs300() {
        XCTAssertEqual(IntroText.maxLength, 300)
    }

    /// Verhalten: Genau 300 Zeichen bleiben unveraendert.
    func testNormalizedKeepsExactly300() {
        let text = String(repeating: "a", count: 300)
        XCTAssertEqual(IntroText.normalized(text), text)
    }

    /// Verhalten: 301 und 400 Zeichen werden auf genau 300 gekuerzt.
    func testNormalizedCutsTo300() {
        XCTAssertEqual(IntroText.normalized(String(repeating: "a", count: 301))?.count, 300)
        XCTAssertEqual(IntroText.normalized(String(repeating: "b", count: 400))?.count, 300)
        XCTAssertEqual(IntroText.normalized(String(repeating: "b", count: 400)), String(repeating: "b", count: 300))
    }

    /// Verhalten: Gezaehlt werden Zeichen, nicht Bytes; Emoji und Umlaute am Rand werden nicht zerschnitten.
    func testNormalizedCountsCharactersNotBytes() {
        let emoji = String(repeating: "🧘", count: 300)
        XCTAssertEqual(IntroText.normalized(emoji), emoji)
        let umlauts = String(repeating: "ü", count: 300)
        XCTAssertEqual(IntroText.normalized(umlauts), umlauts)
        let tooLong = String(repeating: "a", count: 299) + "🧘" + "xyz"
        let cut = IntroText.normalized(tooLong)
        XCTAssertEqual(cut?.count, 300)
        XCTAssertEqual(cut, String(repeating: "a", count: 299) + "🧘")
    }

    /// Verhalten: Beim Tippen bleibt ein endendes Leerzeichen stehen (nur die Laenge wird begrenzt).
    func testClampedKeepsTrailingSpace() {
        XCTAssertEqual(IntroText.clamped("Spüre "), "Spüre ")
        XCTAssertEqual(IntroText.clamped(" Spüre"), " Spüre")
        XCTAssertEqual(IntroText.clamped(String(repeating: "a", count: 400)).count, 300)
    }

    // MARK: - #191 AC-3 Groessenstufe

    /// Verhalten: Kurze Saetze (2 Zeichen) erscheinen gross.
    func testSizeShortSentenceIsLarge() {
        XCTAssertEqual(IntroText.size(for: "Om"), .large)
    }

    /// Verhalten: Mittlere Saetze (50 Zeichen) erscheinen normal.
    func testSizeMediumSentenceIsMedium() {
        XCTAssertEqual(IntroText.size(for: String(repeating: "a", count: 50)), .medium)
    }

    /// Verhalten: Lange Saetze (200 Zeichen) erscheinen klein.
    func testSizeLongSentenceIsSmall() {
        XCTAssertEqual(IntroText.size(for: String(repeating: "a", count: 200)), .small)
    }

    /// Verhalten: Die Grenzen liegen genau bei 20 (gross bis einschliesslich) und 80 Zeichen (normal bis einschliesslich).
    func testSizeBoundariesAt20And80() {
        XCTAssertEqual(IntroText.size(for: String(repeating: "a", count: 20)), .large)
        XCTAssertEqual(IntroText.size(for: String(repeating: "a", count: 21)), .medium)
        XCTAssertEqual(IntroText.size(for: String(repeating: "a", count: 80)), .medium)
        XCTAssertEqual(IntroText.size(for: String(repeating: "a", count: 81)), .small)
    }

    /// Verhalten: Gezaehlt werden Zeichen, nicht Bytes (20 Emoji sind noch gross).
    func testSizeCountsCharacters() {
        XCTAssertEqual(IntroText.size(for: String(repeating: "🧘", count: 20)), .large)
    }
}
