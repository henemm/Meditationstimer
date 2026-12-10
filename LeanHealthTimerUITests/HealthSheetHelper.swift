import XCTest

extension XCUIApplication {
    /// Frischer Simulator: HealthKit zeigt das Zugriffsblatt ("Health-Zugriff") im App-Prozess oder in
    /// einem Health-Dienst-Prozess. Tab-Tipps gehen sonst ins Leere. Fuer die UI-Tests reicht Ablehnen;
    /// Tracker-Eintraege liegen in SwiftData. Mehrfach pruefen, weil je HealthKit-Typ ein eigenes Blatt kommen kann.
    /// Aufruf direkt nach `launch()`.
    /// `until`: kehrt sofort zurueck, sobald dieses Element existiert (z. B. der Countdown eines Programms, das nach
    /// dem Blatt startet). Ohne diese Angabe wartet die letzte Runde ~20 s auf ein weiteres Blatt, und ein
    /// 20-s-Countdown laeuft in dieser Zeit ab (#122).
    func dismissHealthSheetIfAny(until: XCUIElement? = nil) {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let denyPredicate = NSPredicate(
            format: "identifier == 'UIA.Health.DoNotAllow.Button' OR label == 'Nicht erlauben' OR label == 'Don’t Allow' OR label == \"Don't Allow\""
        )
        let hosts: [XCUIApplication] = [
            self,
            XCUIApplication(bundleIdentifier: "com.apple.HealthPrivacyService"),
            XCUIApplication(bundleIdentifier: "com.apple.Health"),
            springboard,
        ]
        // Ablauf je Blatt: "Nicht erlauben", danach Bestaetigungsdialog "OK". Beide liegen im
        // Health-Dienst-Prozess; dort erst "OK" (liegt oben), dann "Nicht erlauben".
        // Normales tap() scheitert ("Element nicht mehr gueltig"), daher per Bildschirmkoordinate.
        func tapByCoordinate(_ element: XCUIElement) {
            let frame = element.frame
            coordinate(withNormalizedOffset: .zero)
                .withOffset(CGVector(dx: frame.midX, dy: frame.midY)).tap()
        }
        for _ in 0..<8 {
            if let until, until.exists { return }
            var handled = false
            for host in hosts {
                let ok = host.buttons["OK"]
                if ok.waitForExistence(timeout: host === self ? 2 : 1) {
                    tapByCoordinate(ok)
                    handled = true
                    break
                }
            }
            if handled { continue }
            for host in hosts {
                let deny = host.buttons.matching(denyPredicate).firstMatch
                if deny.waitForExistence(timeout: host === self ? 3 : 1) {
                    tapByCoordinate(deny)
                    handled = true
                    break
                }
            }
            if handled { continue }
            // Langes Blatt (10 Themen): "Nicht erlauben" liegt unterhalb des sichtbaren Bereichs und
            // ist erst nach dem Scrollen als Knopf im Baum. Blatt erkennt man an der Titelleiste.
            // Englisch heisst die Leiste "Health Access"; im Baum traegt sie die Kennung des System-Blatts.
            let sheetBar = navigationBars.matching(NSPredicate(format: """
                identifier == 'Health-Zugriff' OR label == 'Health-Zugriff' OR identifier == 'Health Access' \
                OR label == 'Health Access' OR identifier == 'HKHealthPrivacyHostAuthorizationView'
                """)).firstMatch
            if sheetBar.exists, tables.firstMatch.exists {
                tables.firstMatch.swipeUp()
                continue
            }
            break
        }
    }
}

// MARK: - #122 Programmstart: Health-Rueckfragen

extension XCUIApplication {
    /// Alert "Health Access" (nie gefragt) vor dem Programmstart. Englische und deutsche Titel.
    var healthAccessAlert: XCUIElement {
        alerts.matching(NSPredicate(format: "label == 'Health Access' OR label == 'Health-Zugang'")).firstMatch
    }

    /// Rueckfrage "Training wird nicht gespeichert" (Schreiben verweigert).
    var workoutNotSavedAlert: XCUIElement {
        alerts.matching(NSPredicate(
            format: "label BEGINSWITH 'Workout won' OR label == 'Training wird nicht gespeichert'"
        )).firstMatch
    }

    /// Alert "Nicht in Health gespeichert" (Schreibfehler nach dem Ende).
    var workoutWriteFailedAlert: XCUIElement {
        alerts.matching(NSPredicate(format: "label == 'Not Saved to Health' OR label == 'Nicht in Health gespeichert'")).firstMatch
    }

