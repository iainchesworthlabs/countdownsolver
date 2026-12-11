// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts

// Bottom navigation for tablet-portrait/phone-portrait/phone-landscape,
// replacing Main.qml's sidebar on those form factors. `tabs` takes the same
// [[title, glyph], ...] shape the sidebar's NavItem Repeater already uses
// (see Main.qml) so both navigation UIs are built from one source list. A tab
// may name an Icon as a third element, drawn in place of the glyph.
Rectangle {
    id: root
    property var tabs: []
    property int currentIndex: 0
    // The bar's own colour runs to the edge of the window; its tabs stay clear
    // of the home indicator below and of a camera cut-out at either side.
    property real safeLeft: 0
    property real safeRight: 0
    property real safeBottom: 0
    signal tabActivated(int index)

    // safeIndex, not compactIndex - see BottomTabButton.qml's comment.
    implicitHeight: Metrics.tabBar.h[Metrics.safeIndex] + safeBottom
    color: Theme.sidebar

    Rectangle { anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top; height: Theme.outline; color: Theme.line }

    RowLayout {
        anchors.fill: parent
        anchors.topMargin: Theme.outline
        anchors.leftMargin: root.safeLeft
        anchors.rightMargin: root.safeRight
        anchors.bottomMargin: root.safeBottom
        spacing: 0
        Repeater {
            model: root.tabs
            delegate: BottomTabButton {
                text: modelData[0]
                glyph: modelData[1]
                iconName: modelData[2] || ""
                active: root.currentIndex === index
                horizontal: Metrics.formFactor === FormFactor.phoneLandscape
                onClicked: root.tabActivated(index)
            }
        }
    }
}
