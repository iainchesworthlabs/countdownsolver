// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Single bottom-tab-bar tab. Vertical (icon-over-label) on tablet-portrait/
// phone-portrait, horizontal (icon-beside-label) on phone-landscape via
// `horizontal`. The current tab is a filled block, so it is told apart by more
// than the colour of its label.
Button {
    id: control
    property string glyph: ""
    property bool   active: false
    property bool   horizontal: false
    // An Icon name; when set it is drawn instead of the glyph.
    property string iconName: ""

    // safeIndex, not compactIndex - see ViewToggle.qml's identical comment.
    readonly property int idx: Metrics.safeIndex
    readonly property color contentColor: !active ? Theme.muted
                                        : (Theme.dark ? Theme.brightInk : Theme.lime)

    flat: true
    hoverEnabled: true
    Layout.fillWidth: true
    Layout.fillHeight: true
    // Equal widths, whatever the lengths of the labels.
    Layout.preferredWidth: 1
    topPadding: 0
    bottomPadding: 0
    leftPadding: Theme.focusRingOutset + 2
    rightPadding: Theme.focusRingOutset + 2

    // Same tab semantics and Tab-only focus as NavItem.qml.
    focusPolicy: Qt.TabFocus
    Accessible.role: Accessible.PageTab
    Accessible.name: control.text
    Accessible.selected: control.active
    Keys.onReturnPressed: control.clicked()
    Keys.onEnterPressed: control.clicked()

    // The block stops short of the focus ring, which is drawn inside the tab:
    // in the dark theme both are lime.
    background: Item {
        Rectangle {
            objectName: "tabBlock"
            anchors.fill: parent
            anchors.margins: Theme.focusRingOutset
            visible: control.active
            color: Theme.dark ? Theme.lime : Theme.brightInk
        }
    }

    contentItem: Item {
        implicitWidth: arrangement.implicitWidth
        implicitHeight: arrangement.implicitHeight

        GridLayout {
            id: arrangement
            anchors.centerIn: parent
            width: Math.min(implicitWidth, parent.width)
            columns: control.horizontal ? 2 : 1
            rowSpacing: Metrics.tabBar.gap[control.idx]
            columnSpacing: Metrics.tabBar.gap[control.idx]

            Item {
                Layout.alignment: Qt.AlignHCenter | Qt.AlignVCenter
                implicitWidth: Metrics.tabBadge.size[control.idx]
                implicitHeight: Metrics.tabBadge.size[control.idx]

                Icon {
                    anchors.centerIn: parent
                    visible: control.iconName !== ""
                    name: control.iconName
                    color: control.contentColor
                    size: Metrics.tabBadge.size[control.idx] - 4
                }
                Text {
                    anchors.centerIn: parent
                    visible: control.iconName === ""
                    text: control.glyph
                    font.family: Theme.mono
                    font.pixelSize: Metrics.tabBadge.font[control.idx] + 4
                    font.weight: Font.Bold
                    color: control.contentColor
                    Accessible.ignored: true
                }
            }
            Text {
                Layout.alignment: Qt.AlignHCenter | Qt.AlignVCenter
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                text: control.text
                font.family: Theme.heading
                font.pixelSize: Metrics.tabLabel.font[control.idx] + 1
                font.weight: Theme.headingWeight
                font.capitalization: Font.AllUppercase
                color: control.contentColor
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: 9
                elide: Text.ElideRight
                horizontalAlignment: Text.AlignHCenter
                Accessible.ignored: true
            }
        }
    }

    // Drawn inside the tab: the bar sits flush against the bottom (and the
    // sides) of the window, where a ring outside the tab would be cut off.
    FocusRing { inside: true; controlRadius: Theme.radiusControl }
}