    /// Alle Wirt-Prozesse, in denen das System-Blatt "Health-Zugriff" liegen kann.
    private var healthSheetHosts: [XCUIApplication] {
        [
            self,
            XCUIApplication(bundleIdentifier: "com.apple.HealthPrivacyService"),
            XCUIApplication(bundleIdentifier: "com.apple.Health"),
            XCUIApplication(bundleIdentifier: "com.apple.springboard"),
        ]
    }

    /// Ein System-Blatt "Health-Zugriff" liegt gerade ueber der App (#229, AC-34). Ein Rest im Health-Dienst-Prozess bleibt
    /// nach dem Schliessen im Baum; deshalb gilt das Blatt nur als da, wenn die Tab-Leiste verdeckt ist.
    var healthSheetCoversApp: Bool {
        guard !tabBars.firstMatch.isHittable else { return false }
        let deny = NSPredicate(format: "identifier == 'UIA.Health.DoNotAllow.Button'")
        let bar = NSPredicate(format: """
            identifier == 'HKHealthPrivacyHostAuthorizationView' OR identifier == 'Health-Zugriff' OR identifier == 'Health Access'
            """)
        return healthSheetHosts.contains {
            $0.descendants(matching: .any).matching(deny).firstMatch.exists || $0.navigationBars.matching(bar).firstMatch.exists
        }
    }

