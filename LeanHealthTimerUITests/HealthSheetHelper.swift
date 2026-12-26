import XCTest

// #251: Der Helfer findet Blaetter und Alerts ueber Kennungen. App-Alerts: health.alert.allow|cancel,
// workout.notSaved.startAnyway|settings, workout.saveFailed.ok|settings. System-Blatt "Health-Zugriff": UIA.Health.DoNotAllow.Button,
// UIA.Health.Allow.Button, UIA.Health.AuthSheet.AllCategoryButton, Leisten HKHealthPrivacyHostAuthorizationView und
// HealthUI.HKAuthorizationTimeBoundedView. Textsuchen nur in diesem Block (Pruefung Tests/release/test-251-healthsheet-kennungen.sh).
// SYSTEMBLATT-AUSNAHMEN
// Stelle 1: Bestaetigungsknopf nach "Nicht erlauben" (Rueckfrage im Health-Dienst-Prozess)
//   DE: OK
//   EN: OK
//   Grund: fremder Prozess, System liefert keine Kennung
//   Verifiziert: nein (Rueckfrage im Baum-Auszug nicht erhoben); Text aus dem bisherigen, laufenden Helfer uebernommen
// Stelle 2: Titelleiste des Blatts "Health-Zugriff" (Kennung der Leiste ist je nach Sprache der Titel)
//   DE: Health-Zugriff
//   EN: Health Access
//   Grund: fremder Prozess, System liefert keine Kennung (Rueckfall neben HKHealthPrivacyHostAuthorizationView)
//   Verifiziert: DE im Simulator (iOS 27.2, Dienst-Prozess traegt nur den Titel als Kennung); EN nicht verifiziert, Annahme
// Stelle 3: Eintrag "Alle Dateneintraege ..." auf der Seite "Wie viele Daten ..."
//   DE: Alle Dateneinträge …
//   EN: All data … / All Recorded Data …
//   Grund: fremder Prozess, System liefert keine Kennung
//   Verifiziert: DE im Simulator ("Alle Dateneinträge und zukünftige Daten", StaticText ohne Kennung); EN nicht verifiziert, Annahme
// Stelle 4: Knopf "Erlauben" auf der Seite "Wie viele Daten ..." (HealthUI.HKAuthorizationTimeBoundedView)
//   DE: Erlauben
//   EN: Allow
//   Grund: fremder Prozess, System liefert keine Kennung (UIA.Health.Allow.Button wird zuerst gesucht)
//   Verifiziert: DE im Simulator (Button "Erlauben" ohne Kennung); EN nicht verifiziert, Annahme
// Beleg: docs/artifacts/uitest-healthsheet-kennungen-251/ac3-systemblatt-baum.txt
private enum SystemblattAusnahme {
    static var confirmOK: NSPredicate { NSPredicate(format: "identifier == 'OK' OR label == 'OK'") }
    static var sheetBar: NSPredicate {
        NSPredicate(format: """
            identifier == 'HKHealthPrivacyHostAuthorizationView' OR identifier == 'Health-Zugriff' OR label == 'Health-Zugriff' \
            OR identifier == 'Health Access' OR label == 'Health Access'
            """)
    }
    static var allEntries: NSPredicate {
        NSPredicate(format: """
            label BEGINSWITH 'Alle Dateneintr' OR label BEGINSWITH 'All data' OR label BEGINSWITH 'All Recorded Data'
            """)
    }
    static var timeBoundedAllow: NSPredicate {
        NSPredicate(format: "identifier == 'UIA.Health.Allow.Button' OR label == 'Erlauben' OR label == 'Allow'")
    }
}
// ENDE SYSTEMBLATT-AUSNAHMEN

