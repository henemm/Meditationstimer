//
//  ClaudeWiringTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #259 (S13 Schnitt 1), AC-25: Weiche der Kettenprobe (`uitest-service`) in `ClaudeWiring`.
//  Spec: docs/specs/features/feature-259-kettenprobe-meditation.md; Schnittstelle: DOCS/context/s13-kettenprobe-230.md.
//
//  Neue Schnittstelle (der Developer implementiert sie danach):
//    ClaudeWiring.usesTestService(arguments:environment:debugBuild:) -> Bool
//    ClaudeWiring.makeClient(info:arguments:environment:debugBuild:) -> ServiceClient
//    ClaudeWiring.makeAccount(info:arguments:environment:defaults:debugBuild:) -> AccountState?   (environment neu, mit Vorgabe)
//    ClaudeWiring.makeSync(account:info:arguments:environment:debugBuild:) -> ClaudeSync?         (weitere Parameter mit Vorgabe)
//    ServiceClient(baseURL:transport:formats:), `formats` Vorgabe "1,2,3,4" (#396)
//    KeychainSessionStore.probeEntry, KeychainSessionStore(operations:entry:)
//
//  Konto und Abgleich halten ihren Dienstzugang privat; die Tests lesen ihn per `Mirror` (gespeicherte Eigenschaft vom Typ
//  `ServiceClient`), damit an genau diesen Objekten belegt ist, wohin sie senden wuerden. Es geht nie Netzverkehr hinaus,
//  der Schluesselbund wird nie beschrieben.
//

import XCTest
import Foundation
import Security
@testable import Lean_Health_Timer

/// Zeichnet Anfragen auf, antwortet immer 204.
private actor HeaderWire: HTTPTransport {
    private(set) var requests: [URLRequest] = []

    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        requests.append(request)
        return (Data(), HTTPURLResponse(url: request.url!, statusCode: 204, httpVersion: "HTTP/1.1", headerFields: nil)!)
    }
}

@MainActor
final class ClaudeWiringTests: XCTestCase {

    private let probe = "http://127.0.0.1:49321"
    private let beide = ["enable-testing", "uitest-service"]

    /// Alles, was nicht http zu genau localhost oder 127.0.0.1 ist; nil = Eintrag fehlt.
    private let ungueltig: [String?] = [
        nil, "", " ", "kein url %%%", "127.0.0.1:3000", "//127.0.0.1:3000", "http://", "http:///pfad",
        "https://127.0.0.1:3000", "https://localhost:3000", "ftp://127.0.0.1", "file:///127.0.0.1",
        "http://example.com", "http://habits.henemm.com", "https://habits.henemm.com", "http://192.168.0.10:3000", "http://0.0.0.0:3000",
        "http://127.0.0.1.example.com", "http://localhost.example.com", "http://xlocalhost:3000",
        "http://localhost@example.com", "http://127.0.0.1@example.com", "http://127.0.0.1:3000@example.com",
        "http://example.com/127.0.0.1", "http://example.com?localhost", "http://example.com#localhost",
    ]

    private var suiteNames: [String] = []

    override func tearDown() {
        for name in suiteNames { UserDefaults().removePersistentDomain(forName: name) }
        suiteNames = []
        super.tearDown()
    }

    // MARK: Hilfen

    private func freshDefaults() -> UserDefaults {
        let name = "ClaudeWiringTests.\(UUID().uuidString)"
        suiteNames.append(name)
        return UserDefaults(suiteName: name)!
    }

    private func umgebung(_ url: String?, fassungen: String? = nil) -> [String: String] {
        var env: [String: String] = [:]
        env["UITEST_SERVICE_URL"] = url
        env["UITEST_SERVICE_FORMATS"] = fassungen
        return env
    }

    private func client(_ arguments: [String], _ env: [String: String], info: [String: Any]? = nil, debugBuild: Bool = true) -> ServiceClient {
        ClaudeWiring.makeClient(info: info, arguments: arguments, environment: env, debugBuild: debugBuild)
    }

