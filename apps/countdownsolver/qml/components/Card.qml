// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick

// A panel/card surface. Put a ColumnLayout (anchors.fill + margins) inside.
// The hard shadow falls outside the card's bounds, so it changes neither the
// card's geometry nor where its children go.
Rectangle {
    id: card
    property int cornerRadius: Theme.radiusCard
    // Off: only the content shows, with no panel, border or shadow.
    property bool framed: true
    color: framed ? Theme.panel : "transparent"
    border.color: Theme.line
    border.width: framed ? Theme.outline : 0
    radius: cornerRadius

    // Behind the card (negative z). x, not anchors: Theme.mirrored decides
    // which side it falls, and LayoutMirroring must not flip it back.
    Rectangle {
        objectName: "cardShadow"
        visible: card.framed
        z: -1
        x: Theme.mirrored ? -Theme.shadowControl : Theme.shadowControl
        y: Theme.shadowControl
        width: card.width
        height: card.height
        radius: card.radius
        color: Theme.shadow
    }
}
