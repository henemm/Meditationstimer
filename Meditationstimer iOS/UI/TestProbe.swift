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
