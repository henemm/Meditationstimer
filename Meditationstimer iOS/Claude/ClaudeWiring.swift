import Foundation

/// Schalter, Dienstadresse und Konto der Claude-Verbindung (#57). Der App-Struct baut damit sein einziges Konto.
enum ClaudeWiring {
    static let fallbackURL = URL(string: "https://habits.henemm.com")!

    #if DEBUG
    static let debugBuild = true
    #else
    static let debugBuild = false
    #endif

    /// An im Debug-Bau und unter `enable-testing`; sonst nur bei einem echten Bool `true` unter `HHClaudeEnabled`.
    static func isEnabled(info: [String: Any]?, arguments: [String], debugBuild: Bool = ClaudeWiring.debugBuild) -> Bool {
        if debugBuild || arguments.contains("enable-testing") { return true }
        guard let number = info?["HHClaudeEnabled"] as? NSNumber, CFGetTypeID(number) == CFBooleanGetTypeID() else {
            return false
        }
        return number.boolValue
    }

    /// `HHServiceURL`: https mit Host; http nur zu localhost/127.0.0.1 und nur bei `allowsLocalHTTP`. Sonst die Vorgabe.
    static func serviceURL(info: [String: Any]?, allowsLocalHTTP: Bool = ClaudeWiring.debugBuild) -> URL {
        guard let text = info?["HHServiceURL"] as? String,
              let url = URL(string: text),
              let scheme = url.scheme?.lowercased(),
              let host = url.host(), !host.isEmpty else {
            return fallbackURL
        }
        switch scheme {
        case "https": return url
        case "http" where allowsLocalHTTP && ["localhost", "127.0.0.1"].contains(host.lowercased()): return url
        default: return fallbackURL
        }
    }

    /// Das Konto der App: nil bei ausgeschaltetem Schalter; im Debug-Bau unter `enable-testing` das Stand-in ohne Netz.
    /// Endet eine Sitzung, wird `lastSnapshotAt` gelöscht (danach gilt wieder „erster Lauf“).
    @MainActor static func makeAccount(info: [String: Any]?, arguments: [String],
                                       environment: [String: String] = ProcessInfo.processInfo.environment,
                                       defaults: UserDefaults = .standard,
                                       debugBuild: Bool = ClaudeWiring.debugBuild) -> AccountState? {
        guard isEnabled(info: info, arguments: arguments, debugBuild: debugBuild) else { return nil }
        let client = makeClient(info: info, arguments: arguments, environment: environment, debugBuild: debugBuild)
        var store: any SessionStoring = KeychainSessionStore()
        #if DEBUG
        if usesTestService(arguments: arguments, environment: environment, debugBuild: debugBuild) {
            store = KeychainSessionStore(entry: KeychainSessionStore.probeEntry)
        } else if usesStandIn(arguments: arguments) {
            let signedIn = debugBuild && arguments.contains("uitest-claude-signed-in")   // #338
            store = InMemorySessionStore(token: signedIn ? "uitest-session" : nil)
        }
        #endif
        let account = AccountState(client: client, store: store, defaults: defaults)
        account.onSessionEnded = { defaults.removeObject(forKey: ClaudeSync.lastSnapshotKey) }
        return account
    }

    /// Der eine Weg zum Dienst für Konto und Abgleich, damit beide nie an verschiedene Adressen senden (#259).
    static func makeClient(info: [String: Any]?, arguments: [String],
                           environment: [String: String] = ProcessInfo.processInfo.environment,
                           debugBuild: Bool = ClaudeWiring.debugBuild) -> ServiceClient {
        let baseURL = serviceURL(info: info)
        #if DEBUG
        if let probe = testServiceURL(arguments: arguments, environment: environment, debugBuild: debugBuild) {
            return ServiceClient(baseURL: probe, formats: environment["UITEST_SERVICE_FORMATS"] ?? "1,2,3,4")
        }
        if usesStandIn(arguments: arguments) {
            return ServiceClient(baseURL: baseURL, transport: UITestTransport(arguments: arguments))
        }
        #endif
        return ServiceClient(baseURL: baseURL)
    }

    /// Der Abgleich der App: nil ohne Konto und unter Tests (`ClaudeSync.isSilent`), außer in der Kettenprobe.
    @MainActor static func makeSync(account: AccountState?, info: [String: Any]?, arguments: [String],
                                    environment: [String: String] = ProcessInfo.processInfo.environment,
                                    debugBuild: Bool = ClaudeWiring.debugBuild,
                                    trackerGateway: ClaudeTrackerGateway? = nil) -> ClaudeSync? {
        guard let account else { return nil }
        var silent = ClaudeSync.isSilent(arguments: arguments, environment: environment)
        #if DEBUG
        if usesTestService(arguments: arguments, environment: environment, debugBuild: debugBuild) { silent = false }
        #endif
        guard !silent else { return nil }
        let client = makeClient(info: info, arguments: arguments, environment: environment, debugBuild: debugBuild)
        return ClaudeSync(account: account, client: client, device: { try DeviceIdentity().current() },
                          trackerGateway: trackerGateway)
    }

