//
//  AtemView.swift
//  Meditationstimer
//
//  Restored Atem tab with presets list, Play/Edit actions and centered run overlay.
//  Includes a reusable SettingsSheet (temporarily kept in this file).
//
// MARK: - AI ORIENTATION (Read me first)
// Purpose:
//   AtemView manages the "Atem" tab. It displays a list of breathing presets, lets users create,
//   edit, delete presets, and run a breathing session with gong cues.
//
// Files & Responsibilities (where to look next):
//   • AtemView.swift        – This file: list, editor, run card, local gong logic.
//   • ContentView.swift     – Tab container, cross-cutting session handling (Offen tab logic).
//   • SettingsSheet.swift   – Shared settings (sound/haptics toggles).
//   • GongPlayer (local)    – Defined here, separate from OffenView GongPlayer.
//
// Control Flow (high level):
//   • User taps Play on a preset → runningPreset is set → SessionCard appears.
//   • SessionCard uses SessionEngine → advances through phases with Timer + gong sounds.
//   • User taps Beenden or session ends → SessionEngine resets → overlay closes.
//
// AI Editing Guidelines:
//   • Keep AtemView focused: preset model, list, editor, session card.
//   • Do not mix cross-tab logic here (belongs in ContentView).
//   • Keep GongPlayer nested here to avoid conflicts with Offen tab GongPlayer.
//   • Maintain clear MARKs for sections: Model, Engine, Gong, State, Views.

import SwiftUI
import AVFoundation
#if canImport(UIKit)
import UIKit
#endif
// Dynamic Island / Live Activity removed

#if os(iOS)

// MARK: - Abspielreihenfolge (#162)

/// Position im Ablauf (alle 0-basiert): Abschnitt, Runde, Schritt.
struct FlowCursor: Equatable {
    var section: Int
    var round: Int
    var step: Int

    /// Naechster Schritt, sonst naechste Runde (`rounds` mindestens 1), sonst naechster Abschnitt, sonst nil (fertig).
    func next(in spec: FlowSpec) -> FlowCursor? {
        let current = spec.sections[section]
        if step + 1 < current.steps.count { return FlowCursor(section: section, round: round, step: step + 1) }
        if round + 1 < max(1, current.rounds) { return FlowCursor(section: section, round: round + 1, step: 0) }
        if section + 1 < spec.sections.count { return FlowCursor(section: section + 1, round: 0, step: 0) }
        return nil
    }

    func step(in spec: FlowSpec) -> FlowStep { spec.sections[section].steps[step] }
}

// MARK: - Darstellung (#164)

/// Darstellung einer Atemuebung; nil am Preset = Ringe.
enum BreathDisplay: String, Codable { case rings, circle }

// MARK: - Atem Tab

enum AtemView {
    // MARK: - Preset Model
    struct Preset: Identifiable, Hashable, Codable {
        var id: UUID
        var name: String
        var emoji: String
        var inhale: Int
        var holdIn: Int
        var exhale: Int
        var holdOut: Int
        var repetitions: Int
        var description: String?
        var claude: ClaudeOrigin?
        var modifiedAt: Date?
        /// #162: ab zwei Abschnitten gesetzt; die flachen Felder spiegeln dann den ersten Abschnitt.
        var sections: [BreathSection]?
        /// #164: Darstellung; nil = Ringe, wird dann nicht kodiert.
        var display: BreathDisplay?
        /// #211: Schlussgong; nil = ja (wird dann nicht kodiert), false = endet still.
        var endGong: Bool?

        init(id: UUID = UUID(), name: String, emoji: String, inhale: Int, holdIn: Int, exhale: Int, holdOut: Int, repetitions: Int, description: String? = nil,
             claude: ClaudeOrigin? = nil, modifiedAt: Date? = nil, sections: [BreathSection]? = nil,
             display: BreathDisplay? = nil) {
            self.id = id
            self.name = name
            self.emoji = emoji
            self.inhale = inhale
            self.holdIn = holdIn
            self.exhale = exhale
            self.holdOut = holdOut
            self.repetitions = repetitions
            self.description = description
            self.claude = claude
            self.modifiedAt = modifiedAt
            self.sections = sections
            self.display = display
        }

        var rhythmString: String { "\(inhale)-\(holdIn)-\(exhale)-\(holdOut)" }
        /// Abschnitte zum Abspielen: `sections` (nicht leer), sonst einer aus den flachen Feldern.
        var resolved: [BreathSection] {
            if let sections, !sections.isEmpty { return sections }
            return [BreathSection(inhale: inhale, holdIn: holdIn, exhale: exhale, holdOut: holdOut, rounds: repetitions)]
        }
        var totalSeconds: Int { resolved.reduce(0) { $0 + $1.totalSeconds } }

        /// Editor-Ergebnis sichern: ein Abschnitt flach, ab zwei `sections` und flache Felder = erster Abschnitt.
        func withSections(_ list: [BreathSection]) -> Preset {
            guard let first = list.first else { return self }
            var p = self
            p.inhale = first.inhale
            p.holdIn = first.holdIn
            p.exhale = first.exhale
            p.holdOut = first.holdOut
            p.repetitions = first.rounds
            p.sections = (list.count >= 2 || first.untilTap == true || first.silenceSeconds != nil || first.title != nil
                          || first.text != nil || first.bellSoft == true) ? list : nil  // #212: Satz/leise Glocke als Folge
            return p
        }

        /// #211: Vorlage mit mindestens einem Stille-Abschnitt (Meditation; nur Loeschen, kein Bearbeiten).
        var hasSilence: Bool { resolved.contains { $0.silenceSeconds != nil } }

        var totalDurationString: String {
            let s = totalSeconds
            let m = s / 60, r = s % 60
            return m > 0 ? String(format: "%d:%02d min", m, r) : "\(s) sec"
        }

        /// #163: Dauer wie "Gesamtdauer" im Editor; mit Halte-Abschnitt "≈ m:ss min + Halten".
        var durationLabel: String {
            guard resolved.contains(where: { $0.untilTap == true }) else { return "≈ \(totalDurationString)" }
            let s = totalSeconds
            return String(format: NSLocalizedString("≈ %@ min + hold", comment: "Atem editor: total duration plus hold until tap"),
                          String(format: "%d:%02d", s/60, s%60))
        }

        /// #163: Muster und Runden des ersten normalen Abschnitts (nur Halten: "Halten bis Tippen", 1).
        var summaryRhythm: (pattern: String, rounds: Int) {
            guard resolved.contains(where: { $0.untilTap == true }) else { return (rhythmString, repetitions) }
            guard let n = resolved.first(where: { $0.untilTap != true }) else {
                return (NSLocalizedString("Hold until tap", comment: "Atem: section held until tap"), 1)
            }
            return ("\(n.inhale)-\(n.holdIn)-\(n.exhale)-\(n.holdOut)", n.rounds)
        }

        /// #163: Zeile der Vorgaben-Karte; ohne Halten unveraendert wie bisher.
        /// #211: mit Stille "n Abschnitte · m:ss min", bei einem Abschnitt nur "m:ss min".
        var cardSummary: String {
            guard hasSilence else { return "\(summaryRhythm.pattern) · \(summaryRhythm.rounds)x · \(durationLabel)" }
            let s = totalSeconds, time = String(format: "%d:%02d", s / 60, s % 60)
            guard resolved.count > 1 else { return "\(time) min" }
            return String(format: NSLocalizedString("%lld sections · %@ min", comment: "Atem row: sections and duration"),
                          resolved.count, time)
        }
    }

