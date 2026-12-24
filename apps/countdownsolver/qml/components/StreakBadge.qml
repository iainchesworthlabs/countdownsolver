// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick

// A daily streak: the day count and a rising staircase, one block a day, with
// the next milestone as a dashed block at the top. `inverted` is for a violet
// field; on another bright field set `textColor` to Theme.brightInk.
Item {
    id: badge

    property int days: 0
    // The next target. 0, or one already reached, draws no dashed block.
    property int milestone: 0
    property bool inverted: false
    property color textColor: inverted ? Theme.violetInk : Theme.ink

    // A long streak would not fit, so the staircase stops growing.
    readonly property int maxBlocks: 14
    readonly property bool hasGoal: milestone > days
    readonly property int dayBlocks: Math.max(0, Math.min(days, hasGoal ? maxBlocks - 1 : maxBlocks))
    readonly property int blockCount: dayBlocks + (hasGoal ? 1 : 0)

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    Accessible.role: Accessible.StaticText
    Accessible.name: qsTr("%1 day streak").arg(badge.days)

    Row {
        id: row
        spacing: 8

        Text {
            objectName: "streakDays"
            anchors.bottom: parent.bottom
            text: badge.days
            color: badge.inverted ? Theme.lime : badge.textColor
            font.family: Theme.display
            font.pixelSize: 74
            font.weight: Font.Bold
            font.italic: true
            Accessible.ignored: true
        }

        Text {
            objectName: "streakLabel"
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 10
            width: 72
            height: 48
            text: qsTr("day streak")
            color: badge.textColor
            // Two short lines; a word that is too long shrinks to fit. No elide and no line limit:
            // with them, Qt cuts the text off and does not shrink it.
            wrapMode: Text.WordWrap
            fontSizeMode: Text.Fit
            minimumPixelSize: 11
            verticalAlignment: Text.AlignBottom
            lineHeight: 0.95
            font.family: Theme.heading
            font.pixelSize: 22
            font.weight: Theme.headingWeight
            font.capitalization: Font.AllUppercase
            Accessible.ignored: true
        }

        // Rises toward the end side: the row mirrors with the layout.
        Row {
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 14
            spacing: 3
            visible: badge.blockCount > 0

            Repeater {
                model: badge.blockCount
                delegate: Item {
                    id: step
                    objectName: "streakBlock"
                    readonly property bool goal: badge.hasGoal && index === badge.dayBlocks
                    // The latest day stands out by its colour and by being
                    // lifted off the line.
                    readonly property bool today: !goal && index === badge.dayBlocks - 1

                    width: 9
                    height: 44

                    ArcadeSurface {
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: step.today ? 4 : 0
                        width: parent.width
                        height: 12 + index * 2
                        shadowOffset: 0
                        outlineWidth: Theme.outlineThin
                        outlineColor: step.goal ? badge.textColor : Theme.brightInk
                        dashed: step.goal
                        fill: step.goal ? "transparent"
                              : step.today ? Theme.coral
                              : badge.inverted ? Theme.lime : Theme.violet
                    }
                }
            }
        }
    }
}