    private func konto(_ arguments: [String], _ env: [String: String], info: [String: Any]? = nil) throws -> AccountState {
        try XCTUnwrap(ClaudeWiring.makeAccount(info: info, arguments: arguments, environment: env,
                                               defaults: freshDefaults(), debugBuild: true), "im Debug-Bau gibt es immer ein Konto")
    }

    /// Dienstzugang, den Konto bzw. Abgleich wirklich halten.
    private func gehaltenerClient(_ object: Any, file: StaticString = #filePath, line: UInt = #line) throws -> ServiceClient {
        try XCTUnwrap(Mirror(reflecting: object).children.compactMap { $0.value as? ServiceClient }.first,
                      "kein ServiceClient in \(type(of: object))", file: file, line: line)
    }

    private func gehaltenerSpeicher(_ account: AccountState, file: StaticString = #filePath, line: UInt = #line) throws -> any SessionStoring {
        try XCTUnwrap(Mirror(reflecting: account).children.compactMap { $0.value as? any SessionStoring }.first,
                      "kein Sitzungsspeicher im Konto", file: file, line: line)
    }

    private func kennung(_ entry: KeychainEntry) -> String { entry.service + "|" + entry.account }

    /// Eintrag, mit dem der Schluesselbund-Speicher eines Kontos arbeitet.
    private func eintrag(_ account: AccountState, file: StaticString = #filePath, line: UInt = #line) throws -> String {
        let store = try XCTUnwrap(try gehaltenerSpeicher(account) as? KeychainSessionStore, "Konto nutzt nicht den Schluesselbund", file: file, line: line)
        let entry = Mirror(reflecting: store).children.compactMap { $0.value as? KeychainEntry }.first
        return kennung(try XCTUnwrap(entry, "Speicher haelt keinen Eintrag", file: file, line: line))
    }

    private func pruefeStandInOhneNetz(_ client: ServiceClient, _ was: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(client.transport is UITestTransport, "\(was): soll das Stand-in ohne Netz sein, ist \(type(of: client.transport)) zu \(client.baseURL)",
                      file: file, line: line)
    }

    // MARK: Wann gilt die Weiche?

    /// Verhalten: Mit beiden Startargumenten, Debug-Bau und einer Adresse des eigenen Rechners gilt die Probe.
    func testWeicheGiltFuerEigenenRechner() {
        for url in [probe, "http://localhost:3000", "http://127.0.0.1", "http://localhost"] {
            XCTAssertTrue(ClaudeWiring.usesTestService(arguments: ["app"] + beide, environment: umgebung(url), debugBuild: true), url)
        }
    }

    /// Verhalten: Fehlende, leere, verschluesselte, fremde oder getarnte Adressen gelten nie.
    func testWeicheLehntJedeAndereAdresseAb() {
        for url in ungueltig {
            XCTAssertFalse(ClaudeWiring.usesTestService(arguments: beide, environment: umgebung(url), debugBuild: true), url ?? "fehlt")
        }
    }

    /// Verhalten: Fehlt ein Startargument, gilt die Weiche nicht, auch mit gueltiger Adresse.
    func testWeicheBrauchtBeideStartargumente() {
        for arguments in [[], ["enable-testing"], ["uitest-service"], ["enable-testing", "uitest-service-x"], ["uitest-disk-store"]] {
            XCTAssertFalse(ClaudeWiring.usesTestService(arguments: arguments, environment: umgebung(probe), debugBuild: true), "\(arguments)")
        }
    }

    /// Verhalten: Ausserhalb des Debug-Baus gilt die Weiche nie.
    func testWeicheGiltNieImBetriebsBau() {
        XCTAssertFalse(ClaudeWiring.usesTestService(arguments: beide, environment: umgebung(probe), debugBuild: false))
        let c = client(beide, umgebung(probe), debugBuild: false)
        XCTAssertNotEqual(c.baseURL, URL(string: probe)!, "Betriebs-Bau darf nie die Probe-Adresse nutzen")
        pruefeStandInOhneNetz(c, "enable-testing ohne Debug-Bau")
    }

