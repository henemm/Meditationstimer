//
//  ReorderableRows.swift
//  Meditationstimer
//
//  #402/#403 (Epic #401): Umsortieren der Eintraege unter Meditation und Workouts, wie bei den
//  Gewohnheiten (EditButton + Ziehen). Die Reihenfolge ist die Reihenfolge der gespeicherten Liste
//  (UserDefaults); Lieferungen von Claude ersetzen per id an Ort und Stelle, neue haengen hinten an,
//  Zuruecknehmen entfernt nur den Eintrag. Die freie Meditation bzw. das freie Workout sind keine
//  Listeneintraege, sondern die Karte darueber, und bleiben damit fest oben.
//

import SwiftUI

enum ReorderOrder {
    /// Reine Verschiebung wie `onMove`; Index ausserhalb oder gleiche Position ändern nichts.
    static func moved<T>(_ list: [T], from source: IndexSet, to destination: Int) -> [T] {
        var result = list
        result.move(fromOffsets: source, toOffset: destination)
        return result
    }
}

/// Kompakte, ziehbare Liste (nur im Bearbeiten-Modus sichtbar).
struct ReorderableRows<Item: Identifiable>: View {
    @Binding var items: [Item]
    let idPrefix: String
    let title: (Item) -> (emoji: String, name: String)
    let onChange: () -> Void

    private let rowHeight: CGFloat = 56

    var body: some View {
        List {
            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                let t = title(item)
                HStack(spacing: 12) {
                    Text(t.emoji)
                    Text(t.name).lineLimit(1)
                    Spacer()
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("\(idPrefix).reorder.\(index)")
                .listRowBackground(Color.clear)
            }
            .onMove { from, to in
                items = ReorderOrder.moved(items, from: from, to: to)
                onChange()
            }
        }
        .listStyle(.plain)
        .environment(\.editMode, .constant(.active))
        .scrollDisabled(true)
        .frame(height: rowHeight * CGFloat(items.count))
        .padding(.horizontal, 16)
    }
}
