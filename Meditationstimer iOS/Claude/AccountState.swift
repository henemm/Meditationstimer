import Foundation
import Observation
import OSLog

enum AccountError: Error, Equatable {
    case notPossibleNow
    /// #338: the user has not agreed to the sharing of data.
    case consentMissing
}

/// Whether this device is signed in to the service for Claude, and the steps of signing in, out and deleting.
/// `signingIn` and `deleting` are also the lock against a second request: everything runs on the
/// main actor. Neither the state, an error nor a log line ever names a token or a nonce. The app holds one instance
/// (`ClaudeWiring.makeAccount`), shared by the settings page and the sync.
@MainActor @Observable final class AccountState {
    enum Status: Equatable, Sendable { case signedOut, signingIn, signedIn, deleting, notAllowed, retryLater }
    enum Problem: Equatable, Sendable { case retryLater }

    private(set) var status: Status
    private(set) var lastProblem: Problem?
    /// #338: whether the user agreed to the current version of what is shared. Without it nothing is sent or fetched.
    private(set) var hasConsent: Bool
    @ObservationIgnored private let client: ServiceClient
    @ObservationIgnored private let store: any SessionStoring
    /// Open between `beginSignIn` and the request of `completeSignIn`, which uses it up.
    @ObservationIgnored private var nonce: Nonce?
    /// Runs when the session ends here (sign-out, deletion, 401); the wiring clears `lastSnapshotAt` with it.
    @ObservationIgnored var onSessionEnded: (() -> Void)?
    /// Runs when someone already signed in agrees; the wiring starts a sync with it.
    @ObservationIgnored var onConsentGiven: (() -> Void)?
    @ObservationIgnored private let defaults: UserDefaults

    /// Raise this when the app shares other data than before; everyone is then asked again.
    static let consentVersion = 2   // #396: Satz der Meditation in der Abschrift
    private static let consentVersionKey = "claudeConsentVersion"
    private static let consentDateKey = "claudeConsentAt"

    private static let logger = Logger(subsystem: "com.henemm.Meditationstimer", category: "account")

    /// Reads the store once and sends nothing.
    init(client: ServiceClient, store: any SessionStoring, defaults: UserDefaults) {
        self.client = client
        self.store = store
        self.defaults = defaults
        hasConsent = defaults.object(forKey: Self.consentVersionKey) as? Int == Self.consentVersion
        status = Self.storedToken(in: store) == nil ? .signedOut : .signedIn
    }

    /// Signed in, but not (or no longer) agreed: the app has to ask.
    var needsConsent: Bool { status == .signedIn && !hasConsent }

    /// Stores version and time of the consent; a repeated call changes nothing.
    func giveConsent() {
        guard !hasConsent else { return }
        defaults.set(Self.consentVersion, forKey: Self.consentVersionKey)
        defaults.set(Date(), forKey: Self.consentDateKey)
        hasConsent = true
        if status == .signedIn { onConsentGiven?() }
    }

    func withdrawConsent() {
        defaults.removeObject(forKey: Self.consentVersionKey)
        defaults.removeObject(forKey: Self.consentDateKey)
        hasConsent = false
    }

    /// Starts a sign-in and returns the hashed nonce for Apple's request. Only with consent and from `signedOut`,
    /// `notAllowed`, `retryLater`.
    func beginSignIn() throws -> String {
        guard [.signedOut, .notAllowed, .retryLater].contains(status) else { throw AccountError.notPossibleNow }
        guard hasConsent else { throw AccountError.consentMissing }
        let fresh = try Nonce()
        nonce = fresh
        status = .signingIn
        lastProblem = nil
        return fresh.hashed
    }

    /// Hands Apple's answer to the service with the raw nonce; stores the session token before it counts as signed in.
    func completeSignIn(identityToken: String, code: String) async {
        guard status == .signingIn, let open = nonce else { return }
        nonce = nil
        let token: String
        do {
            token = try await client.signIn(identityToken: identityToken, nonce: open.raw, code: code)
        } catch {
            status = Self.signInStatus(after: error)
            return
        }
        do {
            try store.save(token)
            status = .signedIn
        } catch {
            Self.logger.error("sign-in not stored: \(String(describing: type(of: error)), privacy: .public)")
            status = .signedOut
        }
    }