    // MARK: Wohin wird gesendet?

    /// Verhalten: In der Probe geht es ueber den echten Netzweg an genau die Probe-Adresse, auch wenn die App eine andere kennt.
    func testProbeNutztEchtenNetzwegZurProbeAdresse() {
        for info in [nil, ["HHServiceURL": "https://dienst.example.org"]] as [[String: Any]?] {
            let c = client(beide, umgebung(probe), info: info)
            XCTAssertEqual(c.baseURL, URL(string: probe)!)
            XCTAssertTrue(c.transport is URLSessionTransport, "\(type(of: c.transport))")
        }
    }

    /// Verhalten: Im Testmodus mit unbrauchbarer Probe-Adresse bleibt es beim Stand-in ohne Netz, fuer Zugang und Konto, und
    /// es gibt keinen Abgleich: nichts erreicht je den Betrieb.
    func testUngueltigeAdresseBleibtOhneNetz() throws {
        for url in ungueltig {
            let env = umgebung(url), was = url ?? "Adresse fehlt"
            pruefeStandInOhneNetz(client(beide, env), was)
            let account = try konto(beide, env)
            pruefeStandInOhneNetz(try gehaltenerClient(account), "Konto, \(was)")
            XCTAssertTrue(try gehaltenerSpeicher(account) is InMemorySessionStore, was)
            XCTAssertNil(ClaudeWiring.makeSync(account: account, info: nil, arguments: beide, environment: env, debugBuild: true), was)
        }
    }

    /// Verhalten: Ohne `enable-testing` ist die Weiche wirkungslos: alles wie im normalen Betrieb, samt echtem Eintrag.
    func testOhneEnableTestingIstDieWeicheWirkungslos() throws {
        let env = umgebung(probe, fassungen: "1")
        let info: [String: Any] = ["HHServiceURL": "https://dienst.example.org"]
        let c = client(["uitest-service"], env, info: info)
        XCTAssertEqual(c.baseURL, URL(string: "https://dienst.example.org")!)
        XCTAssertTrue(c.transport is URLSessionTransport)
        XCTAssertEqual(c.formats, "1,2,3,4")
        XCTAssertEqual(client(["uitest-service"], env).baseURL, ClaudeWiring.fallbackURL)
        XCTAssertEqual(try eintrag(try konto(["uitest-service"], env, info: info)), kennung(KeychainSessionStore.entry))
    }

    /// Verhalten: `enable-testing` allein verhaelt sich wie heute, auch wenn Probe-Werte in der Umgebung stehen.
    func testEnableTestingAlleinWieHeute() async throws {
        let env = umgebung(probe, fassungen: "1")
        let arguments = ["enable-testing"]
        let c = client(arguments, env)
        pruefeStandInOhneNetz(c, "enable-testing allein")
        XCTAssertNotEqual(c.baseURL, URL(string: probe)!)
        XCTAssertEqual(c.formats, "1,2,3,4")
        let account = try konto(arguments, env)
        XCTAssertTrue(try gehaltenerSpeicher(account) is InMemorySessionStore)
        XCTAssertNil(ClaudeWiring.makeSync(account: account, info: nil, arguments: arguments, environment: env, debugBuild: true))
        account.giveConsent()   // #338
        _ = try account.beginSignIn()
        await account.completeSignIn(identityToken: "uitest-token", code: "uitest-code")
        XCTAssertEqual(account.status, .signedIn, "Stand-in meldet weiter ohne Netz an")
    }

