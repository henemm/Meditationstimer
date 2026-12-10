//
//  KetteUITestCase+Tracker.swift
//  LeanHealthTimerUITests
//
//  TDD RED #233 (S12 Schnitt 1, zweite rote Phase): gemeinsame Hilfen fuer die umgebauten Klassen der Tracker-Liste
//  (KarteFrageSkalaUITests, ClaudeGewohnheitUITests, HabitStripUITests, DayDetailHabitsUITests). Reines Test-Geruest.
//  Spec: DOCS/specs/features/feature-233-wirkung-gewohnheiten.md (AC-G-16, AC-G-39, AC-G-46, O15, O28).
//
//  Gefunden wird nur ueber Kennungen, ihre Werte und gelieferte Daten (Name, Symbol, Stufen aus dem Paar). Die Zeile einer
//  Gewohnheit ist die Zelle der Tracker-Liste, die den gelieferten Namen traegt (O28); alles Weitere wird INNERHALB dieser
//  Zelle gesucht, nie ueber einen Punktabstand.
//

import XCTest

extension KetteUITestCase {

    // MARK: - Kennungen

    var trackerStatusPrefix: String { "trackerStatus_" }
    var trackerStreakId: String { "trackerStreak" }
    var trackerEditButtonId: String { "trackerEditButton" }
    var trackerDateButtonId: String { "trackerDateButton" }
    var trackerQuickLogPrefix: String { "trackerQuickLog_" }
    var trackerEditorDoneId: String { "trackerEditorDone" }
    var calendarSwitchId: String { "showInCalendarToggle" }
    var levelButtonPrefix: String { "generic_" }
    var habitsSectionId: String { "dayDetail.habitsSection" }
    var habitRowPrefix: String { "dayDetail.habitRow." }
    var habitValuePrefix: String { "dayDetail.habitValue." }
    var habitNotePrefix: String { "dayDetail.habitNote." }
    var habitStripId: String { "calendar.habitStrip" }
    var habitCardId: String { "calendar.habit.card" }

    // MARK: - Gelieferte Daten

    /// Pflichtangabe der Lieferung als Text (`items[0].<key>`); fehlt sie, scheitert der Test mit klarer Meldung.
    func delivered(_ d: ChainDelivery.Item, _ key: String, file: StaticString = #filePath, line: UInt = #line) -> String {
        guard let text = itemDict(d)[key] as? String, !text.isEmpty else {
            XCTFail("Lieferung \(d.itemId) traegt keine Angabe \(key)", file: file, line: line)
            return ""
        }
        return text
    }

    /// Gelieferte Stufen (`levels`), je Stufe Name und Symbol.
    func deliveredLevels(_ d: ChainDelivery.Item) -> [(name: String, icon: String)] {
        let levels = itemDict(d)["levels"] as? [[String: Any]] ?? []
        return levels.map { ($0["name"] as? String ?? "", $0["icon"] as? String ?? "") }
    }

    /// Ruecknahme des Eintrags zum Einspeisen (`Item.withdrawalJSON`, E10); leer = noch nicht umgesetzt.
    func withdrawalItem(_ d: ChainDelivery.Item, file: StaticString = #filePath, line: UInt = #line) -> ChainDelivery.Item {
        let text = d.withdrawalJSON
        XCTAssertFalse(text.isEmpty, "Ruecknahme zu \(d.itemId) ist leer (Item.withdrawalJSON, E10)", file: file, line: line)
        return ChainDelivery.Item(json: text, itemId: d.itemId)
    }

    /// Alle Zahlen eines Textes in Lesereihenfolge ("4 von 5" und "4 of 5" ergeben beide [4, 5]).
    func digits(in text: String) -> [Int] { text.split(whereSeparator: { !$0.isNumber }).compactMap { Int($0) } }

    // MARK: - Start mit Zusatzargumenten

