//
//  ClaudeSyncTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #57 Schnitt 4: Abgleich der App mit dem Claude-Dienst (AC-1 bis AC-19).
//  Spec: DOCS/specs/features/feature-57-s4-abgleich.md (Regeln R1 bis R11)
//
//  Festgelegte neue Schnittstelle (der Developer implementiert sie danach):
//    ServiceClient.claimDelivery(token:device:) async throws -> (deliveryId: String, delivery: Data)?   // 204 -> nil
//    ServiceClient.reportResult(token:device:body:) async throws                                       // 204 ok
//    ServiceClient.sendTranscript(token:data:) async throws                                            // 204 ok
//    AccountState.withSession(_:) async throws -> T?        // nil ohne Sitzung; bei 401 dropSession(genau dieses Token)
//    ClaudeSync (@MainActor): Ending { notSignedIn, busy, done, stopped }, maxDeliveriesPerPass, lastSnapshotKey,
//      init(account:client:defaults:device:clock:), lastSnapshotAt, run(), resultBody(deliveryId:result:), isSilent(arguments:environment:)
//
//  Es geht nie Netzwerkverkehr hinaus: alle Tests laufen ueber die eigene Attrappe `SyncWire`.
//  Der Annahme-Kern (`ClaudeStore.apply`) und die Abschrift (`TranscriptBuilder`) laufen echt auf einer
//  isolierten UserDefaults-Suite; nur das Netz ist ersetzt.
//

import XCTest
import Foundation
import SwiftData
@testable import Lean_Health_Timer

// MARK: - Attrappen (Namen privat, damit nichts mit anderen Testdateien kollidiert)

/// Zeichnet jede Anfrage auf und beantwortet sie je Pfad (letzte Komponente) der Reihe nach; die letzte Antwort wird
/// wiederholt, ohne Vorgabe antwortet die Attrappe 204.
private actor SyncWire: HTTPTransport {
    enum Reply: Sendable {
        case answer(Int, Data)
        case offline
        case cancel
    }

    private(set) var requests: [URLRequest] = []
    private var scripts: [String: [Reply]]
    private var hooks: [String: @MainActor @Sendable () async -> Void] = [:]
    private let endlessClaims: Bool
    private var endlessCounter = 0

    init(claim: [Reply] = [], result: [Reply] = [], transcript: [Reply] = [], endlessClaims: Bool = false) {
        scripts = ["claim": claim, "result": result, "transcript": transcript]
        self.endlessClaims = endlessClaims
    }

    /// Fuehrt `hook` einmal aus, bevor die erste Anfrage dieses Pfads beantwortet wird.
    func onFirst(_ path: String, _ hook: @escaping @MainActor @Sendable () async -> Void) { hooks[path] = hook }

    var paths: [String] { requests.map { $0.url?.lastPathComponent ?? "?" } }

    func bodies(_ path: String) -> [Data] {
        requests.filter { $0.url?.lastPathComponent == path }.map { $0.httpBody ?? Data() }
    }

    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        requests.append(request)
        let path = request.url?.lastPathComponent ?? "?"
        if let hook = hooks.removeValue(forKey: path) { await hook() }
        let reply: Reply
        if endlessClaims && path == "claim" {
            endlessCounter += 1
            reply = claimAnswer(uid(1000 + endlessCounter), items: [noEffectItem()])
        } else {
            reply = next(path)
        }
        switch reply {
        case .offline: throw URLError(.notConnectedToInternet)
        case .cancel: throw CancellationError()
        case .answer(let status, let data):
            let response = HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: "HTTP/1.1", headerFields: nil)!
            return (data, response)
        }
    }

    private func next(_ path: String) -> Reply {
        var queue = scripts[path] ?? []
        guard !queue.isEmpty else { return .answer(204, Data()) }
        let reply = queue.count > 1 ? queue.removeFirst() : queue[0]
        scripts[path] = queue
        return reply
    }
}

private typealias Json = [String: Any]

/// Deliveries haben UUID-Form (wie beim Dienst).
private func uid(_ n: Int) -> String { String(format: "00000000-0000-4000-8000-%012d", n) }

private func noEffectItem() -> Json { ["kind": "withdrawal", "itemId": "claude.gibt-es-nicht"] }

private func programItem(_ id: String = "claude.prog", rev: Int = 1, name: String = "Programm P") -> Json {
    ["kind": "program", "itemId": id, "revision": rev, "name": name, "symbol": "💪", "rounds": 2,
     "steps": [["exerciseId": "builtin.planke", "workSeconds": 30, "restSeconds": 10] as Json]]
}

/// Ein Programm mit einer Uebung, die die App nicht kennt: der Annahme-Kern lehnt es ab (EXERCISE_UNKNOWN).
private func unknownStepProgram(_ id: String = "claude.kaputt") -> Json {
    ["kind": "program", "itemId": id, "revision": 1, "name": "Kaputt", "symbol": "💪", "rounds": 1,
     "steps": [["exerciseId": "builtin.gibt-es-nicht", "workSeconds": 30, "restSeconds": 10] as Json]]
}

private func deliveryObject(_ id: String, items: [Json]) -> Json {
    ["format": "hhhaven.delivery/1", "deliveryId": id, "source": "claude",
     "createdAt": "2026-11-13T10:15:00Z", "why": "Weil es passt.", "items": items]
}

/// Antwort des Dienstes auf `claim`: Umschlag `{deliveryId, delivery}` mit roher Lieferung.
private func envelope(_ id: String, delivery: Json) -> SyncWire.Reply {
    .answer(200, (try? JSONSerialization.data(withJSONObject: ["deliveryId": id, "delivery": delivery] as Json)) ?? Data())
}

private func claimAnswer(_ id: String, items: [Json]) -> SyncWire.Reply {
    envelope(id, delivery: deliveryObject(id, items: items))
}

private func parse(_ data: Data) -> Json {
    ((try? JSONSerialization.jsonObject(with: data)) as? Json) ?? [:]
}

private func readError(_ data: Data) -> ClaudeDeliveryError? {
    do { _ = try ClaudeDelivery.read(data); return nil } catch { return error as? ClaudeDeliveryError }
}

private final class StepClock {
    let base = ClaudeSyncTestsDates.firstNow
    private var calls = 0
    func next() -> Date { defer { calls += 1 }; return base.addingTimeInterval(Double(calls) * 60) }
}

private enum ClaudeSyncTestsDates {
    static let firstNow: Date = parseUTC("2026-11-24T10:00:00Z")
    static func parseUTC(_ s: String) -> Date {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        return f.date(from: s)!
    }
}

private final class DeviceProbe {
    let id = UUID(uuidString: "AAAAAAAA-0000-4000-8000-00000000D00D")!
    var calls = 0
    var failing = false
    func read() throws -> UUID {
        calls += 1
        if failing { throw DeviceIdentityError.corruptData }
        return id
    }
}

// MARK: - Tests

@MainActor
final class ClaudeSyncTests: XCTestCase {

    private static let base = URL(string: "https://example.test")!
    private let setsKey = "workoutProgramSets"
    private let presetsKey = "atemPresets"
    private let stateKey = "claudeState"

    @MainActor
    private final class Rig {
        let defaults: UserDefaults
        let store: InMemorySessionStore
        let wire: SyncWire
        let account: AccountState
        let clock = StepClock()
        let device = DeviceProbe()
        let sync: ClaudeSync

        init(defaults: UserDefaults, wire: SyncWire, token: String?, trackerGateway: ClaudeTrackerGateway? = nil,
             habitSource: HabitSourceLoader? = nil, consent: Bool = true) {
            self.defaults = defaults
            self.wire = wire
            store = InMemorySessionStore(token: token)
            let client = ServiceClient(baseURL: ClaudeSyncTests.base, transport: wire)
            account = AccountState(client: client, store: store, defaults: defaults)
            if consent { account.giveConsent() }   // #338: ohne Zustimmung kein Abgleich
            let clock = self.clock, device = self.device
            sync = ClaudeSync(account: account, client: client, defaults: defaults,
                              device: { try device.read() }, clock: { clock.next() }, trackerGateway: trackerGateway,
                              habitSource: habitSource)   // #337: ohne Vorgabe gilt das App-Tagebuch (nicht mehr Health)
        }
    }

    private func makeRig(_ wire: SyncWire = SyncWire(), token: String? = "T1", trackerGateway: ClaudeTrackerGateway? = nil,
                         habitSource: HabitSourceLoader? = nil, consent: Bool = true) -> Rig {
        let name = "ClaudeSyncTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        addTeardownBlock { UserDefaults(suiteName: name)?.removePersistentDomain(forName: name) }
        return Rig(defaults: defaults, wire: wire, token: token, trackerGateway: trackerGateway, habitSource: habitSource, consent: consent)
    }

    private func state(_ defaults: UserDefaults) -> ClaudeStoredState { ClaudeStore.readState(from: defaults).state }

    private func iso(_ text: String) -> Date { ClaudeSyncTestsDates.parseUTC(text) }

    // MARK: AC-1

    /// Verhalten: Zwei wartende Lieferungen werden abgeholt, angewendet, gemeldet; erst danach geht die Abschrift raus
    /// und enthaelt die Ergebnisse beider Lieferungen.
    func testAblaufReihenfolgeClaimResultClaimTranscript() async throws {
        let wire = SyncWire(claim: [claimAnswer(uid(1), items: [programItem("claude.eins")]),
                                    claimAnswer(uid(2), items: [programItem("claude.zwei")]),
                                    .answer(204, Data())])
        let rig = makeRig(wire)
        let ending = await rig.sync.run()
        XCTAssertEqual(ending, .done)
        let paths = await wire.paths
        XCTAssertEqual(paths, ["claim", "result", "claim", "result", "claim", "transcript"])
        let results = await wire.bodies("result").map(parse)
        XCTAssertEqual(results.compactMap { $0["deliveryId"] as? String }, [uid(1), uid(2)],
                       "jedes result traegt die deliveryId der vorangehenden claim-Antwort")
        XCTAssertEqual(state(rig.defaults).log.map(\.deliveryId), [uid(1), uid(2)], "beide Lieferungen sind im Log verzeichnet")
        let raw1 = await wire.bodies("transcript").first
        let transcript = parse(try XCTUnwrap(raw1))
        let deliveries = try XCTUnwrap(transcript["deliveries"] as? [Json])
        XCTAssertEqual(deliveries.compactMap { $0["deliveryId"] as? String }, [uid(1), uid(2)],
                       "die Abschrift spiegelt das gerade Angewendete")
        XCTAssertEqual(deliveries.compactMap { $0["outcome"] as? String }, ["accepted", "accepted"])
    }

    // MARK: AC-2

    /// Verhalten: Liefert der Dienst unbegrenzt, werden genau 15 Lieferungen bearbeitet, kein 16. claim, danach eine Abschrift.
    func testHoechstens15LieferungenDanachAbschrift() async {
        XCTAssertEqual(ClaudeSync.maxDeliveriesPerPass, 15)
        let wire = SyncWire(endlessClaims: true)
        let rig = makeRig(wire)
        let ending = await rig.sync.run()
        XCTAssertEqual(ending, .done)
        let paths = await wire.paths
        XCTAssertEqual(paths.filter { $0 == "claim" }.count, 15)
        XCTAssertEqual(paths.filter { $0 == "result" }.count, 15)
        XCTAssertEqual(paths.filter { $0 == "transcript" }.count, 1)
        XCTAssertEqual(paths.last, "transcript")
        XCTAssertEqual(paths.count, 31)
        let ids = await wire.bodies("result").compactMap { parse($0)["deliveryId"] as? String }
        XCTAssertEqual(Set(ids).count, 15, "15 verschiedene Lieferungen gemeldet")
    }

    // MARK: AC-3

    /// Verhalten: Ist nichts offen (204), gibt es kein result, aber die Abschrift geht trotzdem raus und entspricht dem Bestand.
    func testNichtsOffenBeendetSchleifeUndSendetAbschrift() async throws {
        let wire = SyncWire(claim: [.answer(204, Data())])
        let rig = makeRig(wire)
        let ending = await rig.sync.run()
        XCTAssertEqual(ending, .done)
        let paths = await wire.paths
        XCTAssertEqual(paths, ["claim", "transcript"])
        let input = TranscriptBuilder.readCurrent(defaults: rig.defaults)
        let expected = TranscriptBuilder.build(sets: input.sets, presets: input.presets,
                                               claudeExercises: input.claudeExercises, log: input.log,
                                               diary: input.diary, streaks: input.streaks, reminders: input.reminders, now: rig.clock.base)
        let raw2 = await wire.bodies("transcript").first
        let sent = try XCTUnwrap(raw2)
        XCTAssertEqual(sent, expected, "gesendet wird genau, was TranscriptBuilder fuer diesen Bestand und dieses now baut")
    }

    /// Verhalten (R8): Nur 204 heisst "nichts offen". Eine 200 mit leerem Koerper ist eine ungueltige Antwort:
    /// kein Abschrift-Versand, lastSnapshotAt unveraendert, Durchlauf endet `.stopped`.
    func testLeere200BeimAbholenIstUngueltigeAntwort() async throws {
        let client = ServiceClient(baseURL: ClaudeSyncTests.base, transport: SyncWire(claim: [.answer(200, Data())]))
        do {
            _ = try await client.claimDelivery(token: "T1", device: UUID())
            XCTFail("leere 200 muss .invalidResponse werfen")
        } catch {
            XCTAssertEqual(error as? ServiceError, .invalidResponse)
        }

        let wire = SyncWire(claim: [.answer(200, Data())])
        let rig = makeRig(wire)
        let ending = await rig.sync.run()
        XCTAssertEqual(ending, .stopped)
        let paths = await wire.paths
        XCTAssertEqual(paths, ["claim"], "keine Abschrift nach kaputter Antwort")
        XCTAssertNil(rig.sync.lastSnapshotAt)
    }

    // MARK: AC-4

    /// Verhalten: 409 beim Melden (Dienst kennt die Lieferung nicht mehr) wird verworfen; die zweite Lieferung folgt.
    func testKonflikt409BeimMeldenWirdVerworfen() async {
        let wire = SyncWire(claim: [claimAnswer(uid(1), items: [programItem("claude.eins")]),
                                    claimAnswer(uid(2), items: [programItem("claude.zwei")]),
                                    .answer(204, Data())],
                            result: [.answer(409, Data()), .answer(204, Data())])
        let rig = makeRig(wire)
        let ending = await rig.sync.run()
        XCTAssertEqual(ending, .done)
        let paths = await wire.paths
        XCTAssertEqual(paths, ["claim", "result", "claim", "result", "claim", "transcript"])
        let ids = await wire.bodies("result").compactMap { parse($0)["deliveryId"] as? String }
        XCTAssertEqual(ids, [uid(1), uid(2)], "die erste Lieferung wird nicht erneut gemeldet")
    }

    // MARK: AC-5

