//
//  ClaudeSyncTriggerTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #267 Durchgang D2 (S13e, Epic #160): der eine Ausloeser des Abgleichs.
//  Spec: DOCS/specs/features/feature-267-rueckmeldung-gewohnheiten.md (AC-4, AC-14, AC-15, Implementation Details 4).
//
//  Festgelegte neue Schnittstelle:
//    ClaudeSyncTrigger (@MainActor):
//      init(context: ModelContext, pause: Duration = .seconds(1),
//           beginBackground: @escaping (_ expired: @escaping @MainActor () -> Void) -> (@MainActor () -> Void),
//           run: @escaping @MainActor () async -> Void)
//      request(immediately: Bool = false)   // Start und Vordergrund: ohne Sammelpause
//      enterBackground()                    // speichert Offenes sofort; Offenes wird ohne Rest der Sammelpause gesendet
//    D4 (AC-21): beobachtet auch Notification.Name.healthSessionSaved (Services/HealthKitManager.swift), auch von fremden Threads.
//    `beginBackground` fordert Hintergrundzeit an und liefert die Funktion, die sie beendet.
//

import XCTest
import SwiftData
@testable import Lean_Health_Timer

@MainActor
final class ClaudeSyncTriggerTests: XCTestCase {

    /// Zaehlt Durchlaeufe und Hintergrundzeit; `imLauf` laeuft innerhalb eines Durchlaufs (Argument: seine Nummer ab 1).
    private final class Zaehler {
        var laeufe = 0, beginne = 0, enden = 0
        var ereignisse: [String] = []
        var abgelaufen: (@MainActor () -> Void)?
        var imLauf: (@MainActor (Int) async -> Void)?
    }

    private var halter: [ClaudeSyncTrigger] = []

    override func tearDown() async throws {
        halter = []
        try await super.tearDown()
    }

    private func baue(_ context: ModelContext, pause: Duration = .milliseconds(50)) -> (ClaudeSyncTrigger, Zaehler) {
        let z = Zaehler()
        let trigger = ClaudeSyncTrigger(context: context, pause: pause, beginBackground: { abgelaufen in
            z.beginne += 1
            z.ereignisse.append("begin")
            z.abgelaufen = abgelaufen
            return { z.enden += 1; z.ereignisse.append("end") }
        }, run: {
            z.laeufe += 1
            let nummer = z.laeufe
            await z.imLauf?(nummer)
            z.ereignisse.append("lauf")
        })
        halter.append(trigger)
        return (trigger, z)
    }

    private func kontext() throws -> ModelContext { ModelContext(try CardTestSupport.makeContainer()) }

    private func warte(_ meldung: String, _ bedingung: () -> Bool, file: StaticString = #filePath, line: UInt = #line) async {
        let ende = ContinuousClock.now + .seconds(5)
        while !bedingung(), ContinuousClock.now < ende { try? await Task.sleep(for: .milliseconds(10)) }
        XCTAssertTrue(bedingung(), meldung, file: file, line: line)
    }

    /// Laesst genug Zeit fuer einen faelschlichen weiteren Durchlauf (Vielfaches der Sammelpause von 50 ms).
    private func ruhe() async { try? await Task.sleep(for: .milliseconds(400)) }

    // MARK: AC-4: was einen Abgleich ausloest

    /// Verhalten: Speichern in der Gewohnheiten-Datenbank stoesst genau einen Durchlauf an, ohne weiteren Aufruf.
    func testSpeichernLoestEinenDurchlaufAus() async throws {
        let context = try kontext()
        let (_, z) = baue(context)
        context.insert(Tracker(name: "Wasserglas Pruefung", icon: "💧", type: .good, trackingMode: .counter))
        try context.save()
        await warte("Speichern loest keinen Abgleich aus") { z.laeufe == 1 }
        await ruhe()
        XCTAssertEqual(z.laeufe, 1, "Ein Speichern ergibt genau einen Durchlauf")
    }