    private func tapByCoordinate(_ element: XCUIElement) {
        let frame = element.frame
        coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: frame.midX, dy: frame.midY)).tap()
    }

    /// Das Start-Blatt (nur "Minuten der Achtsamkeit") erscheint kurz nach dem App-Start, auch nach
    /// `resetAuthorizationStatus(for: .health)`. Es entscheidet NICHT ueber Workouts und wird abgelehnt.
    /// Wartet bis 10 s auf das Blatt; ohne Blatt kehrt die Funktion zurueck.
    func dismissStartHealthSheetIfAny() {
        let deny = NSPredicate(format: "identifier == 'UIA.Health.DoNotAllow.Button'")
        let deadline = Date().addingTimeInterval(10)
        while Date() < deadline {
            for host in healthSheetHosts {
                if host.buttons.matching(deny).firstMatch.waitForExistence(timeout: 1) {
                    dismissHealthSheetIfAny()
                    return
                }
            }
        }
    }

    /// Erlaubt im System-Blatt alle Themen: "Alle 10 Themen auswaehlen" (Kennung
    /// `UIA.Health.AuthSheet.AllCategoryButton`), danach "Erlauben" (`UIA.Health.Allow.Button`).
    /// Labels (DE/EN) nur als Rueckfall. Gibt false zurueck, wenn das Blatt nicht erscheint.
    @discardableResult
    func allowHealthSheetCompletely(timeout: TimeInterval = 15) -> Bool {
        let selectAll = NSPredicate(format: """
            identifier == 'UIA.Health.AuthSheet.AllCategoryButton' OR label BEGINSWITH 'Alle ' \
            OR label == 'Turn On All'
            """)
        var selected = false
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline, !selected {
            for host in healthSheetHosts {
                let all = host.descendants(matching: .any).matching(selectAll).firstMatch
                if all.waitForExistence(timeout: 1) {
                    tapByCoordinate(all)
                    selected = true
                    break
                }
            }
        }
        guard selected else { return false }
        let allowPredicate = NSPredicate(
            format: "identifier == 'UIA.Health.Allow.Button' OR label == 'Allow' OR label == 'Erlauben'"
        )
        // Langes Blatt: "Erlauben" liegt unterhalb des sichtbaren Bereichs, erst nach dem Scrollen
        // hat der Knopf eine absolute Position und ist aktiv.
        for _ in 0..<8 {
            for host in healthSheetHosts {
                let allow = host.buttons.matching(allowPredicate).firstMatch
                if allow.exists, allow.isEnabled, allow.isHittable {
                    tapByCoordinate(allow)
                    confirmTimeBoundedPageIfAny()
                    return true
                }
            }
            let table = tables.firstMatch
            if table.exists { table.swipeUp() } else { swipeUp() }
        }
        return false
    }

    /// #213: Erlaubt ALLE nacheinander erscheinenden Health-Blaetter. Nach frischer Freigabe kommt zuerst ein
    /// Ein-Typ-Blatt ("Minuten der Achtsamkeit", Einzelschalter statt "Alle ..."-Knopf), danach das grosse Blatt.
    /// Je Blatt: "Alle ..." waehlen, sonst alle ausgeschalteten Einzelschalter einschalten; dann "Erlauben".
    /// Gibt true zurueck, wenn mindestens ein Blatt erlaubt wurde und danach binnen `quiet` Sekunden keines mehr kam;
    /// false, wenn gar kein Blatt erschien oder eines nicht bedient werden konnte.
    @discardableResult
    func allowAllHealthSheets(timeout: TimeInterval = 30, quiet: TimeInterval = 6) -> Bool {
        let selectAll = NSPredicate(format: """
            identifier == 'UIA.Health.AuthSheet.AllCategoryButton' OR label BEGINSWITH 'Alle ' \
            OR label == 'Turn On All'
            """)
        let allowPredicate = NSPredicate(
            format: "identifier == 'UIA.Health.Allow.Button' OR label == 'Allow' OR label == 'Erlauben'"
        )
        // Ein Blatt gilt als da, sobald Erlauben, Nicht erlauben oder "Alle ..." im Baum steht (auf dem grossen Blatt
        // hat "Erlauben" erst nach dem Scrollen eine Position).
        let anyControl = NSPredicate(format: """
            identifier == 'UIA.Health.Allow.Button' OR identifier == 'UIA.Health.DoNotAllow.Button' \
            OR identifier == 'UIA.Health.AuthSheet.AllCategoryButton'
            """)
        // Tipp relativ zum Element (die Rahmen im Health-Dienst-Prozess sind skaliert, absolute Punkte treffen daneben).
        func press(_ element: XCUIElement) {
            element.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        }
        var handled = 0
        var wait = timeout
        while true {
            let deadline = Date().addingTimeInterval(wait)
            var sheetHost: XCUIApplication?
            while Date() < deadline, sheetHost == nil {
                for host in healthSheetHosts {
                    // Nur sichtbare Bedienelemente zaehlen: ein Rest im Health-Dienst-Prozess nach dem Schliessen
                    // liegt noch im Baum, ein Tipp darauf holt den Dienst nach vorn (schwarzer Bildschirm).
                    let control = host.descendants(matching: .any).matching(anyControl).firstMatch
                    // Frames im Health-Dienst-Prozess sind skaliert; isHittable kann dort false sein, obwohl das Blatt oben liegt.
                    // Dann zeigt die verdeckte Tab-Leiste der App das Blatt an.
                    if control.waitForExistence(timeout: 1), control.isHittable || !tabBars.firstMatch.isHittable {
                        sheetHost = host
                        break
                    }
                }
            }
            guard let host = sheetHost else { return handled > 0 }
            if handled >= 4 { return false } // Sicherung gegen Endlosschleife
            let all = host.descendants(matching: .any).matching(selectAll).firstMatch
            if all.exists {
                press(all)
            } else {
                // Ein-Typ-Blatt: Einzelschalter einschalten (Wert "0" = aus).
                for index in 0..<host.switches.count {
                    let toggle = host.switches.element(boundBy: index)
                    if toggle.exists, "\(toggle.value ?? "0")" == "0" { press(toggle) }
                }
            }
            var tapped = false
            for _ in 0..<8 where !tapped {
                for h in healthSheetHosts {
                    // Auf dem grossen Blatt liegen "Erlauben"/"Nicht erlauben" als Zellen mit Text (ohne Button).
                    let allow = h.descendants(matching: .any).matching(allowPredicate).firstMatch
                    if allow.exists, allow.isEnabled, allow.isHittable {
                        press(allow)
                        confirmTimeBoundedPageIfAny()
                        tapped = true
                        break
                    }
                }
                if tapped { break }
                // wie allowHealthSheetCompletely: gescrollt wird ueber die App, nicht ueber den Health-Dienst
                let table = tables.firstMatch
                if table.exists { table.swipeUp() } else { swipeUp() }
            }
            guard tapped else {
                print("[allowAllHealthSheets] kein Erlauben-Knopf bedienbar (Blatt \(handled + 1)):\n\(host.debugDescription)")
                return false
            }
            handled += 1
            wait = quiet
        }
    }

    /// Zweite Seite des Blatts (Lesetypen): "Wie viele Daten ...". Kennung der Leiste
    /// `HealthUI.HKAuthorizationTimeBoundedView`. Waehlt "Alle Dateneinträge ..." und bestaetigt mit "Erlauben".
    /// Erscheint die Seite nicht (nur Schreibtypen), kehrt die Funktion nach kurzer Wartezeit zurueck.
    private func confirmTimeBoundedPageIfAny() {
        let bar = NSPredicate(format: "identifier == 'HealthUI.HKAuthorizationTimeBoundedView'")
        let allEntries = NSPredicate(format: """
            label BEGINSWITH 'Alle Dateneintr' OR label BEGINSWITH 'All data' \
            OR label BEGINSWITH 'All Recorded Data'
            """)
        let allowPredicate = NSPredicate(format: "label == 'Erlauben' OR label == 'Allow'")
        for host in healthSheetHosts {
            guard host.navigationBars.matching(bar).firstMatch.waitForExistence(timeout: 4) else { continue }
            let entry = host.staticTexts.matching(allEntries).firstMatch
            if entry.waitForExistence(timeout: 3) { tapByCoordinate(entry) }
            let allow = host.buttons.matching(allowPredicate).firstMatch
            let enabled = XCTNSPredicateExpectation(predicate: NSPredicate(format: "isEnabled == true"), object: allow)
            _ = XCTWaiter().wait(for: [enabled], timeout: 5)
            if allow.exists { tapByCoordinate(allow) }
            return
        }
    }

    /// Fuer Bestandstests, die ein Programm starten und die Freigabe nicht pruefen (AC-9):
    /// Bedient nach dem Tipp auf "Start" optional den Alert "Health Access" ("Allow"; danach Blatt ablehnen,
    /// das Programm startet trotzdem) oder die Rueckfrage "Training wird nicht gespeichert" ("Start Anyway").
    /// Ohne Alert kehrt die Funktion nach kurzer Wartezeit zurueck.
    func handleProgramStartHealthPrompts() {
        let allow = alerts.buttons.matching(NSPredicate(format: "label == 'Allow' OR label == 'Erlauben'")).firstMatch
        let startAnyway = alerts.buttons.matching(NSPredicate(format: "label == 'Start Anyway' OR label == 'Trotzdem starten'")).firstMatch
        let deadline = Date().addingTimeInterval(2)
        while Date() < deadline {
            if startAnyway.exists {
                startAnyway.tap()
                return
            }
            if allow.exists {
                allow.tap()
                dismissHealthSheetIfAny()
                return
            }
            _ = allow.waitForExistence(timeout: 0.3)
        }
    }

    /// #122: Endet ein Programm nach der Mindestdauer ohne Health-Freigabe, erscheint "Nicht in Health gespeichert";
    /// die Karte schliesst erst nach "OK". Bestaetigt den Alert, falls er erscheint (bis 3 s), sonst kein Effekt.
    func acknowledgeWriteFailedAlertIfAny() {
        let alert = workoutWriteFailedAlert
        guard alert.waitForExistence(timeout: 3) else { return }
        let ok = alert.buttons["OK"]
        if ok.waitForExistence(timeout: 2) { ok.tap() }
    }
}