    /// Verhalten: 401 bei claim, result oder transcript meldet ab (Token weg, abgemeldet), danach keine Anfrage mehr.
    func testUnauthorizedMeldetAbUeberWithSession() async {
        let cases: [(String, SyncWire, [String])] = [
            ("claim", SyncWire(claim: [.answer(401, Data())]), ["claim"]),
            ("result", SyncWire(claim: [claimAnswer(uid(1), items: [programItem()])],
                                result: [.answer(401, Data())]), ["claim", "result"]),
            ("transcript", SyncWire(claim: [.answer(204, Data())],
                                    transcript: [.answer(401, Data())]), ["claim", "transcript"]),
        ]
        for (label, wire, expectedPaths) in cases {
            let rig = makeRig(wire)
            let ending = await rig.sync.run()
            XCTAssertEqual(ending, .stopped, "401 bei \(label)")
            let paths = await wire.paths
            XCTAssertEqual(paths, expectedPaths, "keine weitere Anfrage nach der 401 bei \(label)")
            XCTAssertNil(rig.store.token, "Sitzung geraeumt bei \(label)")
            XCTAssertEqual(rig.account.status, .signedOut, "abgemeldet bei \(label)")
            XCTAssertNil(rig.sync.lastSnapshotAt, "keine Abschrift, kein lastSnapshotAt bei \(label)")
        }
    }

    /// Verhalten: Eine veraltete 401 loescht keine inzwischen angelegte neuere Sitzung.
    func testVeraltete401LoeschtKeineNeuereSitzung() async {
        let wire = SyncWire(claim: [.answer(401, Data())])
        let rig = makeRig(wire)
        let store = rig.store
        await wire.onFirst("claim") { try? store.save("T2") }
        let ending = await rig.sync.run()
        XCTAssertEqual(ending, .stopped)
        XCTAssertEqual(rig.store.token, "T2", "die neuere Sitzung bleibt erhalten")
        let paths = await wire.paths
        XCTAssertEqual(paths, ["claim"])
    }

    // MARK: AC-6

    /// Verhalten: Jeder andere Fehler beendet den Durchlauf still: keine Wiederholung, keine Abschrift
    /// (ausser beim Fehler der Abschrift selbst), Sitzung und lastSnapshotAt unveraendert.
    func testSonstigerFehlerBeendetStillOhneAbschrift() async {
        let one = claimAnswer(uid(1), items: [programItem()])
        let garbage = SyncWire.Reply.answer(200, Data("kein json".utf8))
        let cases: [(String, SyncWire, [String])] = [
            ("claim 500", SyncWire(claim: [.answer(500, Data())]), ["claim"]),
            ("claim 429", SyncWire(claim: [.answer(429, Data())]), ["claim"]),
            ("claim offline", SyncWire(claim: [.offline]), ["claim"]),
            ("claim abgebrochen", SyncWire(claim: [.cancel]), ["claim"]),
            ("claim ungueltige Antwort", SyncWire(claim: [garbage]), ["claim"]),
            ("result 500", SyncWire(claim: [one], result: [.answer(500, Data())]), ["claim", "result"]),
            ("result offline", SyncWire(claim: [one], result: [.offline]), ["claim", "result"]),
            ("result 400", SyncWire(claim: [one], result: [.answer(400, Data())]), ["claim", "result"]),
            ("transcript 400", SyncWire(claim: [.answer(204, Data())], transcript: [.answer(400, Data())]), ["claim", "transcript"]),
            ("transcript offline", SyncWire(claim: [.answer(204, Data())], transcript: [.offline]), ["claim", "transcript"]),
            ("transcript 413", SyncWire(claim: [.answer(204, Data())], transcript: [.answer(413, Data())]), ["claim", "transcript"]),
        ]
        for (label, wire, expectedPaths) in cases {
            let rig = makeRig(wire)
            let ending = await rig.sync.run()
            XCTAssertEqual(ending, .stopped, label)
            let paths = await wire.paths
            XCTAssertEqual(paths, expectedPaths, "genau die Anfragen bis zum Fehler, ohne Wiederholung: \(label)")
            XCTAssertEqual(rig.store.token, "T1", "Sitzung unveraendert: \(label)")
            XCTAssertEqual(rig.account.status, .signedIn, label)
            XCTAssertNil(rig.sync.lastSnapshotAt, "lastSnapshotAt unveraendert: \(label)")
        }
    }

    // MARK: AC-7

    /// Verhalten: `applied` und `noEffect` werden beide als genau `{deliveryId, outcome: "accepted"}` gemeldet.
    func testErgebnisKoerperAcceptedFuerAppliedUndNoEffect() async {
        let wire = SyncWire(claim: [claimAnswer(uid(1), items: [programItem("claude.neu")]),   // applied
                                    claimAnswer(uid(2), items: [noEffectItem()]),              // noEffect
                                    .answer(204, Data())])
        let rig = makeRig(wire)
        _ = await rig.sync.run()
        let log = state(rig.defaults).log
        XCTAssertEqual(log.map(\.result), [.applied, .noEffect], "Ausgangslage: applied und noEffect")
        let bodies = await wire.bodies("result").map(parse)
        XCTAssertEqual(bodies.count, 2)
        for (body, id) in zip(bodies, [uid(1), uid(2)]) {
            XCTAssertEqual(Set(body.keys), ["deliveryId", "outcome"])
            XCTAssertEqual(body["deliveryId"] as? String, id)
            XCTAssertEqual(body["outcome"] as? String, "accepted")
        }
    }

    // MARK: AC-8

    /// Verhalten: Eine abgelehnte oder unlesbare Lieferung wird als `rejected` mit genau einem Fehler gemeldet
    /// (code, path "", message); die deliveryId kommt aus dem Umschlag.
    func testErgebnisKoerperRejectedMitFehlerliste() async throws {
        let unreadable: Json = ["format": "hhhaven.delivery/1", "deliveryId": uid(2), "items": "kaputt"]
        let unreadableData = try JSONSerialization.data(withJSONObject: unreadable)
        let expectedError = try XCTUnwrap(readError(unreadableData), "Ausgangslage: Lieferung ist wirklich unlesbar")
        let wire = SyncWire(claim: [claimAnswer(uid(1), items: [unknownStepProgram()]),
                                    envelope(uid(2), delivery: unreadable),
                                    .answer(204, Data())])
        let rig = makeRig(wire)
        let ending = await rig.sync.run()
        XCTAssertEqual(ending, .done)
        guard case .rejected(let code, let reason) = try XCTUnwrap(state(rig.defaults).log.first).result else {
            return XCTFail("Ausgangslage: Annahme-Kern lehnt die erste Lieferung ab")
        }
        let bodies = await wire.bodies("result").map(parse)
        XCTAssertEqual(bodies.count, 2)
        let expected: [(String, String, String)] = [(uid(1), code, reason), (uid(2), expectedError.code, expectedError.reason)]
        for (body, (id, wantCode, wantMessage)) in zip(bodies, expected) {
            XCTAssertEqual(Set(body.keys), ["deliveryId", "outcome", "errors"])
            XCTAssertEqual(body["deliveryId"] as? String, id)
            XCTAssertEqual(body["outcome"] as? String, "rejected")
            let errors = try XCTUnwrap(body["errors"] as? [Json])
            XCTAssertEqual(errors.count, 1)
            let error = try XCTUnwrap(errors.first)
            XCTAssertEqual(Set(error.keys), ["code", "path", "message"])
            XCTAssertEqual(error["code"] as? String, wantCode)
            XCTAssertEqual(error["path"] as? String, "")
            XCTAssertEqual(error["message"] as? String, wantMessage)
        }
    }

    // MARK: AC-9

    /// Verhalten: `code` (1 bis 100) und `message` (1 bis 300) werden in UTF-16-Einheiten wie JavaScript `length`
    /// gekuerzt, nur an Zeichengrenzen; leer ergibt den Ersatzwert; der Koerper bleibt klein.
    func testErgebnisKoerperGrenzenKlemmenKuerzenErsatzwert() throws {
        func error(code: String, message: String) throws -> Json {
            let data = ClaudeSync.resultBody(deliveryId: uid(1), result: .rejected(code: code, reason: message))
            let body = parse(data)
            XCTAssertEqual(Set(body.keys), ["deliveryId", "outcome", "errors"])
            XCTAssertEqual(body["outcome"] as? String, "rejected")
            return try XCTUnwrap((body["errors"] as? [Json])?.first)
        }
        func length(_ e: Json, _ key: String) -> Int { (e[key] as? String)?.utf16.count ?? -1 }

        let hundred = String(repeating: "c", count: 100)
        XCTAssertEqual(length(try error(code: hundred, message: "m"), "code"), 100)
        XCTAssertEqual(length(try error(code: hundred + "c", message: "m"), "code"), 100)
        XCTAssertEqual(try error(code: "", message: "m")["code"] as? String, "unknown")

        let threeHundred = String(repeating: "m", count: 300)
        XCTAssertEqual(length(try error(code: "c", message: threeHundred), "message"), 300)
        XCTAssertEqual(length(try error(code: "c", message: threeHundred + "m"), "message"), 300)
        XCTAssertEqual(try error(code: "c", message: "")["message"] as? String, "no reason given")

        // Emoji ausserhalb der Grundebene = 2 UTF-16-Einheiten: 299 + 2 = 301, also faellt es ganz weg.
        let emoji = String(repeating: "m", count: 299) + "😀"
        let cutEmoji = try XCTUnwrap(try error(code: "c", message: emoji)["message"] as? String)
        XCTAssertLessThanOrEqual(cutEmoji.utf16.count, 300)
        XCTAssertEqual(cutEmoji, String(repeating: "m", count: 299), "kein halbes Surrogatpaar")
        let cutCode = try XCTUnwrap(try error(code: String(repeating: "c", count: 99) + "😀", message: "m")["code"] as? String)
        XCTAssertEqual(cutCode, String(repeating: "c", count: 99))

        // Zusammengesetztes Emoji (Familie, 11 Einheiten) wird nicht zerteilt.
        let family = String(repeating: "m", count: 295) + "👨‍👩‍👧‍👦"
        let cutFamily = try XCTUnwrap(try error(code: "c", message: family)["message"] as? String)
        XCTAssertLessThanOrEqual(cutFamily.utf16.count, 300)
        XCTAssertEqual(cutFamily, String(repeating: "m", count: 295), "kein zerteiltes Emoji")

        // Sehr lange Meldung: der Koerper bleibt unter 256 KB und ist gueltiges UTF-8-JSON.
        let huge = ClaudeSync.resultBody(deliveryId: uid(1), result: .rejected(code: String(repeating: "c", count: 500_000),
                                                                             reason: String(repeating: "ä", count: 500_000)))
        XCTAssertLessThan(huge.count, 256 * 1024)
        XCTAssertNotNil(try? JSONSerialization.jsonObject(with: huge))
        XCTAssertNotNil(String(data: huge, encoding: .utf8))

        // accepted traegt keine weiteren Schluessel.
        for result in [ClaudeApplyResult.applied, .noEffect] {
            let body = parse(ClaudeSync.resultBody(deliveryId: uid(3), result: result))
            XCTAssertEqual(Set(body.keys), ["deliveryId", "outcome"])
            XCTAssertEqual(body["outcome"] as? String, "accepted")
            XCTAssertEqual(body["deliveryId"] as? String, uid(3))
        }
    }

    // MARK: AC-10

    /// Verhalten: Die Geraete-Kennung wird je Durchlauf einmal gelesen und steht in allen claim- und result-Anfragen;
    /// ein Lesefehler beendet den Durchlauf ohne Anfrage.
    func testGeraeteKennungEinmalJeDurchlauf() async throws {
        let wire = SyncWire(claim: [claimAnswer(uid(1), items: [programItem("claude.eins")]),
                                    claimAnswer(uid(2), items: [programItem("claude.zwei")]),
                                    .answer(204, Data())])
        let rig = makeRig(wire)
        _ = await rig.sync.run()
        XCTAssertEqual(rig.device.calls, 1)
        let requests = await wire.requests
        let routed = requests.filter { ["claim", "result"].contains($0.url?.lastPathComponent ?? "") }
        XCTAssertEqual(routed.count, 5)
        for request in routed {
            let header = try XCTUnwrap(request.value(forHTTPHeaderField: "X-Device"))
            XCTAssertEqual(UUID(uuidString: header), rig.device.id)
        }
        _ = await rig.sync.run()
        XCTAssertEqual(rig.device.calls, 2, "ein zweiter Durchlauf liest erneut")

        let failing = SyncWire()
        let broken = makeRig(failing)
        broken.device.failing = true
        let ending = await broken.sync.run()
        XCTAssertEqual(ending, .stopped)
        let paths = await failing.paths
        XCTAssertTrue(paths.isEmpty, "ohne Geraete-Kennung keine Anfrage")
    }

    // MARK: AC-11

    /// Verhalten: Nach 204 der Abschrift steht lastSnapshotAt (eigener Schluessel, nicht claudeState) auf genau dem
    /// `now`, das in generatedAt der gesendeten Abschrift steht und vor dem Lesen des Bestands erfasst wurde.
    func testLastSnapshotAtErstNachAbschrift204Gesetzt() async throws {
        let wire = SyncWire(claim: [.answer(204, Data())])
        let rig = makeRig(wire)
        XCTAssertNil(rig.sync.lastSnapshotAt, "erster Lauf: nil")
        XCTAssertNotEqual(ClaudeSync.lastSnapshotKey, stateKey)
        let ending = await rig.sync.run()
        XCTAssertEqual(ending, .done)
        let raw3 = await wire.bodies("transcript").first
        let sent = parse(try XCTUnwrap(raw3))
        let generatedAt = iso(try XCTUnwrap(sent["generatedAt"] as? String))
        XCTAssertEqual(rig.sync.lastSnapshotAt, generatedAt, "gleich dem now der gesendeten Abschrift")
        XCTAssertEqual(rig.sync.lastSnapshotAt, rig.clock.base, "es gilt der erste Wert der Uhr")
        XCTAssertNotNil(rig.defaults.object(forKey: ClaudeSync.lastSnapshotKey), "eigener Schluessel in den Defaults")
        XCTAssertNil(rig.defaults.object(forKey: stateKey), "nicht in claudeState abgelegt")
    }

    /// Verhalten: Scheitert die Abschrift (400, 500, offline), bleibt lastSnapshotAt wie es war (leer beim ersten Lauf,
    /// alter Wert bei einem spaeteren).
    func testLastSnapshotAtBeiFehlerUnveraendert() async {
        for failure in [SyncWire.Reply.answer(400, Data()), .answer(500, Data()), .offline] {
            let first = makeRig(SyncWire(claim: [.answer(204, Data())], transcript: [failure]))
            let ending = await first.sync.run()
            XCTAssertEqual(ending, .stopped)
            XCTAssertNil(first.sync.lastSnapshotAt, "erster Lauf bleibt leer")
            XCTAssertNil(first.defaults.object(forKey: ClaudeSync.lastSnapshotKey))

            let wire = SyncWire(claim: [.answer(204, Data())], transcript: [.answer(204, Data()), failure])
            let later = makeRig(wire)
            _ = await later.sync.run()
            let old = later.sync.lastSnapshotAt
            XCTAssertNotNil(old)
            let again = await later.sync.run()
            XCTAssertEqual(again, .stopped)
            XCTAssertEqual(later.sync.lastSnapshotAt, old, "alter Wert bleibt bei Fehler der naechsten Abschrift")
        }
    }

    // MARK: AC-12

