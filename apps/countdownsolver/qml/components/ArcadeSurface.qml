// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Shapes

// The Arcade building block: a flat field with an outline and a hard offset
// shadow (a second solid rectangle - no blur, so it costs next to nothing).
// Use it as a control's background, or on its own as a panel.
//
//     Button {
//         id: control
//         background: ArcadeSurface { fill: Theme.coral; sunk: control.down }
//         contentItem: Text { transform: Translate { x: surface.faceX; y: surface.faceY } }
//     }
//
// The shadow falls down and toward the end side, so it flips in right-to-left.
// It is drawn outside the item's bounds: leave `shadowOffset` of room between
// neighbours. `sunk` moves the face into its shadow (a press, or a selected
// tile).
Item {
    id: surface

    property color fill: Theme.panel
    property color outlineColor: Theme.line
    property int outlineWidth: Theme.outline
    // 0 draws no shadow.
    property int shadowOffset: Theme.shadowControl
    property color shadowColor: Theme.shadow
    property bool sunk: false
    // A dashed outline and no shadow: an empty slot, or something used up.
    property bool dashed: false

    // Where the face is relative to the item, for content that has to travel
    // with it.
    readonly property real shadowX: Theme.mirrored ? -shadowOffset : shadowOffset
    readonly property real faceX: face.x
    readonly property real faceY: face.y

    // Children are placed on the face, and move with it.
    default property alias content: face.data

    Rectangle {
        x: surface.shadowX
        y: surface.shadowOffset
        width: surface.width
        height: surface.height
        color: surface.shadowColor
        radius: Theme.radiusControl
        visible: surface.shadowOffset > 0 && !surface.dashed && !surface.sunk
    }

    Rectangle {
        id: face
        // x and y, not anchors: LayoutMirroring must not flip the travel, which
        // shadowX has already mirrored.
        x: surface.sunk && !surface.dashed ? surface.shadowX : 0
        y: surface.sunk && !surface.dashed ? surface.shadowOffset : 0
        width: surface.width
        height: surface.height
        color: surface.fill
        radius: Theme.radiusControl
        border.width: surface.dashed ? 0 : surface.outlineWidth
        border.color: surface.outlineColor

        Behavior on x { NumberAnimation { duration: Motion.press } }
        Behavior on y { NumberAnimation { duration: Motion.press } }

        // Rectangle borders are solid, so the dashed outline is a Shape. Loaded
        // only when needed: most surfaces are never dashed.
        Loader {
            anchors.fill: parent
            active: surface.dashed && surface.outlineWidth > 0
            sourceComponent: Shape {
                id: dashes
                ShapePath {
                    strokeColor: surface.outlineColor
                    strokeWidth: surface.outlineWidth
                    strokeStyle: ShapePath.DashLine
                    dashPattern: [3, 2]
                    fillColor: "transparent"
                    startX: surface.outlineWidth / 2
                    startY: surface.outlineWidth / 2
                    PathLine { x: dashes.width - surface.outlineWidth / 2; y: surface.outlineWidth / 2 }
                    PathLine { x: dashes.width - surface.outlineWidth / 2; y: dashes.height - surface.outlineWidth / 2 }
                    PathLine { x: surface.outlineWidth / 2; y: dashes.height - surface.outlineWidth / 2 }
                    PathLine { x: surface.outlineWidth / 2; y: surface.outlineWidth / 2 }
                }
            }
        }
    }
}
