//
//  IntroText.swift
//  Meditationstimer iOS
//
//  #168 (G8): Einstiegstext vor der offenen Meditation, reine Logik.
//  #191: Satz oder Mantra bis 300 Zeichen, Groessenstufe nach Laenge.
//

import Foundation

enum IntroText {
    static let maxLength = 300

    /// #191: Schriftstufe des Satzes ueber dem Ring (gross bis 20, normal bis 80 Zeichen, sonst klein).
    enum Size: Equatable { case large, medium, small }

    static func size(for text: String) -> Size {
        switch text.count {
        case ...20: return .large
        case ...80: return .medium
        default: return .small
        }
    }

    /// Getrimmt, leer → nil, auf `maxLength` Zeichen gekürzt.
    static func normalized(_ raw: String) -> String? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : clamped(trimmed)
    }

    /// Kürzt nur die Länge (Zeichen, nicht Bytes); Leerzeichen beim Tippen bleiben stehen.
    static func clamped(_ raw: String) -> String {
        raw.count > maxLength ? String(raw.prefix(maxLength)) : raw
    }
}