    /// Verhalten: lastSnapshotAt geht an den Annahme-Kern. Hat Henning ein Programm geaendert, wird die Aenderung im
    /// ersten Lauf (kein lastSnapshotAt) abgelehnt und im naechsten Lauf (Abschrift danach) angenommen.
    func testLastSnapshotAtWirdAnApplyUebergeben() async throws {
        let wire = SyncWire(claim: [claimAnswer(uid(1), items: [programItem("claude.prog", rev: 2, name: "Neu Eins")]),
                                    .answer(204, Data()),
                                    claimAnswer(uid(2), items: [programItem("claude.prog", rev: 2, name: "Neu Zwei")]),
                                    .answer(204, Data())])
        let rig = makeRig(wire)
        let origin = ClaudeOrigin(itemId: "claude.prog", revision: 1, why: "alt", packageId: nil, packageName: nil,
                                  deliveredAt: iso("2026-11-10T08:00:00Z"))
        let seeded = WorkoutSet(id: UUID(uuidString: "BBBBBBBB-0000-4000-8000-000000000001")!, name: "Claude Programm",
                                emoji: "💪",
                                phases: [WorkoutPhase(name: "Planke", workDuration: 30, restDuration: 10, exerciseId: "builtin.planke")],
                                repetitions: 2, claude: origin, modifiedAt: iso("2026-11-20T09:00:00Z"))
        rig.defaults.set(try JSONEncoder().encode([seeded]), forKey: setsKey)
        func storedNames() throws -> [String] {
            let data = try XCTUnwrap(rig.defaults.data(forKey: setsKey))
            return try JSONDecoder().decode([WorkoutSet].self, from: data).filter { $0.claude != nil }.map(\.name)
        }

        XCTAssertNil(rig.sync.lastSnapshotAt)
        let first = await rig.sync.run()
        XCTAssertEqual(first, .done)
        let raw4 = await wire.bodies("result").first
        let firstBody = parse(try XCTUnwrap(raw4))
        XCTAssertEqual(firstBody["outcome"] as? String, "rejected", "ohne lastSnapshotAt gilt die Aenderung von Henning als blockiert")
        XCTAssertEqual((firstBody["errors"] as? [Json])?.first?["code"] as? String, "CHANGED_ON_IPHONE")
        XCTAssertEqual(try storedNames(), ["Claude Programm"])
        XCTAssertNotNil(rig.sync.lastSnapshotAt, "Abschrift 204 setzt lastSnapshotAt")

        let second = await rig.sync.run()
        XCTAssertEqual(second, .done)
        let raw5 = await wire.bodies("result").last
        let secondBody = parse(try XCTUnwrap(raw5))
        XCTAssertEqual(secondBody["outcome"] as? String, "accepted", "lastSnapshotAt liegt nach modifiedAt: Aenderung wird angenommen")
        XCTAssertEqual(try storedNames(), ["Neu Zwei"])
    }

    // MARK: AC-13

    /// Verhalten: Ist der gespeicherte Bestand nicht lesbar, geht keine Abschrift raus (Claude sahe sonst eine leere Welt);
    /// der Durchlauf endet trotzdem `done`, lastSnapshotAt bleibt.
    func testUnlesbarerBestandSendetKeineAbschrift() async {
        for key in [stateKey, setsKey, presetsKey] {
            let wire = SyncWire(claim: [.answer(204, Data())])
            let rig = makeRig(wire)
            rig.defaults.set(Data("das ist kein json".utf8), forKey: key)
            let ending = await rig.sync.run()
            XCTAssertEqual(ending, .done, "unlesbar: \(key)")
            let paths = await wire.paths
            XCTAssertEqual(paths, ["claim"], "keine Abschrift bei unlesbarem \(key)")
            XCTAssertNil(rig.sync.lastSnapshotAt, "lastSnapshotAt bleibt bei unlesbarem \(key)")
        }
    }

    // MARK: AC-14

    /// Verhalten: Ohne Sitzung (leer oder Lesefehler im Speicher) endet der Abgleich ohne jeden Netzverkehr.
    func testOhneSitzungKeinNetzverkehr() async {
        let emptyWire = SyncWire()
        let empty = makeRig(emptyWire, token: nil)
        let endingEmpty = await empty.sync.run()
        XCTAssertEqual(endingEmpty, .notSignedIn)
        let emptyPaths = await emptyWire.paths
        XCTAssertTrue(emptyPaths.isEmpty)
        XCTAssertNil(empty.sync.lastSnapshotAt)

        let wire = SyncWire(claim: [.answer(204, Data())])
        let rig = makeRig(wire)
        _ = await rig.sync.run()
        let before = rig.sync.lastSnapshotAt
        XCTAssertNotNil(before)
        let pathsBefore = await wire.paths
        let requestsBefore = pathsBefore.count
        rig.store.failNext(load: true)
        let ending = await rig.sync.run()
        XCTAssertEqual(ending, .notSignedIn, "Lesefehler im Sitzungsspeicher zaehlt als keine Sitzung")
        let pathsNow = await wire.paths
        let requestsAfter = pathsNow.count
        XCTAssertEqual(requestsAfter, requestsBefore, "kein Netzverkehr")
        XCTAssertEqual(rig.sync.lastSnapshotAt, before, "lastSnapshotAt unveraendert")
    }

    // MARK: #338 Zustimmung

    /// Verhalten (#338 AC-3, AC-6): Angemeldet ohne gueltige Zustimmung geht keine einzige Anfrage hinaus, auch nicht beim naechsten
    /// Anstoss oder mit einer alten Fassung; eine wartende Lieferung bleibt liegen. Mit der Zustimmung laeuft der Abgleich wie bisher.
    func testOhneZustimmungGehtKeineAnfrageHinaus() async {
        let wire = SyncWire(claim: [claimAnswer(uid(1), items: [programItem()]), .answer(204, Data())])
        let rig = makeRig(wire, consent: false)
        for fassung in [nil, 0, 1, 3] as [Int?] {
            rig.defaults.set(fassung, forKey: "claudeConsentVersion")
            let konto = AccountState(client: ServiceClient(baseURL: Self.base, transport: wire), store: rig.store, defaults: rig.defaults)
            let sync = ClaudeSync(account: konto, client: ServiceClient(baseURL: Self.base, transport: wire), defaults: rig.defaults,
                                  device: { try rig.device.read() })
            let ending = await sync.run()
            XCTAssertEqual(ending, .notSignedIn, "Fassung \(String(describing: fassung))")
        }
        for _ in 0..<2 { _ = await rig.sync.run() }
        let before = await wire.requests.count
        XCTAssertEqual(before, 0, "weder Abholen noch Abschrift")
        XCTAssertNil(rig.defaults.data(forKey: setsKey), "nichts angewendet")
        XCTAssertNil(rig.sync.lastSnapshotAt)

        rig.account.giveConsent()
        let ending = await rig.sync.run()
        XCTAssertEqual(ending, .done)
        let after = await wire.paths
        XCTAssertEqual(after, ["claim", "result", "claim", "transcript"])
    }

    // MARK: AC-15

    /// Verhalten: Ein zweiter run() waehrend eines laufenden Durchlaufs liefert `busy` und sendet nichts;
    /// danach ist ein neuer Durchlauf wieder moeglich.
    func testDoppellaufLiefertBusy() async {
        let wire = SyncWire(claim: [.answer(204, Data())])
        let rig = makeRig(wire)
        let sync = rig.sync
        let inner = EndingBox()
        await wire.onFirst("claim") { inner.value = await sync.run() }
        let ending = await rig.sync.run()
        XCTAssertEqual(inner.value, .busy)
        XCTAssertEqual(ending, .done)
        let paths = await wire.paths
        XCTAssertEqual(paths, ["claim", "transcript"], "der zweite Lauf hat nichts gesendet")
        let again = await rig.sync.run()
        XCTAssertEqual(again, .done, "danach ist ein neuer Durchlauf wieder moeglich")
        let pathsAfter = await wire.paths
        XCTAssertEqual(pathsAfter, ["claim", "transcript", "claim", "transcript"])
    }

    private final class EndingBox: @unchecked Sendable { var value: ClaudeSync.Ending? }

    // MARK: AC-16

    /// Verhalten: Scheitert das Melden und der Dienst liefert dieselbe Lieferung erneut, aendert der zweite Durchlauf den
    /// Bestand nicht ein zweites Mal, meldet dasselbe Ergebnis und schliesst mit Abschrift ab.
    func testZweiterDurchlaufMitGleicherLieferungIstIdempotent() async throws {
        let delivery = claimAnswer(uid(1), items: [programItem("claude.einmal")])
        let wire = SyncWire(claim: [delivery, delivery, .answer(204, Data())],
                            result: [.answer(500, Data()), .answer(204, Data())])
        let rig = makeRig(wire)
        let first = await rig.sync.run()
        XCTAssertEqual(first, .stopped)
        let setsAfterFirst = try XCTUnwrap(rig.defaults.data(forKey: setsKey))
        let stateAfterFirst = try XCTUnwrap(rig.defaults.data(forKey: stateKey))
        XCTAssertEqual(state(rig.defaults).log.map(\.deliveryId), [uid(1)])
        let pathsFirst = await wire.paths
        XCTAssertFalse(pathsFirst.contains("transcript"), "keine Abschrift nach Fehler")

        let second = await rig.sync.run()
        XCTAssertEqual(second, .done)
        XCTAssertEqual(rig.defaults.data(forKey: setsKey), setsAfterFirst, "Bausteine nicht ein zweites Mal veraendert")
        XCTAssertEqual(rig.defaults.data(forKey: stateKey), stateAfterFirst, "Log unveraendert, kein doppelter Eintrag")
        XCTAssertEqual(state(rig.defaults).log.filter { $0.deliveryId == uid(1) }.count, 1)
        let bodies = await wire.bodies("result").map(parse)
        XCTAssertEqual(bodies.count, 2)
        XCTAssertEqual(bodies[0]["outcome"] as? String, "accepted")
        XCTAssertEqual(bodies[0] as NSDictionary, bodies[1] as NSDictionary, "gleiches Ergebnis, gleicher Koerper")
        let all = await wire.paths
        XCTAssertEqual(all.last, "transcript", "der zweite Durchlauf schliesst mit Abschrift")
    }

    // MARK: AC-17

    /// Verhalten: withSession gibt der Aktion das Token, laeuft ohne Sitzung nicht, meldet bei 401 ab (ohne eine neuere
    /// Sitzung zu loeschen) und laesst die Sitzung bei jedem anderen Fehler unveraendert.
    func testWithSessionTokenOhneSitzungUnd401() async throws {
        func account(token: String?) -> (AccountState, InMemorySessionStore) {
            let store = InMemorySessionStore(token: token)
            let client = ServiceClient(baseURL: Self.base, transport: SyncWire())
            let name = "ClaudeSyncTests.\(UUID().uuidString)"
            addTeardownBlock { UserDefaults(suiteName: name)?.removePersistentDomain(forName: name) }
            let state = AccountState(client: client, store: store, defaults: UserDefaults(suiteName: name)!)
            state.giveConsent()
            return (state, store)
        }

        let (signedIn, _) = account(token: "T1")
        var seen: String?
        let value: Int? = try await signedIn.withSession { token in seen = token; return 7 }
        XCTAssertEqual(value, 7)
        XCTAssertEqual(seen, "T1", "die Aktion bekommt das gespeicherte Token")

        let (signedOut, _) = account(token: nil)
        var ran = false
        let none: Int? = try await signedOut.withSession { _ in ran = true; return 1 }
        XCTAssertNil(none)
        XCTAssertFalse(ran, "ohne Sitzung laeuft die Aktion nicht")

        let (unreadable, unreadableStore) = account(token: "T1")
        unreadableStore.failNext(load: true)
        let unread: Int? = try await unreadable.withSession { _ in ran = true; return 1 }
        XCTAssertNil(unread)
        XCTAssertFalse(ran, "bei Lesefehler laeuft die Aktion nicht")

        let (rejected, rejectedStore) = account(token: "T1")
        do {
            let _: Int? = try await rejected.withSession { _ in throw ServiceError.unauthorized }
            XCTFail("der Fehler muss weitergereicht werden")
        } catch {
            XCTAssertEqual(error as? ServiceError, .unauthorized)
        }
        XCTAssertNil(rejectedStore.token, "401 loescht die Sitzung")
        XCTAssertEqual(rejected.status, .signedOut)

        let (stale, staleStore) = account(token: "T1")
        do {
            let _: Int? = try await stale.withSession { _ in
                try staleStore.save("T2")
                throw ServiceError.unauthorized
            }
            XCTFail("der Fehler muss weitergereicht werden")
        } catch {
            XCTAssertEqual(error as? ServiceError, .unauthorized)
        }
        XCTAssertEqual(staleStore.token, "T2", "veraltete 401 loescht keine neuere Sitzung")

        let (other, otherStore) = account(token: "T1")
        do {
            let _: Int? = try await other.withSession { _ in throw ServiceError.rejected(500) }
            XCTFail("der Fehler muss weitergereicht werden")
        } catch {
            XCTAssertEqual(error as? ServiceError, .rejected(500))
        }
        XCTAssertEqual(otherStore.token, "T1", "anderer Fehler laesst die Sitzung unveraendert")
        XCTAssertEqual(other.status, .signedIn)
    }

    // MARK: AC-18