    /// Verhalten: Auch das selbsttaetige Speichern des Hauptkontexts (Zaehler und Stufen rufen kein save) loest aus.
    func testSelbsttaetigesSpeichernErreichtDenAusloeser() async throws {
        let container = try CardTestSupport.makeContainer()
        let context = container.mainContext
        context.autosaveEnabled = true
        let (_, z) = baue(context)
        let tracker = Tracker(name: "Zaehler Pruefung", icon: "🥕", type: .good, trackingMode: .counter)
        context.insert(tracker)
        _ = TrackerManager.shared.logEntry(for: tracker, value: 1, in: context)
        await warte("Das selbsttaetige Speichern erreicht den Ausloeser nicht") { z.laeufe >= 1 }
        XCTAssertFalse(context.hasChanges)
    }

    /// Verhalten: Das Ende einer Sitzung (Tagebuch) stoesst einen Durchlauf an.
    func testTagebuchLoestAus() async throws {
        let (_, z) = baue(try kontext())
        let name = "ClaudeSyncTriggerTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        addTeardownBlock { UserDefaults(suiteName: name)?.removePersistentDomain(forName: name) }
        SessionDiary(defaults: defaults).record(kind: .breath, programId: "claude.x", startedAt: Date(), durationSeconds: 60, completed: true)
        await warte("Das Sitzungsende loest keinen Abgleich aus") { z.laeufe == 1 }
    }

    /// Verhalten (AC-21, D4): Die Meldung nach dem Schreiben nach Health stoesst allein, ohne Tagebuch und ohne Speichern, genau einen Durchlauf an.
    func testHealthMeldungAlleinLoestGenauEinenDurchlaufAus() async throws {
        let (_, z) = baue(try kontext())
        NotificationCenter.default.post(name: .healthSessionSaved, object: nil)
        await warte("Die Einheit in Health loest keinen Abgleich aus") { z.laeufe == 1 }
        await ruhe()
        XCTAssertEqual(z.laeufe, 1, "Eine Einheit ergibt genau einen Durchlauf")
        XCTAssertEqual(z.ereignisse, ["begin", "lauf", "end"])
    }

    /// Verhalten (AC-21, D4): Health antwortet auf einem fremden Thread; auch dann genau ein Durchlauf, auf dem Hauptthread.
    func testHealthMeldungVonFremdemThreadLoestGenauEinenDurchlaufAus() async throws {
        let (_, z) = baue(try kontext())
        var aufHauptthread: Bool?
        z.imLauf = { _ in aufHauptthread = pthread_main_np() != 0 }
        await withCheckedContinuation { (fertig: CheckedContinuation<Void, Never>) in
            DispatchQueue.global().async {
                XCTAssertFalse(Thread.isMainThread, "Voraussetzung: fremder Thread")
                NotificationCenter.default.post(name: .healthSessionSaved, object: nil)
                fertig.resume()
            }
        }
        await warte("Die Einheit in Health loest keinen Abgleich aus") { z.laeufe == 1 }
        await ruhe()
        XCTAssertEqual(z.laeufe, 1)
        XCTAssertEqual(aufHauptthread, true)
    }

    /// Verhalten (AC-21, D4): Tagebuch und kurz darauf Health: Kommt die Meldung waehrend des Durchlaufs, der die Minuten schon gelesen hat,
    /// folgt genau ein weiterer, und danach ist Ruhe.
    func testHealthMeldungWaehrendEinesDurchlaufsErgibtGenauEinenWeiteren() async throws {
        let (trigger, z) = baue(try kontext())
        z.imLauf = { if $0 == 1 { NotificationCenter.default.post(name: .healthSessionSaved, object: nil) } }
        trigger.request()
        await warte("kein Folgedurchlauf nach der Meldung") { z.laeufe == 2 }
        await ruhe()
        XCTAssertEqual(z.laeufe, 2)
    }

