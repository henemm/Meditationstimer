import AuthenticationServices
import SwiftUI

extension EnvironmentValues {
    /// Das eine Konto der Claude-Verbindung; nil, solange der Schalter aus ist (Store-Version).
    @Entry var claudeAccount: AccountState? = nil
}

/// Seite „Claude-Verbindung“ (#57 Schnitt 5a): Anmelden mit Apple, letzter Abgleich, Abmelden, Verbindung trennen.
/// Zeigt nie Token, Nonce oder Körper.
struct ClaudeSettingsView: View {
    let account: AccountState
    @State private var lastSync: Date?
    @State private var confirmDisconnect = false
    @State private var asksForConsent = false
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Form {
            if Self.isSignedIn(account.status) { signedIn } else { signedOut }
        }
        .navigationTitle(NSLocalizedString("Claude", comment: "Claude settings title"))
        .onAppear {
            readLastSync()
            asksForConsent = account.needsConsent
        }
        .sheet(isPresented: $asksForConsent) { ClaudeConsentSheet(account: account) }
        .onChange(of: account.status) { readLastSync() }
        .confirmationDialog(NSLocalizedString("Disconnect?", comment: "Claude disconnect question"),
                            isPresented: $confirmDisconnect, titleVisibility: .visible) {
            Button(NSLocalizedString("Disconnect", comment: "Claude disconnect confirm"), role: .destructive) {
                Task { await account.deleteAccount() }
            }
            .accessibilityIdentifier("claudeSettings.disconnectConfirm")
            Button(NSLocalizedString("Cancel", comment: ""), role: .cancel) {}
                .accessibilityIdentifier("claudeSettings.disconnectCancel")
        } message: {
            Text(NSLocalizedString("Claude will no longer see anything from this app. What Claude has already delivered stays on this iPhone.",
                                   comment: "Claude disconnect explanation"))
        }
    }

    @ViewBuilder private var signedOut: some View {
        Section {
            Text(NSLocalizedString("Sign in with Apple and Claude can deliver exercises and programs to you. Without signing in, nothing leaves this iPhone.",
                                   comment: "Claude sign-in explanation"))
        }
        ClaudeSharingSection()
        Section {
            Toggle(NSLocalizedString("I agree to this sharing, including information about my health.", comment: "Claude consent toggle"),
                   isOn: Binding { account.hasConsent } set: { $0 ? account.giveConsent() : account.withdrawConsent() })
                .disabled(Self.isBusy(account.status))
                .accessibilityIdentifier("claudeSettings.consentToggle")
            signInButton
                .disabled(!account.hasConsent || Self.isBusy(account.status))
                .opacity(account.hasConsent ? 1 : 0.35)
            if account.status == .signingIn { progress(NSLocalizedString("Signing in …", comment: "Claude sign-in progress")) }
            hintRow
        } footer: {
            ClaudeSharingSection.withdrawal
        }
    }

    @ViewBuilder private var signedIn: some View {
        Section {
            row(NSLocalizedString("Signed in with Apple", comment: ""), NSLocalizedString("This iPhone", comment: ""))
                .accessibilityIdentifier("claudeSettings.status")
            row(NSLocalizedString("Last sync", comment: "Claude last sync"), Self.lastSyncText(lastSync))
                .accessibilityIdentifier("claudeSettings.lastSync")
        }
        Section {
            Button(NSLocalizedString("Sign out", comment: "Claude sign out")) { Task { await account.signOut() } }
                .accessibilityIdentifier("claudeSettings.signOut")
            Button(NSLocalizedString("Disconnect …", comment: "Claude disconnect"), role: .destructive) {
                confirmDisconnect = true
            }
            .accessibilityIdentifier("claudeSettings.disconnect")
            if account.status == .deleting { progress(NSLocalizedString("Disconnecting …", comment: "Claude disconnect progress")) }
            hintRow
        }
        .disabled(Self.isBusy(account.status))
    }

    @ViewBuilder private var signInButton: some View {
        if ClaudeWiring.usesStandIn(arguments: CommandLine.arguments) {
            Button { Task { await signInWithStandIn() } } label: { Text(verbatim: "Mit Apple anmelden (Test)") }
                .accessibilityIdentifier("claudeSettings.signInStandIn")
        } else {
            SignInWithAppleButton(.signIn, onRequest: prepare, onCompletion: finish)
                .signInWithAppleButtonStyle(colorScheme == .dark ? .white : .black)
                .id(colorScheme)   // der Knopf übernimmt einen neuen Stil nur beim Neubau
                .frame(height: 44)
                .accessibilityIdentifier("claudeSettings.appleButton")
        }
    }

    @ViewBuilder private var hintRow: some View {
        if let text = Self.hint(status: account.status, lastProblem: account.lastProblem) {
            Text(text)
                .foregroundStyle(.secondary)
                .accessibilityIdentifier("claudeSettings.hint")
        }
    }

    private func row(_ title: String, _ value: String) -> some View {
        LabeledContent(title, value: value).accessibilityElement(children: .combine)
    }

    private func progress(_ text: String) -> some View {
        HStack(spacing: 8) { ProgressView(); Text(text) }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("claudeSettings.progress")
    }

    private func signInWithStandIn() async {
        guard let nonce = try? account.beginSignIn() else { return }
        #if DEBUG
        do {
            if let apple = try await ClaudeWiring.testAppleAnswer(nonce: nonce, arguments: CommandLine.arguments,
                                                                  environment: ProcessInfo.processInfo.environment) {
                return await account.completeSignIn(identityToken: apple.token, code: apple.code)
            }
        } catch {
            return account.cancelSignIn()
        }
        #endif
        await account.completeSignIn(identityToken: "uitest-token", code: "uitest-code")
    }

    private func prepare(_ request: ASAuthorizationAppleIDRequest) {
        request.requestedScopes = []
        request.nonce = try? account.beginSignIn()
    }

    /// Erfolg: Token und Code als Text an den Dienst; jeder Fehler, auch der Abbruch, still zurück.
    private func finish(_ result: Result<ASAuthorization, any Error>) {
        guard case .success(let authorization) = result,
              let credential = authorization.credential as? ASAuthorizationAppleIDCredential,
              let token = credential.identityToken.flatMap({ String(data: $0, encoding: .utf8) }),
              let code = credential.authorizationCode.flatMap({ String(data: $0, encoding: .utf8) }) else {
            account.cancelSignIn()
            return
        }
        Task { await account.completeSignIn(identityToken: token, code: code) }
    }

    private func readLastSync() {
        lastSync = UserDefaults.standard.object(forKey: ClaudeSync.lastSnapshotKey) as? Date
    }

    /// Datenschutzerklärung in der Sprache, die die App wirklich zeigt: Deutsch, sonst Englisch.
    static func privacyURL(language: String? = Bundle.main.preferredLocalizations.first) -> URL {
        let german = language?.hasPrefix("de") == true
        return URL(string: german ? "https://www.henemm.com/privacy-policy/" : "https://www.henemm.com/privacy-policy-en/")!
    }

    static func isSignedIn(_ status: AccountState.Status) -> Bool { status == .signedIn || status == .deleting }

    static func isBusy(_ status: AccountState.Status) -> Bool { status == .signingIn || status == .deleting }

    static func lastSyncText(_ date: Date?) -> String {
        guard let date else { return NSLocalizedString("Not yet", comment: "Claude last sync never") }
        return date.formatted(date: .abbreviated, time: .shortened)
    }

    static func hint(status: AccountState.Status, lastProblem: AccountState.Problem?) -> String? {
        if status == .notAllowed { return NSLocalizedString("This Apple account is not allowed.", comment: "Claude hint 401") }
        guard status == .retryLater || lastProblem == .retryLater else { return nil }
        return NSLocalizedString("Service currently unreachable, try again later.", comment: "Claude hint 503")
    }
}