    // MARK: - Breath Section (#162)
    struct BreathSection: Codable, Hashable {
        var inhale: Int
        var holdIn: Int
        var exhale: Int
        var holdOut: Int
        var rounds: Int
        /// #163: "Halten bis Tippen" (Zeiten 0, 1 Runde); nil = normaler Abschnitt.
        var untilTap: Bool? = nil
        /// #211: Stille-Abschnitt (Dauer in s, Zeiten 0, 1 Runde); nil = Atem. Glocke am Anfang, Intervallglocke, Titel.
        var silenceSeconds: Int? = nil
        var bellAtStart: Bool? = nil
        var bellEveryMinutes: Int? = nil
        var title: String? = nil
        /// #212: Satz des Abschnitts (unter dem Ring) und leise Glocke; nil = kein Satz bzw. normale Glocke.
        var text: String? = nil
        var bellSoft: Bool? = nil

        /// "inhale-holdIn-exhale-holdOut", ein abschliessendes Halten von 0 entfaellt.
        var patternString: String {
            if untilTap == true { return NSLocalizedString("Hold until tap", comment: "Atem: section held until tap") }
            return holdOut == 0 ? "\(inhale)-\(holdIn)-\(exhale)" : "\(inhale)-\(holdIn)-\(exhale)-\(holdOut)"
        }
        var totalSeconds: Int {
            if let silenceSeconds { return silenceSeconds }
            return untilTap == true ? 0 : (inhale + holdIn + exhale + holdOut) * max(1, rounds)
        }
    }

    /// #235: Schlussgong nur bei natuerlichem Ende; `endGong` false = endet still, fehlt = Gong.
    static func endGongPlays(manual: Bool, endGong: Bool?) -> Bool {
        !manual && endGong != false
    }

    /// #235: Klang einer Glocke fuers Klangprotokoll: `glocke:soft` (leise) oder `glocke:normal`.
    /// #308: Die allererste Glocke der Sitzung ist der grosse Gong (`gong-ende:soft`/`gong-ende:normal`).
    static func bellSound(soft: Bool?, first: Bool = false) -> String {
        (first ? "gong-ende" : IntervalBells.sound) + (soft == true ? ":soft" : ":normal")
    }

    /// #202: Abschnittszeile "Abschnitt x von y · Name" (Abspieler und Sperrbildschirm). Name: Halten, Titel, Stille, Muster (#211).
    static func sectionLabel(preset: Preset, cursor: FlowCursor, bundle: Bundle = .main) -> String {
        let sections = preset.resolved, s = sections[cursor.section]
        let name: String
        if s.untilTap == true {
            name = NSLocalizedString("Hold your breath", bundle: bundle, comment: "Atem session: holding until tap")
        } else if let title = s.title {
            name = title
        } else {
            name = s.silenceSeconds != nil ? NSLocalizedString("Silence", bundle: bundle, comment: "Atem session: silence section") : s.patternString
        }
        return String(format: NSLocalizedString("Section %d of %d · %@", bundle: bundle, comment: "Atem session: current section and pattern"),
                      cursor.section + 1, sections.count, name)
    }

    /// Ganze Sekunden seit Beginn des Haltens, mindestens 0 (#163).
    static func holdElapsedSeconds(phaseStart: Date, now: Date) -> Int {
        max(0, Int(now.timeIntervalSince(phaseStart)))
    }

    /// Fehltipp-Sperre: ein Tipp in der ersten Sekunde des Haltens zaehlt nicht (#163).
    static func holdTapAccepted(phaseStart: Date, now: Date) -> Bool {
        now.timeIntervalSince(phaseStart) >= 1.0
    }

    /// Ein Tipp-Schritt endet nie von selbst, sonst nach `step.seconds`.
    static func stepIsFinished(_ step: FlowStep, phaseStart: Date, now: Date) -> Bool {
        step.untilTap != true && now.timeIntervalSince(phaseStart) >= Double(step.seconds)
    }

    // MARK: - Atmender Kreis (#164)

    static let circleMinScale = 0.35
    static let circleMaxScale = 1.0

    /// Kreisgroesse relativ zur Innenflaeche des Sitzungsrings; stetig an allen Phasengrenzen.
    static func circleScale(cue: StepCue, fraction: Double, untilTap: Bool) -> Double {
        if untilTap { return circleMinScale }
        let f = max(0, min(1, fraction)), span = circleMaxScale - circleMinScale
        switch cue {
        case .inhale: return circleMinScale + span * f
        case .holdIn: return circleMaxScale
        case .exhale: return circleMaxScale - span * f
        default: return circleMinScale
        }
    }

    /// Deckkraft bei "Bewegung reduzieren": dieselbe Kurve wie der Massstab.
    static func circleOpacity(cue: StepCue, fraction: Double, untilTap: Bool) -> Double {
        circleScale(cue: cue, fraction: fraction, untilTap: untilTap)
    }

    /// Lokalisierungsschluessel des Phasenworts in der Kreismitte.
    static func circleWord(for cue: StepCue) -> String {
        switch cue {
        case .holdIn, .holdOut: return "Hold"
        case .exhale: return "Exhale"
        default: return "Inhale"
        }
    }

    // MARK: - Session Phase
    enum Phase: String {
        case inhale = "Inhale", holdIn = "Hold (in)", exhale = "Exhale", holdOut = "Hold (out)"

        init(_ cue: StepCue) {
            switch cue {
            case .holdIn: self = .holdIn
            case .exhale: self = .exhale
            case .holdOut: self = .holdOut
            default: self = .inhale
            }
        }
    }

    // MARK: - Sound Theme
    enum AtemSoundTheme: String, Codable, CaseIterable {
        case distinctive = "distinctive"
        case marimba = "marimba"
        case harp = "harp"
        case guitar = "guitar"
        case epiano = "epiano"

        var displayName: String {
            switch self {
            case .distinctive: return NSLocalizedString("Distinctive", comment: "Atem sound theme: clear, distinctive signals")
            case .marimba: return NSLocalizedString("Marimba", comment: "Atem sound theme: warm, wooden sounds")
            case .harp: return NSLocalizedString("Harp", comment: "Atem sound theme: gentle, flowing tones")
            case .guitar: return NSLocalizedString("Guitar", comment: "Atem sound theme: acoustic plucked tones")
            case .epiano: return NSLocalizedString("E-Piano", comment: "Atem sound theme: soft piano tones")
            }
        }

        var emoji: String {
            switch self {
            case .distinctive: return "🔔"
            case .marimba: return "🎵"
            case .harp: return "🪕"
            case .guitar: return "🎸"
            case .epiano: return "🎹"
            }
        }

        var description: String {
            switch self {
            case .distinctive: return NSLocalizedString("Clear, distinctive signals", comment: "Atem sound theme description: distinctive")
            case .marimba: return NSLocalizedString("Warm, wooden sounds", comment: "Atem sound theme description: marimba")
            case .harp: return NSLocalizedString("Gentle, flowing tones", comment: "Atem sound theme description: harp")
            case .guitar: return NSLocalizedString("Acoustic plucked tones", comment: "Atem sound theme description: guitar")
            case .epiano: return NSLocalizedString("Soft, electronic sounds", comment: "Atem sound theme description: e-piano")
            }
        }
    }

    // MARK: - Local GongPlayer (only for AtemView)
    final class GongPlayer: NSObject, AVAudioPlayerDelegate {
        /// #127: `active` und `completions` nur auf `AudioSessionActivator.queue` anfassen.
        func stopAll() {
            AudioSessionActivator.queue.async { [self] in
                for p in active { p.stop() }
                active.removeAll()
                completions.removeAll()
            }
        }
        private var active: [AVAudioPlayer] = []
        private var completions: [AVAudioPlayer: () -> Void] = [:]