    /// Verhalten: Die drei Routen senden POST mit Bearer, Content-Type, X-Device (claim, result) und dem richtigen
    /// Koerper; Statuscodes werden auf die ServiceError-Faelle abgebildet, ohne Token oder Koerper preiszugeben.
    func testServiceClientLieferungsRouten() async throws {
        let device = UUID(uuidString: "CCCCCCCC-0000-4000-8000-00000000AAAA")!
        let secret = "tok-geheim"
        let marker = "KOERPER-MARKE"

        // claim 204 -> nil
        let none = SyncWire(claim: [.answer(204, Data())])
        let nothing = try await ServiceClient(baseURL: Self.base, transport: none).claimDelivery(token: secret, device: device)
        XCTAssertNil(nothing)
        let raw6 = await none.requests.first
        let claimRequest = try XCTUnwrap(raw6)
        XCTAssertEqual(claimRequest.httpMethod, "POST")
        XCTAssertEqual(claimRequest.url, URL(string: "https://example.test/app/deliveries/claim"))
        XCTAssertEqual(claimRequest.value(forHTTPHeaderField: "Authorization"), "Bearer \(secret)")
        XCTAssertEqual(claimRequest.value(forHTTPHeaderField: "Content-Type"), "application/json")
        XCTAssertEqual(UUID(uuidString: claimRequest.value(forHTTPHeaderField: "X-Device") ?? ""), device)
        let claimBody = try XCTUnwrap(claimRequest.httpBody)
        XCTAssertEqual(try JSONSerialization.jsonObject(with: claimBody) as? NSDictionary, [:] as NSDictionary, "Koerper {}")

        // claim 200 -> (deliveryId, rohe Lieferung)
        let object = deliveryObject(uid(5), items: [programItem()])
        let given = SyncWire(claim: [envelope(uid(5), delivery: object)])
        let claimed = try await ServiceClient(baseURL: Self.base, transport: given).claimDelivery(token: secret, device: device)
        let answer = try XCTUnwrap(claimed)
        XCTAssertEqual(answer.deliveryId, uid(5))
        XCTAssertEqual(try JSONSerialization.jsonObject(with: answer.delivery) as? NSDictionary, object as NSDictionary)

        // result
        let report = SyncWire(result: [.answer(204, Data())])
        let payload = Data("{\"deliveryId\":\"x\",\"outcome\":\"accepted\"}".utf8)
        try await ServiceClient(baseURL: Self.base, transport: report).reportResult(token: secret, device: device, body: payload)
        let raw7 = await report.requests.first
        let resultRequest = try XCTUnwrap(raw7)
        XCTAssertEqual(resultRequest.httpMethod, "POST")
        XCTAssertEqual(resultRequest.url, URL(string: "https://example.test/app/deliveries/result"))
        XCTAssertEqual(resultRequest.value(forHTTPHeaderField: "Authorization"), "Bearer \(secret)")
        XCTAssertEqual(resultRequest.value(forHTTPHeaderField: "Content-Type"), "application/json")
        XCTAssertEqual(UUID(uuidString: resultRequest.value(forHTTPHeaderField: "X-Device") ?? ""), device)
        XCTAssertEqual(resultRequest.httpBody, payload, "der Koerper geht unveraendert raus")

        // transcript
        let transcript = SyncWire(transcript: [.answer(204, Data())])
        let bytes = Data("{\"version\":1}\n".utf8)
        try await ServiceClient(baseURL: Self.base, transport: transcript).sendTranscript(token: secret, data: bytes)
        let raw8 = await transcript.requests.first
        let transcriptRequest = try XCTUnwrap(raw8)
        XCTAssertEqual(transcriptRequest.httpMethod, "POST")
        XCTAssertEqual(transcriptRequest.url, URL(string: "https://example.test/app/transcript"))
        XCTAssertEqual(transcriptRequest.value(forHTTPHeaderField: "Authorization"), "Bearer \(secret)")
        XCTAssertEqual(transcriptRequest.value(forHTTPHeaderField: "Content-Type"), "application/json")
        XCTAssertEqual(transcriptRequest.httpBody, bytes)

        // Fehlerabbildung auf allen drei Routen
        let table: [(Int, ServiceError)] = [(401, .unauthorized), (503, .unavailable), (409, .rejected(409)), (500, .rejected(500))]
        for (status, expected) in table {
            let failing = Data(marker.utf8)
            let routes: [(String, (ServiceClient) async throws -> Void)] = [
                ("claim", { _ = try await $0.claimDelivery(token: secret, device: device) }),
                ("result", { try await $0.reportResult(token: secret, device: device, body: Data(marker.utf8)) }),
                ("transcript", { try await $0.sendTranscript(token: secret, data: Data(marker.utf8)) }),
            ]
            for (name, call) in routes {
                let wire = SyncWire(claim: [.answer(status, failing)], result: [.answer(status, failing)],
                                    transcript: [.answer(status, failing)])
                do {
                    try await call(ServiceClient(baseURL: Self.base, transport: wire))
                    XCTFail("\(name) \(status): Fehler erwartet")
                } catch {
                    XCTAssertEqual(error as? ServiceError, expected, "\(name) \(status)")
                    let text = String(describing: error) + String(reflecting: error)
                    XCTAssertFalse(text.contains(secret), "kein Token im Fehler: \(name) \(status)")
                    XCTAssertFalse(text.contains(marker), "kein Koerper im Fehler: \(name) \(status)")
                }
            }
        }

        // unlesbare 200 bei claim
        for body in ["kein json", "{\"delivery\":{}}", "{\"deliveryId\":\"x\"}", "[]"] {
            let wire = SyncWire(claim: [.answer(200, Data(body.utf8))])
            do {
                _ = try await ServiceClient(baseURL: Self.base, transport: wire).claimDelivery(token: secret, device: device)
                XCTFail("invalidResponse erwartet fuer \(body)")
            } catch {
                XCTAssertEqual(error as? ServiceError, .invalidResponse, body)
            }
        }
    }

    // MARK: #267 D1: Gewohnheiten in der Abschrift

    /// Verhalten (#267 AC-1): Mit Gewohnheiten-Zugang (`trackerGateway`) enthaelt die gesendete Abschrift `trackers` mit der
    /// Gewohnheit von Claude (Kennung, Herkunft); der Abgleich liest sie selbst aus dem Speicher.
    func testAbschriftEnthaeltTrackersMitGateway() async throws {
        let container = try CardTestSupport.makeContainer()
        let context = ModelContext(container)
        let tracker = try CardTestSupport.applyExample(CardTestSupport.schlafCheck, context: context)
        let itemId = try XCTUnwrap(tracker.claudeOrigin?.itemId)
        let wire = SyncWire(claim: [.answer(204, Data())])
        let rig = makeRig(wire, trackerGateway: ClaudeTrackerGateway(context: context))
        let ending = await rig.sync.run()
        XCTAssertEqual(ending, .done)
        let raw = await wire.bodies("transcript").first
        let sent = parse(try XCTUnwrap(raw))
        let trackers = try XCTUnwrap(sent["trackers"] as? [Json], "Mit Gateway muss die Abschrift trackers tragen")
        XCTAssertEqual(trackers.compactMap { $0["id"] as? String }, [itemId])
        XCTAssertEqual(trackers.first?["origin"] as? String, "claude")
    }

    /// Verhalten (#267 AC-7): Ohne Gewohnheiten-Zugang fehlt der Schluessel `trackers` ganz (aelterer Stand, keine Luege mit
    /// leerer Liste); mit Zugang und ohne Gewohnheiten steht eine leere Liste da.
    func testAbschriftOhneGatewayHatKeinTrackersMitLeeremGatewayEineLeereListe() async throws {
        let wireOhne = SyncWire(claim: [.answer(204, Data())])
        let ohne = makeRig(wireOhne)
        let endeOhne = await ohne.sync.run()
        XCTAssertEqual(endeOhne, .done)
        let rawOhne = await wireOhne.bodies("transcript").first
        XCTAssertNil(parse(try XCTUnwrap(rawOhne))["trackers"], "Ohne Gateway darf kein Schluessel trackers gesendet werden")

        let context = ModelContext(try CardTestSupport.makeContainer())
        let wireLeer = SyncWire(claim: [.answer(204, Data())])
        let leer = makeRig(wireLeer, trackerGateway: ClaudeTrackerGateway(context: context))
        let endeLeer = await leer.sync.run()
        XCTAssertEqual(endeLeer, .done)
        let rawLeer = await wireLeer.bodies("transcript").first
        XCTAssertEqual((parse(try XCTUnwrap(rawLeer))["trackers"] as? [Any])?.count, 0, "Mit Gateway ohne Gewohnheiten: leere Liste")
    }

    // MARK: #262: Erinnerungen in der Abschrift

    /// Verhalten (#262 AC-17): Eine eben angenommene Erinnerung steht im selben Abgleich in der gesendeten Abschrift. Ist die
    /// gespeicherte Liste unlesbar, fehlt nur der Schluessel `reminders`; die Abschrift geht trotzdem hinaus.
    func testAbschriftEnthaeltErinnerungenUnlesbareListeBlockiertNicht() async throws {
        let item: Json = ["kind": "reminder", "itemId": "claude.abend-sitzen", "revision": 1, "title": "Abends sitzen",
                          "message": "Zehn Minuten.", "time": "20:30", "weekdays": ["monday", "friday"], "lookbackHours": 12,
                          "target": ["type": "meditation"] as Json]
        let wire = SyncWire(claim: [claimAnswer(uid(262), items: [item]), .answer(204, Data())])
        let rig = makeRig(wire)
        let ende = await rig.sync.run()
        XCTAssertEqual(ende, .done)
        let raw = await wire.bodies("transcript").first
        let reminders = try XCTUnwrap(parse(try XCTUnwrap(raw))["reminders"] as? [Json], "Die Abschrift muss reminders tragen")
        XCTAssertEqual(reminders.compactMap { $0["id"] as? String }, ["claude.abend-sitzen"])
        XCTAssertEqual(reminders.first?["message"] as? String, "Zehn Minuten.")
        XCTAssertEqual(reminders.first?["time"] as? String, "20:30")

        rig.defaults.set(Data("kaputt".utf8), forKey: ClaudeStore.smartRemindersKey)
        let zweites = await rig.sync.run()
        XCTAssertEqual(zweites, .done)
        let alle = await wire.bodies("transcript")
        XCTAssertEqual(alle.count, 2, "Die unlesbare Liste blockiert die Abschrift")
        XCTAssertNil(parse(try XCTUnwrap(alle.last))["reminders"], "Unlesbare Liste: Schluessel fehlt")
    }

    // MARK: #267 D2: aufsteigende Zeitpunkte (AC-14)

    /// Abgleich mit gestellter Uhr; `uhr` liefert je Durchlauf den naechsten Wert, der letzte bleibt stehen.
    private func syncMitUhr(_ wire: SyncWire, _ uhr: [Date]) -> (sync: ClaudeSync, defaults: UserDefaults) {
        let rig = makeRig(wire)
        let client = ServiceClient(baseURL: Self.base, transport: wire)
        var rest = uhr
        let sync = ClaudeSync(account: rig.account, client: client, defaults: rig.defaults,
                              device: { try rig.device.read() }, clock: { rest.count > 1 ? rest.removeFirst() : rest[0] })
        return (sync, rig.defaults)
    }

    private func zeitpunkte(_ wire: SyncWire) async -> [Date] {
        await wire.bodies("transcript").compactMap { (parse($0)["generatedAt"] as? String).map(iso) }
    }

    /// Verhalten: Abschriften in derselben Sekunde tragen aufsteigende Zeitpunkte (je eine Sekunde), weil der Dienst gleich
    /// alte still verwirft. Der Ueberschreibschutz (`lastSnapshotAt`) bleibt auf der echten App-Uhr.
    func testZeitpunkteSteigenInDerselbenSekunde() async {
        let t = iso("2026-12-10T10:00:00Z")
        let wire = SyncWire(claim: [.answer(204, Data())])
        let (sync, _) = syncMitUhr(wire, [t, t.addingTimeInterval(0.4), t.addingTimeInterval(0.8)])
        for _ in 0..<3 { _ = await sync.run() }
        let gesendet = await zeitpunkte(wire)
        XCTAssertEqual(gesendet, [t, t.addingTimeInterval(1), t.addingTimeInterval(2)])
        XCTAssertEqual(sync.lastSnapshotAt, t.addingTimeInterval(0.8), "lastSnapshotAt bleibt die echte Uhr")
    }

    /// Verhalten: Auch nach einer Abschrift, deren Antwort verloren ging, ist die naechste juenger (der Dienst kann sie haben).
    func testZeitpunktSteigtAuchNachVerlorenerAntwort() async {
        let t = iso("2026-12-10T10:00:00Z")
        let wire = SyncWire(claim: [.answer(204, Data())], transcript: [.offline, .answer(204, Data())])
        let (sync, _) = syncMitUhr(wire, [t])
        _ = await sync.run()
        _ = await sync.run()
        let gesendet = await zeitpunkte(wire)
        XCTAssertEqual(gesendet, [t, t.addingTimeInterval(1)])
    }

    /// Verhalten: Lag die letzte Abschrift mehr als eine Minute in der Zukunft (verstellte Uhr), gilt wieder die App-Uhr;
    /// bei hoechstens einer Minute steigt der Zeitpunkt weiter.
    func testZeitpunktNachVerstellterUhr() async {
        let t = iso("2026-12-10T10:00:00Z")
        let weit = SyncWire(claim: [.answer(204, Data())])
        let (a, _) = syncMitUhr(weit, [t.addingTimeInterval(3600), t])
        _ = await a.run(); _ = await a.run()
        let gesendetWeit = await zeitpunkte(weit)
        XCTAssertEqual(gesendetWeit, [t.addingTimeInterval(3600), t], "verstellte Uhr: es gilt die App-Uhr")

        let nah = SyncWire(claim: [.answer(204, Data())])
        let (b, _) = syncMitUhr(nah, [t.addingTimeInterval(30), t])
        _ = await b.run(); _ = await b.run()
        let gesendetNah = await zeitpunkte(nah)
        XCTAssertEqual(gesendetNah, [t.addingTimeInterval(30), t.addingTimeInterval(31)])
    }

    /// Verhalten (AC-14, ganzer Weg): Kommen waehrend eines laufenden Abgleichs drei Antworten, folgt genau ein weiterer mit
    /// allen Antworten und spaeterem Zeitpunkt, auch wenn die Uhr steht.
    func testDreiAntwortenImAbgleichErgebenEineWeitereAbschriftMitAllen() async throws {
        let context = ModelContext(try CardTestSupport.makeContainer())
        let tracker = try CardTestSupport.applyExample(CardTestSupport.schlafCheck, context: context)
        let t = iso("2026-12-10T10:00:00Z")
        let wire = SyncWire(claim: [.answer(204, Data())])
        let rig = makeRig(wire)
        let sync = ClaudeSync(account: rig.account, client: ServiceClient(baseURL: Self.base, transport: wire), defaults: rig.defaults,
                              device: { try rig.device.read() }, clock: { t }, trackerGateway: ClaudeTrackerGateway(context: context))
        let trigger = ClaudeSyncTrigger(context: context, pause: .milliseconds(50), beginBackground: { _ in {} },
                                        run: { _ = await sync.run() })
        await wire.onFirst("transcript") {
            for tag in 1...3 {
                context.insert(TrackerLog(timestamp: t.addingTimeInterval(-86_400 * Double(tag)), value: tag, note: nil, trigger: nil,
                                          location: nil, tracker: tracker))
                try? context.save()
            }
        }
        trigger.request(immediately: true)
        for _ in 0..<40 {   // bis zu 4 s; danach muesste eine dritte Abschrift laengst da sein
            try await Task.sleep(for: .milliseconds(100))
        }
        let koerper = await wire.bodies("transcript").map(parse)
        XCTAssertEqual(koerper.count, 2, "genau ein weiterer Durchlauf")
        let zeiten = await zeitpunkte(wire)
        XCTAssertEqual(zeiten, [t, t.addingTimeInterval(1)])
        func tage(_ k: Json?) -> Int? { (((k?["trackers"] as? [Json])?.first?["progress"] as? Json)?["days"] as? [Json])?.count }
        XCTAssertEqual(tage(koerper.first), 0, "die erste Abschrift war vor den Antworten gebaut")
        XCTAssertEqual(tage(koerper.last), 3, "die zweite enthaelt alle Antworten")
        withExtendedLifetime(trigger) {}
    }

    // MARK: #267 D2: Ablehnung reisst nichts mit (AC-18)

