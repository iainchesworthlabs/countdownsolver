// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts
import Countdown

// Host's standings: a big, ranked list of the players (place, name, score) for the whole room, in
// two columns of large rows on a wide screen and in one on a phone. Used between rounds, in the
// Scores sheet and on the final screen.
//
// entries: [{ player, name, score, place, delta }] already in rank order (the page ranks them;
// equal scores share a place). `delta` is the points a player scored in the round just played, or
// -1 to show none.
Item {
    id: root

    property var entries: []
    // Two columns of rows when there is room (the page decides from the form factor and width).
    property bool twoColumns: false
    // Smaller rows for a sheet or a phone.
    property bool compact: false
    // The player whose row is marked (whose turn it is), or -1.
    property int highlight: -1
    // Object names are scoreRow0, scoreRow1 ... in rank order.
    property string rowPrefix: "scoreRow"

    readonly property int rowHeight: compact ? 60 : 84
    readonly property int nameSize: compact ? 24 : 38
    readonly property int scoreSize: compact ? 34 : 56
    readonly property int columnCount: twoColumns ? 2 : 1
    readonly property int rowCount: Math.ceil(entries.length / columnCount)

    implicitHeight: rowCount * (rowHeight + Theme.shadowControl + Theme.gap)
    Accessible.role: Accessible.List
    Accessible.name: qsTr("Scores")

    function placeText(place) {
        return String(place)
    }

    GridLayout {
        id: grid
        width: root.width - Theme.shadowControl
        columns: root.columnCount
        columnSpacing: Theme.gap + Theme.shadowControl
        rowSpacing: Theme.gap + Theme.shadowControl

        Repeater {
            model: root.entries
            delegate: Item {
                id: rowItem
                objectName: root.rowPrefix + index

                readonly property var entry: modelData
                readonly property bool leading: entry.place === 1
                readonly property bool marked: entry.player === root.highlight

                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.minimumWidth: 0
                Layout.preferredHeight: root.rowHeight

                Accessible.role: Accessible.ListItem
                Accessible.name: (entry.delta >= 0
                                  ? qsTr("Position %1, %2, %n point(s), %3 this round", "", entry.score)
                                        .arg(entry.place).arg(entry.name).arg(entry.delta)
                                  : qsTr("Position %1, %2, %n point(s)", "", entry.score)
                                        .arg(entry.place).arg(entry.name))

                ArcadeSurface {
                    anchors.fill: parent
                    fill: rowItem.leading ? Theme.lime : Theme.panel
                    shadowOffset: Theme.shadowControl

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: root.compact ? 10 : 20
                        anchors.rightMargin: root.compact ? 10 : 20
                        spacing: root.compact ? 10 : 20

                        Text {
                            Layout.preferredWidth: root.compact ? 34 : 56
                            text: root.placeText(rowItem.entry.place)
                            color: rowItem.leading ? Theme.brightInk : Theme.faint
                            font.family: Theme.display
                            font.pixelSize: root.scoreSize
                            font.weight: Theme.headingWeight
                            horizontalAlignment: Text.AlignHCenter
                            Accessible.ignored: true
                        }
                        Text {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            text: rowItem.entry.name
                            color: rowItem.leading ? Theme.brightInk : Theme.ink
                            font.family: Theme.heading
                            font.pixelSize: root.nameSize
                            font.weight: Theme.headingWeight
                            elide: Text.ElideRight
                            horizontalAlignment: Text.AlignLeft
                            Accessible.ignored: true
                        }
                        // A mark that does not rely on colour for the player whose turn it is.
                        Text {
                            visible: rowItem.marked
                            text: Theme.mirrored ? "▶" : "◀"
                            color: rowItem.leading ? Theme.brightInk : Theme.accent
                            font.pixelSize: root.nameSize * 0.7
                            Accessible.ignored: true
                        }
                        Text {
                            objectName: root.rowPrefix + index + "Delta"
                            visible: rowItem.entry.delta >= 0
                            text: "+" + rowItem.entry.delta
                            color: rowItem.leading ? Theme.brightInk : Theme.muted
                            font.family: Theme.display
                            font.pixelSize: root.nameSize
                            font.weight: Theme.headingWeight
                            Accessible.ignored: true
                        }
                        Text {
                            objectName: root.rowPrefix + index + "Score"
                            text: String(rowItem.entry.score)
                            color: rowItem.leading ? Theme.brightInk : Theme.ink
                            font.family: Theme.display
                            font.pixelSize: root.scoreSize
                            font.weight: Theme.headingWeight
                            horizontalAlignment: Text.AlignRight
                            Layout.minimumWidth: root.compact ? 44 : 84
                            Accessible.ignored: true
                        }
                    }
                }
            }
        }
    }
}
