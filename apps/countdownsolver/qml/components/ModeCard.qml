// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// A big home-screen card for one of the modes: a bright field with a huge
// leaning heading at the bottom, an icon and a tag in the top end corner, and
// room above the heading for whatever else the mode wants to show:
//
//     ModeCard {
//         heading: qsTr("Daily"); summary: ...; tone: "daily"
//         StreakBadge { ... }
//     }
Button {
    id: control

    property string heading: ""
    property string summary: ""
    // "play" | "daily" | "host" | "solve"
    property string tone: "play"
    property string iconName: ""
    property string badgeText: ""
    // The largest the heading gets; it shrinks to fit the card's width, and on a
    // short card so that a two-line summary still fits beneath it.
    property int headingSize: 56

    // Children go above the heading.
    default property alias extras: extrasColumn.data

    readonly property color fill: tone === "daily" ? Theme.violet
                                : tone === "host"  ? Theme.lime
                                : tone === "solve" ? Theme.pink
                                :                    Theme.coral
    readonly property color inkColor: tone === "daily" ? Theme.violetInk : Theme.brightInk
    // How far the content travels with the face when pressed.
    readonly property real travel: down ? Theme.shadowPanel : 0

    implicitWidth: 240
    implicitHeight: Math.max(160, implicitContentHeight + topPadding + bottomPadding)
    padding: Theme.pad
    hoverEnabled: true
    opacity: control.enabled ? 1.0 : 0.45

    focusPolicy: Qt.TabFocus
    Accessible.role: Accessible.Button
    Accessible.name: control.heading
    Accessible.description: control.summary
    Keys.onReturnPressed: control.clicked()
    Keys.onEnterPressed: control.clicked()

    background: ArcadeSurface {
        fill: control.fill
        shadowOffset: Theme.shadowPanel
        sunk: control.down
    }

    contentItem: ColumnLayout {
        spacing: 6
        transform: Translate {
            x: Theme.mirrored ? -control.travel : control.travel
            y: control.travel
        }

        RowLayout {
            id: corner
            Layout.alignment: Qt.AlignRight
            // The corner takes no height of its own on a card with something above its heading:
            // that starts at the other side, so the two can share the space.
            Layout.bottomMargin: extrasColumn.implicitHeight > 0 ? -implicitHeight - parent.spacing : 0
            spacing: 10
            visible: control.badgeText !== "" || control.iconName !== ""

            Item {
                visible: control.badgeText !== ""
                Layout.alignment: Qt.AlignTop
                implicitWidth: badgeLabel.implicitWidth + 20
                implicitHeight: badgeLabel.implicitHeight + 6

                // Only the shape is sheared; text leans by being italic.
                Rectangle {
                    id: badgeShape
                    readonly property real slope: (Theme.mirrored ? 1 : -1) * Math.tan(Theme.lean * Math.PI / 180)
                    anchors.fill: parent
                    color: Theme.lime
                    border.width: Theme.outlineThin
                    border.color: Theme.brightInk
                    transform: Matrix4x4 {
                        matrix: Qt.matrix4x4(1, badgeShape.slope, 0, -badgeShape.slope * badgeShape.height / 2,
                                             0, 1, 0, 0,
                                             0, 0, 1, 0,
                                             0, 0, 0, 1)
                    }
                }
                Text {
                    id: badgeLabel
                    objectName: "modeBadge"
                    anchors.centerIn: parent
                    text: control.badgeText
                    color: Theme.brightInk
                    font.family: Theme.heading
                    font.pixelSize: Theme.sizeSmall
                    font.weight: Theme.headingWeight
                    font.italic: Theme.leanHeadings
                    font.capitalization: Font.AllUppercase
                    Accessible.ignored: true
                }
            }

            Icon {
                visible: control.iconName !== ""
                Layout.alignment: Qt.AlignTop
                name: control.iconName
                color: control.inkColor
                size: 34
            }
        }

        // Takes up the slack, so the words sit at the bottom of a tall card.
        Item { Layout.fillHeight: true }

        ColumnLayout {
            id: extrasColumn
            Layout.fillWidth: true
            spacing: 8
        }

        Text {
            objectName: "modeHeading"
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            text: control.heading
            color: control.inkColor
            font.family: Theme.heading
            font.pixelSize: Math.max(24, Math.min(control.headingSize, Math.round(control.height * 0.23)))
            font.weight: Theme.headingWeight
            font.italic: Theme.leanHeadings
            font.capitalization: Font.AllUppercase
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: 18
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignLeft
            // Room for the overhang of the last italic letter.
            rightPadding: 4
            Accessible.ignored: true
        }

        Text {
            objectName: "modeSummary"
            visible: control.summary !== ""
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            text: control.summary
            color: control.inkColor
            font.family: Theme.sans
            font.pixelSize: Theme.sizeSmall
            font.weight: Font.Bold
            wrapMode: Text.WordWrap
            horizontalAlignment: Text.AlignLeft
            Accessible.ignored: true
        }
    }

    FocusRing { controlRadius: Theme.radiusControl }
}