    /// Verhalten: Lehnt der Dienst eine Abschrift mit `trackers` mit 400 ab, geht im selben Durchlauf genau einmal dieselbe ohne
    /// `trackers` hinaus; der Durchlauf gilt als gelungen, der naechste versucht es wieder mit `trackers`.
    func testAblehnungMitTrackersSendetEinmalOhneNach() async throws {
        let context = ModelContext(try CardTestSupport.makeContainer())
        try CardTestSupport.applyExample(CardTestSupport.schlafCheck, context: context)
        let wire = SyncWire(claim: [.answer(204, Data())],
                            transcript: [.answer(400, Data()), .answer(204, Data())])
        let rig = makeRig(wire, trackerGateway: ClaudeTrackerGateway(context: context))
        let ende = await rig.sync.run()
        XCTAssertEqual(ende, .done, "Meditation und Workout sind angekommen")
        let koerper = await wire.bodies("transcript").map(parse)
        XCTAssertEqual(koerper.count, 2, "genau eine Nachsendung")
        XCTAssertNotNil(koerper.first?["trackers"], "die erste traegt trackers")
        var erste = koerper.first ?? [:]
        erste.removeValue(forKey: "trackers")
        var zweite = koerper.last ?? [:]
        XCTAssertEqual((zweite["shortened"] as? Json)?["omitted"] as? [String], ["trackers"], "AC-19: die Nachsendung nennt, was fehlt")
        XCTAssertNil(koerper.first?["shortened"], "AC-19: die ungekuerzte erste Abschrift traegt keinen Vermerk")
        zweite.removeValue(forKey: "shortened")
        XCTAssertEqual(erste as NSDictionary, zweite as NSDictionary, "die zweite ist dieselbe Abschrift ohne trackers, nur mit dem Vermerk")
        XCTAssertNotNil(rig.sync.lastSnapshotAt)
        _ = await rig.sync.run()
        let danach = await wire.bodies("transcript").map(parse)
        XCTAssertEqual(danach.count, 3)
        XCTAssertNotNil(danach.last?["trackers"], "der naechste Durchlauf versucht es wieder mit trackers")
    }

    /// Verhalten (#262 und #267): Die Nachsendung nach 400 traegt weder `trackers` noch `challenges`, aber alle Erinnerungen, auch die an eine Karte.
    func testNachsendungOhneGewohnheitenUndPlaeneBehaeltErinnerungen() async throws {
        let context = ModelContext(try CardTestSupport.makeContainer())
        let karte = try XCTUnwrap(try CardTestSupport.applyExample(CardTestSupport.schlafCheck, context: context).claudeOrigin?.itemId)
        func erinnerung(_ id: String, _ ziel: Json) -> Json {
            ["kind": "reminder", "itemId": id, "revision": 1, "title": "Abends", "message": "Kurz.", "time": "20:30",
             "weekdays": ["monday"], "lookbackHours": 12, "target": ziel]
        }
        let items = [erinnerung("claude.an-meditation", ["type": "meditation"]),
                     erinnerung("claude.an-karte", ["type": "card", "itemId": karte])]
        let wire = SyncWire(claim: [claimAnswer(uid(263), items: items), .answer(204, Data())],
                            transcript: [.answer(400, Data()), .answer(204, Data())])
        let rig = makeRig(wire, trackerGateway: ClaudeTrackerGateway(context: context))
        try Stufen.lege([syncPlan()], in: rig.defaults)
        let ende = await rig.sync.run()
        XCTAssertEqual(ende, .done)
        let koerper = await gesendet(wire)
        XCTAssertEqual(koerper.map { $0["trackers"] != nil }, [true, false])
        XCTAssertEqual(koerper.map { $0["challenges"] != nil }, [true, false])
        let ids = koerper.map { ($0["reminders"] as? [Json])?.compactMap { $0["id"] as? String }.sorted() }
        XCTAssertEqual(ids, Array(repeating: ["claude.an-karte", "claude.an-meditation"], count: 2))
    }

    /// Verhalten: Wird auch die zweite abgelehnt, endet der Durchlauf ohne weiteren Versuch.
    /// #302: gilt weiter, solange keine Erinnerungen da sind; die Stufe ohne `reminders` wuerde dieselbe Abschrift ein zweites Mal senden und entfaellt.
    func testZweiteAblehnungEndetOhneWeiterenVersuch() async throws {
        let context = ModelContext(try CardTestSupport.makeContainer())
        try CardTestSupport.applyExample(CardTestSupport.schlafCheck, context: context)
        let wire = SyncWire(claim: [.answer(204, Data())], transcript: [.answer(400, Data())])
        let rig = makeRig(wire, trackerGateway: ClaudeTrackerGateway(context: context))
        let ende = await rig.sync.run()
        XCTAssertEqual(ende, .stopped)
        let anzahl = await wire.bodies("transcript").count
        XCTAssertEqual(anzahl, 2)
        XCTAssertNil(rig.sync.lastSnapshotAt)
    }

    /// Verhalten: Ohne `trackers` in der ersten Abschrift und bei anderen Fehlern (401, 5xx, kein Netz) wird nie nachgesendet.
    func testKeinNachsendenOhneTrackersUndBeiAnderenFehlern() async throws {
        let ohneWire = SyncWire(claim: [.answer(204, Data())], transcript: [.answer(400, Data())])
        let ohne = makeRig(ohneWire)
        let ohneEnde = await ohne.sync.run()
        XCTAssertEqual(ohneEnde, .stopped)
        let ohneAnzahl = await ohneWire.bodies("transcript").count
        XCTAssertEqual(ohneAnzahl, 1, "400 ohne trackers: kein zweiter Versuch")

        for fehler in [SyncWire.Reply.answer(401, Data()), .answer(409, Data()), .answer(500, Data()), .answer(503, Data()), .offline] {
            let context = ModelContext(try CardTestSupport.makeContainer())
            try CardTestSupport.applyExample(CardTestSupport.schlafCheck, context: context)
            let wire = SyncWire(claim: [.answer(204, Data())], transcript: [fehler])
            let rig = makeRig(wire, trackerGateway: ClaudeTrackerGateway(context: context))
            _ = await rig.sync.run()
            let anzahl = await wire.bodies("transcript").count
            XCTAssertEqual(anzahl, 1, "\(fehler): genau eine Sendung")
        }
    }

    /// Verhalten: Gibt es Gewohnheiten, laesst die Abschrift `trackers` aber schon wegen der Groessengrenze weg, geht nach 400
    /// nicht dieselbe Abschrift ein zweites Mal hinaus.
    func testKeinNachsendenWennTrackersWegenDerGroesseFehlt() async throws {
        let context = ModelContext(try CardTestSupport.makeContainer())
        try CardTestSupport.applyExample(CardTestSupport.schlafCheck, context: context)
        let wire = SyncWire(claim: [.answer(204, Data())], transcript: [.answer(400, Data())])
        let rig = makeRig(wire, trackerGateway: ClaudeTrackerGateway(context: context))
        let hinweis = String(repeating: "h", count: 80)
        let programme: [WorkoutSet] = (0..<60).map { nummer in
            let schritte: [WorkoutPhase] = (0..<40).map { _ in
                WorkoutPhase(name: "Planke", workDuration: 30, restDuration: 10, exerciseId: "builtin.planke", hint: hinweis)
            }
            return WorkoutSet(name: "Programm \(nummer)", emoji: "💪", phases: schritte, repetitions: 2)
        }
        rig.defaults.set(try JSONEncoder().encode(programme), forKey: setsKey)

        let ende = await rig.sync.run()

        let gewohnheiten = try context.fetch(FetchDescriptor<Tracker>())
        let eintraege = HabitTranscript.items(gewohnheiten, now: iso("2026-12-10T10:00:00Z"), calendar: .current, window: 0)
        XCTAssertFalse(eintraege.isEmpty, "Voraussetzung: es gibt eine Gewohnheit, die sonst mitginge")
        let gesendet = await wire.bodies("transcript")
        let erste = try XCTUnwrap(gesendet.first, "Voraussetzung: es wurde gesendet")
        XCTAssertGreaterThan(erste.count, 262_144, "Voraussetzung: die Abschrift ist schon ohne trackers zu gross")
        let koerper = parse(erste)
        XCTAssertNotNil(koerper["programs"], "Voraussetzung: die Abschrift ist lesbar")
        XCTAssertNil(koerper["trackers"], "Voraussetzung: die gesendete Abschrift traegt kein trackers")
        XCTAssertEqual((koerper["shortened"] as? Json)?["omitted"] as? [String], ["trackers"], "AC-19: wegen der Groesse fehlt trackers, der Vermerk sagt es")

        XCTAssertEqual(gesendet.count, 1, "dieselbe Abschrift darf nicht noch einmal hinaus")
        XCTAssertEqual(ende, .stopped)
        XCTAssertNil(rig.sync.lastSnapshotAt)
    }


    // MARK: #302 Punkt 3: gestufte Nachsendung (AC-6 bis AC-8)

    private func stufenErinnerung(_ id: String = "claude.stufe-erinnerung") -> Json {
        ["kind": "reminder", "itemId": id, "revision": 1, "title": "Abends", "message": "Kurz.", "time": "20:30",
         "weekdays": ["monday"], "lookbackHours": 12, "target": ["type": "meditation"]]
    }

    /// Verhalten (#302 AC-7): Lehnt der Dienst die ersten beiden Sendungen mit 400 ab, geht eine dritte ohne Gewohnheiten
    /// und ohne Erinnerungen hinaus; Programme (Meditation/Workout) sind dabei; danach ist die Abschrift als gesendet vermerkt.
    func testDritteSendungOhneGewohnheitenUndErinnerungenRettetSitzungen() async throws {
        let context = ModelContext(try CardTestSupport.makeContainer())
        try CardTestSupport.applyExample(CardTestSupport.schlafCheck, context: context)
        let items = [programItem("claude.stufe-prog"), stufenErinnerung()]
        let wire = SyncWire(claim: [claimAnswer(uid(302), items: items), .answer(204, Data())],
                            transcript: [.answer(400, Data()), .answer(400, Data()), .answer(204, Data())])
        let rig = makeRig(wire, trackerGateway: ClaudeTrackerGateway(context: context))
        let ende = await rig.sync.run()
        XCTAssertEqual(ende, .done, "die dritte Sendung kam an")
        let koerper = await gesendet(wire)
        XCTAssertEqual(koerper.count, 3, "drei Sendungen")
        guard koerper.count == 3 else { return }   // sonst Absturz beim Index statt sauberem Rot
        XCTAssertNotNil(koerper[0]["trackers"], "Sendung 1 traegt Gewohnheiten")
        XCTAssertNotNil(koerper[0]["reminders"], "Sendung 1 traegt Erinnerungen")
        XCTAssertNil(koerper[1]["trackers"], "Sendung 2 ohne Gewohnheiten")
        XCTAssertNil(koerper[1]["challenges"], "Sendung 2 ohne Plaene")
        XCTAssertNotNil(koerper[1]["reminders"], "Sendung 2 behaelt Erinnerungen")
        XCTAssertNil(koerper[2]["trackers"], "Sendung 3 ohne Gewohnheiten")
        XCTAssertNil(koerper[2]["challenges"], "Sendung 3 ohne Plaene")
        XCTAssertNil(koerper[2]["reminders"], "Sendung 3 ohne Erinnerungen")
        let programme = (koerper[2]["programs"] as? [Json])?.compactMap { $0["id"] as? String } ?? []
        XCTAssertTrue(programme.contains("claude.stufe-prog"), "Sendung 3 traegt die Programme (Meditation/Workout)")
        XCTAssertNotNil(rig.sync.lastSnapshotAt, "nach angenommener dritter Sendung gesetzt")
    }

    /// Verhalten (#302 AC-8): Antwortet der Dienst auf alle Sendungen mit 400, endet der Ablauf nach genau drei, ohne vierten Versuch.
    func testDreimal400EndetNachGenauDreiSendungen() async throws {
        let context = ModelContext(try CardTestSupport.makeContainer())
        try CardTestSupport.applyExample(CardTestSupport.schlafCheck, context: context)
        let wire = SyncWire(claim: [claimAnswer(uid(303), items: [stufenErinnerung()]), .answer(204, Data())],
                            transcript: [.answer(400, Data())])
        let rig = makeRig(wire, trackerGateway: ClaudeTrackerGateway(context: context))
        let ende = await rig.sync.run()
        XCTAssertEqual(ende, .stopped)
        let anzahl = await wire.bodies("transcript").count
        XCTAssertEqual(anzahl, 3, "genau drei Sendungen, kein vierter Versuch")
        XCTAssertNil(rig.sync.lastSnapshotAt)
    }

    /// Verhalten (#302 AC-7): Ohne Gewohnheiten, aber mit Erinnerungen: nach 400 geht die zweite Sendung ohne `reminders` hinaus
    /// (keine doppelte Sendung der Stufe 2); insgesamt zwei.
    func testOhneGewohnheitenAberMitErinnerungenSendetZweiteOhneErinnerungen() async throws {
        let wire = SyncWire(claim: [claimAnswer(uid(304), items: [programItem("claude.nur-prog"), stufenErinnerung()]), .answer(204, Data())],
                            transcript: [.answer(400, Data())])
        let rig = makeRig(wire)
        let ende = await rig.sync.run()
        XCTAssertEqual(ende, .stopped)
        let koerper = await gesendet(wire)
        XCTAssertEqual(koerper.count, 2, "zwei Sendungen: voll, dann ohne Erinnerungen")
        XCTAssertNotNil(koerper.first?["reminders"])
        XCTAssertNil(koerper.last?["reminders"], "die zweite Sendung traegt keine Erinnerungen")
        let programme = (koerper.last?["programs"] as? [Json])?.compactMap { $0["id"] as? String } ?? []
        XCTAssertTrue(programme.contains("claude.nur-prog"), "Programme bleiben")
    }

    /// Verhalten (#302 AC-6): 400, dann 204: die zweite Sendung hat keine Gewohnheiten, aber die Erinnerungen; nur zwei Sendungen.
    func testStufeZweiGenuegtDritteSendungEntfaellt() async throws {
        let context = ModelContext(try CardTestSupport.makeContainer())
        try CardTestSupport.applyExample(CardTestSupport.schlafCheck, context: context)
        let wire = SyncWire(claim: [claimAnswer(uid(305), items: [stufenErinnerung()]), .answer(204, Data())],
                            transcript: [.answer(400, Data()), .answer(204, Data())])
        let rig = makeRig(wire, trackerGateway: ClaudeTrackerGateway(context: context))
        let ende = await rig.sync.run()
        XCTAssertEqual(ende, .done)
        let koerper = await gesendet(wire)
        XCTAssertEqual(koerper.count, 2)
        guard koerper.count == 2 else { return }
        XCTAssertNil(koerper[1]["trackers"])
        XCTAssertNotNil(koerper[1]["reminders"])
    }

    // MARK: #267 D3: Stufenplaene, Nachsenden, Minuten laden (AC-16, AC-18, AC-19, AC-22)

    private typealias Stufen = TranscriptTestSupport

    private func syncPlan(_ id: String = "claude.sync-plan", start: String = "2026-11-24",
                          stages: [TranscriptTestSupport.Stage] = [.impulses(["Eins", "Zwei", "Drei"])]) -> ClaudeStoredChallenge {
        Stufen.plan(id, title: "Plan \(id)", start: start, stages: stages, deliveredAt: iso("2026-11-23T09:00:00Z"))
    }

    private func karteMitGateway() throws -> (context: ModelContext, gateway: ClaudeTrackerGateway) {
        let context = ModelContext(try CardTestSupport.makeContainer())
        try CardTestSupport.applyExample(CardTestSupport.schlafCheck, context: context)
        return (context, ClaudeTrackerGateway(context: context))
    }

    private func gesendet(_ wire: SyncWire) async -> [Json] { await wire.bodies("transcript").map(parse) }

    private func kennungen(_ k: Json?) -> [String] { (k?["challenges"] as? [Json])?.compactMap { $0["id"] as? String } ?? [] }

