// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts

// The desktop navigation rail: the wordmark, one NavItem per tab, and whatever
// is declared inside it (version text) pinned to the bottom. `tabs` has the
// same shape as BottomTabBar's: [[title, glyph], ...], with an Icon name as an
// optional third element.
Rectangle {
    id: root

    property var tabs: []
    property int currentIndex: 0
    property string brandTop: ""
    property string brandBottom: ""
    signal tabActivated(int index)

    default property alias footer: footerColumn.data

    implicitWidth: 214
    implicitHeight: column.implicitHeight + 24
    color: Theme.sidebar

    // One leaning block of the mark. x is set by hand, so it mirrors by hand.
    component Slab: Rectangle {
        id: slab
        property real start: 0
        readonly property real slope: (Theme.mirrored ? 1 : -1) * Math.tan(Theme.lean * Math.PI / 180)
        x: Theme.mirrored ? parent.width - start - width : start
        height: 11
        border.width: Theme.outlineThin
        border.color: Theme.brightInk
        transform: Matrix4x4 {
            matrix: Qt.matrix4x4(1, slab.slope, 0, -slab.slope * slab.height / 2,
                                 0, 1, 0, 0,
                                 0, 0, 1, 0,
                                 0, 0, 0, 1)
        }
    }

    // The trailing edge; anchors (not x) so it mirrors under RTL.
    Rectangle {
        objectName: "railEdge"
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: Theme.outline
        color: Theme.line
    }

    ColumnLayout {
        id: column
        anchors.fill: parent
        anchors.margins: 12
        spacing: 4

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 4
            Layout.topMargin: 6
            Layout.bottomMargin: 14
            spacing: 10

            Item {
                implicitWidth: 38
                implicitHeight: 37
                Layout.alignment: Qt.AlignVCenter
                Slab { start: 10; y: 0;  width: 26; color: Theme.lime }
                Slab { start: 3;  y: 13; width: 24; color: Theme.violet }
                Slab { start: 6;  y: 26; width: 30; color: Theme.coral }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                spacing: -4
                Text {
                    objectName: "brandTop"
                    Layout.fillWidth: true
                    text: root.brandTop
                    color: Theme.ink
                    font.family: Theme.heading
                    font.pixelSize: 25
                    font.weight: Theme.headingWeight
                    font.italic: Theme.leanHeadings
                    font.capitalization: Font.AllUppercase
                    fontSizeMode: Text.HorizontalFit
                    minimumPixelSize: 13
                    elide: Text.ElideRight
                    horizontalAlignment: Text.AlignLeft
                }
                Text {
                    objectName: "brandBottom"
                    Layout.fillWidth: true
                    text: root.brandBottom
                    color: Theme.dark ? Theme.lime : Theme.violet
                    font.family: Theme.heading
                    font.pixelSize: 25
                    font.weight: Theme.headingWeight
                    font.italic: Theme.leanHeadings
                    font.capitalization: Font.AllUppercase
                    fontSizeMode: Text.HorizontalFit
                    minimumPixelSize: 13
                    elide: Text.ElideRight
                    horizontalAlignment: Text.AlignLeft
                }
            }
        }

        Repeater {
            model: root.tabs
            delegate: NavItem {
                Layout.fillWidth: true
                text: modelData[0]
                glyph: modelData[1]
                iconName: modelData[2] || ""
                active: root.currentIndex === index
                onClicked: root.tabActivated(index)
            }
        }

        Item { Layout.fillHeight: true }

        ColumnLayout {
            id: footerColumn
            Layout.fillWidth: true
            Layout.leftMargin: 8
            Layout.rightMargin: 8
            spacing: 4
        }
    }
}
