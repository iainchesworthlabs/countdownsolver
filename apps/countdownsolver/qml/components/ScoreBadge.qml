// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick

// A score, as a big number over its maximum and a row of leaning blocks: a
// point is a block. On a bright field set `textColor` to Theme.brightInk.
Item {
    id: badge

    property int score: 0
    property int outOf: 10
    property bool showBlocks: true
    property color textColor: Theme.ink

    // How far a block's top edge leans past its bottom edge, per pixel of
    // height. It flips in right-to-left.
    readonly property real slope: Math.tan(Theme.lean * Math.PI / 180) * (Theme.mirrored ? -1 : 1)

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    Accessible.role: Accessible.StaticText
    Accessible.name: qsTr("%1 out of %2 points").arg(badge.score).arg(badge.outOf)

    Row {
        id: row
        spacing: Theme.gap

        // Digits never mirror: "7/10" reads the same way in every language.
        Row {
            anchors.verticalCenter: parent.verticalCenter
            LayoutMirroring.enabled: false
            LayoutMirroring.childrenInherit: true

            Text {
                id: points
                objectName: "scoreValue"
                text: badge.score
                color: badge.textColor
                font.family: Theme.display
                font.pixelSize: 40
                font.weight: Font.Bold
                font.italic: true
                Accessible.ignored: true
            }
            Text {
                objectName: "scoreMaximum"
                anchors.baseline: points.baseline
                text: "/" + badge.outOf
                color: badge.textColor
                font.family: Theme.display
                font.pixelSize: 18
                font.weight: Font.Bold
                font.italic: true
                Accessible.ignored: true
            }
        }

        Row {
            anchors.verticalCenter: parent.verticalCenter
            visible: badge.showBlocks
            spacing: 5

            Repeater {
                model: Math.max(0, badge.outOf)
                delegate: Rectangle {
                    objectName: "scoreBlock"
                    readonly property bool filled: index < badge.score
                    width: 13
                    height: 26
                    color: filled ? Theme.lime : "transparent"
                    border.width: Theme.outline
                    border.color: badge.textColor
                    antialiasing: true
                    // Sheared about its middle, so it keeps its place in the row.
                    transform: Matrix4x4 {
                        matrix: Qt.matrix4x4(1, -badge.slope, 0, badge.slope * 13,
                                             0, 1, 0, 0,
                                             0, 0, 1, 0,
                                             0, 0, 0, 1)
                    }
                }
            }
        }
    }
}