    /// Verhalten (AC-1, AC-3): Der Abgleich liest die gespeicherten Stufenplaene und die Antworten und sendet sie in der Abschrift:
    /// Plan mit Kennung, der erledigte Tag mit Notiz, der Zeitpunkt der Lieferung.
    func testAbschriftTraegtStufenplanMitAntworten() async throws {
        let (context, gateway) = try karteMitGateway()
        let plan = syncPlan()
        let wire = SyncWire(claim: [.answer(204, Data())])
        let rig = makeRig(wire, trackerGateway: gateway)
        try Stufen.lege([plan], in: rig.defaults)
        Stufen.antworte(plan, at: iso("2026-11-24T09:00:00Z"), note: "Erste Notiz", context: context)
        let ende = await rig.sync.run()
        XCTAssertEqual(ende, .done)
        let koerper = await gesendet(wire)
        XCTAssertEqual(koerper.count, 1)
        XCTAssertEqual(kennungen(koerper.first), ["claude.sync-plan"], "der Stufenplan steht in der Abschrift")
        let e = try XCTUnwrap((koerper.first?["challenges"] as? [Json])?.first)
        let tage = ((e["progress"] as? Json)?["days"] as? [Json]) ?? []
        XCTAssertEqual(tage.first?["status"] as? String, "done")
        XCTAssertEqual(tage.first?["note"] as? String, "Erste Notiz")
        XCTAssertEqual(e["deliveredAt"] as? String, "2026-11-23T09:00:00Z")
        XCTAssertNil(koerper.first?["shortened"], "ungekuerzt: kein Vermerk")
    }

    /// Verhalten (AC-23, D5): Ein beendeter Plan aus der eigenen Ablage steht in der Abschrift mit `ended` und seinem Stand bis zu diesem Tag;
    /// die spaetere Antwort im versteckten Tracker zaehlt nicht. Laufende und beendete Plaene stehen zusammen da.
    func testAbschriftTraegtBeendetenPlanMitEndeUndEingefrorenemStand() async throws {
        let (context, gateway) = try karteMitGateway()
        let beendet = syncPlan("claude.sync-beendet", start: "2026-11-24", stages: [.impulses(["Eins", "Zwei", "Drei", "Vier"])])
        let laufend = syncPlan("claude.sync-laufend", start: "2026-11-30")
        let wire = SyncWire(claim: [.answer(204, Data())])
        let rig = makeRig(wire, trackerGateway: gateway)
        try Stufen.lege([laufend], in: rig.defaults)
        rig.defaults.set(try JSONEncoder().encode([ClaudeEndedChallenge(challenge: beendet, ended: "2026-11-25")]), forKey: ClaudeStore.endedChallengesKey)
        Stufen.antworte(beendet, at: iso("2026-11-24T09:00:00Z"), note: "Erste Notiz", context: context)
        // Der Tag muss nach dem Ende (2026-11-25), aber noch im Plan liegen (letzter Plantag 2026-11-27); sonst lehnt die App die Antwort ab.
        Stufen.antworte(beendet, at: iso("2026-11-26T09:00:00Z"), note: "Zu spaet", context: context)
        let ende = await rig.sync.run()
        XCTAssertEqual(ende, .done)
        let koerper = await gesendet(wire)
        XCTAssertEqual(kennungen(koerper.first), ["claude.sync-beendet", "claude.sync-laufend"], "beide stehen in der Abschrift, aufsteigend nach Start")
        let e = try XCTUnwrap((koerper.first?["challenges"] as? [Json])?.first)
        XCTAssertEqual(e["ended"] as? String, "2026-11-25")
        let tage = ((e["progress"] as? Json)?["days"] as? [Json]) ?? []
        XCTAssertEqual(tage.compactMap { $0["status"] as? String }, ["done", "open"], "Stand am Tag des Beendens")
        XCTAssertEqual(tage.compactMap { $0["note"] as? String }, ["Erste Notiz"])
        XCTAssertNil(((koerper.first?["challenges"] as? [Json])?.last)?["ended"], "der laufende Plan traegt kein ended")
    }

    /// Verhalten (AC-7): Ohne Zugang zu den Gewohnheiten steht kein Stufenplan in der Abschrift, auch wenn einer gespeichert ist;
    /// ohne gespeicherte Plaene fehlt der Schluessel.
    func testOhneGatewayKeinStufenplanInDerAbschrift() async throws {
        let wire = SyncWire(claim: [.answer(204, Data())])
        let rig = makeRig(wire)
        try Stufen.lege([syncPlan()], in: rig.defaults)
        _ = await rig.sync.run()
        let koerper = await gesendet(wire)
        XCTAssertNil(koerper.first?["challenges"], "ohne Antworten waeren alle Tage falsch ausgelassen")
        XCTAssertNil(koerper.first?["trackers"])

        let (_, gateway) = try karteMitGateway()
        let leer = SyncWire(claim: [.answer(204, Data())])
        let ohnePlaene = makeRig(leer, trackerGateway: gateway)
        _ = await ohnePlaene.sync.run()
        let k2 = await gesendet(leer)
        XCTAssertNil(k2.first?["challenges"], "ohne gespeicherte Plaene fehlt der Schluessel")
    }

    /// Verhalten (AC-18, AC-19): Lehnt der Dienst eine Abschrift mit `trackers` und `challenges` mit 400 ab, geht im selben Durchlauf genau
    /// einmal dieselbe ohne beide hinaus, mit dem Vermerk `omitted` [trackers, challenges]; alles andere bleibt gleich.
    func testAblehnungMitGewohnheitenUndPlaenenSendetEinmalOhneBeideNach() async throws {
        let (context, gateway) = try karteMitGateway()
        let plan = syncPlan()
        let wire = SyncWire(claim: [.answer(204, Data())], transcript: [.answer(400, Data()), .answer(204, Data())])
        let rig = makeRig(wire, trackerGateway: gateway)
        try Stufen.lege([plan], in: rig.defaults)
        Stufen.antworte(plan, at: iso("2026-11-24T09:00:00Z"), note: nil, context: context)
        let ende = await rig.sync.run()
        XCTAssertEqual(ende, .done, "Meditation und Workout sind angekommen")
        let koerper = await gesendet(wire)
        XCTAssertEqual(koerper.count, 2, "genau eine Nachsendung")
        XCTAssertNotNil(koerper.first?["trackers"]); XCTAssertEqual(kennungen(koerper.first), ["claude.sync-plan"])
        XCTAssertNil(koerper.first?["shortened"])
        var erste = koerper.first ?? [:]
        ["trackers", "challenges"].forEach { erste.removeValue(forKey: $0) }
        var zweite = koerper.last ?? [:]
        XCTAssertNil(zweite["trackers"]); XCTAssertNil(zweite["challenges"])
        XCTAssertEqual((zweite["shortened"] as? Json)?["omitted"] as? [String], ["trackers", "challenges"])
        zweite.removeValue(forKey: "shortened")
        XCTAssertEqual(erste as NSDictionary, zweite as NSDictionary, "alles andere bleibt (Zeitpunkt, Sitzungen, Programme)")
        XCTAssertNotNil(rig.sync.lastSnapshotAt)
    }

    /// Verhalten (AC-18): Auch eine Abschrift nur mit `challenges` (leere Liste `trackers`) wird nach 400 genau einmal ohne beides
    /// nachgesendet, der Vermerk nennt dann nur `challenges`; ohne Gewohnheiten-Zugang (nur gespeicherte Plaene) gibt es keine zweite Sendung.
    func testAblehnungNurMitPlaenenSendetNachOhneZugangNicht() async throws {
        let context = ModelContext(try CardTestSupport.makeContainer())
        let wire = SyncWire(claim: [.answer(204, Data())], transcript: [.answer(400, Data()), .answer(204, Data())])
        let rig = makeRig(wire, trackerGateway: ClaudeTrackerGateway(context: context))
        try Stufen.lege([syncPlan()], in: rig.defaults)
        let ende = await rig.sync.run()
        XCTAssertEqual(ende, .done)
        let koerper = await gesendet(wire)
        XCTAssertEqual(koerper.count, 2)
        XCTAssertEqual(kennungen(koerper.first), ["claude.sync-plan"])
        XCTAssertNil(koerper.last?["challenges"]); XCTAssertNil(koerper.last?["trackers"])
        XCTAssertEqual((koerper.last?["shortened"] as? Json)?["omitted"] as? [String], ["challenges"], "leere Liste = nichts fehlt")

        let ohne = SyncWire(claim: [.answer(204, Data())], transcript: [.answer(400, Data())])
        let ohneRig = makeRig(ohne)
        try Stufen.lege([syncPlan()], in: ohneRig.defaults)
        let ohneEnde = await ohneRig.sync.run()
        XCTAssertEqual(ohneEnde, .stopped)
        let anzahl = await ohne.bodies("transcript").count
        XCTAssertEqual(anzahl, 1, "weder trackers noch challenges in der ersten: kein zweiter Versuch")
    }

    /// Verhalten (AC-18): Wird auch die Nachsendung mit Vermerk abgelehnt, endet der Durchlauf ohne weiteren Versuch; andere Fehler
    /// (401, 5xx, kein Netz) loesen mit Plaenen kein Nachsenden aus.
    func testZweiteAblehnungUndAndereFehlerOhnePlaeneNachsenden() async throws {
        let (_, gateway) = try karteMitGateway()
        let wire = SyncWire(claim: [.answer(204, Data())], transcript: [.answer(400, Data())])
        let rig = makeRig(wire, trackerGateway: gateway)
        try Stufen.lege([syncPlan()], in: rig.defaults)
        let ende = await rig.sync.run()
        XCTAssertEqual(ende, .stopped)
        let anzahl = await wire.bodies("transcript").count
        XCTAssertEqual(anzahl, 2)
        XCTAssertNil(rig.sync.lastSnapshotAt)
        for fehler in [SyncWire.Reply.answer(401, Data()), .answer(409, Data()), .answer(500, Data()), .answer(503, Data()), .offline] {
            let (_, g) = try karteMitGateway()
            let w = SyncWire(claim: [.answer(204, Data())], transcript: [fehler])
            let r = makeRig(w, trackerGateway: g)
            try Stufen.lege([syncPlan()], in: r.defaults)
            _ = await r.sync.run()
            let n = await w.bodies("transcript").count
            XCTAssertEqual(n, 1, "\(fehler): genau eine Sendung")
        }
    }

    /// Hilfsobjekt fuer die ersetzte Minuten-Abfrage (zaehlt Aufrufe, haelt Antwort und Nebenwirkung).
    private final class Minutenabfrage: @unchecked Sendable {
        var aufrufe: [(from: Date, to: Date)] = []
        var antwort: Result<HabitSourceLoader.Minutes, Error> = .success([:])
        var waehrendDesLadens: (@MainActor () -> Void)?
        struct Lesefehler: Error {}
        func lader() -> HabitSourceLoader {
            HabitSourceLoader(fetch: { [self] von, bis in
                aufrufe.append((von, bis))
                if let tun = waehrendDesLadens { await MainActor.run { tun() } }
                return try antwort.get()
            })
        }
    }

    /// Verhalten (AC-16, Ablauf eines Durchgangs): Aendert sich waehrend des Minutenladens ein Plan (neuer Plan) oder eine Antwort
    /// (neuer Eintrag), steht das richtig in derselben, einzigen Abschrift; die Minuten gelten fuer die Summe der Ziel-Stufe.
    func testPlanUndAntwortWaehrendDesMinutenladensStehenInDerselbenAbschrift() async throws {
        let (context, gateway) = try karteMitGateway()
        let mitZiel = syncPlan("claude.laden", start: "2026-11-24", stages: [.meditation(days: 2, minutes: 10)])
        let antwortPlan = syncPlan("claude.antwort", start: "2026-11-24", stages: [.impulses(["Eins", "Zwei"])])
        let neuerPlan = syncPlan("claude.neu", start: "2026-11-24", stages: [.impulses(["Neu"])])
        let abfrage = Minutenabfrage()
        let heute = Calendar.current.startOfDay(for: iso("2026-11-24T10:00:00Z"))
        abfrage.antwort = .success([heute: .init(meditation: 12, workout: 0)])
        let wire = SyncWire(claim: [.answer(204, Data())])
        let rig = makeRig(wire, trackerGateway: gateway, habitSource: abfrage.lader())
        try Stufen.lege([mitZiel, antwortPlan], in: rig.defaults)
        let defaults = rig.defaults
        abfrage.waehrendDesLadens = {
            try? Stufen.lege([mitZiel, antwortPlan, neuerPlan], in: defaults)
            Stufen.antworte(antwortPlan, at: self.iso("2026-11-24T10:05:00Z"), note: "Waehrend des Ladens", context: context)
        }
        let ende = await rig.sync.run()
        XCTAssertEqual(ende, .done)
        let koerper = await gesendet(wire)
        XCTAssertEqual(koerper.count, 1, "genau eine Abschrift, kein zweiter Durchlauf")
        XCTAssertEqual(abfrage.aufrufe.count, 1, "genau eine Abfrage")
        XCTAssertEqual(Set(kennungen(koerper.first)), ["claude.laden", "claude.antwort", "claude.neu"], "der neue Plan steht schon in dieser Abschrift")
        let liste = (koerper.first?["challenges"] as? [Json]) ?? []
        let a = try XCTUnwrap(liste.first { $0["id"] as? String == "claude.antwort" })
        let tage = ((a["progress"] as? Json)?["days"] as? [Json]) ?? []
        XCTAssertEqual(tage.first?["note"] as? String, "Waehrend des Ladens", "die neue Antwort steht schon in dieser Abschrift")
        let l = try XCTUnwrap(liste.first { $0["id"] as? String == "claude.laden" })
        let summen = ((l["progress"] as? Json)?["goals"] as? [Json]) ?? []
        XCTAssertEqual(summen.count, 1)
        XCTAssertEqual(summen.first?["met"] as? Int, 1); XCTAssertEqual(summen.first?["of"] as? Int, 1)
        XCTAssertEqual(abfrage.aufrufe.first?.from, heute, "ab dem Starttag des Plans mit Minuten-Ziel")
        XCTAssertEqual(abfrage.aufrufe.first?.to, Calendar.current.date(byAdding: .day, value: 1, to: heute), "bis zum Beginn des Folgetags")
    }