    /// Start mit einer Tracker-Lieferung und zusaetzlichen Startargumenten (z. B. `-calendarFilterEnabled YES`), danach
    /// Tracker-Reiter. Nur fuer Tracker-Lieferungen: Challenges brauchen `start(_:)`, weil nur dort der Abbau sie zuruecknimmt.
    func startTrackerList(_ delivery: ChainDelivery.Item, reset: Bool, extraArguments: [String]) {
        if app.state != .notRunning { app.terminate() }
        app.launchArguments = ["enable-testing", "uitest-disk-store", "uitest-claude-apply"] + extraArguments
        if reset { app.launchArguments.append("uitest-reset-store") }
        app.launchEnvironment = ["UITEST_CLAUDE_DELIVERY": delivery.json]
        FesteUhr.anwenden(auf: app, zeitpunkt: festeUhr)
        app.launch()
        openTab(2)
    }

    // MARK: - Zeile der Tracker-Liste

    /// Zeile (Zelle der Liste) der gelieferten Gewohnheit, gefunden ueber den gelieferten Namen.
    func trackerRow(_ d: ChainDelivery.Item) -> XCUIElement {
        app.cells.containing(NSPredicate(format: "label == %@", delivered(d, "name"))).firstMatch
    }

    func inTrackerRow(_ d: ChainDelivery.Item, _ id: String) -> XCUIElement {
        trackerRow(d).descendants(matching: .any)[id].firstMatch
    }

    /// Wartet auf die Zeile der Gewohnheit und holt sie ins Bild.
    @discardableResult
    func waitForTrackerRow(_ d: ChainDelivery.Item, file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        let row = trackerRow(d)
        var swipes = 0
        while !row.waitForExistence(timeout: swipes == 0 ? 20 : 2), swipes < 5 {
            app.swipeUp()
            swipes += 1
        }
        XCTAssertTrue(row.exists, "Gewohnheit '\(delivered(d, "name"))' steht nicht als Zeile in der Tracker-Liste (\(d.itemId))",
                      file: file, line: line)
        return row
    }

    /// Holt ein Element in den antippbaren Bereich (erst nach oben, dann nach unten wischen).
    func bringIntoView(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        var swipes = 0
        while !(element.exists && element.isHittable), swipes < 5 {
            app.swipeUp()
            swipes += 1
        }
        swipes = 0
        while !(element.exists && element.isHittable), swipes < 5 {
            app.swipeDown()
            swipes += 1
        }
        XCTAssertTrue(element.exists && element.isHittable, "Element nicht erreichbar: \(element)", file: file, line: line)
    }

    /// Statusanzeige INNERHALB der Zeile der Gewohnheit: Kennung (`trackerStatus_<mode>`) und Text (Beschriftung und Wert).
    func trackerStatus(_ d: ChainDelivery.Item, file: StaticString = #filePath, line: UInt = #line) -> (identifier: String, text: String)? {
        let row = waitForTrackerRow(d, file: file, line: line)
        let status = row.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH %@", trackerStatusPrefix)).firstMatch
        guard status.waitForExistence(timeout: 5) else {
            XCTFail("Keine Statusanzeige (\(trackerStatusPrefix)*) in der Zeile von '\(delivered(d, "name"))'", file: file, line: line)
            return nil
        }
        return (status.identifier, status.label + " " + (status.value as? String ?? ""))
    }

    /// Stufen-Knoepfe (`generic_<icon>`) der Zeile.
    func levelButtons(_ d: ChainDelivery.Item) -> XCUIElementQuery {
        trackerRow(d).buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", levelButtonPrefix))
    }

    /// Eintrag heute ueber den Knopf der Zeile (`trackerQuickLog_<mode>`, Modus aus der Lieferung).
    func quickLog(_ d: ChainDelivery.Item, file: StaticString = #filePath, line: UInt = #line) {
        waitForTrackerRow(d, file: file, line: line)
        let id = trackerQuickLogPrefix + delivered(d, "mode", file: file, line: line)
        let button = inTrackerRow(d, id)
        XCTAssertTrue(button.waitForExistence(timeout: 5), "\(id) fehlt in der Zeile von '\(delivered(d, "name"))'", file: file, line: line)
        bringIntoView(button, file: file, line: line)
        button.tap()
        handleHealth(allow: false)
    }

