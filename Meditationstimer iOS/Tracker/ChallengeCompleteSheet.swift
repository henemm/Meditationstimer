//
//  ChallengeCompleteSheet.swift — #155 (#63 Runde 63-4): Blatt zum Abschliessen des heutigen Impulses.
//  Schreibt ueber ChallengeEntryWriter (63-3); bei Fehlschlag bleibt das Blatt offen.
//

import SwiftUI
import SwiftData

struct ChallengeCompleteSheet: View {
    let frame: ClaudeStoredChallenge
    let item: ChallengeTodayItem
    let today: Date
    let onDone: () -> Void
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var note = ""

    var body: some View {
        NavigationStack {
            Form {
                if let question = item.impulse?.question {
                    Text(question).font(.headline).accessibilityIdentifier("challengeSheetQuestion")
                }
                TextField("Notiz (freiwillig)", text: $note).accessibilityIdentifier("challengeSheetNote")
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("Tag \(item.day)").font(.headline).accessibilityIdentifier("challengeSheetTitle")
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button("Abbrechen") { dismiss() }.accessibilityIdentifier("challengeSheetCancel")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Abschließen", action: confirm).accessibilityIdentifier("challengeSheetConfirm")
                }
            }
        }
        .presentationDetents([.medium])
        .onAppear { note = item.todayNote ?? "" }
    }

    private func confirm() {
        guard ChallengeEntryWriter(context: modelContext).complete(
            itemId: frame.claude.itemId, title: frame.title, symbol: frame.symbol, startDate: frame.startDate,
            days: frame.days, day: today, note: note, today: today, calendar: .current) else { return }
        onDone()
        dismiss()
    }
}
