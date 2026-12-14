import SwiftUI

/// #229 AC-31: Prüfwerte für UI-Tests (accessibilityValue) nur im Testmodus.
/// Der Testmodus ist aktiv, wenn die App mit dem Startargument "enable-testing" läuft.
enum TestProbe {
    nonisolated static func isActive(arguments: [String]) -> Bool {
        arguments.contains("enable-testing")
    }

    static var isActive: Bool {
        isActive(arguments: ProcessInfo.processInfo.arguments)
    }
}

/// #229 AC-33: Uhr der App. Ohne Testmodus exakt `Date()`. Nur in DEBUG mit `enable-testing`, `uitest-now` und
/// gültigem `UITEST_NOW` (ISO 8601 mit Zeitzone) startet sie beim festen Zeitpunkt und läuft von dort normal weiter.
enum AppClock {
    nonisolated static func offset(arguments: [String], environment: [String: String], realNow: Date) -> TimeInterval {
        #if DEBUG
        guard TestProbe.isActive(arguments: arguments), arguments.contains("uitest-now"),
              let text = environment["UITEST_NOW"], !text.isEmpty,
              let target = ISO8601DateFormatter().date(from: text) else { return 0 }
        return target.timeIntervalSince(realNow)
        #else
        return 0
        #endif
    }

    nonisolated private static let startOffset = offset(arguments: ProcessInfo.processInfo.arguments,
                                                        environment: ProcessInfo.processInfo.environment,
                                                        realNow: Date())

    /// Reine Rechnung der App-Uhr (#229 Runde 8, AC-9): echte Zeit plus Versatz aus dem Start.
    nonisolated static func now(realNow: Date, offset: TimeInterval) -> Date { realNow.addingTimeInterval(offset) }

    nonisolated static var now: Date { now(realNow: Date(), offset: startOffset) }
}

extension View {
    /// Setzt den Prüfwert nur im Testmodus, sonst bleibt die View unverändert.
    @ViewBuilder
    func testProbe(_ value: String) -> some View {
        if TestProbe.isActive {
            self.accessibilityValue(value)
        } else {
            self
        }
    }

    /// Reines Prüf-Element: außerhalb des Testmodus für VoiceOver verborgen.
    @ViewBuilder
    func probeOnly() -> some View {
        if TestProbe.isActive {
            self
        } else {
            self.accessibilityHidden(true)
        }
    }
}
