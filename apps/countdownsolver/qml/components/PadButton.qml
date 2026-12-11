// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls

// Grid pad button: number values, digit keys, and keyboard keys.
// accent=true gives the tinted style used for the large numbers (25/50/75/100).
Button {
    id: control
    property bool accent: false
    property bool mono: true
    property int  fontSize: 16

    flat: true
    hoverEnabled: true
    implicitHeight: 44
    implicitWidth: 40
    // Narrow keys need nearly all their width for the letter.
    padding: 2
    opacity: control.enabled ? 1.0 : 0.35

    // See ArcadeButton.qml for why Tab-only focus, and why Enter is handled here.
    focusPolicy: Qt.TabFocus
    Accessible.role: Accessible.Button
    Accessible.name: control.text
    Keys.onReturnPressed: control.clicked()
    Keys.onEnterPressed: control.clicked()

    contentItem: Text {
        text: control.text
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        fontSizeMode: Text.Fit
        minimumPixelSize: 9
        font.family: control.mono ? Theme.display : Theme.heading
        font.pixelSize: control.fontSize
        font.weight: Font.Bold
        font.italic: control.mono
        font.capitalization: control.mono ? Font.MixedCase : Font.AllUppercase
        color: control.accent ? Theme.accent : Theme.ink
        transform: Translate { x: surface.faceX; y: surface.faceY }
    }

    background: ArcadeSurface {
        id: surface
        fill: {
            const base = control.accent ? Theme.accentSoft : Theme.panel
            return control.hovered && control.enabled ? Qt.darker(base, 1.04) : base
        }
        outlineWidth: Theme.outlineThin
        // Keyboard keys are packed 4-5px apart, so they get the shallower
        // shadow; a disabled pad has none.
        shadowOffset: !control.enabled ? 0 : (control.mono ? Theme.shadowSmall : Theme.outlineThin)
        sunk: control.down
    }

    FocusRing { controlRadius: Theme.radiusControl }
}
