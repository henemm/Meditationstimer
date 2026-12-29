//
//  ClaudeEinstellungenTests.swift
//  LeanHealthTimerTests
//
//  TDD RED #57 Schnitt 5a: Einstellungsseite "Claude-Verbindung" (AC-1 bis AC-8).
//  Spec: DOCS/specs/features/feature-57-s5-einstellungen.md (Regeln R1 bis R12)
//
//  Neue Schnittstelle laut Spec (der Developer implementiert sie danach):
//    ClaudeWiring.makeAccount(info:arguments:defaults:debugBuild:) -> AccountState?
//    ClaudeWiring.usesStandIn(arguments:) -> Bool
//    AccountState.onSessionEnded: (() -> Void)?
//
//  ANNAHME (Spec nennt die Form nicht genau): die reinen Funktionen sind statisch auf `ClaudeSettingsView`:
//    ClaudeSettingsView.lastSyncText(_ date: Date?) -> String
//    ClaudeSettingsView.hint(status: AccountState.Status, lastProblem: AccountState.Problem?) -> String?
//    ClaudeSettingsView.isBusy(_ status: AccountState.Status) -> Bool
//
//  Wege (Lehre #136: der echte Rueckruf der Verdrahtung wird geprueft, nie ein von Hand gesetzter Zustand):
//    - Stand-in-Konto aus `makeAccount` (Anmelden/Abmelden/Trennen 204): AC-1 bis AC-4 (Erfolg).
//    - Gezielte Dienstantworten (500, 401, Abbruch): ein direkt gebauter `AccountState` mit eigener Attrappe, dem der
//      Rueckruf des `makeAccount`-Kontos (`made.onSessionEnded`) zugewiesen wird, umhuellt von einem Zaehler, der den
//      echten Rueckruf weiterruft. Geprueft wird also weiter das echte Loeschen in der uebergebenen Suite.
//  Es geht nie Netzwerkverkehr hinaus.
//

import XCTest
import Foundation
import SwiftData
import SwiftUI
@testable import Lean_Health_Timer

// MARK: - Attrappe

private actor EWire: HTTPTransport {
    enum Reply: Equatable, Sendable { case status(Int), token(String), cancel }

    private(set) var requests: [URLRequest] = []
    private var replies: [Reply]
    private var hook: (@MainActor @Sendable () async -> Void)?

    init(_ replies: [Reply]) { self.replies = replies }

    func onFirst(_ hook: @escaping @MainActor @Sendable () async -> Void) { self.hook = hook }

    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        requests.append(request)
        if let hook { self.hook = nil; await hook() }
        guard !replies.isEmpty else { throw ServiceError.rejected(599) }
        let response: (Int) -> HTTPURLResponse = {
            HTTPURLResponse(url: request.url!, statusCode: $0, httpVersion: "HTTP/1.1", headerFields: nil)!
        }
        switch replies.removeFirst() {
        case .cancel: throw CancellationError()
        case .token(let token): return (Data("{\"sessionToken\":\"\(token)\"}".utf8), response(200))
        case .status(let status): return (Data(), response(status))
        }
    }
}

// MARK: - Tests

@MainActor
final class ClaudeEinstellungenTests: XCTestCase {

    private static let base = URL(string: "https://example.test")!
    private static let stateKey = "claudeState"
    private var suiteNames: [String] = []

    override func tearDown() {
        for name in suiteNames { UserDefaults().removePersistentDomain(forName: name) }
        suiteNames = []
        super.tearDown()
    }

    private func freshDefaults() -> UserDefaults {
        let name = "ClaudeEinstellungenTests.\(UUID().uuidString)"
        suiteNames.append(name)
        return UserDefaults(suiteName: name)!
    }

    private func seed(_ defaults: UserDefaults) -> Date {
        let date = Date(timeIntervalSince1970: 1_700_000_000)
        defaults.set(date, forKey: ClaudeSync.lastSnapshotKey)
        defaults.set(Data("{\"keep\":true}".utf8), forKey: Self.stateKey)
        return date
    }