    /// Drops an open nonce before its request started; without effect in every other state.
    func cancelSignIn() {
        guard status == .signingIn, nonce != nil else { return }
        nonce = nil
        status = .signedOut
    }

    /// Ends the session here first, then asks the service to end it as well; the service's answer changes nothing.
    func signOut() async {
        guard status != .signingIn, status != .deleting else { return }
        guard let token = Self.storedToken(in: store) else {
            status = .signedOut
            endSession()
            return
        }
        do {
            try store.clear()
        } catch {
            Self.logger.error("sign-out not cleared: \(String(describing: type(of: error)), privacy: .public)")
        }
        status = .signedOut
        lastProblem = nil
        endSession()
        do {
            try await client.logout(sessionToken: token)
        } catch {
            Self.logger.info("logout at service failed: \(Self.caseName(error), privacy: .public)")
        }
    }

    /// Deletes the account behind the stored session. Only from `signedIn`; a failure keeps the session visible.
    func deleteAccount() async {
        guard status == .signedIn else { return }
        guard let token = Self.storedToken(in: store) else {
            status = .signedOut
            withdrawConsent()
            return
        }
        status = .deleting
        lastProblem = nil
        do {
            try await client.deleteAccount(sessionToken: token)
            clearStore()
            status = .signedOut
            endSession()
        } catch ServiceError.unauthorized {
            status = dropSession(token, during: "delete")
        } catch is CancellationError {
            status = .signedIn
        } catch {
            Self.logger.error("delete failed: \(Self.caseName(error), privacy: .public)")
            status = .signedIn
            lastProblem = .retryLater
        }
    }

    /// Runs `action` with the stored token; nil without a session or without consent. On 401 drops exactly that token and rethrows.
    func withSession<T>(_ action: (String) async throws -> T) async throws -> T? {
        guard hasConsent, let token = Self.storedToken(in: store) else { return nil }
        do {
            return try await action(token)
        } catch ServiceError.unauthorized {
            status = dropSession(token, during: "sync")
            throw ServiceError.unauthorized
        }
    }

    /// The service no longer knows `token`: clear the store only if it still holds that one (a newer session stays).
    private func dropSession(_ token: String, during reason: StaticString) -> Status {
        Self.logger.info("\(reason.description, privacy: .public): session unknown at service")
        guard let stored = Self.storedToken(in: store) else {
            endSession()
            return .signedOut
        }
        guard stored == token else { return .signedIn }
        clearStore()
        endSession()
        return .signedOut
    }

    /// A session ended here: the next sign-in asks for consent again.
    private func endSession() {
        withdrawConsent()
        onSessionEnded?()
    }

    private func clearStore() {
        do {
            try store.clear()
        } catch {
            Self.logger.error("store not cleared: \(String(describing: type(of: error)), privacy: .public)")
        }
    }

    /// The stored token; a read failure counts as none and is logged.
    private static func storedToken(in store: any SessionStoring) -> String? {
        do {
            return try store.load()
        } catch {
            logger.error("store not readable: \(String(describing: type(of: error)), privacy: .public)")
            return nil
        }
    }

    private static func signInStatus(after error: any Error) -> Status {
        switch error {
        case ServiceError.unauthorized: return .notAllowed
        case ServiceError.unavailable: return .retryLater
        case is CancellationError: return .signedOut
        default:
            logger.error("sign-in failed: \(caseName(error), privacy: .public)")
            return .signedOut
        }
    }

    /// The name of the failure, never a value it might carry beyond a status code.
    private static func caseName(_ error: any Error) -> String {
        if let service = error as? ServiceError { return String(describing: service) }
        return String(describing: type(of: error))
    }
}