    /// Verhalten (AC-21, D4): Die Meldung folgt dem Ergebnis des Schreibens: bei Fehler keine, bei Erfolg genau eine, fuer Meditation und Workout.
    /// Ohne Schreibrecht (frischer Simulator) prueft der Test nur den Fehlerfall; den Erfolg belegen die Tests zu `HealthKitManager.announcing`.
    /// Die Einheiten liegen im Jahr 2001, damit sie keinen anderen Test beruehren.
    func testHealthMeldungFolgtDemErgebnisDesSchreibens() async throws {
        final class Zahl: @unchecked Sendable { let sperre = NSLock(); var n = 0; func plus() { sperre.withLock { n += 1 } } }
        let start = Date(timeIntervalSinceReferenceDate: 43_200), ende = start.addingTimeInterval(120)
        let schreiben: [(String, () async throws -> Void)] = [
            ("logMindfulness", { try await HealthKitManager.shared.logMindfulness(start: start, end: ende) }),
            ("logWorkout", { try await HealthKitManager.shared.logWorkout(start: start, end: ende) }),
        ]
        for (name, schreibe) in schreiben {
            let zahl = Zahl()
            let beobachter = NotificationCenter.default.addObserver(forName: .healthSessionSaved, object: nil, queue: nil) { _ in zahl.plus() }
            defer { NotificationCenter.default.removeObserver(beobachter) }
            var gelungen = true
            do { try await schreibe() } catch { gelungen = false }
            await ruhe()
            print("[healthSessionSaved] \(name): Schreiben \(gelungen ? "gelungen" : "gescheitert"), Meldungen \(zahl.n)")
            XCTAssertEqual(zahl.n, gelungen ? 1 : 0, "\(name): Schreiben \(gelungen ? "gelungen, genau eine Meldung" : "gescheitert, keine Meldung")")
        }
    }

    /// Zaehlt `.healthSessionSaved`, auch von fremden Threads.
    private final class Meldungen: @unchecked Sendable {
        private let sperre = NSLock()
        private var zahl = 0
        private var beobachter: NSObjectProtocol?
        var n: Int { sperre.withLock { zahl } }
        init() {
            beobachter = NotificationCenter.default.addObserver(forName: .healthSessionSaved, object: nil, queue: nil) { [weak self] _ in
                guard let self else { return }
                self.sperre.withLock { self.zahl += 1 }
            }
        }
        deinit { beobachter.map(NotificationCenter.default.removeObserver) }
    }

    private struct Schreibfehler: Error, Equatable { let nummer: Int }

    /// Verhalten (AC-21, D4): Gelingt das Schreiben, kommt genau eine Meldung, erst nach seinem Ende; das Ergebnis wird durchgereicht.
    func testAnnouncingMeldetGenauEinmalNachErfolgreichemSchreiben() async throws {
        let meldungen = Meldungen()
        var waehrend: [Int] = []
        let ergebnis = try await HealthKitManager.announcing { () async throws -> String in
            waehrend.append(meldungen.n)
            try await Task.sleep(for: .milliseconds(100))
            waehrend.append(meldungen.n)
            return "Einheit 7"
        }
        await ruhe()
        XCTAssertEqual(waehrend, [0, 0], "Solange geschrieben wird, darf keine Meldung kommen")
        XCTAssertEqual(ergebnis, "Einheit 7", "Das Ergebnis des Schreibens kommt unveraendert zurueck")
        XCTAssertEqual(meldungen.n, 1, "Genau eine Meldung nach dem Schreiben")
    }

    /// Verhalten (AC-21, D4): Scheitert das Schreiben, kommt keine Meldung und genau dieser Fehler beim Aufrufer an. Gegenprobe: ein
    /// gelungenes Schreiben danach meldet sich.
    func testAnnouncingMeldetNichtBeiFehlerUndReichtIhnDurch() async throws {
        let meldungen = Meldungen()
        do {
            try await HealthKitManager.announcing { () async throws -> Void in
                try await Task.sleep(for: .milliseconds(20))
                throw Schreibfehler(nummer: 7)
            }
            XCTFail("Der Fehler des Schreibens wurde verschluckt")
        } catch {
            XCTAssertEqual(error as? Schreibfehler, Schreibfehler(nummer: 7))
        }
        await ruhe()
        XCTAssertEqual(meldungen.n, 0, "Nach einem Fehler darf keine Meldung kommen")
        await HealthKitManager.announcing {}
        await ruhe()
        XCTAssertEqual(meldungen.n, 1, "Gegenprobe: gelungenes Schreiben meldet sich")
    }