    private func standIn(_ extra: [String] = [], defaults: UserDefaults) throws -> AccountState {
        try XCTUnwrap(ClaudeWiring.makeAccount(info: nil, arguments: ["enable-testing"] + extra,
                                               defaults: defaults, debugBuild: true))
    }

    private func signInStandIn(_ account: AccountState) async throws {
        account.giveConsent()   // #338: Schalter vor der Anmeldung
        _ = try account.beginSignIn()
        await account.completeSignIn(identityToken: "uitest-token", code: "uitest-code")
    }

    /// Direkt gebautes Konto mit Attrappe; Rueckruf = der echte der Verdrahtung, umhuellt von einem Zaehler.
    private func wired(_ replies: [EWire.Reply], token: String?, defaults: UserDefaults)
        throws -> (AccountState, InMemorySessionStore, EWire, Counter) {
        let made = try standIn(defaults: defaults)
        let real = try XCTUnwrap(made.onSessionEnded, "makeAccount setzt keinen Rueckruf")
        let wire = EWire(replies)
        let store = InMemorySessionStore(token: token)
        let account = AccountState(client: ServiceClient(baseURL: Self.base, transport: wire), store: store, defaults: defaults)
        account.giveConsent()
        let counter = Counter()
        account.onSessionEnded = { counter.count += 1; real() }
        return (account, store, wire, counter)
    }

    @MainActor final class Counter { var count = 0 }

    // AC-1
    func testMakeAccountNilBeiAusgeschaltetemSchalter() {
        let account = ClaudeWiring.makeAccount(info: nil, arguments: [], defaults: freshDefaults(), debugBuild: false)
        XCTAssertNil(account, "ohne Schalter kein Konto (Store-Version, keine Zeile)")
    }

    func testMakeAccountUnterEnableTestingHatKontoAberKeinenAbgleich() async throws {
        let account = try standIn(defaults: freshDefaults())
        XCTAssertEqual(account.status, .signedOut)
        XCTAssertTrue(ClaudeSync.isSilent(arguments: ["enable-testing"], environment: [:]), "Konto ja, Abgleich nein")
        XCTAssertTrue(ClaudeWiring.usesStandIn(arguments: ["enable-testing"]))
        XCTAssertFalse(ClaudeWiring.usesStandIn(arguments: []))
        try await signInStandIn(account)
        XCTAssertEqual(account.status, .signedIn, "Stand-in meldet an, ohne echtes Netz")
    }

    // AC-2
    func testStandInAusgaengeZugelassenNichtZugelassenSpaeter() async throws {
        let cases: [(String?, AccountState.Status)] = [
            (nil, .signedIn), ("uitest-claude-not-allowed", .notAllowed), ("uitest-claude-retry-later", .retryLater),
        ]
        for (argument, expected) in cases {
            let account = try standIn(argument.map { [$0] } ?? [], defaults: freshDefaults())
            try await signInStandIn(account)
            XCTAssertEqual(account.status, expected, "Argument \(argument ?? "keins")")
        }
        // Ein Token im Speicher ist an der Sitzung ablesbar: ein Abgleich mit Sitzung laeuft (nicht nil).
        let account = try standIn(defaults: freshDefaults())
        try await signInStandIn(account)
        let ran: Bool? = try await account.withSession { _ in true }
        XCTAssertEqual(ran, true, "zugelassen: Token gespeichert")
    }

    // AC-3
    func testAbmeldenLoeschtLastSnapshotAt() async throws {
        let defaults = freshDefaults()
        _ = seed(defaults)
        let account = try standIn(defaults: defaults)
        try await signInStandIn(account)
        XCTAssertNotNil(defaults.object(forKey: ClaudeSync.lastSnapshotKey))
        await account.signOut()
        XCTAssertEqual(account.status, .signedOut)
        XCTAssertNil(defaults.object(forKey: ClaudeSync.lastSnapshotKey), "Abmelden loescht lastSnapshotAt")
        XCTAssertEqual(defaults.data(forKey: Self.stateKey), Data("{\"keep\":true}".utf8), "claudeState bleibt")

        // genau einmal, auch ohne gespeichertes Token
        let (offline, _, _, counter) = try wired([.status(204)], token: nil, defaults: defaults)
        await offline.signOut()
        XCTAssertEqual(counter.count, 1, "Rueckruf genau einmal, auch ohne Token")
        let (online, _, _, onceCounter) = try wired([.status(204)], token: "T1", defaults: defaults)
        await online.signOut()
        XCTAssertEqual(onceCounter.count, 1)
    }