extension XCUIApplication {
    /// Frischer Simulator: HealthKit zeigt das Zugriffsblatt ("Health-Zugriff") im App-Prozess oder in
    /// einem Health-Dienst-Prozess. Tab-Tipps gehen sonst ins Leere. Fuer die UI-Tests reicht Ablehnen;
    /// Tracker-Eintraege liegen in SwiftData. Mehrfach pruefen, weil je HealthKit-Typ ein eigenes Blatt kommen kann.
    /// Aufruf direkt nach `launch()`.
    /// `until`: kehrt sofort zurueck, sobald dieses Element existiert (z. B. der Countdown eines Programms, das nach
    /// dem Blatt startet), und tippt ohne das Warten auf das Ende der App-Animationen (`tapWithoutIdleWait`, #229). Ohne diese
    /// Angabe wartet die letzte Runde ~20 s auf ein weiteres Blatt, und ein 20-s-Countdown laeuft in dieser Zeit ab (#122).
    /// Ergebnis nur mit `until`: Beginn des letzten Tipps, `nil` ohne Tipp.
    @discardableResult
    func dismissHealthSheetIfAny(until: XCUIElement? = nil) -> Date? {
        if let until { return dismissHealthSheets(until: until) }
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let denyPredicate = NSPredicate(format: "identifier == 'UIA.Health.DoNotAllow.Button'")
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
            var handled = false
            for host in hosts {
                let ok = host.buttons.matching(SystemblattAusnahme.confirmOK).firstMatch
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
            let sheetBar = navigationBars.matching(SystemblattAusnahme.sheetBar).firstMatch
            if sheetBar.exists, tables.firstMatch.exists {
                tables.firstMatch.swipeUp()
                continue
            }
            break
        }
        return nil
    }

    /// #229 Runde 4 (AC-8): Fuehrt `body` aus, ohne dass XCUITest vor und nach einem Tipp auf das Ende aller Animationen der App
    /// wartet (hoechstens 60 s je Tipp). Ein laufender Countdown startet jede Sekunde eine neue Animation, ein gewoehnlicher Tipp
    /// kann ihn deshalb verschlafen. Nur fuer Tipps, nach denen oder waehrend derer ein Countdown laeuft.
    /// XCTest bietet dafuer keinen oeffentlichen Schalter; `idleAnimationWaitEnabled` ist eine undokumentierte Eigenschaft von
    /// `XCUIApplication`. Fehlt sie in einer spaeteren Fassung, bleibt es beim Warten. Der Umweg ueber eine Koordinate des
    /// Startbildschirms geht nicht: XCUITest haelt den Alert der App dann fuer eine Stoerung und drueckt "Abbrechen".
    private func withoutAnimationWait(_ body: () -> Void) {
        let key = "idleAnimationWaitEnabled"
        let known = responds(to: NSSelectorFromString("setIdleAnimationWaitEnabled:"))
        if known { setValue(false, forKey: key) } else { print("[withoutAnimationWait] \(key) fehlt, Tipps warten auf Animationen") }
        defer { if known { setValue(true, forKey: key) } }
        body()
    }

    /// Tipp auf ein Element der App ohne das Warten auf das Ende der Animationen (`withoutAnimationWait`).
    func tapWithoutIdleWait(_ element: XCUIElement) { withoutAnimationWait { element.tap() } }

    /// Tippt `element` (Knopf eines Alerts oder Blatts) ohne Animationswarten an. Ein Tipp waehrend des Einblendens kann ins Leere
    /// gehen, deshalb bis zu zwei Wiederholungen, solange der Knopf stehen bleibt und `target` fehlt. `onSheet`: Knopf eines
    /// Health-Blatts, per Bildschirmkoordinate und nur, wenn er ruhig steht (`standsStill`). Ergebnis: ob getippt wurde.
    @discardableResult
    private func tapAway(_ element: XCUIElement, target: XCUIElement, onSheet: Bool = false) -> Bool {
        var tapped = false
        for _ in 0..<3 {
            if onSheet {
                guard standsStill(element) else { return tapped }
                withoutAnimationWait { tapByCoordinate(element) }
            } else {
                withoutAnimationWait { element.tap() }
            }
            tapped = true
            let end = Date().addingTimeInterval(2)
            while Date() < end { if target.exists || !element.exists { return true } }
        }
        return tapped
    }

