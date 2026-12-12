import Combine
import Foundation
import SwiftData
import UIKit

/// Der eine Auslöser des Abgleichs (#267): Start, Vordergrund, gespeicherte Gewohnheiten, Sitzungsende, nach Health geschriebene Einheiten und Änderungen am Claude-Speicher laufen hier zusammen.
/// Anstöße während Sammelpause oder Durchlauf ergeben zusammen genau einen weiteren Durchlauf; nie laufen zwei zugleich.
@MainActor final class ClaudeSyncTrigger {
    typealias BeginBackground = (_ expired: @escaping @MainActor () -> Void) -> (@MainActor () -> Void)

    private let context: ModelContext
    private let pause: Duration
    private let beginBackground: BeginBackground
    private let run: @MainActor () async -> Void
    private var observers: Set<AnyCancellable> = []
    private var pending = false
    private var skipPause = false
    private var loop: Task<Void, Never>?
    private var pauseTask: Task<Void, Never>?
    private var endBackground: (@MainActor () -> Void)?

    init(context: ModelContext, pause: Duration = .seconds(1), beginBackground: @escaping BeginBackground,
         run: @escaping @MainActor () async -> Void) {
        self.context = context
        self.pause = pause
        self.beginBackground = beginBackground
        self.run = run
        let container = context.container
        NotificationCenter.default.publisher(for: ModelContext.didSave)
            .filter { @Sendable note in (note.object as? ModelContext)?.container === container }
            .sink { @Sendable [weak self] _ in Self.onMain { self?.request() } }
            .store(in: &observers)
        for name in [SessionDiary.didChange, .healthSessionSaved, .claudeStoreDidChange] {   // D5: auch nach "Challenge beenden"
            NotificationCenter.default.publisher(for: name)
                .sink { @Sendable [weak self] _ in Self.onMain { self?.request() } }
                .store(in: &observers)
        }
    }

    /// Stößt einen Durchlauf an, mit Sammelpause oder sofort. Die Hintergrundzeit beginnt schon hier, nicht erst beim Verlassen.
    func request(immediately: Bool = false) {
        pending = true
        if immediately {
            skipPause = true
            pauseTask?.cancel()
        }
        if endBackground == nil { endBackground = beginBackground { [weak self] in self?.finishBackground() } }
        if loop == nil { loop = Task { await drain() } }
    }

    /// Beim Verlassen der App: Offenes sofort speichern und ohne Rest der Sammelpause senden.
    func enterBackground() {
        if context.hasChanges {
            try? context.save()
            request(immediately: true)
        } else if pending {
            request(immediately: true)
        }
    }

    private func drain() async {
        while pending {
            if !skipPause {
                let waiting = Task { [pause] in _ = try? await Task.sleep(for: pause) }
                pauseTask = waiting
                await waiting.value
                pauseTask = nil
            }
            pending = false
            skipPause = false
            await run()
        }
        loop = nil
        finishBackground()
    }

    private func finishBackground() {
        let end = endBackground
        endBackground = nil
        end?()
    }

    /// Meldungen des Hauptkontexts kommen auf dem Hauptthread; dann ohne Umweg, damit die Hintergrundzeit sofort beginnt.
    private nonisolated static func onMain(_ action: @escaping @MainActor () -> Void) {
        if Thread.isMainThread { MainActor.assumeIsolated(action) } else { Task { @MainActor in action() } }
    }

    /// Hintergrundzeit des Systems.
    static func systemBackground(_ expired: @escaping @MainActor () -> Void) -> (@MainActor () -> Void) {
        let id = UIApplication.shared.beginBackgroundTask(withName: "claude-sync") { expired() }
        return { if id != .invalid { UIApplication.shared.endBackgroundTask(id) } }
    }
}
