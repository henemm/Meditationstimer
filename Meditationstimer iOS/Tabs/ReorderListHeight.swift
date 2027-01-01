//
//  ReorderListHeight.swift
//  Meditationstimer iOS
//
//  #416: Eine nicht scrollende `List` innerhalb der Seite braucht eine Höhe. Sie kommt aus dem echten Inhalt:
//  eine Schätzung je Zeile schneidet bei umbrechenden Namen oder großer Schrift das Ende ab.
//

import SwiftUI

private struct ReorderListHeight: ViewModifier {
    /// Gilt bis zur ersten Messung, mit `keepsEstimate` als Mindesthöhe.
    let estimate: CGFloat
    let keepsEstimate: Bool
    @State private var contentHeight: CGFloat?

    func body(content: Content) -> some View {
        content
            .onScrollGeometryChange(for: CGFloat.self) { geometry in
                geometry.contentSize.height
            } action: { _, height in
                if height > 0 { contentHeight = height }
            }
            .frame(height: height)
    }

    private var height: CGFloat {
        guard let contentHeight else { return estimate }
        return keepsEstimate ? max(estimate, contentHeight + 8) : contentHeight + 8
    }
}

extension View {
    /// Höhe einer `List` mit `.scrollDisabled(true)` aus ihrem Inhalt.
    /// `keepsEstimate`: nie niedriger als die Schätzung (Gewohnheiten: die Liste ist auch die normale Ansicht,
    /// deren Abstände sollen gleich bleiben).
    func reorderListHeight(estimate: CGFloat, keepsEstimate: Bool = false) -> some View {
        modifier(ReorderListHeight(estimate: estimate, keepsEstimate: keepsEstimate))
    }
}