    // AC-4
    func testTrennenLoeschtLastSnapshotAt() async throws {
        let defaults = freshDefaults()
        _ = seed(defaults)
        let account = try standIn(defaults: defaults)
        try await signInStandIn(account)
        await account.deleteAccount()
        XCTAssertEqual(account.status, .signedOut)
        XCTAssertNil(defaults.object(forKey: ClaudeSync.lastSnapshotKey), "Trennen loescht lastSnapshotAt")
        XCTAssertNotNil(defaults.data(forKey: Self.stateKey), "claudeState bleibt")

        let (state, _, _, counter) = try wired([.status(204)], token: "T1", defaults: defaults)
        defaults.set(Date(), forKey: ClaudeSync.lastSnapshotKey)
        await state.deleteAccount()
        XCTAssertEqual(counter.count, 1)
        XCTAssertNil(defaults.object(forKey: ClaudeSync.lastSnapshotKey))
    }

    func testTrennenFehlerLoeschtNichts() async throws {
        for reply in [EWire.Reply.status(500), .cancel] {
            let defaults = freshDefaults()
            let date = seed(defaults)
            let (state, _, _, counter) = try wired([reply], token: "T1", defaults: defaults)
            await state.deleteAccount()
            XCTAssertEqual(state.status, .signedIn, "Antwort \(reply)")
            XCTAssertEqual(defaults.object(forKey: ClaudeSync.lastSnapshotKey) as? Date, date, "Antwort \(reply)")
            XCTAssertEqual(counter.count, 0, "Rueckruf ruht bei \(reply)")
        }
    }

    // AC-5
    func testUnauthorizedLoeschtLastSnapshotAt() async throws {
        // aus withSession (Abgleich)
        let defaults = freshDefaults()
        _ = seed(defaults)
        let (sync, _, _, syncCounter) = try wired([], token: "T1", defaults: defaults)
        do {
            let _: Int? = try await sync.withSession { _ in throw ServiceError.unauthorized }
            XCTFail("401 muss weitergereicht werden")
        } catch { XCTAssertEqual(error as? ServiceError, .unauthorized) }
        XCTAssertEqual(sync.status, .signedOut)
        XCTAssertNil(defaults.object(forKey: ClaudeSync.lastSnapshotKey))
        XCTAssertEqual(syncCounter.count, 1)

        // aus deleteAccount
        let other = freshDefaults()
        _ = seed(other)
        let (deleting, _, _, deleteCounter) = try wired([.status(401)], token: "T1", defaults: other)
        await deleting.deleteAccount()
        XCTAssertEqual(deleting.status, .signedOut)
        XCTAssertNil(other.object(forKey: ClaudeSync.lastSnapshotKey))
        XCTAssertEqual(deleteCounter.count, 1)
    }

    func testVeraltete401LoeschtKeinenSchluessel() async throws {
        let defaults = freshDefaults()
        let date = seed(defaults)
        let (state, store, wire, counter) = try wired([.status(401)], token: "T1", defaults: defaults)
        await wire.onFirst { do { try store.save("T2") } catch { XCTFail("save: \(error)") } }
        await state.deleteAccount()
        XCTAssertEqual(store.token, "T2")
        XCTAssertEqual(state.status, .signedIn)
        XCTAssertEqual(defaults.object(forKey: ClaudeSync.lastSnapshotKey) as? Date, date)
        XCTAssertEqual(counter.count, 0, "veraltete 401: Rueckruf ruht")
    }