    /// Verhalten: Anmeldung und Abholung nutzen dieselbe Probe-Adresse und denselben echten Netzweg.
    func testKontoUndAbgleichNutzenDieselbeAdresse() throws {
        let env = umgebung(probe, fassungen: "1")
        let info: [String: Any] = ["HHServiceURL": "https://dienst.example.org"]
        let account = try konto(beide, env, info: info)
        let sync = try XCTUnwrap(ClaudeWiring.makeSync(account: account, info: info, arguments: beide, environment: env, debugBuild: true),
                                 "in der Probe muss der Abgleich entstehen")
        for c in [try gehaltenerClient(account), try gehaltenerClient(sync)] {
            XCTAssertEqual(c.baseURL, URL(string: probe)!)
            XCTAssertTrue(c.transport is URLSessionTransport, "\(type(of: c.transport))")
        }
        XCTAssertEqual(try gehaltenerClient(sync).formats, "1", "der Abgleich meldet die eingestellten Fassungen")
    }

    /// Verhalten: Im normalen Betrieb nutzen Konto und Abgleich ebenfalls dieselbe Adresse (die der App).
    func testKontoUndAbgleichImBetriebNutzenDieselbeAdresse() throws {
        let info: [String: Any] = ["HHServiceURL": "https://dienst.example.org"]
        let account = try konto([], [:], info: info)
        let sync = try XCTUnwrap(ClaudeWiring.makeSync(account: account, info: info, arguments: [], environment: [:], debugBuild: true))
        for c in [try gehaltenerClient(account), try gehaltenerClient(sync)] {
            XCTAssertEqual(c.baseURL, URL(string: "https://dienst.example.org")!)
        }
    }

    /// Verhalten: Im Unit-Test-Host (echte Argumente und Umgebung dieses Laufs) bleibt der Abgleich still.
    func testUnitTestHostBleibtStill() throws {
        let arguments = CommandLine.arguments, env = ProcessInfo.processInfo.environment
        XCTAssertFalse(arguments.contains("uitest-service"), "der Unit-Test-Host traegt das Startargument nie")
        XCTAssertFalse(ClaudeWiring.usesTestService(arguments: arguments, environment: env, debugBuild: true))
        let account = try konto(["enable-testing"], [:])
        XCTAssertNil(ClaudeWiring.makeSync(account: account, info: nil, arguments: arguments, environment: env, debugBuild: true))
    }

    // MARK: Fassungen

    /// Verhalten: Die Probe meldet die Fassungen aus `UITEST_SERVICE_FORMATS`, ohne Angabe „1,2,3,4"; jeder andere Zugang „1,2,3,4".
    func testFassungenAusDerUmgebungMitVorgabe() {
        XCTAssertEqual(client(beide, umgebung(probe)).formats, "1,2,3,4")
        XCTAssertEqual(client(beide, umgebung(probe, fassungen: "1")).formats, "1")
        XCTAssertEqual(client(beide, umgebung(probe, fassungen: "1,2")).formats, "1,2")
        XCTAssertEqual(client([], umgebung(nil, fassungen: "1")).formats, "1,2,3,4", "ohne Probe wirkt die Umgebung nicht")
        XCTAssertEqual(ServiceClient(baseURL: ClaudeWiring.fallbackURL).formats, "1,2,3,4")
    }

    /// Verhalten: Beim Abholen gehen genau die eingestellten Fassungen als Kopfzeile `X-Delivery-Formats` hinaus.
    func testKopfzeileTraegtDieFassungen() async throws {
        let base = URL(string: "https://example.test")!
        let wire = HeaderWire()
        _ = try await ServiceClient(baseURL: base, transport: wire).claimDelivery(token: "t", device: UUID())
        _ = try await ServiceClient(baseURL: base, transport: wire, formats: "1").claimDelivery(token: "t", device: UUID())
        let seen = await wire.requests.map { $0.value(forHTTPHeaderField: "X-Delivery-Formats") }
        XCTAssertEqual(seen, ["1,2,3,4", "1"])
    }

    // MARK: Schluesselbund

    /// Verhalten: Die Probe legt ihre Sitzung unter einem eigenen Eintrag ab; die echte Sitzung bleibt unberuehrt.
    func testProbeNutztEigenenSchluesselbundEintrag() throws {
        XCTAssertNotEqual(kennung(KeychainSessionStore.probeEntry), kennung(KeychainSessionStore.entry))
        XCTAssertNotEqual(KeychainSessionStore.probeEntry.service, "henemm.Meditationstimer-iOS.claude.device", "nicht der Geraete-Eintrag")
        XCTAssertEqual(try eintrag(try konto(beide, umgebung(probe))), kennung(KeychainSessionStore.probeEntry))
    }