    /// Verhalten (AC-21, D4): Ein gelungenes Schreiben ergibt zusammen mit dem Ausloeser genau einen Durchlauf, erst nach dem Schreiben;
    /// ein gescheitertes davor ergibt keinen.
    func testAnnouncingStoesstGenauEinenDurchlaufAn() async throws {
        let (_, z) = baue(try kontext())
        try? await HealthKitManager.announcing { () async throws -> Void in throw Schreibfehler(nummer: 1) }
        await ruhe()
        XCTAssertEqual(z.laeufe, 0, "Gescheitertes Schreiben stoesst nichts an")
        try await HealthKitManager.announcing {
            try await Task.sleep(for: .milliseconds(200))   // laenger als die Sammelpause
            XCTAssertEqual(z.laeufe, 0, "Durchlauf schon waehrend des Schreibens")
        }
        await warte("Gelungenes Schreiben loest keinen Abgleich aus") { z.laeufe == 1 }
        await ruhe()
        XCTAssertEqual(z.laeufe, 1, "Eine Einheit ergibt genau einen Durchlauf")
    }

    /// Verhalten: Speichern in einem fremden Container geht den Abgleich nichts an.
    func testFremderContainerLoestNichtsAus() async throws {
        let eigener = try kontext(), fremder = try kontext()
        let (_, z) = baue(eigener)
        fremder.insert(Tracker(name: "Fremd", icon: "🚫", type: .good, trackingMode: .counter))
        try fremder.save()
        await ruhe()
        XCTAssertEqual(z.laeufe, 0)
        eigener.insert(Tracker(name: "Eigen", icon: "✅", type: .good, trackingMode: .counter))
        try eigener.save()
        await warte("Der eigene Container muss weiter ausloesen") { z.laeufe == 1 }
    }

    // MARK: AC-14: genau ein weiterer Durchlauf

    /// Verhalten: Mehrere Anstoesse in der Sammelpause ergeben einen Durchlauf.
    func testSammelpauseFasstZusammen() async throws {
        let (trigger, z) = baue(try kontext())
        for _ in 0..<5 { trigger.request() }
        await warte("kein Durchlauf") { z.laeufe == 1 }
        await ruhe()
        XCTAssertEqual(z.laeufe, 1)
    }

    /// Verhalten: Drei Anstoesse waehrend eines Durchlaufs ergeben genau einen weiteren; danach ist Ruhe, und ein spaeterer
    /// Anstoss gelingt wieder. Zwei Durchlaeufe laufen nie gleichzeitig.
    func testDreiAnstoesseImDurchlaufErgebenGenauEinenWeiteren() async throws {
        let (trigger, z) = baue(try kontext())
        var gleichzeitig = 0, hoechstens = 0
        z.imLauf = { nummer in
            gleichzeitig += 1; hoechstens = max(hoechstens, gleichzeitig)
            if nummer == 1 { for _ in 0..<3 { trigger.request(); try? await Task.sleep(for: .milliseconds(80)) } }
            gleichzeitig -= 1
        }
        trigger.request(immediately: true)
        await warte("kein Folgedurchlauf") { z.laeufe == 2 }
        await ruhe()
        XCTAssertEqual(z.laeufe, 2, "genau ein weiterer Durchlauf")
        XCTAssertEqual(hoechstens, 1, "Durchlaeufe duerfen sich nicht ueberlappen")
        trigger.request()
        await warte("danach geht kein neuer Anstoss mehr") { z.laeufe == 3 }
    }

    /// Verhalten: Speichert ein Durchlauf selbst (neue Lieferung), folgt genau einer; ohne neue Lieferung folgt keiner.
    func testKeineSchleife() async throws {
        let context = try kontext()
        let (trigger, z) = baue(context)
        z.imLauf = { nummer in
            guard nummer == 1 else { return }
            context.insert(Tracker(name: "Lieferung", icon: "📦", type: .good, trackingMode: .counter))
            try? context.save()
        }
        trigger.request()
        await warte("Nach einer Lieferung fehlt der Folgedurchlauf") { z.laeufe == 2 }
        await ruhe()
        XCTAssertEqual(z.laeufe, 2, "Ein Durchlauf ohne neue Lieferung loest keinen weiteren aus")
    }

