//
//  ReminderTargetPicker.swift
//  Meditationstimer iOS
//
//  #61 Runde 61-3: Zielwahl "Beim Antippen öffnen" im Erinnerungs-Editor (Variante A, passend zur Aktivität).
//  Spec: DOCS/specs/features/feature-61-3-erinnerung-abzeichen.md (R1, R4)
//

import SwiftUI

/// Menü-Zeile für das Ziel einer Erinnerung: bei Workout Programme, bei Meditation Atemübungen.
/// Kennungen wie in `ReminderRouting.ids` (61-2), damit Auswahl und Auflösung beim Antippen übereinstimmen.
struct ReminderTargetPicker: View {
    @Binding var target: ReminderTarget?
    let activity: ActivityType

    private struct Option: Hashable {
        let id: String
        let label: String
    }

    @State private var programs: [Option] = []
    @State private var breaths: [Option] = []

    private static let noneTag = "none"
    private static let unknownTag = "unknown"

    var body: some View {
        Picker("Beim Antippen öffnen", selection: selection) {
            Text("Kein Ziel").tag(Self.noneTag)
            if selection.wrappedValue == Self.unknownTag {
                Text("Ziel nicht mehr vorhanden").tag(Self.unknownTag)
            }
            if activity == .workout {
                Section(header: Text("Programme")) {
                    ForEach(programs, id: \.self) { Text($0.label).tag("w:" + $0.id) }
                }
            } else {
                Section(header: Text("Atemübungen")) {
                    ForEach(breaths, id: \.self) { Text($0.label).tag("b:" + $0.id) }
                }
            }
        }
        .onAppear(perform: load)
    }

    /// Auswahl als Text-Kennung; ein Ziel, das nicht in der passenden Liste steht, zeigt den Zusatzeintrag (R4).
    private var selection: Binding<String> {
        Binding(
            get: {
                switch target {
                case nil:
                    return Self.noneTag
                case .workout(let id?) where activity == .workout && programs.contains(where: { $0.id == id }):
                    return "w:" + id
                case .breath(let id) where activity == .mindfulness && breaths.contains(where: { $0.id == id }):
                    return "b:" + id
                default:
                    return Self.unknownTag
                }
            },
            set: { tag in
                if tag == Self.noneTag {
                    target = nil
                } else if tag.hasPrefix("w:") {
                    target = .workout(programId: String(tag.dropFirst(2)))
                } else if tag.hasPrefix("b:") {
                    target = .breath(breathId: String(tag.dropFirst(2)))
                }
            }
        )
    }

    private func load() {
        programs = ClaudeStore.loadSets(from: .standard).list.map {
            Option(id: SessionDiary.programId(claudeItemId: $0.claude?.itemId, uuid: $0.id), label: "\($0.emoji) \($0.name)")
        }
        breaths = ClaudeStore.loadPresets(from: .standard).list.map {
            Option(id: SessionDiary.programId(claudeItemId: $0.claude?.itemId, uuid: $0.id), label: "\($0.emoji) \($0.name)")
        }
    }
}