    /// Verhalten (AC-16): Ein Lesefehler der Minuten bricht den Durchlauf nicht ab: die Abschrift geht hinaus, die Minuten-Stufe hat keinen
    /// Eintrag in `goals`, die Stufe auf eine Gewohnheit schon.
    func testLesefehlerBrichtDenDurchlaufNichtAb() async throws {
        let (context, gateway) = try karteMitGateway()
        let dehnen = Tracker(id: UUID(uuidString: "00000000-0000-4000-8000-0000000000A2")!, name: "Dehnen", icon: "🤸", type: .good,
                             trackingMode: .yesNo, displayOrder: 5)
        context.insert(dehnen)
        _ = TrackerManager.shared.logEntry(for: dehnen, value: nil, note: nil, trigger: nil, location: nil,
                                           timestamp: iso("2026-11-24T09:00:00Z"), in: context)
        let minutenPlan = syncPlan("claude.minuten", start: "2026-11-23", stages: [.impulses(["Eins"]), .meditation(days: 2, minutes: 10)])
        let gewohnheitsPlan = syncPlan("claude.gewohnheit", start: "2026-11-24",
                                       stages: [.tracker(days: 2, "own.00000000-0000-4000-8000-0000000000a2")])
        let abfrage = Minutenabfrage()
        abfrage.antwort = .failure(Minutenabfrage.Lesefehler())
        let wire = SyncWire(claim: [.answer(204, Data())])
        let rig = makeRig(wire, trackerGateway: gateway, habitSource: abfrage.lader())
        try Stufen.lege([minutenPlan, gewohnheitsPlan], in: rig.defaults)
        let ende = await rig.sync.run()
        XCTAssertEqual(ende, .done, "ein Lesefehler bricht den Durchlauf nicht ab")
        XCTAssertEqual(abfrage.aufrufe.count, 1)
        let koerper = await gesendet(wire)
        XCTAssertEqual(koerper.count, 1)
        let liste = (koerper.first?["challenges"] as? [Json]) ?? []
        let m = try XCTUnwrap(liste.first { $0["id"] as? String == "claude.minuten" }, "der Plan steht trotzdem in der Abschrift")
        XCTAssertNil((m["progress"] as? Json)?["goals"], "nicht lesbar: kein Eintrag statt 0")
        let g = try XCTUnwrap(liste.first { $0["id"] as? String == "claude.gewohnheit" })
        let summen = ((g["progress"] as? Json)?["goals"] as? [Json]) ?? []
        XCTAssertEqual(summen.first?["met"] as? Int, 1); XCTAssertEqual(summen.first?["of"] as? Int, 1)
        XCTAssertNotNil(rig.sync.lastSnapshotAt, "die Abschrift gilt als gesendet")
    }

    /// Verhalten (AC-22): Ohne Minuten-Ziel wird die Abfrage nie aufgerufen (Plaene nur mit Impulsen und Gewohnheits-Zielen, ein schon
    /// lange abgeschlossener Plan mit Minuten-Ziel zaehlt nicht); mit einem Minuten-Ziel genau einmal ab dem Starttag.
    func testKeineAbfrageOhneMinutenZiel() async throws {
        let (_, gateway) = try karteMitGateway()
        let ohneMinuten = [syncPlan("claude.impulse", stages: [.impulses(["Eins"])]),
                           syncPlan("claude.ziel", stages: [.tracker(days: 2, "builtin.noalc")]),
                           syncPlan("claude.uralt", start: "2026-06-01", stages: [.meditation(days: 3, minutes: 10)]),
                           syncPlan("claude.spaeter", start: "2026-12-20", stages: [.meditation(days: 3, minutes: 10)])]
        let abfrage = Minutenabfrage()
        let wire = SyncWire(claim: [.answer(204, Data())])
        let rig = makeRig(wire, trackerGateway: gateway, habitSource: abfrage.lader())
        try Stufen.lege(ohneMinuten, in: rig.defaults)
        let ende = await rig.sync.run()
        XCTAssertEqual(ende, .done)
        XCTAssertEqual(abfrage.aufrufe.count, 0, "ohne Minuten-Ziel (aktiv und begonnen) nie nach Health fragen")
        let koerper = await gesendet(wire)
        XCTAssertTrue(kennungen(koerper.first).contains("claude.impulse"), "die Abschrift geht trotzdem hinaus")

        let (_, g2) = try karteMitGateway()
        let w2 = SyncWire(claim: [.answer(204, Data())])
        let r2 = makeRig(w2, trackerGateway: g2, habitSource: abfrage.lader())
        try Stufen.lege(ohneMinuten + [syncPlan("claude.minuten", start: "2026-11-23", stages: [.meditation(days: 3, minutes: 10)])], in: r2.defaults)
        _ = await r2.sync.run()
        XCTAssertEqual(abfrage.aufrufe.count, 1)
        let start = Calendar.current.startOfDay(for: Calendar.current.date(from: DateComponents(year: 2026, month: 11, day: 23))!)
        XCTAssertEqual(abfrage.aufrufe.first?.from, start, "ab dem Starttag 23.11. des Plans mit Minuten-Ziel")
    }

    // MARK: #267 D4: Minuten fuer selbstfuellende Karten (AC-1, AC-16, AC-22)

    private func tagesbeginn(_ text: String) -> Date { Stufen.tagesbeginn(text, calendar: .current) }

    private func wochenbeginn(_ zeitpunkt: String) -> Date {
        let kalender = Calendar.current
        return kalender.startOfDay(for: kalender.dateInterval(of: .weekOfYear, for: iso(zeitpunkt))!.start)
    }

    /// Selbstfuellende Karte ueber den echten Annahme-Weg; Ankunft = `am`.
    @discardableResult
    private func liefereAuto(_ id: String, ziel: Json = ["type": "meditation", "minutes": 10], am: String, in context: ModelContext,
                             file: StaticString = #filePath, line: UInt = #line) throws -> Tracker {
        let karte: Json = ["kind": "tracker", "itemId": id, "revision": 1, "name": "Still \(id.suffix(4))", "symbol": "🧘", "type": "good",
                           "answer": ["type": "auto", "goal": ziel] as Json, "rhythm": ["unit": "week", "times": 3] as Json]
        let raw: Json = ["format": "hhhaven.delivery/2", "deliveryId": UUID().uuidString.lowercased(), "source": "claude", "createdAt": am,
                         "why": "Probe", "items": [karte]]
        let name = "ClaudeSyncTests.auto.\(UUID().uuidString)"
        let ablage = UserDefaults(suiteName: name)!
        defer { ablage.removePersistentDomain(forName: name) }
        let ergebnis = ClaudeStore.apply(try ClaudeDelivery.read(try JSONSerialization.data(withJSONObject: raw)), in: ablage, lastSnapshotAt: nil,
                                         now: iso(am), center: NotificationCenter(), trackerGateway: ClaudeTrackerGateway(context: context))
        XCTAssertEqual(ergebnis, .applied, file: file, line: line)
        let t = try XCTUnwrap(try context.fetch(FetchDescriptor<Tracker>()).first { $0.claudeOrigin?.itemId == id }, file: file, line: line)
        t.createdAt = iso(am)
        try context.save()
        return t
    }

    private func gewohnheit(_ koerper: Json?, _ id: String) -> Json? { (koerper?["trackers"] as? [Json])?.first { $0["id"] as? String == id } }

    private func tageTexte(_ e: Json?) -> [String]? { ((e?["progress"] as? Json)?["days"] as? [Json])?.compactMap { $0["date"] as? String } }

    /// Verhalten (AC-1, AC-16, AC-22): Eine Karte mit Minuten-Ziel genuegt, auch ohne gespeicherten Stufenplan: genau eine Abfrage ab Beginn
    /// der Woche ihrer Ankunft bis zum Beginn des Folgetags; die Minuten stehen als erfuellte Tage in der Abschrift, nie als Zahl.
    func testKarteMitMinutenZielOhneStufenplanFragtGenauEinmal() async throws {
        let context = ModelContext(try CardTestSupport.makeContainer())
        try liefereAuto("claude.auto-sync", am: "2026-11-19T10:00:00Z", in: context)   // Donnerstag der Vorwoche
        let abfrage = Minutenabfrage()
        abfrage.antwort = .success([tagesbeginn("2026-11-18"): .init(meditation: 40, workout: 0), tagesbeginn("2026-11-20"): .init(meditation: 9, workout: 0),
                                    tagesbeginn("2026-11-23"): .init(meditation: 4711, workout: 0)])
        let wire = SyncWire(claim: [.answer(204, Data())])
        let rig = makeRig(wire, trackerGateway: ClaudeTrackerGateway(context: context), habitSource: abfrage.lader())
        let ende = await rig.sync.run()
        XCTAssertEqual(ende, .done)
        XCTAssertEqual(abfrage.aufrufe.count, 1, "genau eine Abfrage")
        XCTAssertEqual(abfrage.aufrufe.first?.from, wochenbeginn("2026-11-19T10:00:00Z"), "ab Beginn der Woche der Ankunft")
        XCTAssertEqual(abfrage.aufrufe.first?.to, tagesbeginn("2026-11-25"), "bis zum Beginn des Folgetags")
        let roh = await wire.bodies("transcript")
        XCTAssertEqual(roh.count, 1)
        XCTAssertEqual(tageTexte(gewohnheit(roh.first.map(parse), "claude.auto-sync")), ["2026-11-23"])
        XCTAssertFalse(String(decoding: roh.first ?? Data(), as: UTF8.self).contains("4711"), "Minuten gehen nie hinaus")
    }

    /// Verhalten (AC-16): Brauchen Karte und Stufenplan Minuten, gibt es eine Abfrage ab dem frueheren der beiden Tage, in beiden
    /// Richtungen; beide bekommen ihre Werte.
    func testKarteUndStufenplanErgebenEineAbfrageAbDemFrueherenTag() async throws {
        for (plan, karte, ab) in [("2026-11-10", "2026-11-19T10:00:00Z", tagesbeginn("2026-11-10")),
                                  ("2026-11-23", "2026-11-05T10:00:00Z", wochenbeginn("2026-11-05T10:00:00Z"))] {
            let context = ModelContext(try CardTestSupport.makeContainer())
            try liefereAuto("claude.auto-beide", am: karte, in: context)
            let abfrage = Minutenabfrage()
            abfrage.antwort = .success([tagesbeginn("2026-11-23"): .init(meditation: 10, workout: 0)])
            let wire = SyncWire(claim: [.answer(204, Data())])
            let rig = makeRig(wire, trackerGateway: ClaudeTrackerGateway(context: context), habitSource: abfrage.lader())
            try Stufen.lege([syncPlan("claude.plan-beide", start: plan, stages: [.meditation(days: 20, minutes: 10)])], in: rig.defaults)
            _ = await rig.sync.run()
            XCTAssertEqual(abfrage.aufrufe.count, 1, "Plan ab \(plan): genau eine Abfrage")
            XCTAssertEqual(abfrage.aufrufe.first?.from, ab, "Plan ab \(plan), Karte seit \(karte): der fruehere Tag")
            let koerper = await gesendet(wire)
            XCTAssertEqual(tageTexte(gewohnheit(koerper.first, "claude.auto-beide")), ["2026-11-23"], "Plan ab \(plan): die Karte bekommt ihre Minuten")
            let summen = (((koerper.first?["challenges"] as? [Json])?.first?["progress"] as? Json)?["goals"] as? [Json]) ?? []
            XCTAssertEqual(summen.first?["met"] as? Int, 1, "Plan ab \(plan): der Stufenplan bekommt seine Minuten")
        }
    }

    /// Verhalten (AC-22): Karten ohne Minuten-Ziel (Skala, Ziel auf eine Gewohnheit) loesen keine Abfrage aus; die Karte mit
    /// Gewohnheits-Ziel steht trotzdem mit ihren Tagen in der Abschrift. Gegenprobe: eine Karte mit Minuten-Ziel dazu ergibt eine Abfrage.
    func testKarteOhneMinutenZielFragtNicht() async throws {
        let (context, gateway) = try karteMitGateway()
        let dehnen = Tracker(id: UUID(uuidString: "00000000-0000-4000-8000-0000000000A2")!, name: "Dehnen", icon: "🤸", type: .good,
                             trackingMode: .yesNo, displayOrder: 5)
        context.insert(dehnen)
        _ = TrackerManager.shared.logEntry(for: dehnen, value: nil, note: nil, trigger: nil, location: nil,
                                           timestamp: iso("2026-11-24T09:00:00Z"), in: context)
        try liefereAuto("claude.auto-ziel", ziel: ["type": "tracker", "trackerId": "own.00000000-0000-4000-8000-0000000000a2"],
                        am: "2026-11-23T10:00:00Z", in: context)
        let abfrage = Minutenabfrage()
        let wire = SyncWire(claim: [.answer(204, Data())])
        let rig = makeRig(wire, trackerGateway: gateway, habitSource: abfrage.lader())
        _ = await rig.sync.run()
        XCTAssertEqual(abfrage.aufrufe.count, 0, "ohne Minuten-Ziel nie nach Health fragen")
        let koerper = await gesendet(wire)
        XCTAssertEqual(tageTexte(gewohnheit(koerper.first, "claude.auto-ziel")), ["2026-11-24"])

        try liefereAuto("claude.auto-dazu", am: "2026-11-23T10:00:00Z", in: context)
        _ = await rig.sync.run()
        XCTAssertEqual(abfrage.aufrufe.count, 1, "Gegenprobe: mit Minuten-Ziel genau eine Abfrage")
    }

    /// Verhalten (AC-16): Sind die Minuten nicht lesbar, geht die Abschrift trotzdem hinaus und die Karte steht ohne `progress` da.
    func testLesefehlerLaesstNurDenFortschrittDerKarteWeg() async throws {
        let context = ModelContext(try CardTestSupport.makeContainer())
        try liefereAuto("claude.auto-fehler", am: "2026-11-23T10:00:00Z", in: context)
        let abfrage = Minutenabfrage()
        abfrage.antwort = .failure(Minutenabfrage.Lesefehler())
        let wire = SyncWire(claim: [.answer(204, Data())])
        let rig = makeRig(wire, trackerGateway: ClaudeTrackerGateway(context: context), habitSource: abfrage.lader())
        let ende = await rig.sync.run()
        XCTAssertEqual(ende, .done)
        XCTAssertEqual(abfrage.aufrufe.count, 1)
        let koerper = await gesendet(wire)
        let e = try XCTUnwrap(gewohnheit(koerper.first, "claude.auto-fehler"), "die Karte steht trotzdem in der Abschrift")
        XCTAssertNotNil(e["card"]); XCTAssertNil(e["progress"], "nicht lesbar: kein progress statt 0")
    }

    /// Verhalten (Ablauf eines Durchgangs): Wird die Karte waehrend des Minutenladens geloescht, stuerzt nichts ab, und die Abschrift zeigt
    /// den Stand nach dem Laden (ohne die geloeschte, mit der uebrigen Karte).
    func testKarteWaehrendDesMinutenladensGeloescht() async throws {
        let context = ModelContext(try CardTestSupport.makeContainer())
        try liefereAuto("claude.auto-geht", am: "2026-11-23T10:00:00Z", in: context)
        try liefereAuto("claude.auto-bleibt", am: "2026-11-23T10:00:00Z", in: context)
        let abfrage = Minutenabfrage()
        abfrage.waehrendDesLadens = {
            let alle = (try? context.fetch(FetchDescriptor<Tracker>())) ?? []
            alle.filter { $0.claudeOrigin?.itemId == "claude.auto-geht" }.forEach { context.delete($0) }
            try? context.save()
        }
        let wire = SyncWire(claim: [.answer(204, Data())])
        let rig = makeRig(wire, trackerGateway: ClaudeTrackerGateway(context: context), habitSource: abfrage.lader())
        let ende = await rig.sync.run()
        XCTAssertEqual(ende, .done)
        XCTAssertEqual(abfrage.aufrufe.count, 1)
        let koerper = await gesendet(wire)
        XCTAssertEqual((koerper.first?["trackers"] as? [Json])?.compactMap { $0["id"] as? String }, ["claude.auto-bleibt"])
    }

    // MARK: #267 D4: Nachholen nach Netzfehler (AC-20)