    func testAnmeldefehlerLoeschtNichts() async throws {
        for status in [401, 503] {
            let defaults = freshDefaults()
            let date = seed(defaults)
            let (state, _, _, counter) = try wired([.status(status)], token: nil, defaults: defaults)
            _ = try state.beginSignIn()
            await state.completeSignIn(identityToken: "id", code: "c")
            XCTAssertEqual(defaults.object(forKey: ClaudeSync.lastSnapshotKey) as? Date, date, "Antwort \(status)")
            XCTAssertEqual(counter.count, 0, "Anmeldefehler \(status): Rueckruf ruht")
        }
    }

    // AC-6
    func testOhneRueckrufVerhaeltSichWieBisher() async throws {
        let wire = EWire([.status(204), .status(204), .status(401)])
        let store = InMemorySessionStore(token: "T1")
        let account = AccountState(client: ServiceClient(baseURL: Self.base, transport: wire), store: store, defaults: freshDefaults())
        XCTAssertNil(account.onSessionEnded, "Standard: kein Rueckruf")
        await account.signOut()
        XCTAssertEqual(account.status, .signedOut)
        XCTAssertNil(store.token)

        let second = InMemorySessionStore(token: "T2")
        let deleting = AccountState(client: ServiceClient(baseURL: Self.base, transport: wire), store: second, defaults: freshDefaults())
        await deleting.deleteAccount()
        XCTAssertEqual(deleting.status, .signedOut)
        XCTAssertNil(second.token)

        let third = InMemorySessionStore(token: "T3")
        let dropped = AccountState(client: ServiceClient(baseURL: Self.base, transport: wire), store: third, defaults: freshDefaults())
        dropped.giveConsent()
        do { let _: Int? = try await dropped.withSession { _ in throw ServiceError.unauthorized } } catch {}
        XCTAssertEqual(dropped.status, .signedOut)
        XCTAssertNil(third.token)
    }

    // AC-7
    func testLetzterAbgleichTextNochNichtUndDatum() {
        let none = ClaudeSettingsView.lastSyncText(nil)
        XCTAssertEqual(none, NSLocalizedString("Not yet", comment: ""))
        let date = Date(timeIntervalSince1970: 1_700_000_000)
        let text = ClaudeSettingsView.lastSyncText(date)
        XCTAssertFalse(text.isEmpty)
        XCTAssertNotEqual(text, none)
        let year = String(Calendar.current.component(.year, from: date))
        let day = String(Calendar.current.component(.day, from: date))
        XCTAssertTrue(text.contains(year) || text.contains(day), "Text \(text) nennt weder Jahr noch Tag")
    }

    // AC-8
    func testHinweisUndBeschaeftigtJeStatus() {
        let notAllowed = ClaudeSettingsView.hint(status: .notAllowed, lastProblem: nil)
        XCTAssertTrue(notAllowed?.contains("nicht zugelassen") == true || notAllowed?.contains("not allowed") == true,
                      "notAllowed: \(notAllowed ?? "nil")")
        for (status, problem) in [(AccountState.Status.retryLater, nil), (.signedIn, .retryLater)] as [(AccountState.Status, AccountState.Problem?)] {
            let text = ClaudeSettingsView.hint(status: status, lastProblem: problem)
            XCTAssertTrue(text?.contains("später erneut") == true || text?.contains("try again later") == true,
                          "\(status) \(String(describing: problem)): \(text ?? "nil")")
        }
        XCTAssertNil(ClaudeSettingsView.hint(status: .signedOut, lastProblem: nil))
        XCTAssertNil(ClaudeSettingsView.hint(status: .signedIn, lastProblem: nil))

        let all: [AccountState.Status] = [.signedOut, .signingIn, .signedIn, .deleting, .notAllowed, .retryLater]
        for status in all {
            let expected = status == .signingIn || status == .deleting
            XCTAssertEqual(ClaudeSettingsView.isBusy(status), expected, "isBusy(\(status))")
        }
    }

    // MARK: - #338 Zustimmung