    // MARK: AC-15: Hintergrundzeit

    /// Verhalten: Hintergrundzeit beginnt schon beim Anstoss (vor dem Durchlauf) und endet erst nach dem letzten Durchlauf.
    func testHintergrundzeitVomAnstossBisZumLetztenDurchlauf() async throws {
        let (trigger, z) = baue(try kontext())
        z.imLauf = { if $0 == 1 { trigger.request() } }
        trigger.request()
        XCTAssertEqual(z.beginne, 1, "Begin schon beim Anstoss, nicht erst beim Wechsel in den Hintergrund")
        XCTAssertEqual(z.laeufe, 0)
        await warte("Ende fehlt") { z.enden == 1 }
        await ruhe()
        XCTAssertEqual(z.ereignisse, ["begin", "lauf", "lauf", "end"], "ein Begin, beide Durchlaeufe, ein Ende")
    }

    /// Verhalten: Beendet das System die Zeit vorher, kommt das Ende sofort und nach dem Durchlauf kein zweites.
    func testVorzeitigesAblaufenEndetGenauEinmal() async throws {
        let (trigger, z) = baue(try kontext())
        z.imLauf = { _ in
            z.abgelaufen?()
            XCTAssertEqual(z.enden, 1, "Beim Ablaufen muss das Ende sofort kommen")
        }
        trigger.request()
        await warte("kein Durchlauf") { z.ereignisse.contains("lauf") }
        await ruhe()
        XCTAssertEqual(z.beginne, 1)
        XCTAssertEqual(z.enden, 1, "je Begin genau ein Ende")
        z.imLauf = nil
        trigger.request()
        await warte("Nach dem Ablaufen geht kein neuer Abgleich") { z.laeufe == 2 && z.enden == 2 }
        XCTAssertEqual(z.beginne, 2, "je Begin genau ein Ende, auch danach")
    }

    /// Verhalten: Beim Wechsel in den Hintergrund wird Offenes sofort gespeichert und ohne Rest der Sammelpause gesendet.
    func testHintergrundSpeichertOffenesUndSendetSofort() async throws {
        let context = try kontext()
        context.autosaveEnabled = false
        let (trigger, z) = baue(context, pause: .seconds(60))
        context.insert(Tracker(name: "Offen", icon: "⏳", type: .good, trackingMode: .counter))
        XCTAssertTrue(context.hasChanges)
        trigger.enterBackground()
        XCTAssertFalse(context.hasChanges, "Offenes muss sofort gespeichert sein")
        XCTAssertEqual(z.beginne, 1, "Hintergrundzeit fehlt")
        await warte("Der Durchlauf wartet noch die Sammelpause ab") { z.laeufe == 1 && z.enden == 1 }
    }

    /// Verhalten: Laeuft die Sammelpause schon, kuerzt der Wechsel in den Hintergrund sie ab; es bleibt bei einem Durchlauf.
    func testHintergrundKuerztLaufendeSammelpause() async throws {
        let (trigger, z) = baue(try kontext(), pause: .seconds(60))
        trigger.request()
        await ruhe()
        XCTAssertEqual(z.laeufe, 0, "die Sammelpause laeuft noch")
        trigger.enterBackground()
        await warte("Die Sammelpause wurde nicht abgekuerzt") { z.laeufe == 1 && z.enden == 1 }
        await ruhe()
        XCTAssertEqual(z.laeufe, 1)
        XCTAssertEqual(z.beginne, 1)
    }

    /// Verhalten: Ohne etwas Offenes loest der Wechsel in den Hintergrund nichts aus.
    func testHintergrundOhneOffenesBleibtStill() async throws {
        let (trigger, z) = baue(try kontext())
        trigger.enterBackground()
        await ruhe()
        XCTAssertEqual(z.laeufe, 0)
        XCTAssertEqual(z.beginne, z.enden)
    }

    /// Verhalten: Beim Start gilt keine Sammelpause.
    func testSofortigerAnstossWartetNicht() async throws {
        let (trigger, z) = baue(try kontext(), pause: .seconds(60))
        trigger.request(immediately: true)
        await warte("Start wartet die Sammelpause ab") { z.laeufe == 1 }
    }
}