    /// Verhalten: Speichern, Lesen und Loeschen gehen alle an den gewaehlten Eintrag; ohne Angabe an den echten.
    func testAlleZugriffeGehenAnDenGewaehltenEintrag() throws {
        let fakeProbe = FakeKeychain.inMemory(), fakeEcht = FakeKeychain.inMemory()
        let faelle: [(KeychainSessionStore, FakeKeychain, KeychainEntry)] = [
            (KeychainSessionStore(operations: fakeProbe, entry: KeychainSessionStore.probeEntry), fakeProbe, KeychainSessionStore.probeEntry),
            (KeychainSessionStore(operations: fakeEcht), fakeEcht, KeychainSessionStore.entry),
        ]
        for (store, fake, entry) in faelle {
            try store.save("tok-1")
            try store.save("tok-2")
            XCTAssertEqual(try store.load(), "tok-2")
            try store.clear()
            XCTAssertEqual(fake.ops, ["add", "add", "update", "copy", "delete"])
            for call in fake.calls {
                XCTAssertEqual(call.query[kSecAttrService as String] as? String, entry.service, call.op)
                XCTAssertEqual(call.query[kSecAttrAccount as String] as? String, entry.account, call.op)
            }
        }
    }

    // MARK: Zuruecksetzen vor einem UI-Test (#229 Runde 4, AC-2)

    /// Verhalten: `uitest-reset-store` leert die UserDefaults nur im Debug-Bau und nur zusammen mit `enable-testing`, mit und ohne
    /// Kettenprobe; in jeder anderen Kombination bleibt alles unveraendert. Der Schluesselbund-Eintrag wird nur in der Kettenprobe
    /// angefasst (geloescht), nie der echte.
    func testZuruecksetzenNurImTestmodusUndSchluesselbundNurInDerProbe() throws {
        let umgebungen: [(name: String, env: [String: String], gueltig: Bool)] = [
            ("Probe-Adresse", umgebung(probe), true), ("fremde Adresse", umgebung("https://habits.henemm.com"), false),
            ("ohne Adresse", [:], false),
        ]
        for debugBuild in [true, false] {
            for test in [true, false] {
                for reset in [true, false] {
                    for dienst in [true, false] {
                        for (name, env, gueltig) in umgebungen {
                            let arguments = ["app"] + (test ? ["enable-testing"] : []) + (reset ? ["uitest-reset-store"] : [])
                                + (dienst ? ["uitest-service"] : [])
                            let fall = "\(arguments), \(name), Debug-Bau \(debugBuild)"
                            let defaults = freshDefaults()
                            let domain = try XCTUnwrap(suiteNames.last)
                            defaults.set("Rest", forKey: "claudeChallenges")
                            defaults.set(7, forKey: "eigeneEinstellung")
                            let schluesselbund = FakeKeychain.inMemory()

                            ClaudeWiring.resetTestStateIfAsked(
                                arguments: arguments, environment: env, defaults: defaults, domain: domain,
                                probeStore: KeychainSessionStore(operations: schluesselbund, entry: KeychainSessionStore.probeEntry),
                                debugBuild: debugBuild)

                            let leer = debugBuild && test && reset
                            XCTAssertEqual(defaults.string(forKey: "claudeChallenges"), leer ? nil : "Rest", fall)
                            XCTAssertEqual(defaults.integer(forKey: "eigeneEinstellung"), leer ? 0 : 7, fall)
                            XCTAssertEqual(schluesselbund.ops, leer && dienst && gueltig ? ["delete"] : [], fall)
                        }
                    }
                }
            }
        }
    }