    /// AC-4: „Zustimmen" stoesst ueber die echte Verdrahtung genau einen Abgleich an, auch bei doppeltem Tipp; vorher geht nichts hinaus.
    func testZustimmenStoesstGenauEinenAbgleichAn() async throws {
        let defaults = freshDefaults()
        let wire = EWire(Array(repeating: .status(204), count: 6))
        let client = ServiceClient(baseURL: Self.base, transport: wire)
        let account = AccountState(client: client, store: InMemorySessionStore(token: "T1"), defaults: defaults)
        let sync = ClaudeSync(account: account, client: client, defaults: defaults, device: { UUID() })
        var runs = 0
        let trigger = ClaudeSyncTrigger(context: ModelContext(try CardTestSupport.makeContainer()), pause: .seconds(30),
                                        beginBackground: { _ in {} }) { runs += 1; _ = await sync.run() }
        ClaudeWiring.syncOnConsent(account: account, trigger: trigger)
        trigger.request(immediately: true)   // Start der App
        try await warte { runs == 1 }
        let before = await wire.requests.count
        XCTAssertEqual(before, 0, "ohne Zustimmung keine Anfrage")

        account.giveConsent()
        account.giveConsent()
        try await warte { defaults.object(forKey: ClaudeSync.lastSnapshotKey) != nil }
        try await Task.sleep(for: .milliseconds(200))   // Platz fuer einen faelschlichen weiteren Durchlauf
        XCTAssertEqual(runs, 2, "genau ein Abgleich, sofort (Sammelpause 30 s)")
        let paths = await wire.requests.compactMap { $0.url?.lastPathComponent }
        XCTAssertEqual(paths, ["claim", "transcript"])
    }

    private func warte(_ condition: () -> Bool, file: StaticString = #filePath, line: UInt = #line) async throws {
        let end = ContinuousClock.now + .seconds(5)
        while !condition(), ContinuousClock.now < end { try await Task.sleep(for: .milliseconds(10)) }
        XCTAssertTrue(condition(), "nicht rechtzeitig", file: file, line: line)
    }

    /// Der Schalter vor der Anmeldung stoesst nichts an; die Anmeldung verhaelt sich wie bisher.
    func testSchalterVorDerAnmeldungStoesstNichtsAn() async throws {
        let account = try standIn(defaults: freshDefaults())
        var calls = 0
        account.onConsentGiven = { calls += 1 }
        try await signInStandIn(account)
        XCTAssertEqual(account.status, .signedIn)
        XCTAssertEqual(calls, 0)
    }

    /// AC-5: „Nicht zustimmen und abmelden": abgemeldet, nur die Abmeldung geht hinaus, keine Abschrift.
    func testNichtZustimmenMeldetAbOhneAbschrift() async throws {
        let wire = EWire([.status(204)])
        let defaults = freshDefaults()
        let client = ServiceClient(baseURL: Self.base, transport: wire)
        let account = AccountState(client: client, store: InMemorySessionStore(token: "T1"), defaults: defaults)
        XCTAssertTrue(account.needsConsent)
        await account.signOut()
        let ending = await ClaudeSync(account: account, client: client, defaults: defaults, device: { UUID() }).run()
        XCTAssertEqual(ending, .notSignedIn)
        XCTAssertFalse(account.needsConsent)
        let paths = await wire.requests.compactMap { $0.url?.path }
        XCTAssertEqual(paths, ["/auth/logout"])
    }

    /// AC-8: Deutsche App: deutsche Adresse, sonst die englische; ohne Angabe gilt die Sprache, die die App wirklich nutzt.
    func testDatenschutzAdresseFolgtDerAppSprache() {
        let de = "https://www.henemm.com/privacy-policy/", en = "https://www.henemm.com/privacy-policy-en/"
        for (language, expected) in [("de", de), ("de-DE", de), ("de-AT", de), ("en", en), ("en-DE", en), ("fr", en), (nil, en)] as [(String?, String)] {
            XCTAssertEqual(ClaudeSettingsView.privacyURL(language: language).absoluteString, expected, language ?? "nil")
        }
        let german = NSLocalizedString("Privacy Policy", comment: "") == "Datenschutzerklärung"
        XCTAssertEqual(ClaudeSettingsView.privacyURL().absoluteString, german ? de : en)
    }