    /// Auslöser und Abgleich ueber einem Speicher; eine zweite Anlage auf demselben Speicher steht fuer einen neuen Start der App.
    private func anlage(_ container: ModelContainer, _ wire: SyncWire, defaults: UserDefaults? = nil, pause: Duration = .milliseconds(50))
        -> (context: ModelContext, rig: Rig, trigger: ClaudeSyncTrigger, ablauf: () -> Void) {
        let context = ModelContext(container)
        context.autosaveEnabled = false
        let gateway = ClaudeTrackerGateway(context: context)
        let rig = defaults.map { Rig(defaults: $0, wire: wire, token: "T1", trackerGateway: gateway) } ?? makeRig(wire, trackerGateway: gateway)
        var abgelaufen: (@MainActor () -> Void)?
        let trigger = ClaudeSyncTrigger(context: context, pause: pause, beginBackground: { abgelaufen = $0; return {} },
                                        run: { _ = await rig.sync.run() })
        return (context, rig, trigger, { abgelaufen?() })
    }

    /// Eine Antwort auf die Skala-Karte, gegeben am 24.11. (Stand der Uhr des Abgleichs) ueber den Schreibweg der Karte.
    private func gibAntwort(_ context: ModelContext, file: StaticString = #filePath, line: UInt = #line) throws {
        let t = try XCTUnwrap(try context.fetch(FetchDescriptor<Tracker>()).first, file: file, line: line)
        XCTAssertTrue(CardAnswerWriter(context: context).answer(tracker: t, level: 4, note: "Ohne Netz gegeben", now: iso("2026-11-24T09:00:00Z"), calendar: .current),
                      "Antwort wird nicht gespeichert", file: file, line: line)
    }

    /// Abweichungen der Tage der einzigen Gewohnheit von genau dieser einen Antwort (leer = Antwort steht da).
    private func antwortFehlt(_ koerper: Json?, wert: Int = 4) -> [String] {
        let tage = (((koerper?["trackers"] as? [Json])?.first?["progress"] as? Json)?["days"] as? [Json])?.map { tag in tag.filter { $0.key != "fulfilled" } }
        return Stufen.unterschiede(Stufen.normal(tage ?? "fehlt"), Stufen.normal([["date": "2026-11-24", "value": wert, "note": "Ohne Netz gegeben"] as Json]))
    }

    private func warteAufSendungen(_ wire: SyncWire, _ anzahl: Int) async -> [Json] {
        let ende = ContinuousClock.now + .seconds(5)
        while await wire.bodies("transcript").count < anzahl, ContinuousClock.now < ende { try? await Task.sleep(for: .milliseconds(20)) }
        try? await Task.sleep(for: .milliseconds(300))   // Platz fuer eine faelschliche weitere Sendung
        return await gesendet(wire)
    }

    /// Verhalten (AC-20): Eine Antwort ohne Netz, das Senden scheitert; von selbst folgt nichts. Der naechste Anstoss mit Netz bringt genau
    /// diese Antwort, ohne dass sie noch einmal gegeben wird. Gegenproben: Vor dem Anstoss ist nichts angekommen, ein falscher Wert faellt auf.
    func testNachNetzfehlerBringtDerNaechsteAnstossDieAntwort() async throws {
        let container = try CardTestSupport.makeContainer()
        try CardTestSupport.applyExample(CardTestSupport.schlafCheck, context: ModelContext(container))
        let wire = SyncWire(claim: [.answer(204, Data())], transcript: [.offline, .answer(204, Data())])
        let a = anlage(container, wire)
        try gibAntwort(a.context)
        let gescheitert = await warteAufSendungen(wire, 1)
        XCTAssertEqual(gescheitert.count, 1, "Gegenprobe: ohne neuen Anstoss geht nichts weiter hinaus")
        XCTAssertNil(a.rig.sync.lastSnapshotAt, "Gegenprobe: nichts gilt als angekommen")
        a.trigger.request()
        let danach = await warteAufSendungen(wire, 2)
        XCTAssertEqual(danach.count, 2)
        XCTAssertEqual(antwortFehlt(danach.last), [], "die Antwort steht in der nachgeholten Abschrift")
        XCTAssertNotNil(a.rig.sync.lastSnapshotAt)
        XCTAssertFalse(antwortFehlt(danach.last, wert: 3).isEmpty, "Gegenprobe: falscher Wert bleibt unbemerkt")
    }

    /// Verhalten (AC-20): Dasselbe nach einem neuen Start: Auslöser und Abgleich werden neu angelegt, nur der Speicher bleibt; das Oeffnen
    /// (Anstoss ohne Sammelpause) bringt die Antwort.
    func testNachNetzfehlerUndNeustartBringtDasOeffnenDieAntwort() async throws {
        let container = try CardTestSupport.makeContainer()
        try CardTestSupport.applyExample(CardTestSupport.schlafCheck, context: ModelContext(container))
        let ohneNetz = SyncWire(claim: [.offline], transcript: [.offline])
        var alt: (context: ModelContext, rig: Rig, trigger: ClaudeSyncTrigger, ablauf: () -> Void)? = anlage(container, ohneNetz)
        let ablage = try XCTUnwrap(alt?.rig.defaults)
        try gibAntwort(try XCTUnwrap(alt?.context))
        let ende = ContinuousClock.now + .seconds(5)
        while await ohneNetz.paths.isEmpty, ContinuousClock.now < ende { try await Task.sleep(for: .milliseconds(20)) }
        let versucht = await ohneNetz.paths
        XCTAssertEqual(versucht, ["claim"], "Voraussetzung: der Versuch ohne Netz fand statt und scheiterte")
        XCTAssertNil(alt?.rig.sync.lastSnapshotAt)
        alt = nil

        let mitNetz = SyncWire(claim: [.answer(204, Data())])
        let neu = anlage(container, mitNetz, defaults: ablage)
        let davor = await mitNetz.bodies("transcript").count
        XCTAssertEqual(davor, 0, "Gegenprobe: vor dem Oeffnen ist nichts da")
        neu.trigger.request(immediately: true)
        let danach = await warteAufSendungen(mitNetz, 1)
        XCTAssertEqual(danach.count, 1)
        XCTAssertEqual(antwortFehlt(danach.first), [], "die Antwort steht nach dem Neustart in der Abschrift")
        XCTAssertFalse(antwortFehlt(danach.first, wert: 3).isEmpty, "Gegenprobe: falscher Wert bleibt unbemerkt")
    }

    /// Verhalten (AC-20): Die Hintergrundzeit endet vor dem Senden. Wird die App spaeter geoeffnet, im selben Prozess oder neu gestartet,
    /// steht die Antwort in der Abschrift.
    func testAbgelaufeneHintergrundzeitSpaeteresOeffnenBringtDieAntwort() async throws {
        for neuGestartet in [false, true] {
            let container = try CardTestSupport.makeContainer()
            try CardTestSupport.applyExample(CardTestSupport.schlafCheck, context: ModelContext(container))
            let wire = SyncWire(claim: [.answer(204, Data())])
            let alt = anlage(container, wire, pause: .seconds(60))   // die Sammelpause laeuft noch, als das System die Zeit beendet
            try gibAntwort(alt.context)
            alt.ablauf()
            let davor = await warteAufSendungen(wire, 0)
            XCTAssertEqual(davor.count, 0, "Gegenprobe: vor dem Ablauf ging nichts hinaus")

            let neu = neuGestartet ? anlage(container, wire, defaults: alt.rig.defaults) : alt
            neu.trigger.request(immediately: true)
            let danach = await warteAufSendungen(wire, 1)
            XCTAssertEqual(danach.count, 1, "neu gestartet: \(neuGestartet)")
            XCTAssertEqual(antwortFehlt(danach.first), [], "neu gestartet: \(neuGestartet)")
            XCTAssertFalse(antwortFehlt(danach.first, wert: 3).isEmpty, "Gegenprobe: falscher Wert bleibt unbemerkt")
        }
    }

    // MARK: AC-19

    /// Verhalten: Der Abgleich ist unter Tests stumm: wahr bei Startargument `enable-testing` oder gesetztem
    /// `XCTestConfigurationFilePath`, sonst falsch; im laufenden Test-Host ist er stumm.
    func testWaechterIstStummUnterTests() {
        XCTAssertTrue(ClaudeSync.isSilent(arguments: ["app", "enable-testing"], environment: [:]))
        XCTAssertTrue(ClaudeSync.isSilent(arguments: ["enable-testing"], environment: ["PATH": "/usr/bin"]))
        XCTAssertTrue(ClaudeSync.isSilent(arguments: [], environment: ["XCTestConfigurationFilePath": "/tmp/x.xctestconfiguration"]))
        XCTAssertFalse(ClaudeSync.isSilent(arguments: [], environment: [:]))
        XCTAssertFalse(ClaudeSync.isSilent(arguments: ["app", "-other"], environment: ["PATH": "/usr/bin"]))
        XCTAssertTrue(ClaudeSync.isSilent(arguments: ProcessInfo.processInfo.arguments,
                                          environment: ProcessInfo.processInfo.environment),
                      "im Test-Host laeuft kein Abgleich")
    }

    // MARK: #337: Abschrift rechnet mit dem App-Tagebuch (AC-1, AC-6)

    private func serie(_ koerper: Json?, _ name: String) -> [Int] {
        let h = ((koerper?["history"] as? Json)?["streaks"] as? Json)?[name] as? Json
        return [h?["current"] as? Int ?? -1, h?["longest"] as? Int ?? -1]
    }

    private func tagebuchEintrag(_ d: UserDefaults, _ kind: SessionDiaryEntry.Kind, _ at: String, secs: Int) {
        SessionDiary(defaults: d, now: { self.iso("2026-11-24T10:00:00Z") })
            .record(kind: kind, programId: nil, startedAt: iso(at), durationSeconds: secs, completed: true)
    }

    /// Verhalten (AC-1): Ohne Angabe einer Minutenquelle stammen Serien, Wochenstand der selbstfuellenden Karte und Ziel-Summen allein
    /// aus dem Tagebuch der App: die gespeicherte StreakData (mit anderen Serien) wird nicht gelesen; Health liefert im Simulator
    /// nichts, die Werte koennen also nur aus dem Tagebuch kommen.
    func testAbschriftRechnetOhneQuellenangabeMitDemTagebuch() async throws {
        let context = ModelContext(try CardTestSupport.makeContainer())
        try liefereAuto("claude.auto-tagebuch", am: "2026-11-19T10:00:00Z", in: context)
        let wire = SyncWire(claim: [.answer(204, Data())])
        let rig = makeRig(wire, trackerGateway: ClaudeTrackerGateway(context: context))   // keine habitSource
        try Stufen.lege([syncPlan("claude.plan-tagebuch", start: "2026-11-21", stages: [.meditation(days: 4, minutes: 10)])], in: rig.defaults)
        for tag in ["2026-11-21", "2026-11-22", "2026-11-23"] { tagebuchEintrag(rig.defaults, .meditation, "\(tag)T11:00:00Z", secs: 600) }
        for tag in ["2026-11-22", "2026-11-23"] { tagebuchEintrag(rig.defaults, .workout, "\(tag)T12:00:00Z", secs: 300) }
        var abweichend = StreakData(); abweichend.currentStreakDays = 50; abweichend.longestStreakDays = 60
        rig.defaults.set(try JSONEncoder().encode(abweichend), forKey: StreakManager.meditationStreakKey)
        abweichend.currentStreakDays = 40; abweichend.longestStreakDays = 40
        rig.defaults.set(try JSONEncoder().encode(abweichend), forKey: StreakManager.workoutStreakKey)

        let abfragenVorher = HabitSourceLoader.healthFetchCount
        let ende = await rig.sync.run()
        XCTAssertEqual(ende, .done)
        XCTAssertEqual(HabitSourceLoader.healthFetchCount, abfragenVorher, "Health wird fuer die Abschrift nicht abgefragt")
        let alle = await gesendet(wire)
        let koerper = try XCTUnwrap(alle.first)
        XCTAssertEqual(serie(koerper, "meditation"), [3, 3], "Serie aus dem Tagebuch, nicht die gespeicherten 50/60")
        XCTAssertEqual(serie(koerper, "workout"), [2, 2], "Serie aus dem Tagebuch, nicht die gespeicherten 40/40")
        XCTAssertEqual(tageTexte(gewohnheit(koerper, "claude.auto-tagebuch")), ["2026-11-21", "2026-11-22", "2026-11-23"],
                       "alle erfuellten Tage seit Ankunft der Karte, aus dem Tagebuch")
        let wochenstand = (gewohnheit(koerper, "claude.auto-tagebuch")?["progress"] as? Json)?["week"] as? Json
        let dieseWoche = ["2026-11-21", "2026-11-22", "2026-11-23"].filter { tagesbeginn($0) >= wochenbeginn("2026-11-24T10:00:00Z") }
        XCTAssertEqual(wochenstand?["met"] as? Int, dieseWoche.count, "Wochenstand aus dem Tagebuch")
        let plan = try XCTUnwrap((koerper["challenges"] as? [Json])?.first { $0["id"] as? String == "claude.plan-tagebuch" })
        let summen = ((plan["progress"] as? Json)?["goals"] as? [Json]) ?? []
        XCTAssertEqual(summen.first?["met"] as? Int, 3, "Ziel-Summe aus dem Tagebuch")
        XCTAssertEqual(summen.first?["of"] as? Int, 4)
    }

    /// Verhalten (AC-6): Unlesbares Tagebuch: Plan und Karte stehen in der Abschrift, aber ohne Minuten-Summen und ohne Stand der Karte
    /// (unbekannt, nie 0); Serien 0/0. Leeres Tagebuch dagegen: Summe 0 von 4, Karte mit Stand ohne erfuellte Tage.
    func testAbschriftMitUnlesbaremUndLeeremTagebuch() async throws {
        for unlesbar in [true, false] {
            let context = ModelContext(try CardTestSupport.makeContainer())
            try liefereAuto("claude.auto-leer", am: "2026-11-19T10:00:00Z", in: context)
            let wire = SyncWire(claim: [.answer(204, Data())])
            let rig = makeRig(wire, trackerGateway: ClaudeTrackerGateway(context: context))
            try Stufen.lege([syncPlan("claude.plan-leer", start: "2026-11-21", stages: [.meditation(days: 4, minutes: 10)])], in: rig.defaults)
            if unlesbar { rig.defaults.set(Data("kein json {".utf8), forKey: SessionDiary.key) }
            let ende = await rig.sync.run()
            XCTAssertEqual(ende, .done)
            let alle = await gesendet(wire)
            let koerper = try XCTUnwrap(alle.first)
            XCTAssertEqual(serie(koerper, "meditation"), [0, 0])
            let plan = try XCTUnwrap((koerper["challenges"] as? [Json])?.first { $0["id"] as? String == "claude.plan-leer" })
            let karte = try XCTUnwrap(gewohnheit(koerper, "claude.auto-leer"))
            let summen = (plan["progress"] as? Json)?["goals"] as? [Json]
            if unlesbar {
                XCTAssertNil(summen, "unlesbar: keine Summe statt 0")
                XCTAssertNil(karte["progress"], "unlesbar: kein Stand der Karte")
            } else {
                XCTAssertEqual(summen?.first?["met"] as? Int, 0, "leer: 0 erfuellte Tage")
                XCTAssertEqual(summen?.first?["of"] as? Int, 4)
                XCTAssertNotNil(karte["progress"], "leer: Stand mit 0 erfuellten Tagen")
                XCTAssertEqual(tageTexte(karte) ?? [], [])
            }
        }
    }
}