    /// Der Knopf steht in zwei Abfragen im Abstand von 0,2 s an derselben Stelle, das Blatt oeffnet oder schliesst also nicht gerade.
    /// Nur zum Vergleichen: `snapshot()` liefert fuer den Health-Dienst-Prozess andere Masse als `frame`, getippt wird nach `frame`.
    private func standsStill(_ element: XCUIElement) -> Bool {
        guard element.exists, let first = try? element.snapshot().frame, !first.isEmpty else { return false }
        _ = XCTWaiter().wait(for: [XCTestExpectation(description: "Blatt steht")], timeout: 0.2)
        guard element.exists, let second = try? element.snapshot().frame else { return false }
        return first == second
    }

    /// `dismissHealthSheetIfAny(until:)` mit Ziel: fragt Ziel, "OK" und "Nicht erlauben" im Wechsel ab, statt je Knopf zu warten.
    /// Endet, sobald `target` steht oder 15 s lang kein Blatt zu bedienen war.
    private func dismissHealthSheets(until target: XCUIElement) -> Date? {
        let deny = NSPredicate(format: "identifier == 'UIA.Health.DoNotAllow.Button'")
        let sheetBar = SystemblattAusnahme.sheetBar
        var lastTap: Date?
        var actions = 0
        var end = Date().addingTimeInterval(15)
        while Date() < end, actions < 10 {
            if target.exists { return lastTap }
            let hosts = healthSheetHosts.filter { $0.state != .notRunning }   // eine Abfrage an eine beendete App kostet 2 s
            let denyButtons = hosts.map { $0.buttons.matching(deny).firstMatch }
            if let ok = hosts.map({ $0.buttons.matching(SystemblattAusnahme.confirmOK).firstMatch }).first(where: \.exists) {
                let begin = Date()
                guard tapAway(ok, target: target, onSheet: true) else { continue }
                lastTap = begin
                // Nach "OK" schliesst das Blatt; seine Knoepfe stehen noch kurz im Baum und duerfen keinen Tipp mehr bekommen.
                let closing = Date().addingTimeInterval(3)
                while Date() < closing, !target.exists, denyButtons.contains(where: \.exists) {}
            } else if let button = denyButtons.first(where: \.exists) {
                let begin = Date()
                guard tapAway(button, target: target, onSheet: true) else { continue }
                lastTap = begin
            } else if navigationBars.matching(sheetBar).firstMatch.exists, tables.firstMatch.exists {
                tables.firstMatch.swipeUp()   // langes Blatt: "Nicht erlauben" liegt unterhalb des sichtbaren Bereichs
            } else {
                continue
            }
            actions += 1
            end = Date().addingTimeInterval(15)
        }
        return lastTap
    }
}

// MARK: - #122 Programmstart: Health-Rueckfragen

extension XCUIApplication {
    /// "Allow"/"Erlauben" im Hinweisfenster der App, gefunden ueber die Kennung (#253, #251).
    var healthAccessAllowButton: XCUIElement {
        healthAccessAlert.buttons.matching(identifier: "health.alert.allow").firstMatch
    }

    /// Alert "Health Access" (nie gefragt) vor dem Programmstart, erkannt am Knopf `health.alert.allow` (#251).
    var healthAccessAlert: XCUIElement {
        alerts.containing(.button, identifier: "health.alert.allow").firstMatch
    }

    /// Rueckfrage "Training wird nicht gespeichert" (Schreiben verweigert), erkannt am Knopf `workout.notSaved.startAnyway`.
    var workoutNotSavedAlert: XCUIElement {
        alerts.containing(.button, identifier: "workout.notSaved.startAnyway").firstMatch
    }