    /// Verhalten: Ohne Angabe gilt das Zuruecksetzen den UserDefaults der App und ihrer Kennung; geprueft wird nur, dass ein Aufruf
    /// ohne `uitest-reset-store` dort nichts anfasst (der Test-Host ist die App selbst).
    func testVorgabeFasstOhneZuruecksetzenNichtsAn() {
        let key = "ClaudeWiringTests.vorgabe"
        UserDefaults.standard.set("da", forKey: key)
        defer { UserDefaults.standard.removeObject(forKey: key) }
        ClaudeWiring.resetTestStateIfAsked(arguments: beide, environment: umgebung(probe))
        ClaudeWiring.resetTestStateIfAsked(arguments: ["uitest-reset-store", "uitest-service"], environment: umgebung(probe))
        XCTAssertEqual(UserDefaults.standard.string(forKey: key), "da")
    }

    // MARK: #338 Zustimmung

    /// Verhalten: Das Konto liest und schreibt die Zustimmung in den uebergebenen UserDefaults.
    func testKontoNutztDieUebergebenenDefaultsFuerDieZustimmung() throws {
        let defaults = freshDefaults()
        func mache() throws -> AccountState {
            try XCTUnwrap(ClaudeWiring.makeAccount(info: nil, arguments: ["enable-testing"], environment: [:], defaults: defaults, debugBuild: true))
        }
        XCTAssertFalse(try mache().hasConsent)
        try mache().giveConsent()
        XCTAssertEqual(defaults.integer(forKey: "claudeConsentVersion"), AccountState.consentVersion)
        XCTAssertTrue(try mache().hasConsent)
    }

    /// Verhalten: `uitest-claude-signed-in` startet angemeldet ohne Zustimmung, nur im Debug-Bau und nur mit `enable-testing`.
    func testStartargumentAngemeldetOhneZustimmung() throws {
        let account = try konto(["enable-testing", "uitest-claude-signed-in"], [:])
        XCTAssertEqual(account.status, .signedIn)
        XCTAssertFalse(account.hasConsent)
        XCTAssertTrue(account.needsConsent)
        XCTAssertTrue(try gehaltenerSpeicher(account) is InMemorySessionStore)
        pruefeStandInOhneNetz(try gehaltenerClient(account), "angemeldeter Start")
        XCTAssertEqual(try konto(["enable-testing"], [:]).status, .signedOut)
        XCTAssertTrue(try gehaltenerSpeicher(try konto(["uitest-claude-signed-in"], [:])) is KeychainSessionStore, "allein wirkungslos")
        let betrieb = ClaudeWiring.makeAccount(info: nil, arguments: ["enable-testing", "uitest-claude-signed-in"], environment: [:],
                                               defaults: freshDefaults(), debugBuild: false)
        XCTAssertEqual(betrieb?.status, .signedOut, "nie ausserhalb des Debug-Baus")
    }

    /// Verhalten (AC-4, AC-6): Beim Start fragt die App, wer angemeldet ist und nicht zugestimmt hat; unter Tests nur mit dem Startargument.
    func testFrageBeimStart() throws {
        let offen = try konto(["enable-testing", "uitest-claude-signed-in"], [:])
        let host = ["XCTestConfigurationFilePath": "/x"]
        func fragt(_ account: AccountState?, _ arguments: [String], _ env: [String: String] = [:]) -> Bool {
            ClaudeWiring.asksForConsentAtStart(account: account, arguments: arguments, environment: env)
        }
        XCTAssertTrue(fragt(offen, []))
        XCTAssertTrue(fragt(offen, ["enable-testing", "uitest-claude-signed-in"]))
        XCTAssertFalse(fragt(offen, ["enable-testing"]))
        XCTAssertFalse(fragt(offen, [], host))
        XCTAssertFalse(fragt(nil, []), "Verbindung abgeschaltet")
        XCTAssertFalse(fragt(try konto(["enable-testing"], [:]), []), "abgemeldet")
        offen.giveConsent()
        XCTAssertFalse(fragt(offen, []), "zugestimmt")
    }
}
