//
//  IntroText.swift
//  Meditationstimer iOS
//
//  #168 (G8): Einstiegstext vor der offenen Meditation, reine Logik.
//

import Foundation

enum IntroText {
    static let maxLength = 140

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
