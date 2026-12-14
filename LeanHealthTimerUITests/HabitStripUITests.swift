//
//  HabitStripUITests.swift
//  LeanHealthTimerUITests
//
//  #50: Gewohnheiten-Leiste ueber dem Kalender.
//  TDD RED #233 (zweite rote Phase, AC-G-39, AC-G-46): auf die Kette umgebaut. Die Klasse erbt von `KetteUITestCase`; die
//  Gewohnheiten kommen ueber `ChainDelivery` aus dem Paar `zusatz-s6-bestand-bewusstsein` (Grundfassung und Variante
//  `name-andere` als zweite Karte), nicht mehr aus dem Vorlagenblatt. Keine Sprache, kein fester Text.
//  Aufruf: ./Scripts/run-uitests.sh HabitStripUITests/<methode>
//
//  Eintrag heute ueber `trackerQuickLog_awareness` in der Zeile, Schalter `showInCalendarToggle` im Editor, Editor zu ueber
//  `trackerEditorDone`. "Ausgewaehlt" ist der Auswahlzustand der Karte (`isSelected`, Wert nicht leer), "markiert" ein
//  nicht leerer Wert der Tageszelle `calendar.day.<yyyy-MM-dd>`. Tab-Knoepfe: positionsbasiert (3 = Kalender).
//

import XCTest

final class HabitStripUITests: KetteUITestCase {

    private let bewusstsein = "zusatz-s6-bestand-bewusstsein.json"

    /// #229 Runde 8 (AC-8): feste App-Uhr am Tag mitten im Monat, damit `otherDayOffset` nie ins Vormonatsraster zeigt.
    override func setUpWithError() throws {
        try super.setUpWithError()
        festeUhr = FesteUhr.monatsmitte1000
    }

    // MARK: - Helfer

    /// Liefert die Gewohnheit aus dem Paar (frischer Speicher) und laesst die Tracker-Liste offen.
    private func deliverFirst() throws -> ChainDelivery.Item {
        let d = try ChainDelivery(bewusstsein).base()
        start(d)
        waitForTrackerRow(d)
        return d
    }

    /// Liefert zusaetzlich die Variante `name-andere` (anderer Name, andere Kennung) in denselben Speicher.
    private func deliverSecond(after first: ChainDelivery.Item) throws -> ChainDelivery.Item {
        let d = try ChainDelivery(bewusstsein).variant("name-andere")
        XCTAssertNotEqual(delivered(d, "name"), delivered(first, "name"), "Die Variante name-andere aendert den Namen nicht")
        XCTAssertNotEqual(d.itemId, first.itemId, "Die Variante name-andere traegt keine eigene Kennung")
        app.terminate()
        start(d, reset: false)
        waitForTrackerRow(d)
        waitForTrackerRow(first)
        return d
    }

    private func openAchievements() {
        openTab(3)
        handleHealth(allow: false)
    }

    private var strip: XCUIElement { el(habitStripId) }

    private func isMarked(_ cell: XCUIElement) -> Bool { !valueText(cell).isEmpty }

    private func isChosen(_ card: XCUIElement) -> Bool { card.isSelected && !valueText(card).isEmpty }