    /// Alert "Nicht in Health gespeichert" (Schreibfehler nach dem Ende), erkannt am Knopf `workout.saveFailed.ok`.
    var workoutWriteFailedAlert: XCUIElement {
        alerts.containing(.button, identifier: "workout.saveFailed.ok").firstMatch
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
        let bar = SystemblattAusnahme.sheetBar   // Ausnahme Stelle 2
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
    /// Nur ueber Kennungen (#251). Gibt false zurueck, wenn das Blatt nicht erscheint.
    @discardableResult
    func allowHealthSheetCompletely(timeout: TimeInterval = 15) -> Bool {
        let selectAll = NSPredicate(format: "identifier == 'UIA.Health.AuthSheet.AllCategoryButton'")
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
        let allowPredicate = NSPredicate(format: "identifier == 'UIA.Health.Allow.Button'")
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
        let selectAll = NSPredicate(format: "identifier == 'UIA.Health.AuthSheet.AllCategoryButton'")
        let allowPredicate = NSPredicate(format: "identifier == 'UIA.Health.Allow.Button'")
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
        let allEntries = SystemblattAusnahme.allEntries        // Ausnahme Stelle 3
        let allowPredicate = SystemblattAusnahme.timeBoundedAllow   // Ausnahme Stelle 4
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
    /// `until` (#229 Runde 4): das Element, das nach dem Start erscheint (z. B. der Countdown). Dann endet die Suche, sobald es
    /// steht, und die Tipps gehen ueber `tapWithoutIdleWait`. Ergebnis nur mit `until`: Beginn des letzten Tipps, `nil` ohne Tipp.
    @discardableResult
    func handleProgramStartHealthPrompts(until target: XCUIElement? = nil) -> Date? {
        let allow = alerts.buttons.matching(identifier: "health.alert.allow").firstMatch
        let startAnyway = alerts.buttons.matching(identifier: "workout.notSaved.startAnyway").firstMatch
        let deadline = Date().addingTimeInterval(target == nil ? 2 : 8)   // mit Ziel ohne das Warten nach dem Start-Tipp
        while Date() < deadline {
            if let target, target.exists { return nil }
            if startAnyway.exists {
                let tapped = Date()
                if let target { tapAway(startAnyway, target: target) } else { startAnyway.tap() }
                return tapped
            }
            if allow.exists {
                let tapped = Date()
                if let target { tapAway(allow, target: target) } else { allow.tap() }
                return dismissHealthSheetIfAny(until: target) ?? tapped
            }
            _ = allow.waitForExistence(timeout: 0.3)
        }
        return nil
    }

    /// #122: Endet ein Programm nach der Mindestdauer ohne Health-Freigabe, erscheint "Nicht in Health gespeichert";
    /// die Karte schliesst erst nach "OK". Bestaetigt den Alert, falls er erscheint (bis 3 s), sonst kein Effekt.
    func acknowledgeWriteFailedAlertIfAny() {
        let alert = workoutWriteFailedAlert
        guard alert.waitForExistence(timeout: 3) else { return }
        let ok = alert.buttons["workout.saveFailed.ok"].firstMatch
        if ok.waitForExistence(timeout: 2) { ok.tap() }
    }
}

// MARK: - #167 Offene Meditation starten

extension XCUIApplication {
    /// Startet die offene Meditation (erster Reiter "Meditation", Knopf `play.circle.fill`) und gibt true zurueck,
    /// sobald die laufende Karte (Ring `meditation.ring`, darunter "Beenden") steht. Reiter haben keine Kennung: Position 0.
    /// iOS 27.2: Das Start-Blatt "Health-Zugriff" (nur "Minuten der Achtsamkeit") liegt schon ab dem
    /// App-Start ueber allem und schluckt Tab- und Play-Tipp; es wird zuerst abgelehnt (#167).
    /// Danach optional Alert "Health Access" → "Erlauben" und System-Blatt komplett erlauben.
    func startOpenMeditation() -> Bool {
        dismissStartHealthSheetIfAny()
        let meditationTab = tabBars.buttons.element(boundBy: 0)
        guard meditationTab.waitForExistence(timeout: 10) else { return false }
        meditationTab.tap()
        let playButton = buttons["play.circle.fill"]
        guard playButton.waitForExistence(timeout: 5) else { return false }
        playButton.tap()
        if healthAccessAlert.waitForExistence(timeout: 5) {
            healthAccessAlert.buttons["health.alert.allow"].firstMatch.tap()
            if !allowHealthSheetCompletely() { dismissHealthSheetIfAny() }
        }
        // Nach dem Health-Blatt kann ein Countdown vor dem Start laufen.
        return descendants(matching: .any).matching(identifier: "meditation.ring").firstMatch.waitForExistence(timeout: 30)
    }
}
