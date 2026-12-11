// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Navigation rail item: icon (or glyph badge) + label. The current page is a
// leaning block with a coral bar under it, so it is told apart by shape as well
// as by colour.
Button {
    id: control
    property string glyph: ""
    property bool   active: false
    // An Icon name; when set it is drawn instead of the glyph badge.
    property string iconName: ""

    readonly property color blockColor: Theme.dark ? Theme.lime : Theme.brightInk
    readonly property color contentColor: !active ? Theme.ink
                                        : (Theme.dark ? Theme.brightInk : Theme.lime)
    // Horizontal shear of the block, flipped in right-to-left.
    readonly property real slope: (Theme.mirrored ? 1 : -1) * Math.tan(Theme.lean * Math.PI / 180)

    flat: true
    hoverEnabled: true
    implicitHeight: 48
    topPadding: 0
    bottomPadding: 4
    leftPadding: 14
    rightPadding: 14

    // A page tab: announced as such, with the current page as selected. Tab
    // reaches it; a click leaves focus on the page so typing keeps working
    // (see FlatButton.qml). Space is Button's own, Enter is handled here.
    focusPolicy: Qt.TabFocus
    Accessible.role: Accessible.PageTab
    Accessible.name: control.text
    Accessible.selected: control.active
    Keys.onReturnPressed: control.clicked()
    Keys.onEnterPressed: control.clicked()

    background: Item {
        Rectangle {
            id: block
            anchors.fill: parent
            anchors.leftMargin: 4
            anchors.rightMargin: 4
            anchors.bottomMargin: 4
            visible: control.active || control.hovered
            color: control.active ? control.blockColor : Theme.accentSoft
            transform: Matrix4x4 {
                matrix: Qt.matrix4x4(1, control.slope, 0, -control.slope * block.height / 2,
                                     0, 1, 0, 0,
                                     0, 0, 1, 0,
                                     0, 0, 0, 1)
            }
        }
        Rectangle {
            id: bar
            objectName: "navBar"
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.leftMargin: 4
            anchors.rightMargin: 4
            height: 4
            visible: control.active
            color: Theme.coral
            // Continues the block's slant: its centre sits below the block's.
            transform: Matrix4x4 {
                matrix: Qt.matrix4x4(1, control.slope, 0, control.slope * (block.height / 2),
                                     0, 1, 0, 0,
                                     0, 0, 1, 0,
                                     0, 0, 0, 1)
            }
        }
    }

    contentItem: RowLayout {
        spacing: 11
        Item {
            // Fixed min/max so a long label in a wide script (e.g. Yiddish
            // "Settings") can never squeeze this badge - RowLayout shrinks
            // *every* child proportionally once total preferred width
            // overflows, and preferredWidth alone doesn't stop that.
            Layout.minimumWidth: 26
            Layout.preferredWidth: 26
            Layout.maximumWidth: 26
            Layout.minimumHeight: 26
            Layout.preferredHeight: 26
            Layout.maximumHeight: 26
            Layout.alignment: Qt.AlignVCenter

            Icon {
                anchors.centerIn: parent
                visible: control.iconName !== ""
                name: control.iconName
                color: control.contentColor
                size: 22
            }
            Rectangle {
                anchors.fill: parent
                visible: control.iconName === ""
                color: "transparent"
                border.width: Theme.outlineThin
                border.color: control.contentColor
                Text {
                    anchors.centerIn: parent
                    text: control.glyph
                    font.family: Theme.mono
                    font.pixelSize: 13
                    font.weight: Font.Bold
                    color: control.contentColor
                    Accessible.ignored: true
                }
            }
        }
        Text {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.alignment: Qt.AlignVCenter
            text: control.text
            font.family: Theme.heading
            font.pixelSize: 19
            font.weight: Theme.headingWeight
            font.italic: Theme.leanHeadings
            font.capitalization: Font.AllUppercase
            color: control.contentColor
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: 13
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignLeft
            Accessible.ignored: true
        }
    }

    FocusRing { controlRadius: Theme.radiusControl }
}
