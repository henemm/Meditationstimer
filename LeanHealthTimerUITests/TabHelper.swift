import XCTest

/// Gemeinsamer Reiter-Zugriff für alle UI-Tests (#27, Muster #21/#253/#229): über die Position, nie über den
/// sichtbaren Namen (der ist sprachabhängig, und eine Kennung kommt auf der iPhone-Tab-Bar nicht an).
/// Reihenfolge: 0 Meditation, 1 Workout, 2 Tracker, 3 Erfolge.
extension XCUIApplication {
    func tabButton(_ index: Int) -> XCUIElement {
        let count = tabBars.buttons.count
        guard count == 4 else {
            XCTFail("Erwartet 4 Tabs (Meditation/Workout/Tracker/Erfolge), gefunden \(count) — Tab-Reihenfolge geändert?")
            return tabBars.buttons.firstMatch
        }
        return tabBars.buttons.element(boundBy: index)
    }
}