/// Was an wen geht (#338), gemeinsam für die Seite vor der Anmeldung und das Blatt für schon Angemeldete.
private struct ClaudeSharingSection: View {
    var showsWithdrawal = false

    var body: some View {
        Section {
            recipient(NSLocalizedString("With our service", comment: "Claude consent: recipient"),
                      NSLocalizedString("Your exercises, programs, habits and reminders, the sentence for your meditation, your sessions, answers and notes from the last 90 days, and your streaks. The app sends them for as long as you are signed in.", comment: "Claude consent: shared data"))
            recipient(NSLocalizedString("With Claude, the AI service from Anthropic", comment: "Claude consent: recipient"),
                      NSLocalizedString("The same data, when you connect Claude and ask it for something.", comment: "Claude consent: shared data"))
            Text(NSLocalizedString("This data may reveal something about your health.", comment: "Claude consent: health data"))
            Link(NSLocalizedString("Privacy Policy", comment: "Link to the privacy policy"),
                 destination: ClaudeSettingsView.privacyURL())
                .accessibilityIdentifier("claudeSettings.privacyLink")
        } header: {
            Text(NSLocalizedString("What is shared", comment: "Claude consent: section header"))
        } footer: {
            if showsWithdrawal { Self.withdrawal }
        }
    }

    static var withdrawal: Text {
        Text(NSLocalizedString("You can withdraw at any time: “Disconnect” ends the sharing and deletes your data from our service.", comment: "Claude consent: how to withdraw"))
    }

    private func recipient(_ title: String, _ data: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).bold()
            Text(data)
        }
    }
}

/// Blatt „Claude braucht deine Zustimmung“ (#338) für alle, die schon angemeldet sind. Weggewischt gilt als nicht beantwortet.
struct ClaudeConsentSheet: View {
    let account: AccountState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Form {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Text(NSLocalizedString("Claude needs your consent", comment: "Claude consent sheet title"))
                        .font(.title2.bold())
                        .accessibilityAddTraits(.isHeader)
                    Text(NSLocalizedString("Until you agree, the app sends nothing and fetches nothing new from Claude.", comment: "Claude consent sheet text"))
                }
                .listRowBackground(Color.clear)
            }
            ClaudeSharingSection(showsWithdrawal: true)
            Section {
                VStack(spacing: 16) {
                    Button {
                        account.giveConsent()
                        dismiss()
                    } label: {
                        Text(NSLocalizedString("Agree", comment: "Claude consent sheet button")).bold().frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .accessibilityIdentifier("claudeConsent.agree")
                    Button(NSLocalizedString("Decline and sign out", comment: "Claude consent sheet button")) {
                        dismiss()
                        Task { await account.signOut() }
                    }
                    .buttonStyle(.borderless)
                    .accessibilityIdentifier("claudeConsent.decline")
                }
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            }
        }
        .presentationDragIndicator(.visible)
    }
}
