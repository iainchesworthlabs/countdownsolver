// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls

// Grid pad button: number values, digit keys, and keyboard keys.
// accent=true gives the teal-tinted style used for the large numbers (25/50/75/100).
Button {
    id: control
    property bool accent: false
    property bool mono: true
    property int  fontSize: 16

    flat: true
    hoverEnabled: true
    implicitHeight: 44
    implicitWidth: 40
    opacity: control.enabled ? 1.0 : 0.35

    // See FlatButton.qml for why Tab-only focus, and why Enter is handled here.
    focusPolicy: Qt.TabFocus
    Accessible.role: Accessible.Button
    Accessible.name: control.text
    Keys.onReturnPressed: control.clicked()
    Keys.onEnterPressed: control.clicked()

    contentItem: Text {
        text: control.text
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        font.family: control.mono ? Theme.mono : Theme.sans
        font.pixelSize: control.fontSize
        font.weight: Font.DemiBold
        font.capitalization: control.mono ? Font.MixedCase : Font.AllUppercase
        color: control.accent ? Theme.accent : Theme.ink
    }

    background: Rectangle {
        radius: Theme.radiusControl
        color: control.accent
               ? (control.down ? Qt.darker(Theme.accentSoft, 1.06) : Theme.accentSoft)
               : (control.down ? Qt.darker(Theme.panel, 1.08)
                                : (control.hovered ? Qt.darker(Theme.panel, 1.03) : Theme.panel))
        border.width: Theme.outlineThin
        border.color: control.accent ? Theme.accent : Theme.line
    }

    FocusRing { controlRadius: Theme.radiusControl }
}