    /// Eintrag heute ueber die erste gelieferte Stufe; gibt den gelieferten Namen der Stufe zurueck.
    @discardableResult
    func logFirstLevel(_ d: ChainDelivery.Item, file: StaticString = #filePath, line: UInt = #line) -> String {
        logLevel(d, index: 0, file: file, line: line)
    }

    /// Eintrag heute ueber die gelieferte Stufe `index` (`generic_<icon>` in der Zeile); gibt den gelieferten Namen der Stufe zurueck.
    @discardableResult
    func logLevel(_ d: ChainDelivery.Item, index: Int, file: StaticString = #filePath, line: UInt = #line) -> String {
        waitForTrackerRow(d, file: file, line: line)
        let levels = deliveredLevels(d)
        guard levels.indices.contains(index), !levels[index].icon.isEmpty else {
            XCTFail("Lieferung \(d.itemId) traegt keine Stufe \(index)", file: file, line: line)
            return ""
        }
        let level = levels[index]
        let button = inTrackerRow(d, levelButtonPrefix + level.icon)
        XCTAssertTrue(button.waitForExistence(timeout: 5), "Stufen-Knopf \(levelButtonPrefix)\(level.icon) fehlt in der Zeile", file: file, line: line)
        bringIntoView(button, file: file, line: line)
        button.tap()
        handleHealth(allow: false)
        return level.name
    }

    /// Zahl der Serie an der Zeile (`trackerStreak`); `nil` = keine Zahl zu sehen.
    func streakNumber(_ d: ChainDelivery.Item) -> Int? {
        let parts = trackerRow(d).descendants(matching: .any).matching(identifier: trackerStreakId).allElementsBoundByIndex
        return parts.compactMap { digits(in: $0.label).first }.first
    }

    // MARK: - Editor

    /// Oeffnet den Editor der Gewohnheit ueber den Bearbeiten-Knopf ihrer Zeile.
    func openTrackerEditor(_ d: ChainDelivery.Item, file: StaticString = #filePath, line: UInt = #line) {
        waitForTrackerRow(d, file: file, line: line)
        let edit = inTrackerRow(d, trackerEditButtonId)
        XCTAssertTrue(edit.waitForExistence(timeout: 5), "\(trackerEditButtonId) fehlt in der Zeile von '\(delivered(d, "name"))'", file: file, line: line)
        bringIntoView(edit, file: file, line: line)
        edit.tap()
    }

    /// Schliesst den Editor ueber `trackerEditorDone` (Kennung statt Text).
    func closeTrackerEditor(file: StaticString = #filePath, line: UInt = #line) {
        let done = el(trackerEditorDoneId)
        XCTAssertTrue(done.waitForExistence(timeout: 5), "\(trackerEditorDoneId) fehlt im Editor", file: file, line: line)
        done.tap()
        XCTAssertTrue(waitUntilGone(done, timeout: 10), "Editor schliesst nicht", file: file, line: line)
    }

    /// Editor der Gewohnheit: Schalter "im Kalender anzeigen" (`showInCalendarToggle`) setzen, Editor schliessen.
    func setCalendarSwitch(_ d: ChainDelivery.Item, on: Bool, file: StaticString = #filePath, line: UInt = #line) {
        openTrackerEditor(d, file: file, line: line)
        let toggle = el(calendarSwitchId)
        XCTAssertTrue(toggle.waitForExistence(timeout: 5), "\(calendarSwitchId) fehlt im Editor", file: file, line: line)
        var swipes = 0
        while !toggle.isHittable, swipes < 5 {
            app.swipeUp()
            swipes += 1
        }
        let want = on ? "1" : "0"
        if (toggle.value as? String) != want {
            toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
        }
        XCTAssertEqual(toggle.value as? String, want, "Schalter \(calendarSwitchId) hat nicht den Wert \(want)", file: file, line: line)
        closeTrackerEditor(file: file, line: line)
    }

