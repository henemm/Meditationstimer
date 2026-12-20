//
//  GlockeKlangTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #340: Die Glocke zwischendurch ist ein einzelner Schlag aus `gong-dreimal`.
//  Spec: DOCS/specs/fast/fix-340-intervallglocke.md, AC-1 (Klangname, Datei im Paket) und AC-4 (Messung der Datei).
//
//  Gemessen werden die Dateien aus dem App-Paket. Ob der Klang gefällt, kann kein Test sagen.
//

import XCTest
import AVFoundation
@testable import Lean_Health_Timer

final class GlockeKlangTests: XCTestCase {

    private struct Sound {
        let samples: [Float]
        let rate: Double
        var seconds: Double { Double(samples.count) / rate }
        var peak: Float { samples.reduce(0) { max($0, abs($1)) } }
    }

    private func load(_ name: String) throws -> Sound {
        let url = try XCTUnwrap(Bundle.main.url(forResource: name, withExtension: "caf"), "\(name).caf fehlt im App-Paket")
        let file = try AVAudioFile(forReading: url)
        let buffer = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: file.processingFormat,
                                                    frameCapacity: AVAudioFrameCount(file.length)))
        try file.read(into: buffer)
        let channel = try XCTUnwrap(buffer.floatChannelData)[0]
        let sound = Sound(samples: Array(UnsafeBufferPointer(start: channel, count: Int(buffer.frameLength))),
                          rate: file.processingFormat.sampleRate)
        XCTAssertGreaterThan(sound.peak, 0, "\(name).caf ist stumm")
        return sound
    }

    private func decibel(_ value: Float, to reference: Float) -> Double {
        20 * log10(Double(max(value, 1e-9)) / Double(reference))
    }

    /// Zeitpunkte der Anschläge: Die Hüllkurve (Spitze je 20 ms) springt auf mehr als das Dreifache der vorigen 200 ms und
    /// erreicht mindestens ein Viertel der Gesamtspitze; nach einem Anschlag zählt 0,5 s lang kein weiterer.
    private func strikes(_ sound: Sound) -> [Double] {
        let window = Int(sound.rate / 50)
        let envelope = stride(from: 0, to: sound.samples.count - window + 1, by: window).map { start in
            sound.samples[start..<start + window].reduce(Float(0)) { max($0, abs($1)) }
        }
        let peak = sound.peak
        var found: [Int] = []
        for i in envelope.indices {
            let before = envelope[max(0, i - 10)..<i].max() ?? 0
            guard envelope[i] > peak / 4, envelope[i] > before * 3 else { continue }
            if let last = found.last, i - last <= 25 { continue }
            found.append(i)
        }
        return found.map { Double($0) * 0.02 }
    }

    // MARK: - AC-4

    /// Verhalten: Die einzelne Glocke ist so laut wie der Dreifach-Schlag (Spitzenpegel höchstens 1 dB daneben).
    func testGlockeSoLautWieDreifachSchlag() throws {
        let difference = decibel(try load("glocke").peak, to: try load("gong-dreimal").peak)
        XCTAssertLessThanOrEqual(abs(difference), 1, "Spitzenpegel weicht um \(difference) dB ab")
    }

    /// Gegenprobe: Dieselbe Erkennung findet im Dreifach-Schlag genau drei Anschläge.
    func testErkennungFindetDreiAnschlaegeImDreifachSchlag() throws {
        let found = strikes(try load("gong-dreimal"))
        XCTAssertEqual(found.count, 3, "Anschläge bei \(found) s")
    }

    /// Verhalten: Die Glocke ist genau ein Anschlag, gleich am Anfang.
    func testGlockeIstEinEinzelnerAnschlag() throws {
        let found = strikes(try load("glocke"))
        XCTAssertEqual(found.count, 1, "Anschläge bei \(found) s")
        XCTAssertLessThan(try XCTUnwrap(found.first), 0.1, "Der Anschlag kommt ohne hörbare Verzögerung")
    }

    /// Verhalten: Die Glocke klingt 5 bis 7 s und endet in Stille statt abgeschnitten (letzte 50 ms: gemessen -48 dB).
    func testGlockeKlingtVollstaendigAus() throws {
        let sound = try load("glocke")
        XCTAssertTrue((5...7).contains(sound.seconds), "Dauer \(sound.seconds) s")
        let tail = sound.samples.suffix(Int(sound.rate / 20)).reduce(Float(0)) { max($0, abs($1)) }
        let level = decibel(tail, to: sound.peak)
        XCTAssertLessThanOrEqual(level, -40, "Ende liegt nur \(level) dB unter der Spitze")
    }

    // MARK: - AC-1

    /// Verhalten: Der Klangname der Zwischenglocke ist `glocke`, und die Datei dazu liegt im App-Paket.
    func testKlangnameDerZwischenglockeLiegtImPaket() {
        XCTAssertEqual(IntervalBells.sound, "glocke")
        XCTAssertNotNil(Bundle.main.url(forResource: IntervalBells.sound, withExtension: "caf"),
                        "\(IntervalBells.sound).caf fehlt im App-Paket")
    }

    /// Verhalten: Der alte Klang liegt nicht mehr im App-Paket.
    func testTaktIstNichtMehrImPaket() {
        XCTAssertNil(Bundle.main.url(forResource: "takt", withExtension: "caf"), "takt.caf liegt noch im App-Paket")
    }

    /// Verhalten: Kein App-Code der Meditation nennt mehr den Klang `takt` (als Klangname oder Protokolleintrag).
    func testMeditationNenntTaktNichtMehr() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        for path in ["Meditationstimer iOS/Tabs/MeditationTab.swift",
                     "Meditationstimer iOS/Tabs/AtemView.swift",
                     "Meditationstimer iOS/Models/IntervalBells.swift"] {
            let text = try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
            let lines = text.components(separatedBy: "\n").enumerated()
                .filter { $0.element.range(of: #"\btakt\b"#, options: .regularExpression) != nil }
                .map { $0.offset + 1 }
            XCTAssertEqual(lines, [], "\(path) nennt takt in Zeilen \(lines)")
        }
    }
}