// MARK: - #167 Offene Meditation starten

extension XCUIApplication {
    /// Startet die offene Meditation (Tab "Meditation", Knopf `play.circle.fill`) und gibt true zurueck,
    /// sobald die laufende Karte mit "Beenden" steht.
    /// iOS 27.2: Das Start-Blatt "Health-Zugriff" (nur "Minuten der Achtsamkeit") liegt schon ab dem
    /// App-Start ueber allem und schluckt Tab- und Play-Tipp; es wird zuerst abgelehnt (#167).
    /// Danach optional Alert "Health Access" → "Erlauben" und System-Blatt komplett erlauben.
    func startOpenMeditation() -> Bool {
        dismissStartHealthSheetIfAny()
        let meditationTab = tabBars.buttons["Meditation"]
        guard meditationTab.waitForExistence(timeout: 10) else { return false }
        meditationTab.tap()
        let playButton = buttons["play.circle.fill"]
        guard playButton.waitForExistence(timeout: 5) else { return false }
        playButton.tap()
        if healthAccessAlert.waitForExistence(timeout: 5) {
            healthAccessAlert.buttons.matching(
                NSPredicate(format: "label == 'Erlauben' OR label == 'Allow'")
            ).firstMatch.tap()
            if !allowHealthSheetCompletely() { dismissHealthSheetIfAny() }
        }
        // Nach dem Health-Blatt kann ein Countdown vor dem Start laufen.
        return buttons["Beenden"].firstMatch.waitForExistence(timeout: 30)
    }
}