        /// Anzahl aktiver Player (für Tests); liest über die Warteschlange.
        var activePlayerCount: Int { AudioSessionActivator.queue.sync { active.count } }

        /// #212: Lautstaerke einer Glocke; leise = 0,35 x Testmodus-Faktor.
        /// #340: Die Glocke zwischendurch ist rund 25 dB leiser aufgenommen, leise deshalb 0,5.
        static func volume(named name: String = IntervalBells.sound, soft: Bool,
                           arguments: [String] = ProcessInfo.processInfo.arguments) -> Float {
            let softFactor: Float = name == IntervalBells.sound ? 0.5 : 0.35
            return AudioTestMode.volumeFactor(arguments: arguments) * (soft ? softFactor : 1)
        }

        /// #127: Anmeldung und Wiedergabe laufen auf der Warteschlange; kehrt sofort zurück.
        func play(named name: String, soft: Bool = false, completion: (() -> Void)? = nil) {
            AudioSessionActivator.activateThen { [self] in
                playOnQueue(named: name, soft: soft, completion: completion)
            }
        }

        /// Nur auf `AudioSessionActivator.queue` aufrufen.
        private func playOnQueue(named name: String, soft: Bool, completion: (() -> Void)?) {
            // try bundled caf/wav/mp3
            for ext in ["caf","wav","mp3"] {
                if let url = Bundle.main.url(forResource: name, withExtension: ext),
                   let p = try? AVAudioPlayer(contentsOf: url) {
                    p.delegate = self
                    p.volume = Self.volume(named: name, soft: soft)
                    AudioTestMode.logVolume("AtemGong", p.volume)
                    p.prepareToPlay()
                    p.play()
                    active.append(p)
                    if let completion = completion {
                        completions[p] = completion
                    }
                    return
                }
            }
            print("Audio file '\(name)' not found, no fallback sound played") // fallback
        }
        func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
            AudioSessionActivator.queue.async { [self] in
                if let i = active.firstIndex(where: { $0 === player }) { active.remove(at: i) }
                guard let completion = completions.removeValue(forKey: player) else { return }
                DispatchQueue.main.async(execute: completion)
            }
        }
    }