    // MARK: - Zeile ohne Herkunftskennzeichen (AC-G-46)

    /// Alles in der Zeile, was weder gelieferte Daten (Name, Symbol) noch eine bekannte Kennung der Zeile ist: Textelemente
    /// ausserhalb der bekannten Kennungen und Knoepfe ohne bekannte Kennung. Leer = die Zeile traegt kein weiteres
    /// Textelement, also in keiner Sprache ein Herkunftskennzeichen.
    func unexpectedContentInTrackerRow(_ d: ChainDelivery.Item) -> [String] {
        let row = trackerRow(d)
        let name = delivered(d, "name")
        let symbol = delivered(d, "symbol")
        var known: Set<String> = [trackerStatusPrefix + delivered(d, "mode"), trackerStreakId, trackerEditButtonId, trackerDateButtonId,
                                  trackerQuickLogPrefix + "awareness", trackerQuickLogPrefix + "avoidance"]
        for level in deliveredLevels(d) {
            known.insert(levelButtonPrefix + level.icon)
            known.insert(level.icon)
        }
        let knownFrames = row.descendants(matching: .any).allElementsBoundByIndex
            .filter { known.contains($0.identifier) }.map { $0.frame.insetBy(dx: -1, dy: -1) }
        var unexpected: [String] = []
        for text in row.staticTexts.allElementsBoundByIndex {
            if text.label == name || text.label == symbol || known.contains(text.identifier) { continue }
            if knownFrames.contains(where: { $0.contains(text.frame) }) { continue }
            unexpected.append("Text '\(text.label)'")
        }
        for button in row.buttons.allElementsBoundByIndex where !known.contains(button.identifier) {
            unexpected.append("Knopf ohne bekannte Kennung '\(button.identifier)' (Beschriftung '\(button.label)')")
        }
        return unexpected
    }

    // MARK: - Menue der Karten-Gewohnheit ("Heute")

    /// Kennungsteil der Karte hinter `challengeCard_` (Karten-Tracker mit `card-`, Challenges ohne).
    func cardSuffix(_ d: ChainDelivery.Item) -> String { String(cardId(d).dropFirst(cardPrefix.count)) }
    func cardMenuId(_ d: ChainDelivery.Item) -> String { "challengeMenu_" + cardSuffix(d) }
    func cardMenuDeleteId(_ d: ChainDelivery.Item) -> String { "challengeMenuDelete_" + cardSuffix(d) }
    func cardDeleteConfirmId(_ d: ChainDelivery.Item) -> String { "challengeDeleteConfirm_" + cardSuffix(d) }

    /// Oeffnet das Menue "…" der Karte (ohne Annahme ueber seine Eintraege).
    func openCardMenu(_ d: ChainDelivery.Item, file: StaticString = #filePath, line: UInt = #line) {
        let menu = el(cardMenuId(d))
        XCTAssertTrue(menu.waitForExistence(timeout: 10), "\(cardMenuId(d)) fehlt an der Karte", file: file, line: line)
        if !menu.isHittable { app.swipeUp() }
        menu.tap()
    }

    /// Menue -> Eintrag "loeschen" (`challengeMenuDelete_…`); danach steht die Rueckfrage (`challengeDeleteConfirm_…`).
    func openCardDeleteQuestion(_ d: ChainDelivery.Item, file: StaticString = #filePath, line: UInt = #line) {
        openCardMenu(d, file: file, line: line)
        let entry = el(cardMenuDeleteId(d))
        XCTAssertTrue(entry.waitForExistence(timeout: 10), "Menueeintrag \(cardMenuDeleteId(d)) fehlt", file: file, line: line)
        entry.tap()
        XCTAssertTrue(el(cardDeleteConfirmId(d)).waitForExistence(timeout: 10),
                      "Rueckfrage erscheint nicht (\(cardDeleteConfirmId(d)) fehlt)", file: file, line: line)
    }