    /// AC-1, AC-4: Der freigegebene Wortlaut (`wortlaut.md`) steht Zeichen fuer Zeichen im Textkatalog der App, beide Sprachen.
    func testWortlautDerZustimmung() throws {
        let texts = [
            ("Melde dich mit Apple an, dann kann Claude dir Übungen und Programme liefern. Ohne Anmeldung verlässt nichts dieses iPhone.",
             "Sign in with Apple and Claude can deliver exercises and programs to you. Without signing in, nothing leaves this iPhone."),
            ("Das wird weitergegeben", "What is shared"),
            ("An unseren Dienst", "With our service"),
            ("Deine Übungen, Programme, Gewohnheiten und Erinnerungen, den Satz für deine Meditation, deine Einheiten, Antworten und Notizen der letzten 90 Tage und deine Serien. Die App sendet sie, solange du angemeldet bist.",
             "Your exercises, programs, habits and reminders, the sentence for your meditation, your sessions, answers and notes from the last 90 days, and your streaks. The app sends them for as long as you are signed in."),
            ("An Claude, den KI-Dienst von Anthropic", "With Claude, the AI service from Anthropic"),
            ("Dieselben Daten, wenn du Claude verbindest und um etwas bittest.", "The same data, when you connect Claude and ask it for something."),
            ("Diese Daten können etwas über deine Gesundheit aussagen.", "This data may reveal something about your health."),
            ("Datenschutzerklärung", "Privacy Policy"),
            ("Ich stimme der Weitergabe zu, auch der Angaben zu meiner Gesundheit.", "I agree to this sharing, including information about my health."),
            ("Du kannst jederzeit widerrufen: „Verbindung trennen“ beendet die Weitergabe und löscht deine Daten bei unserem Dienst.",
             "You can withdraw at any time: “Disconnect” ends the sharing and deletes your data from our service."),
            ("Claude braucht deine Zustimmung", "Claude needs your consent"),
            ("Bis du zustimmst, sendet die App nichts und holt nichts Neues von Claude ab.", "Until you agree, the app sends nothing and fetches nothing new from Claude."),
            ("Zustimmen", "Agree"),
            ("Nicht zustimmen und abmelden", "Decline and sign out"),
        ]
        for (index, language) in ["de", "en"].enumerated() {
            let bundle = try XCTUnwrap(Bundle.main.path(forResource: language, ofType: "lproj").flatMap(Bundle.init(path:)), language)
            for text in texts {
                XCTAssertEqual(bundle.localizedString(forKey: text.1, value: "FEHLT", table: nil), index == 0 ? text.0 : text.1, language)
            }
        }
    }

    /// AC-8: Die letzte Gruppe der Einstellungen hat mit und ohne Claude-Verbindung zwei Zeilen, „System-Einstellungen oeffnen" und
    /// „Datenschutzerklaerung" (Reihenfolge und Kennung: `ClaudeEinstellungenUITests`); nur die Claude-Gruppe davor faellt weg.
    func testLinkDatenschutzAuchOhneClaudeVerbindung() async throws {
        let mit = try await zeilenJeGruppe(standIn(defaults: freshDefaults()))
        let ohne = try await zeilenJeGruppe(nil)
        XCTAssertEqual(mit.last, 2, "\(mit)")
        XCTAssertEqual(ohne.last, 2, "\(ohne)")
        XCTAssertEqual(mit.count, ohne.count + 1, "ohne Verbindung fehlt genau die Claude-Gruppe")
    }

    private func zeilenJeGruppe(_ account: AccountState?) async throws -> [Int] {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: SettingsSheet().environment(\.claudeAccount, account))
        window.isHidden = false
        defer { window.isHidden = true }
        func liste(_ view: UIView) -> UICollectionView? {
            (view as? UICollectionView) ?? view.subviews.lazy.compactMap { liste($0) }.first
        }
        try await warte { (liste(window)?.numberOfSections ?? 0) > 0 }
        let form = try XCTUnwrap(liste(window))
        return (0..<form.numberOfSections).map { form.numberOfItems(inSection: $0) }
    }
}