    private func attach(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    // MARK: - Tests

    /// Verhalten (AC-1, AC-10): Gewohnheit mit Eintrag heute und Schalter "im Kalender anzeigen" an: im Kalender-Reiter
    /// steht die Leiste mit einer Karte, deren Bezeichnung der gelieferte Name ist; eine zweite gelieferte Gewohnheit
    /// (Variante `name-andere`) steht als eigene Karte mit ihrem Namen daneben.
    func test_switchOn_cardVisible() throws {
        let a = try deliverFirst()
        let b = try deliverSecond(after: a)
        quickLog(a)
        setCalendarSwitch(a, on: true)
        setCalendarSwitch(b, on: true)

        openAchievements()

        XCTAssertTrue(strip.waitForExistence(timeout: 10), "\(habitStripId) fehlt bei eingeschaltetem Schalter")
        XCTAssertTrue(strip.isHittable, "Leiste muss sichtbar sein")
        let c = habitCard(a)
        XCTAssertTrue(c.waitForExistence(timeout: 5), "Karte \(habitCardId) mit dem gelieferten Namen '\(delivered(a, "name"))' fehlt")
        XCTAssertTrue(c.isHittable, "Karte muss sichtbar sein")
        XCTAssertEqual(valueText(c), "", "Ohne Auswahl ist der Kartenwert leer")
        XCTAssertFalse(c.isSelected, "Ohne Auswahl ist die Karte nicht ausgewaehlt")
        XCTAssertTrue(habitCard(b).exists, "Karte \(habitCardId) mit dem Namen der Variante '\(delivered(b, "name"))' fehlt")
        attach("Leiste_ohne_Auswahl")
    }

    /// Verhalten (AC-2): Schalter aus (Standard): keine Leiste im Kalender-Reiter.
    func test_switchOff_noStrip() throws {
        let a = try deliverFirst()
        quickLog(a)
        setCalendarSwitch(a, on: false)

        openAchievements()

        XCTAssertTrue(calendarCell(offset: 0).waitForExistence(timeout: 10), "Kalender muss sichtbar sein")
        XCTAssertFalse(strip.exists, "Ohne eingeschalteten Schalter darf \(habitStripId) nicht existieren")
        XCTAssertFalse(habitCard(a).exists, "Keine Karte ohne eingeschalteten Schalter")
    }

    /// Verhalten (AC-11): Karte antippen waehlt sie aus; der Tag mit Eintrag (heute) ist markiert,
    /// ein anderer Tag ohne Eintrag nicht.
    func test_tapCard_marksDayWithEntry_notOtherDay() throws {
        let a = try deliverFirst()
        quickLog(a)
        setCalendarSwitch(a, on: true)
        openAchievements()

        let today = calendarCell(offset: 0)
        let other = calendarCell(offset: otherDayOffset)
        XCTAssertTrue(today.waitForExistence(timeout: 10), "Tageszelle heute fehlt")
        XCTAssertTrue(other.waitForExistence(timeout: 5), "Tageszelle eines anderen Tages fehlt")
        XCTAssertFalse(isMarked(today), "Vor dem Antippen darf nichts markiert sein")

        let c = habitCard(a)
        XCTAssertTrue(c.waitForExistence(timeout: 10), "Karte fehlt")
        XCTAssertTrue(c.isHittable, "Karte muss antippbar sein")
        c.tap()

        XCTAssertTrue(c.isSelected, "Angetippte Karte muss den Auswahlzustand tragen")
        XCTAssertFalse(valueText(c).isEmpty, "Angetippte Karte muss ihren Auswahlzustand als Wert melden")
        XCTAssertTrue(isMarked(today), "Tag mit Eintrag muss markiert sein")
        XCTAssertFalse(isMarked(other), "Tag ohne Eintrag darf nicht markiert sein")
        attach("Leiste_mit_Auswahl")
    }

    /// Verhalten (AC-12): Erneutes Antippen hebt Auswahl und Markierung auf. Wechsel auf eine zweite Karte
    /// (ohne Eintraege): nur diese ist ausgewaehlt, der Tag der ersten ist nicht mehr markiert.
    func test_tapCardAgain_removesMarking() throws {
        let first = try deliverFirst()
        let second = try deliverSecond(after: first)
        quickLog(first)
        setCalendarSwitch(first, on: true)
        setCalendarSwitch(second, on: true)
        openAchievements()

        let today = calendarCell(offset: 0)
        XCTAssertTrue(today.waitForExistence(timeout: 10), "Tageszelle heute fehlt")
        let a = habitCard(first)
        let b = habitCard(second)
        XCTAssertTrue(a.waitForExistence(timeout: 10), "Karte der ersten Gewohnheit fehlt")
        XCTAssertTrue(b.waitForExistence(timeout: 5), "Karte der zweiten Gewohnheit fehlt")

        a.tap()
        XCTAssertTrue(isChosen(a), "Angetippte Karte muss ausgewaehlt sein")
        XCTAssertTrue(isMarked(today), "Tag mit Eintrag muss markiert sein")

        a.tap()
        XCTAssertFalse(a.isSelected, "Erneutes Antippen muss die Auswahl aufheben")
        XCTAssertEqual(valueText(a), "", "Ohne Auswahl ist der Kartenwert leer")
        XCTAssertFalse(isMarked(today), "Nach dem Aufheben darf nichts markiert sein")

        a.tap()
        XCTAssertTrue(isMarked(today), "Tag mit Eintrag muss wieder markiert sein")
        b.tap()
        XCTAssertTrue(isChosen(b), "Zweite Karte muss ausgewaehlt sein")
        XCTAssertFalse(a.isSelected, "Hoechstens eine Auswahl gleichzeitig")
        XCTAssertFalse(isMarked(today),
                       "Die zweite Gewohnheit hat keinen Eintrag heute: nur Tage der gewaehlten Karte sind markiert")
    }

    /// Verhalten (AC-13, AC-14): Mit gewaehlter Karte oeffnet das Antippen eines Tages mit Aktivitaet
    /// weiterhin die Tagesansicht mit dem Abschnitt Gewohnheiten.
    func test_dayTap_stillOpensDetailSheet_withSelection() throws {
        let a = try deliverFirst()
        quickLog(a)
        setCalendarSwitch(a, on: true)
        openAchievements()

        let c = habitCard(a)
        XCTAssertTrue(c.waitForExistence(timeout: 10), "Karte fehlt")
        c.tap()
        XCTAssertTrue(isChosen(c), "Angetippte Karte muss ausgewaehlt sein")

        let today = calendarCell(offset: 0)
        XCTAssertTrue(today.waitForExistence(timeout: 5), "Tageszelle heute fehlt")
        XCTAssertTrue(isMarked(today), "Tag mit Eintrag muss markiert sein")
        today.tap()

        let section = el(habitsSectionId)
        XCTAssertTrue(section.waitForExistence(timeout: 10),
                      "Tagesansicht mit Abschnitt Gewohnheiten muss trotz Markierung oeffnen")
        XCTAssertTrue(section.isHittable, "Abschnitt Gewohnheiten muss sichtbar sein")
    }
}