    /// #338: Beim Start fragen? Nur wer angemeldet ist und nicht zugestimmt hat; unter Tests nur mit `uitest-claude-signed-in`.
    @MainActor static func asksForConsentAtStart(account: AccountState?, arguments: [String],
                                                 environment: [String: String] = ProcessInfo.processInfo.environment) -> Bool {
        guard let account, account.needsConsent else { return false }
        return arguments.contains("uitest-claude-signed-in") || !ClaudeSync.isSilent(arguments: arguments, environment: environment)
    }

    /// #338: Stimmt jemand zu, der schon angemeldet ist, folgt sofort ein Abgleich.
    @MainActor static func syncOnConsent(account: AccountState?, trigger: ClaudeSyncTrigger?) {
        account?.onConsentGiven = { [weak trigger] in trigger?.request(immediately: true) }
    }

    /// Stand-in statt Apples Knopf: nur im Debug-Bau unter `enable-testing`.
    static func usesStandIn(arguments: [String]) -> Bool {
        #if DEBUG
        return arguments.contains("enable-testing")
        #else
        return false
        #endif
    }
}

#if DEBUG
/// Weiche der Kettenprobe (#259): `uitest-service` mit `UITEST_SERVICE_URL`, nur zusammen mit `enable-testing`.
/// Echter Netzweg, Schlüsselbund und Abgleich gegen den Prüfdienst; ersetzt wird nur Apples Anmeldefenster.
extension ClaudeWiring {
    static func usesTestService(arguments: [String], environment: [String: String],
                                debugBuild: Bool = ClaudeWiring.debugBuild) -> Bool {
        testServiceURL(arguments: arguments, environment: environment, debugBuild: debugBuild) != nil
    }

    /// Nur http zum eigenen Rechner; jede andere oder fehlende Adresse ist nil (es bleibt beim Stand-in ohne Netz).
    private static func testServiceURL(arguments: [String], environment: [String: String], debugBuild: Bool) -> URL? {
        guard debugBuild, arguments.contains("enable-testing"), arguments.contains("uitest-service"),
              let url = environment["UITEST_SERVICE_URL"].flatMap({ URL(string: $0) }), url.scheme?.lowercased() == "http",
              let host = url.host()?.lowercased(), ["localhost", "127.0.0.1"].contains(host) else { return nil }
        return url
    }

    /// `uitest-reset-store` mit `enable-testing`: leert die UserDefaults der App (dort liegen Lieferungen), damit kein Rest in den
    /// nächsten UI-Test ragt (#229); in der Kettenprobe zusätzlich die Probe-Sitzung. Läuft vor dem Lesen von Konto und Einstellungen.
    static func resetTestStateIfAsked(
        arguments: [String], environment: [String: String],
        defaults: UserDefaults = .standard, domain: String? = Bundle.main.bundleIdentifier,
        probeStore: KeychainSessionStore = KeychainSessionStore(entry: KeychainSessionStore.probeEntry),
        debugBuild: Bool = ClaudeWiring.debugBuild
    ) {
        guard debugBuild, arguments.contains("enable-testing"), arguments.contains("uitest-reset-store") else { return }
        if let domain { defaults.removePersistentDomain(forName: domain) }
        guard usesTestService(arguments: arguments, environment: environment, debugBuild: debugBuild) else { return }
        do {
            try probeStore.clear()
        } catch {
            fatalError("Kettenprobe: Probe-Eintrag im Schlüsselbund nicht löschbar: \(error)")
        }
    }

    /// Was Apples Anmeldefenster liefern würde, von der Apple-Attrappe des Prüfdienstes, passend zur Nonce; nil außerhalb der Probe.
    static func testAppleAnswer(nonce: String, arguments: [String], environment: [String: String]) async throws -> (token: String, code: String)? {
        guard let base = testServiceURL(arguments: arguments, environment: environment, debugBuild: debugBuild) else { return nil }
        let query = [URLQueryItem(name: "konto", value: environment["UITEST_SERVICE_ACCOUNT"]), URLQueryItem(name: "nonce", value: nonce)]
        let (data, _) = try await URLSessionTransport().send(URLRequest(url: base.appending(path: "test/apple").appending(queryItems: query)))
        let answer = try JSONDecoder().decode([String: String].self, from: data)
        guard let token = answer["identityToken"], let code = answer["code"] else { throw ServiceError.invalidResponse }
        return (token, code)
    }
}

/// Dienst-Attrappe für UI-Tests: Anmelden zugelassen, mit `uitest-claude-not-allowed` 401,
/// mit `uitest-claude-retry-later` 503; Abmelden und Trennen 204. Sendet nichts.
struct UITestTransport: HTTPTransport {
    let arguments: [String]

    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let url = request.url ?? ClaudeWiring.fallbackURL
        let (status, body) = url.lastPathComponent == "apple" ? signInReply : (204, Data())
        return (body, HTTPURLResponse(url: url, statusCode: status, httpVersion: "HTTP/1.1", headerFields: nil)!)
    }

    private var signInReply: (Int, Data) {
        if arguments.contains("uitest-claude-not-allowed") { return (401, Data()) }
        if arguments.contains("uitest-claude-retry-later") { return (503, Data()) }
        return (200, Data(#"{"sessionToken":"uitest-session"}"#.utf8))
    }
}
#endif