// iOS-only code continues below; closing #endif is at the end of file

    // MARK: - Row View (list item)
    struct Row: View {
        let preset: Preset
        let play: () -> Void
        let edit: () -> Void
        let showInfo: (() -> Void)?

        var body: some View {
            AtemGlassCard {
                VStack(alignment: .leading, spacing: 10) {
                    // TOP ~2/3: Emoji, Title, Play
                    HStack(alignment: .center, spacing: 14) {
                        Text(preset.emoji)
                            .font(.system(size: 42))
                            .accessibilityLabel(preset.emoji)  // #235: Kennung fuer Tests, Label = Symbol
                            .accessibilityIdentifier("atem.row.\(preset.name).symbol")
                        VStack(alignment: .leading, spacing: 4) {
                            Text(preset.name)
                                .font(.system(size: 22, weight: .bold))
                        }
                        Spacer()
                        Button(action: play) {
                            Image(systemName: "play.fill")
                                .font(.system(size: 16, weight: .bold))
                                .frame(width: 40, height: 40)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.blue)
                        .clipShape(Circle())
                        .accessibilityLabel("Start")
                        .accessibilityIdentifier("atem.row.\(preset.name).start")
                    }

                    // Spacer to bias layout so bottom feels like lower third
                    Spacer(minLength: 8)

                    // BOTTOM ~1/3: details left, info + edit right
                    HStack(alignment: .center) {
                        Text(preset.cardSummary)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .truncationMode(.tail)
                            .accessibilityIdentifier("atem.row.\(preset.name).summary")  // #253: Kartenzeile ohne Textsuche
                        Spacer()

                        // Info button (only if description exists)
                        if preset.description != nil || preset.claude != nil, let showInfo = showInfo {
                            Button(action: showInfo) {
                                Image(systemName: "info.circle")
                                    .font(.system(size: 18, weight: .regular))
                                    .frame(width: 32, height: 32)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Info")
                            .accessibilityIdentifier("atem.row.\(preset.name).info")
                        }

                        Button(action: edit) {
                            Image(systemName: "ellipsis")
                                .font(.system(size: 24, weight: .regular))
                                .frame(width: 44, height: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("More")  // #211: Menue „…“ (bei Stille nur Loeschen); Kennung bleibt fuer Tests
                        .accessibilityIdentifier("Bearbeiten")
                    }
                }
                .frame(minHeight: 140)
            }
        }
    }

    // MARK: - Add Preset Card
    struct AddPresetCard: View {
        let action: () -> Void

        var body: some View {
            AtemGlassCard {
                HStack {
                    Spacer()
                    Button(action: action) {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 22, weight: .regular))
                            .frame(width: 40, height: 40)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.blue)
                    .clipShape(Circle())
                    .accessibilityLabel("Add new preset")
                    .accessibilityIdentifier("atem.list.add")  // #229 Runde 6 (AC-43)
                    Spacer()
                }
                .frame(minHeight: 70)
            }
        }
    }

    // MARK: - Preset Info Sheet
    struct PresetInfoSheet: View {
        let preset: Preset
        @Environment(\.dismiss) private var dismiss

        private var recommendedUsage: String {
            switch preset.name {
            case "Box Breathing":
                return NSLocalizedString("During acute stress, before important appointments or presentations. Ideal for quick calming in demanding situations.", comment: "")
            case "Calming Breath":
                return NSLocalizedString("In the evening for relaxation or before bedtime. Extended exhalation activates the body's rest mode.", comment: "")
            case "Coherent Breathing":
                return NSLocalizedString("Daily in the morning or midday for HRV optimization. Regular practice improves stress resilience long-term.", comment: "")
            case "Deep Calm":
                return NSLocalizedString("During inner restlessness or when mental clarity is needed. Promotes focus and deep relaxation.", comment: "")
            case "Relaxing Breath":
                return NSLocalizedString("In the evening directly before falling asleep or with sleep problems. Calming effect for stress and anxiety.", comment: "")
            case "Rhythmic Breath":
                return NSLocalizedString("Anytime as a daily routine. Balanced rhythm for balance in everyday life.", comment: "")
            default:
                return NSLocalizedString("Regular practice for best results.", comment: "")
            }
        }

        var body: some View {
            NavigationStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        // Header: Emoji + Name
                        HStack(spacing: 16) {
                            Text(preset.emoji)
                                .font(.system(size: 60))
                            Text(preset.name)
                                .font(.system(size: 28, weight: .bold))
                            Spacer()
                        }
                        .padding(.top, 8)

                        // Rhythm Section
                        VStack(alignment: .leading, spacing: 8) {
                            Text(NSLocalizedString("Rhythm", comment: "Section header in preset info"))
                                .font(.headline)
                                .foregroundStyle(.secondary)
                            Text(preset.summaryRhythm.pattern)
                                .font(.title3)
                            Text(String(format: NSLocalizedString("%lld Repetitions · ≈ %@", comment: "Repetitions count in preset info"), Int64(preset.summaryRhythm.rounds), preset.totalDurationString))
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }

                        // Description Section
                        if let description = preset.description {
                            VStack(alignment: .leading, spacing: 8) {
                                Text(NSLocalizedString("Effect", comment: "Section header in preset info"))
                                    .font(.headline)
                                    .foregroundStyle(.secondary)
                                Text(description)
                                    .font(.body)
                                    .accessibilityLabel(description)  // #235: Kennung fuer Tests
                                    .accessibilityIdentifier("atem.row.\(preset.name).infoText")
                            }
                        }

                        // Recommended Usage Section (#149: Claudes Begruendung ersetzt den Standardtext)
                        VStack(alignment: .leading, spacing: 8) {
                            Text(NSLocalizedString("Recommended Application", comment: "Section header in preset info"))
                                .font(.headline)
                                .foregroundStyle(.secondary)
                            Text(verbatim: ClaudeStore.infoText(why: preset.claude?.why, standard: recommendedUsage))
                                .font(.body)
                                .accessibilityIdentifier("atem.row.\(preset.name).whyText")  // #229 Runde 6 (AC-41)
                        }
                    }
                    .padding()
                }
                .navigationTitle(NSLocalizedString("Preset Info", comment: "Navigation title"))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button(NSLocalizedString("Done", comment: "Button")) {
                            dismiss()
                        }
                    }
                }
            }
        }
    }

        // MARK: - SessionCard (overlay during run)
    struct SessionCard: View {
    // scenePhase-Automatik entfernt – führte zu unerwünschten Beendigungen beim App-Wechsel
        let preset: Preset
        var close: () -> Void
    // @StateObject private var engine = SessionEngine() entfernt
        @EnvironmentObject private var liveActivity: LiveActivityController
        @State private var showConflictAlert: Bool = false
        @State private var conflictOwnerId: String? = nil
        @State private var conflictTitle: String? = nil
        @State private var sessionStart: Date = .now
        @State private var sessionTotal: TimeInterval = 1
        @State private var phaseStart: Date? = nil
        @State private var phaseDuration: Double = 1
        @State private var lastPhase: Phase? = nil
        @AppStorage("logMeditationAsYogaWorkout") private var logMeditationAsYogaWorkout: Bool = false

        // Neue State Variablen wie in WorkoutsView
        @State private var cursor = FlowCursor(section: 0, round: 0, step: 0)
        @State private var phaseEndFired = false
        @State private var finished = false
        @State private var started = false
        @State private var holds: [Int] = []  // #163: gehaltene Sekunden je Halten
        #if DEBUG
        @State private var liveProbe = ""  // #202: zuletzt an die Live Activity gesendete Felder (nur UI-Test)
        @State private var bellProbe: [String] = []  // #235: Klangprotokoll, alle gespielten Glocken der Sitzung
        @State private var gongProbe: Int?  // #229 Runde 7: Zahl der Schlussgongs am Ende (0 oder 1), bleibt bis zum Schliessen
        #endif

        // GongPlayer instance
        @State private var gong = GongPlayer()
        @State private var ambientPlayer = AmbientSoundPlayer()
        @State private var pendingEndStop: DispatchWorkItem?  // For delayed audio cleanup after gong
        @AppStorage("ambientSound") private var ambientSoundRaw: String = AmbientSound.none.rawValue
        @AppStorage("ambientSoundAtemEnabled") private var ambientSoundAtemEnabled: Bool = false
        @AppStorage("ambientSoundVolume") private var ambientSoundVolume: Int = 45
        @AppStorage("atemSoundTheme") private var soundTheme: AtemSoundTheme = .distinctive
        @AppStorage("countdownBeforeStart") private var countdownBeforeStart: Int = 0
        @State private var showCountdown = false

        private var ambientSound: AmbientSound {
            AmbientSound(rawValue: ambientSoundRaw) ?? .none
        }

        // Callback for phase changes to update Live Activity
        private func onPhaseChanged(to newPhase: Phase) {
            let phaseNumber: Int
            switch newPhase {
            case .inhale: phaseNumber = 1  // ↑
            case .holdIn: phaseNumber = 2  // →
            case .exhale: phaseNumber = 3  // ↓
            case .holdOut: phaseNumber = 4 // →
            }
            
            let timestamp = Date().timeIntervalSince1970
            print("🫁 [AtemView] PHASE CHANGED: \(newPhase.rawValue) → phaseNumber=\(phaseNumber), section=\(cursor.section + 1), round=\(cursor.round + 1), timestamp=\(String(format: "%.3f", timestamp))")
            
            let live = liveStep()
            Task {
                print("🫁 [AtemView] SENDING Live Activity update: phase=\(phaseNumber), round=\(cursor.round + 1)")
                await liveActivity.update(phase: phaseNumber, endDate: live.sessionEnd, phaseEndDate: live.sectionEnd, isPaused: false, step: live.fields)
                print("🫁 [AtemView] Live Activity update COMPLETED for phase \(phaseNumber)")
            }
        }

        func soundName(for phase: Phase) -> String {
            let suffix: String
            switch phase {
            case .inhale: suffix = "in"
            case .holdIn: suffix = "inhold"
            case .exhale: suffix = "out"
            case .holdOut: suffix = "outhold"
            }
            return "\(soundTheme.rawValue)-\(suffix)"
        }

        /// #202: Felder fuer Sperrbildschirm und Dynamic Island am aktuellen Schritt; merkt sie fuers Pruefelement.
        private func liveStep() -> LiveStepFields.BreathStep {
            let live = LiveStepFields.breath(spec: FlowSpec(preset), cursor: cursor,
                                             label: AtemView.sectionLabel(preset: preset, cursor: cursor), phaseStart: phaseStart ?? Date())
            #if DEBUG
            liveProbe = "kind=\(live.fields.stepKind ?? "-")|section=\(cursor.section + 1)/\(preset.resolved.count)"
                + "|total=\(live.fields.totalOpen == true ? "open" : "closed")|ended=0"
            #endif
            return live
        }

        /// Spielt die Glocke `IntervalBells.sound` (erste Glocke der Sitzung: "gong-ende", #308) und vermerkt sie im Klangprotokoll (#211, #235).
        private func playBell(soft: Bool?, first: Bool = false) {
            gong.play(named: first ? "gong-ende" : IntervalBells.sound, soft: soft == true)
            #if DEBUG
            bellProbe.append(AtemView.bellSound(soft: soft, first: first))
            #endif
        }

        /// Startet den ersten Schritt des Ablaufs (#162).
        func startFirstStep() {
            let spec = FlowSpec(preset)
            cursor = FlowCursor(section: 0, round: 0, step: 0)
            var step = cursor.step(in: spec)
            if step.cue == .bell, let next = cursor.next(in: spec) {  // #211: Glocke am Anfang, dann Stille
                playBell(soft: step.soft, first: true)
                cursor = next
                step = next.step(in: spec)
            }
            phaseStart = Date()
            phaseDuration = Double(step.seconds)
            if step.cue != .rest { gong.play(named: soundName(for: Phase(step.cue))) }
        }

        /// Starts the actual breathing session (called after optional countdown)
        func beginSessionAfterCountdown() {
            let start = Date()
            sessionStart = start
            sessionTotal = TimeInterval(preset.totalSeconds)
            started = true
            startFirstStep()
            // Live Activity starten
            let live = liveStep()
            let result = liveActivity.requestStart(title: preset.name, phase: 1, endDate: live.sessionEnd, phaseEndDate: live.sectionEnd,
                                                   ownerId: "AtemTab", step: live.fields)
            print("🫁 [AtemView] REQUESTING Live Activity start: title='\(preset.name)', ownerId='AtemTab'")
            if case .conflict(let existingOwner, let existingTitle) = result {
                print("🫁 [AtemView] Live Activity CONFLICT: existingOwner='\(existingOwner)', existingTitle='\(existingTitle)'")
                conflictOwnerId = existingOwner
                conflictTitle = existingTitle.isEmpty ? NSLocalizedString("Another Timer", comment: "Fallback title for unknown timer") : existingTitle
                showConflictAlert = true
            } else {
                print("🫁 [AtemView] Live Activity request submitted (no immediate conflict)")
            }
        }

        var body: some View {
            ZStack {
                Color(.systemGray6).ignoresSafeArea()
                VStack(spacing: 12) {
                    if !finished {
                        Text(preset.name).font(.headline)
                        PhaseProgressView(preset: preset, cursor: $cursor, phaseEndFired: $phaseEndFired, finished: $finished, holds: $holds, phaseStart: $phaseStart, phaseDuration: $phaseDuration, gong: gong, soundTheme: soundTheme, sessionStart: sessionStart, sessionTotal: sessionTotal, onPhaseChanged: onPhaseChanged, playBell: { playBell(soft: $0) })
                    } else {
                        VStack {
                            Image(systemName: "checkmark.circle.fill").font(.system(size: 40))
                            Text(NSLocalizedString("Done", comment: "Session completed")).font(.subheadline.weight(.semibold))
                        }
                        // Snap outer progress to full on finish
                        .onAppear {
                            sessionTotal = max(sessionTotal, Date().timeIntervalSince(sessionStart))
                            // Live Activity entfernt für Debugging
                            // Task {
                            //     await liveActivity.end()
                            //     await endSession(manual: false)
                            // }
                        }
                    }
                    Button(NSLocalizedString("End", comment: "Button to end session")) {
                        Task { await endSession(manual: true) }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.red)
                    .controlSize(.large)
                    .accessibilityIdentifier("atem.session.end")
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.top, 8)
                }
                .frame(minWidth: 280, maxWidth: 360)
                .padding(16)
                #if DEBUG
                if ProcessInfo.processInfo.arguments.contains("enable-testing") {  // #202: Pruefelement, nur UI-Test
                    Color.clear.frame(width: 1, height: 1)
                        .accessibilityElement()
                        .accessibilityIdentifier("atem.session.liveStep")
                        .accessibilityValue(liveProbe + "|bells=" + bellProbe.joined(separator: ",") + (gongProbe.map { "|gong=\($0)" } ?? ""))
                }
                #endif
            }
            .overlay(alignment: .topTrailing) {
                Button(action: { Task { await endSession(manual: true) } }) {
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .semibold))
                        .frame(width: 28, height: 28)
                }
                .buttonStyle(.borderedProminent)
                .tint(.secondary)
                .clipShape(Circle())
                .padding(8)
            }
            #if DEBUG
            .liveHeldProbe()  // #247 AC-3: was ActivityKit haelt, nur UI-Test
            #endif
            .task {
                // Disable idle timer to keep display on during session
                setIdleTimer(true)

                // Start ambient sound (starts during countdown if enabled)
                if ambientSoundAtemEnabled {
                    ambientPlayer.setVolume(percent: ambientSoundVolume)
                    ambientPlayer.start(sound: ambientSound)
                }

                // Countdown vor Start (wenn aktiviert)
                if countdownBeforeStart > 0 {
                    showCountdown = true
                } else {
                    beginSessionAfterCountdown()
                }
            }
            // Keine automatische Beendigung bei App-Wechsel
            .alert(isPresented: $showConflictAlert) {
                conflictAlert
            }
            .fullScreenCover(isPresented: $showCountdown) {
                CountdownOverlayView(
                    totalSeconds: countdownBeforeStart,
                    onComplete: {
                        showCountdown = false
                        beginSessionAfterCountdown()
                    },
                    onCancel: {
                        showCountdown = false
                        ambientPlayer.stop()
                        close()
                    }
                )
            }
            .onChange(of: finished) { _, newValue in
                if newValue {
                    Task { await endSession(manual: false) }
                }
            }
        }

        // MARK: - PhaseProgressView (handles timeline and phase advancement)
        struct PhaseProgressView: View {
            let preset: Preset
            @Binding var cursor: FlowCursor
            @Binding var phaseEndFired: Bool
            @Binding var finished: Bool
            @Binding var holds: [Int]
            @Binding var phaseStart: Date?
            @Binding var phaseDuration: Double
            let gong: GongPlayer
            let soundTheme: AtemSoundTheme
            let sessionStart: Date
            let sessionTotal: TimeInterval
            let onPhaseChanged: (Phase) -> Void
            let playBell: (Bool?) -> Void  // #235: Glocke samt Klangprotokoll

            @State private var currentTime: Date = Date()
            @State private var timer: Timer?
            @Environment(\.accessibilityReduceMotion) private var reduceMotion

            private var spec: FlowSpec { FlowSpec(preset) }
            private var phase: Phase { Phase(cursor.step(in: spec).cue) }

            var body: some View {
                VStack(spacing: 8) {
                    let now = currentTime
                    let isHold = cursor.step(in: spec).untilTap == true
                    let isSilence = section.silenceSeconds != nil
                    if spec.sections.count > 1 || preset.hasSilence {
                        Text(AtemView.sectionLabel(preset: preset, cursor: cursor))
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .accessibilityIdentifier("atem.session.sectionLabel")
                    }

                    // ---- OUTER (session) PROGRESS: continuous 0→1 over the whole session ----
                    let totalDuration = max(0.001, sessionTotal)
                    let elapsedSession = now.timeIntervalSince(sessionStart)
                    // Haltezeit (bisherige und laufende) zaehlt nicht zum Fortschritt (#163)
                    let heldNow = isHold ? max(0, now.timeIntervalSince(phaseStart ?? now)) : 0
                    let progressTotal = max(0.0, min(1.0, (elapsedSession - Double(holds.reduce(0, +)) - heldNow) / totalDuration))

                    // ---- INNER (phase) PROGRESS: reset on phase change, linear 0→1 ----
                    let dur = max(0.001, phaseDuration)
                    let start = phaseStart ?? now
                    let elapsedInPhase = max(0, now.timeIntervalSince(start))
                    let fractionPhase = max(0.0, min(1.0, elapsedInPhase / dur))

                    ZStack {
                        // Outer ring: total session progress (continuous)
                        CircularRing(progress: progressTotal, lineWidth: 22)
                            .foregroundStyle(.tint)
                        if isSilence { silenceLayer(now: now) } else {
                            phaseLayer(fraction: fractionPhase, isHold: isHold, now: now)
                        }
                    }
                    .frame(width: 320, height: 320)
                    .padding(.top, 6)
                    .contentShape(Rectangle())
                    .overlay { if isHold { holdTapArea } }
                    if let text = section.text {  // #212: Satz des Abschnitts unter dem Ring
                        Text(text)
                            .font(.title3)
                            .multilineTextAlignment(.center)
                            .minimumScaleFactor(0.6)
                            .padding(.horizontal, 24)
                            .accessibilityIdentifier("atem.session.sectionText")
                    }
                    if !isHold && !isSilence {
                        Text(String(format: NSLocalizedString("Round %d / %d", comment: "Round counter"), cursor.round + 1, max(1, spec.sections[cursor.section].rounds)))
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .accessibilityIdentifier("atem.session.roundLabel")
                    }
                    if let held = holds.last {
                        Text(String(format: NSLocalizedString("Held: %@", comment: "Atem session: last held time"), Self.clock(held)))
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .accessibilityIdentifier("atem.session.heldLabel")
                    }
                }
                .onAppear {
                    startTimer()
                }
                .onDisappear {
                    stopTimer()
                }
            }

            private var section: BreathSection { preset.resolved[cursor.section] }

            /// #211: Stille: innerer Ring mit Abschnittsfortschritt, Glockenpunkten und Restzeit in der Mitte.
            private func silenceLayer(now: Date) -> some View {
                let steps = spec.sections[cursor.section].steps
                let total = max(1, steps.reduce(0) { $0 + $1.seconds })
                let before = steps.prefix(cursor.step).reduce(0) { $0 + $1.seconds }
                let elapsed = Double(before) + min(Double(steps[cursor.step].seconds), max(0, now.timeIntervalSince(phaseStart ?? now)))
                var marks: [Double] = [], t = 0
                for step in steps {
                    if step.cue == .bell, t > 0 { marks.append(Double(t) / Double(total)) }
                    t += step.seconds
                }
                return ZStack {
                    CircularRing(progress: elapsed / Double(total), lineWidth: 14)
                        .overlay {
                            GeometryReader { geo in
                                let r = min(geo.size.width, geo.size.height) / 2 - 14
                                ForEach(Array(marks.enumerated()), id: \.offset) { i, mark in
                                    let a = Angle.degrees(mark * 360 - 90)
                                    Circle().fill(Color.orange).frame(width: 8, height: 8)
                                        .position(x: geo.size.width / 2 + r * CGFloat(cos(a.radians)),
                                                  y: geo.size.height / 2 + r * CGFloat(sin(a.radians)))
                                        .accessibilityElement()
                                        .accessibilityIdentifier("atem.session.bellMark.\(i)")
                                }
                            }
                        }
                        .scaleEffect(0.72)
                        .foregroundStyle(.secondary)
                    Text(Self.clock(max(0, Int((Double(total) - elapsed).rounded(.up)))))
                        .font(.system(size: 48, weight: .semibold).monospacedDigit())
                        .foregroundStyle(.tint)
                        .accessibilityIdentifier("atem.session.remaining")
                }
            }

            /// Innerer Teil: Phasenring mit Pfeil (Ringe) oder atmender Kreis mit Phasenwort (#164).
            @ViewBuilder
            private func phaseLayer(fraction fractionPhase: Double, isHold: Bool, now: Date) -> some View {
                if preset.display == .circle { breathingCircle(fraction: fractionPhase, untilTap: isHold) } else {
                    // Inner ring: current phase progress (resets each phase)
                    CircularRing(progress: fractionPhase, lineWidth: 14)
                        .scaleEffect(0.72)
                        .foregroundStyle(.secondary)
                        .accessibilityElement()
                        .accessibilityIdentifier("atem.session.phaseRing")
                }
                if isHold { holdCenter(now: now) } else if preset.display == .circle {
                    Text(LocalizedStringKey(AtemView.circleWord(for: cursor.step(in: spec).cue)))
                        .font(.headline)
                        .foregroundStyle(.white)
                        .accessibilityIdentifier("atem.session.circleWord")
                } else {
                    // Center icon: phase direction
                    Image(systemName: SessionCard.iconName(for: phase))
                        .font(.system(size: 64, weight: .regular))
                        .foregroundStyle(.tint)
                        .accessibilityIdentifier("atem.session.phaseIcon")
                }
            }

            /// #164: gefuellter Kreis in Ringfarbe; Groesse aus `circleScale`, bei "Bewegung reduzieren" fest mit Deckkraft.
            /// Halten bis Tippen ist ein ruhender Zustand: immer kleiner, voll deckender Kreis (ohne Animation), auch bei "Bewegung reduzieren".
            private func breathingCircle(fraction: Double, untilTap: Bool) -> some View {
                let cue = cursor.step(in: spec).cue
                let scale = AtemView.circleScale(cue: cue, fraction: fraction, untilTap: untilTap)
                let fixed = reduceMotion && !untilTap
                return Circle()
                    .fill(LinearGradient(colors: [.blue, .cyan], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 246, height: 246)  // Innenkante Sitzungsring: 320 - 3*22 = 254; 4 pt Luft je Seite
                    .scaleEffect(fixed ? AtemView.circleMaxScale : scale)
                    .opacity(fixed ? AtemView.circleOpacity(cue: cue, fraction: fraction, untilTap: untilTap) : 1)
                    .accessibilityElement()
                    .accessibilityIdentifier("atem.session.circle")
            }

            static func clock(_ seconds: Int) -> String { String(format: "%d:%02d", seconds / 60, seconds % 60) }

            /// Ringmitte beim Halten: hochlaufende Zeit und Hinweis (#163).
            /// Kreis-Modus (#164): Zeit weiss und kleiner im kleinen Kreis, Hinweis unterhalb des Kreises.
            @ViewBuilder
            private func holdCenter(now: Date) -> some View {
                let time = Text(Self.clock(AtemView.holdElapsedSeconds(phaseStart: phaseStart ?? now, now: now)))
                let hint = Text(NSLocalizedString("Tap to finish", comment: "Atem session: tap ring to end the hold"))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                if preset.display == .circle {
                    let d = 246 * AtemView.circleMinScale  // kleiner Kreis beim Halten
                    // Uhr exakt in der Mitte; Oberkante des Hinweises 8 pt unter dem Kreis, unabhaengig von der Schriftgroesse
                    Color.clear.frame(width: d, height: d)
                        .overlay {
                            time
                                .font(.system(size: 26, weight: .semibold).monospacedDigit())
                                .foregroundStyle(.white)
                                .accessibilityIdentifier("atem.session.holdTimer")
                        }
                        .overlay(alignment: .bottom) {
                            hint.fixedSize()
                                .accessibilityIdentifier("atem.session.holdHint")
                                .alignmentGuide(.bottom) { $0[.top] - 8 }
                        }
                } else {
                    VStack(spacing: 6) {
                        time
                            .font(.system(size: 56, weight: .semibold).monospacedDigit())
                            .foregroundStyle(.tint)
                            .accessibilityIdentifier("atem.session.holdTimer")
                        hint
                    }
                }
            }

            private var holdTapArea: some View {
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture { endHold() }
                    .accessibilityElement()
                    .accessibilityAddTraits(.isButton)
                    .accessibilityLabel(NSLocalizedString("Tap to finish", comment: "Atem session: tap ring to end the hold"))
                    .accessibilityIdentifier("atem.session.holdTap")
            }

            /// Tipp auf den Ring: Halten beenden (nicht in der ersten Sekunde), gehaltene Zeit merken, weiter.
            private func endHold() {
                let now = Date()
                guard let start = phaseStart, AtemView.holdTapAccepted(phaseStart: start, now: now) else { return }
                holds.append(AtemView.holdElapsedSeconds(phaseStart: start, now: now))
                advance()
            }

            private func startTimer() {
                timer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { _ in
                    let tick = Date()
                    // Beim Halten aendert sich nur die ganze Sekunde: ruhigere Oberflaeche (#163)
                    if cursor.step(in: spec).untilTap == true, let s = phaseStart,
                       AtemView.holdElapsedSeconds(phaseStart: s, now: tick) == AtemView.holdElapsedSeconds(phaseStart: s, now: currentTime) { return }
                    currentTime = tick
                    checkPhaseProgress()
                }
            }

            private func stopTimer() {
                timer?.invalidate()
                timer = nil
            }

            private func checkPhaseProgress() {
                let now = currentTime
                let done = AtemView.stepIsFinished(cursor.step(in: spec), phaseStart: phaseStart ?? now, now: now)
                if done && !phaseEndFired {
                    phaseEndFired = true
                    advance()
                } else if !done {
                    phaseEndFired = false
                }
            }

            func soundName(for phase: Phase) -> String {
                let suffix: String
                switch phase {
                case .inhale: suffix = "in"
                case .holdIn: suffix = "inhold"
                case .exhale: suffix = "out"
                case .holdOut: suffix = "outhold"
                }
                return "\(soundTheme.rawValue)-\(suffix)"
            }

            /// Naechster Schritt laut Ablauf (#162): Schritt, Runde, Abschnitt, sonst fertig.
            func advance() {
                guard let next = cursor.next(in: spec) else {
                    finished = true
                    return
                }
                cursor = next
                let step = next.step(in: spec)
                phaseStart = Date()
                phaseDuration = Double(step.seconds)
                // #211: Glocke (Dauer 0, sofort weiter), Stille ohne Ton
                if step.cue == .bell { playBell(step.soft); advance(); return }
                if step.cue != .rest { gong.play(named: soundName(for: Phase(step.cue))) }
                // Notify about phase change for Live Activity update
                onPhaseChanged(Phase(step.cue))
            }
        }

        private func setIdleTimer(_ disabled: Bool) {
            #if canImport(UIKit)
            UIApplication.shared.isIdleTimerDisabled = disabled
            #endif
        }

        func endSession(manual: Bool) async {
            print("[AtemView] endSession(manual: \(manual)) called")

            // 1. Re-enable idle timer
            setIdleTimer(false)
            let endGongPlays = AtemView.endGongPlays(manual: manual, endGong: preset.endGong)  // #211: endGong false = endet still
            #if DEBUG
            gongProbe = endGongPlays ? 1 : 0
            #endif

            // 2. HealthKit Logging, wenn Session > 3s
            let endDate = Date()
            if sessionStart.distance(to: endDate) > 3 {  // #49: Tagebuch, unabhaengig vom Health-Ergebnis
                SessionDiary().record(kind: .breath, programId: SessionDiary.programId(claudeItemId: preset.claude?.itemId, uuid: preset.id),
                                      startedAt: sessionStart, durationSeconds: Int(sessionStart.distance(to: endDate).rounded()),
                                      completed: !manual, holdSeconds: holds)
                do {
                    if logMeditationAsYogaWorkout {
                        try await HealthKitManager.shared.logWorkout(start: sessionStart, end: endDate, activity: .yoga)
                    } else {
                        try await HealthKitManager.shared.logMindfulness(start: sessionStart, end: endDate)
                    }
                } catch {
                    print("HealthKit logging failed: \(error)")
                }
            }

            // 3. End-Gong nur bei natürlichem Ende (nicht beim manuellen Abbrechen)
            // IMPORTANT: Use completion handler + delayed audio stop (exactly like OffenView)
            if endGongPlays {
                gong.play(named: "gong-ende") {
                    // Completion handler: called after gong finishes playing
                    self.pendingEndStop?.cancel()
                    let work = DispatchWorkItem { [ambientPlayer = self.ambientPlayer] in
                        ambientPlayer.stop()  // Fade-out ambient sound
                    }
                    self.pendingEndStop = work
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5, execute: work) // Extra delay for safety
                }
            } else {
                // Bei manuellem Abbruch: sofort stoppen ohne Gong
                gong.stopAll()
                ambientPlayer.stop()
            }

            // 4. Beende Live Activity garantiert
            await liveActivity.end(immediate: true)
            print("[AtemView] liveActivity.end(immediate: true) called")
            #if DEBUG
            liveProbe = liveProbe.replacingOccurrences(of: "ended=0", with: "ended=1")
            // #229 Runde 7: Ohne Halt schliesst die Sitzung Bruchteile einer Sekunde nach `gongProbe`; der UI-Test liest alle ~0,5 s
            if !manual, ProcessInfo.processInfo.arguments.contains("enable-testing") { try? await Task.sleep(for: .seconds(3)) }
            #endif

            // 5. Schließe die View
            print("[AtemView] close() called")
            close()
        }

        static func iconName(for phase: Phase) -> String {
            switch phase {
            case .inhale: return "arrow.up"
            case .exhale: return "arrow.down"
            case .holdIn, .holdOut: return "arrow.right"
            }
        }

        // Alert for existing timer conflict
        private var conflictAlert: Alert {
            let timerName = conflictTitle ?? NSLocalizedString("Active Timer", comment: "Fallback for active timer name")
            let messageFormat = NSLocalizedString("The timer '%@' is already running. Should it be stopped and the new one started?", comment: "Alert message for timer conflict")
            let messageText = String(format: messageFormat, timerName)

            return Alert(
                title: Text(NSLocalizedString("Another Timer Running", comment: "Alert title")),
                message: Text(messageText),
                primaryButton: .destructive(Text(NSLocalizedString("Stop Timer and Start", comment: "Alert button")), action: {
                    // Force start now
                    let live = liveStep()
                    liveActivity.forceStart(title: preset.name, phase: 1, endDate: live.sessionEnd, phaseEndDate: live.sectionEnd,
                                            ownerId: "AtemTab", step: live.fields)
                }),
                secondaryButton: .cancel(Text(NSLocalizedString("Cancel", comment: "Alert button")))
            )
        }
    }

    // MARK: - EditorView (create/edit preset)
    struct EditorView: View {
        @Environment(\.dismiss) private var dismiss
        @State private var draft: Preset
        @State private var sections: [BreathSection]
        @State private var expanded: Int?
        @State private var confirmDelete = false
        let isNew: Bool
        let onSave: (Preset) -> Void
        let onDelete: ((UUID) -> Void)?

        init(preset: Preset, isNew: Bool, onSave: @escaping (Preset) -> Void, onDelete: ((UUID) -> Void)? = nil) {
            self._draft = State(initialValue: preset)
            self._sections = State(initialValue: preset.resolved)
            self.isNew = isNew
            self.onSave = onSave
            self.onDelete = onDelete
        }

        private var totalString: String {
            draft.withSections(sections).durationLabel
        }

        /// #211: Meditation mit Stille: nur Loeschen, kein Bearbeiten (K7).
        var body: some View {
            if draft.hasSilence {
                NavigationView {
                    Form { deleteSection }
                        .navigationTitle(draft.name)
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) { Button(NSLocalizedString("Cancel", comment: "Button")) { dismiss() }.accessibilityIdentifier("atem.editor.cancel") }
                        }
                }
            } else {
                editor
            }
        }

        @ViewBuilder
        private var deleteSection: some View {
            if !isNew, !isBuiltInPreset(draft.id), let onDelete {
                Section {
                    Button(role: .destructive) {
                        confirmDelete = true
                    } label: { Text(NSLocalizedString("Delete", comment: "Button")) }
                    .accessibilityIdentifier("atem.editor.delete")
                    .confirmationDialog(Text("„\(draft.name)“ löschen?"), isPresented: $confirmDelete,
                                        titleVisibility: .visible) {
                        Button("Delete", role: .destructive) { onDelete(draft.id); dismiss() }
                            .accessibilityIdentifier("atem.editor.deleteConfirm")
                    } message: { Text("Das lässt sich nicht rückgängig machen.") }
                }
            }
        }

        private var editor: some View {
            NavigationView {
                Form {
                    Section(NSLocalizedString("Icon", comment: "Section header")) {
                        let choices = ["🧘","🪷","🌬️","🫁","🌿","🌀","✨","🔷","🔶","💠"]
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(choices, id: \.self) { e in
                                    Button {
                                        draft.emoji = e
                                    } label: {
                                        Text(e)
                                            .font(.system(size: 28))
                                            .padding(8)
                                            .background(
                                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                                    .fill(draft.emoji == e ? Color.secondary.opacity(0.15) : Color.clear)
                                            )
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                                    .strokeBorder(draft.emoji == e ? Color.secondary.opacity(0.5) : Color.secondary.opacity(0.2), lineWidth: 1)
                                            )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }
                    Section(NSLocalizedString("Name", comment: "Section header")) {
                        TextField(NSLocalizedString("Name", comment: "TextField placeholder"), text: $draft.name)
                            .textInputAutocapitalization(.words)
                    }
                    Section(NSLocalizedString("Display", comment: "Atem editor: display section header")) {
                        Picker(NSLocalizedString("Display", comment: "Atem editor: display picker"), selection: displayBinding) {
                            Text(NSLocalizedString("Rings", comment: "Atem display: rings")).tag(BreathDisplay.rings)
                            Text(NSLocalizedString("Circle", comment: "Atem display: breathing circle")).tag(BreathDisplay.circle)
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()
                        .accessibilityIdentifier("atem.editor.display")
                    }
                    if sections.count < 2 && sections.first?.untilTap != true {
                        Section(NSLocalizedString("Rhythm (Seconds)", comment: "Section header")) {
                            pickerRow(title: "Inhale", value: value(0, \.inhale))
                            pickerRow(title: "Hold (in)", value: value(0, \.holdIn))
                            pickerRow(title: "Exhale", value: value(0, \.exhale))
                            pickerRow(title: "Hold (out)", value: value(0, \.holdOut))
                        }
                        Section(NSLocalizedString("Repetitions", comment: "Section header")) {
                            AtemWheelPicker(NSLocalizedString("Rounds", comment: "Picker label"), selection: value(0, \.rounds), range: 1...99)
                        }
                        Section { addSectionButton; addHoldButton }
                    } else {
                        sectionList
                    }
                    Section {
                        HStack {
                            Text(NSLocalizedString("Total Duration", comment: "Label"))
                            Spacer()
                            Text(totalString).monospacedDigit().foregroundStyle(.secondary)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("atem.editor.totalDuration")
                    }
                    deleteSection
                }
                .navigationTitle(isNew ? NSLocalizedString("New Breathe Preset", comment: "Navigation title") : NSLocalizedString("Breathe Preset", comment: "Navigation title"))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button(NSLocalizedString("Cancel", comment: "Button")) { dismiss() }.accessibilityIdentifier("atem.editor.cancel") }
                    ToolbarItem(placement: .confirmationAction) {
                        Button(NSLocalizedString("Save", comment: "Button")) {
                            onSave(draft.withSections(sections)); dismiss()
                        }.disabled(draft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        .accessibilityIdentifier("atem.editor.save")
                    }
                }
            }
        }

        /// #164: "Ringe" speichert nil, "Kreis" `.circle`.
        private var displayBinding: Binding<BreathDisplay> {
            Binding(get: { draft.display ?? .rings }, set: { draft.display = $0 == .circle ? .circle : nil })
        }

        @ViewBuilder
        private func pickerRow(title: LocalizedStringKey, value: Binding<Int>, range: ClosedRange<Int> = 0...60, id: String = "") -> some View {
            HStack {
                Text(title)
                Spacer()
                AtemWheelPicker("", selection: value, range: range)
                    .frame(width: 120, height: 100)
                    .accessibilityIdentifier(id)
            }
        }

        // MARK: Abschnitte (#162)

        /// Bindung an ein Feld von Abschnitt `i`, robust gegen Entfernen waehrend der Aktualisierung.
        private func value(_ i: Int, _ field: WritableKeyPath<BreathSection, Int>) -> Binding<Int> {
            Binding(get: { sections.indices.contains(i) ? sections[i][keyPath: field] : 0 },
                    set: { if sections.indices.contains(i) { sections[i][keyPath: field] = $0 } })
        }

        @ViewBuilder
        private var addSectionButton: some View {
            if sections.count < 5 {
                Button(NSLocalizedString("＋ Add Section", comment: "Atem editor: add section")) {
                    // kopiert den letzten normalen Abschnitt, nie einen Halte-Abschnitt (#163)
                    sections.append(sections.last(where: { $0.untilTap != true })
                                    ?? BreathSection(inhale: 4, holdIn: 0, exhale: 6, holdOut: 0, rounds: 5))
                    expanded = nil
                }
                .accessibilityIdentifier("atem.editor.addSection")
            }
        }

        @ViewBuilder
        private var addHoldButton: some View {
            if sections.count < 5 {
                Button(NSLocalizedString("＋ Hold until tap", comment: "Atem editor: add hold-until-tap section")) {
                    sections.append(BreathSection(inhale: 0, holdIn: 0, exhale: 0, holdOut: 0, rounds: 1, untilTap: true))
                    expanded = nil
                }
                .accessibilityIdentifier("atem.editor.addHold")
            }
        }

        private var sectionList: some View {
            Section {
                ForEach(sections.indices, id: \.self) { i in
                    sectionRow(i)
                    if expanded == i { sectionDetail(i) }
                }
                addSectionButton
                addHoldButton
            } header: {
                Text(NSLocalizedString("Sections", comment: "Atem editor: sections header"))
                    .accessibilityIdentifier("atem.editor.sections.header")
            }
        }

        private func sectionRow(_ i: Int) -> some View {
            let s = sections.indices.contains(i) ? sections[i] : sections[0]
            return Button {
                expanded = expanded == i ? nil : i
            } label: {
                HStack {
                    Text(String(format: NSLocalizedString("Section %d", comment: "Atem editor: section row"), i + 1))
                    Spacer()
                    Text(s.untilTap == true ? s.patternString
                         : String.localizedStringWithFormat(NSLocalizedString("%@ · %d rounds", comment: "Atem editor: pattern and rounds"),
                                                            s.patternString, s.rounds))
                        .foregroundStyle(.secondary)
                }
                .foregroundStyle(.primary)
                .contentShape(Rectangle())
            }
            .accessibilityIdentifier("atem.editor.section.\(i + 1)")
        }

        /// Aufgeklappter Abschnitt als eine Zeile, damit alle Raeder zugleich angelegt sind.
        private func sectionDetail(_ i: Int) -> some View {
            let id = "atem.editor.section.\(i + 1)"
            let isHold = sections.indices.contains(i) && sections[i].untilTap == true
            return VStack {
                if !isHold {
                    pickerRow(title: "Inhale", value: value(i, \.inhale), id: "\(id).inhale")
                    pickerRow(title: "Hold (in)", value: value(i, \.holdIn), id: "\(id).holdIn")
                    pickerRow(title: "Exhale", value: value(i, \.exhale), id: "\(id).exhale")
                    pickerRow(title: "Hold (out)", value: value(i, \.holdOut), id: "\(id).holdOut")
                    pickerRow(title: "Rounds", value: value(i, \.rounds), range: 1...99, id: "\(id).rounds")
                }
                if sections.count > 1 {
                    Button(NSLocalizedString("Remove Section", comment: "Atem editor: remove section"), role: .destructive) {
                        expanded = nil
                        if sections.indices.contains(i) { sections.remove(at: i) }
                    }
                    .buttonStyle(.borderless)
                    .accessibilityIdentifier("\(id).remove")
                }
            }
        }
    }

    // MARK: - WheelPicker (number wheel)
    struct AtemWheelPicker: View {
        let title: String
        @Binding var selection: Int
        let range: ClosedRange<Int>

        init(_ title: String, selection: Binding<Int>, range: ClosedRange<Int>) {
            self.title = title
            self._selection = selection
            self.range = range
        }

        var body: some View {
            Picker(title, selection: $selection) {
                ForEach(Array(range), id: \.self) { n in Text("\(n)").tag(n) }
            }
            .labelsHidden()
            .pickerStyle(.wheel)
        }
    }

    // MARK: - GlassCard (styling container)
    struct AtemGlassCard<Content: View>: View {
        @ViewBuilder var content: () -> Content
        var body: some View {
            content()
                .padding(16)
                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.32), lineWidth: 1)
                )
                .shadow(color: Color.black.opacity(0.08), radius: 6, x: 0, y: 2)
        }
    }
}

/// #210: Mitgelieferte Atemuebung? Erkennung nur per id, nie per Name.
func isBuiltInPreset(_ id: UUID) -> Bool {
    MeditationTab.defaultPresets.contains { $0.id == id }
}

// End of iOS-only implementation
#endif // os(iOS)