    /// Loescht die Karten-Gewohnheit ueber Menue und Rueckfrage und wartet, bis die Karte weg ist.
    func deleteCardViaMenu(_ d: ChainDelivery.Item, file: StaticString = #filePath, line: UInt = #line) {
        openCardDeleteQuestion(d, file: file, line: line)
        el(cardDeleteConfirmId(d)).tap()
        XCTAssertTrue(waitUntilGone(card(d)), "Karte \(cardId(d)) muss nach dem Loeschen weg sein", file: file, line: line)
    }

    // MARK: - Kalender und Tagesblatt

    func calendarCell(offset: Int) -> XCUIElement { el("calendar.day.\(KetteUITestCase.dayString(offset: offset))") }

    /// Ein vom heutigen Tag verschiedener Tag im sichtbaren Monat: gestern. Rechnet vom festen Tag mitten im Monat
    /// (`FesteUhr.tagImMonat`, #229 AC-33), nicht vom echten Kalendertag: dort ist "gestern" nie der Vormonat.
    var otherDayOffset: Int { FesteUhr.tagImMonat >= 2 ? -1 : 1 }

    /// Kalender-Reiter oeffnen und die Tageszelle antippen; ob ein Tagesblatt aufgeht, prueft der Aufrufer.
    func tapCalendarDay(offset: Int, file: StaticString = #filePath, line: UInt = #line) {
        openTab(3)
        handleHealth(allow: false)
        let cell = calendarCell(offset: offset)
        XCTAssertTrue(cell.waitForExistence(timeout: 15), "Tageszelle \(cell) fehlt im Kalender", file: file, line: line)
        cell.tap()
    }

    func habitRows() -> XCUIElementQuery {
        app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH %@", habitRowPrefix))
    }

    /// Zeile des Tagesblatts (`dayDetail.habitRow.<uuid>`) mit dem gelieferten Namen (O15: Name als Text in der Zeile,
    /// sonst in der Beschriftung der Zeile).
    func habitRow(named name: String) -> XCUIElement {
        let byChild = habitRows().containing(NSPredicate(format: "label == %@", name)).firstMatch
        if byChild.exists { return byChild }
        let byLabel = habitRows().matching(NSPredicate(format: "label CONTAINS %@", name)).firstMatch
        return byLabel.exists ? byLabel : byChild
    }

    /// Wartet auf die Zeile der Gewohnheit im Tagesblatt und gibt die Kennung ihres Trackers (`<uuid>`) zurueck.
    func habitUUID(_ d: ChainDelivery.Item, file: StaticString = #filePath, line: UInt = #line) -> String {
        let name = delivered(d, "name", file: file, line: line)
        XCTAssertTrue(habitRows().firstMatch.waitForExistence(timeout: 10), "Keine Zeile \(habitRowPrefix)* im Tagesblatt", file: file, line: line)
        let row = habitRow(named: name)
        XCTAssertTrue(row.waitForExistence(timeout: 5), "Zeile mit dem gelieferten Namen '\(name)' fehlt im Tagesblatt", file: file, line: line)
        return row.identifier.replacingOccurrences(of: habitRowPrefix, with: "")
    }

    /// Wertzeile der Gewohnheit im Tagesblatt (`dayDetail.habitValue.<uuid>`; Wert `filled` bzw. `empty`).
    func habitValue(_ d: ChainDelivery.Item, file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        let value = el(habitValuePrefix + habitUUID(d, file: file, line: line))
        XCTAssertTrue(value.waitForExistence(timeout: 5), "Wertzeile von '\(delivered(d, "name"))' fehlt im Tagesblatt", file: file, line: line)
        return value
    }

    // MARK: - Gewohnheitsleiste ueber dem Kalender

    /// Karte der Leiste (`calendar.habit.card`) mit dem gelieferten Namen als Beschriftung.
    func habitCard(_ d: ChainDelivery.Item) -> XCUIElement {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier == %@ AND label == %@", habitCardId, delivered(d, "name"))).firstMatch
    }

    func valueText(_ element: XCUIElement) -> String { element.value as? String ?? "" }
}
