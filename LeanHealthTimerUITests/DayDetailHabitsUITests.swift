//
//  DayDetailHabitsUITests.swift
//  LeanHealthTimerUITests
//
//  #47: Tagesansicht zeigt alle Gewohnheiten.
//  TDD RED #233 (zweite rote Phase, AC-G-39, AC-G-46, AC-G-49): auf die Kette umgebaut. Die Klasse erbt von
//  `KetteUITestCase`; die Gewohnheiten kommen ueber `ChainDelivery` aus den Paaren `zusatz-s6-bestand-stufen` (bekommt heute
//  einen Eintrag ueber ihren ersten Stufen-Knopf `generic_<icon>`) und `zusatz-s6-bestand-bewusstsein` (bleibt leer),
//  nicht mehr aus dem Vorlagenblatt. Keine Sprache, kein fester Text, kein Ueberspringen.
//  Aufruf: ./Scripts/run-uitests.sh DayDetailHabitsUITests/<methode>
//
//  Gefuellt und leer stehen als Wert `filled` bzw. `empty` an `dayDetail.habitValue.<uuid>`; die Zeile wird ueber den
//  gelieferten Namen gefunden, die gefuellte Zeile zeigt den gelieferten Namen der Stufe.
//

import XCTest

final class DayDetailHabitsUITests: KetteUITestCase {

    private let stufen = "zusatz-s6-bestand-stufen.json"
    private let bewusstsein = "zusatz-s6-bestand-bewusstsein.json"

    /// #229 Runde 8 (AC-8): feste App-Uhr am Tag mitten im Monat, damit `otherDayOffset` nie ins Vormonatsraster zeigt.
    override func setUpWithError() throws {
        try super.setUpWithError()
        festeUhr = FesteUhr.monatsmitte1000
    }

    // MARK: - Helfer

    /// Liefert die Stufen-Gewohnheit und die Bewusstseins-Gewohnheit (bleibt leer) und traegt bei der ersten heute die erste
    /// gelieferte Stufe ein. Gibt beide Lieferungen und den gelieferten Namen der eingetragenen Stufe zurueck.
    private func prepareTrackersAndLogLevel(calendarFilter: Bool) throws
        -> (filled: ChainDelivery.Item, empty: ChainDelivery.Item, levelName: String) {
        let filled = try ChainDelivery(stufen).base()
        let empty = try ChainDelivery(bewusstsein).base()
        start(filled)
        waitForTrackerRow(filled)
        startTrackerList(empty, reset: false, extraArguments: calendarFilter ? ["-calendarFilterEnabled", "YES"] : [])
        waitForTrackerRow(empty)

        let levelName = logFirstLevel(filled)
        XCTAssertFalse(levelName.isEmpty, "Die erste gelieferte Stufe traegt keinen Namen")
        return (filled, empty, levelName)
    }

    private func runFilledAndEmptyRowScenario(calendarFilter: Bool) throws {
        let trackers = try prepareTrackersAndLogLevel(calendarFilter: calendarFilter)

        tapCalendarDay(offset: 0)
        let section = el(habitsSectionId)
        XCTAssertTrue(section.waitForExistence(timeout: 10),
                      "Tag nur mit Tracker-Eintrag muss das Fenster mit Abschnitt Gewohnheiten oeffnen")
        XCTAssertTrue(section.isHittable, "Abschnitt Gewohnheiten muss im geoeffneten Fenster sichtbar sein")

        let filledValue = habitValue(trackers.filled)
        XCTAssertEqual(valueText(filledValue), "filled", "Wert der Zeile mit Eintrag")
        XCTAssertTrue(filledValue.label.contains(trackers.levelName),
                      "Gefuellte Zeile muss die gelieferte Stufe '\(trackers.levelName)' zeigen: '\(filledValue.label)'")

        let emptyValue = habitValue(trackers.empty)
        XCTAssertEqual(valueText(emptyValue), "empty", "Wert der Zeile ohne Eintrag")

        XCTAssertGreaterThanOrEqual(habitRows().count, 2, "Mindestens die beiden gelieferten Gewohnheiten als Zeilen erwartet")

        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = "DayDetail_Gewohnheiten"
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    // MARK: - Tests

    /// Verhalten (AC-13, AC-8, AC-6/4): Tag ohne Sessions, nur mit Tracker-Eintrag, oeffnet das Fenster;
    /// gefuellte Zeile zeigt die Stufe (Wert `filled`), leere Zeile den Wert `empty`.
    func test_dayWithOnlyTrackerEntry_opensSheet_showsFilledAndEmptyRow() throws {
        try runFilledAndEmptyRowScenario(calendarFilter: false)
    }

    /// Verhalten (AC-14): Tag ohne Aktivitaet und ohne Tracker-Eintrag oeffnet kein Fenster. Geprueft an einem anderen Tag
    /// des sichtbaren Monats (gestern, am Monatsersten morgen), waehrend heute ein Eintrag steht.
    func test_dayWithOnlyEmptyTrackers_doesNotOpenSheet() throws {
        _ = try prepareTrackersAndLogLevel(calendarFilter: false)

        tapCalendarDay(offset: otherDayOffset)

        XCTAssertFalse(el(habitsSectionId).waitForExistence(timeout: 3),
                       "Fuer einen Tag ohne Eintraege darf sich kein Fenster mit Gewohnheiten oeffnen")
    }

    /// Verhalten (AC-15): Auch mit eingeschaltetem Kalenderfilter oeffnet ein Tag mit Tracker-Eintrag das Fenster.
    func test_calendarFilterEnabled_dayWithTrackerEntry_opensSheet() throws {
        try runFilledAndEmptyRowScenario(calendarFilter: true)
    }

    /// Verhalten (#75, Aktualisierung): Der Kalender wurde schon besucht, als der Tag noch leer war (Tipp oeffnet kein Fenster).
    /// Erst danach kommt der Eintrag; beim Zurueckkehren oeffnet derselbe Tag das Fenster mit gefuellter Zeile.
    func test_entryAddedAfterCalendarVisit_dayOpensSheetWithFilledRow() throws {
        let filled = try ChainDelivery(stufen).base()
        start(filled)
        waitForTrackerRow(filled)

        tapCalendarDay(offset: 0)
        XCTAssertFalse(el(habitsSectionId).waitForExistence(timeout: 3),
                       "Vor dem Eintrag darf sich fuer heute kein Fenster oeffnen")

        openTab(2)
        let levelName = logFirstLevel(filled)
        XCTAssertFalse(levelName.isEmpty, "Die erste gelieferte Stufe traegt keinen Namen")

        tapCalendarDay(offset: 0)
        XCTAssertTrue(el(habitsSectionId).waitForExistence(timeout: 10),
                      "Nach dem neuen Eintrag muss der schon besuchte Kalender den Tag mit Fenster oeffnen")
        XCTAssertEqual(valueText(habitValue(filled)), "filled", "Wert der Zeile mit dem neuen Eintrag")
    }
}
