// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls

// The Arcade button: an outlined block that sinks into its shadow when pressed.
// primary=true is the coral field (the one main action of a screen); otherwise
// it is panel-coloured. `iconName` (see Icon.qml) draws an icon before the
// label, and `iconOnly` makes a square button of just the icon - `text` still
// names it for a screen reader.
Button {
    id: control

    property bool primary: false
    property string iconName: ""
    property bool iconOnly: false
    property int fontSize: Theme.sizeButton
    property int shadowOffset: iconOnly ? Theme.shadowSmall : Theme.shadowControl
    // What is drawn, where that differs from `text` (see FlatButton.qml).
    property string label: text

    readonly property color labelColor: primary ? Theme.brightInk : Theme.ink

    flat: true
    hoverEnabled: true
    implicitHeight: 52
    implicitWidth: iconOnly
                   ? Math.max(Theme.touchTarget, implicitHeight)
                   : Math.max(Theme.touchTarget, implicitContentWidth + leftPadding + rightPadding)
    leftPadding: iconOnly ? 0 : 16
    rightPadding: iconOnly ? 0 : 16
    topPadding: 4
    bottomPadding: 4
    opacity: control.enabled ? 1.0 : 0.45

    // Reachable with Tab, but a mouse click leaves keyboard focus where it was
    // (usually the page, which turns typed digits/letters into game input -
    // see NumbersPage.qml's Keys.onPressed). Only keyboard focus draws a ring.
    focusPolicy: Qt.TabFocus

    // Name is the visible label; override it where the label is a glyph
    // ("←" is "Backspace").
    Accessible.role: Accessible.Button
    Accessible.name: control.text

    // Space is Button's own; Enter/Return activate it the same way, rather
    // than falling through to the page's Enter-means-Solve shortcut.
    Keys.onReturnPressed: control.clicked()
    Keys.onEnterPressed: control.clicked()

    contentItem: Item {
        id: content

        readonly property bool showIcon: control.iconName !== ""
        readonly property bool showLabel: !control.iconOnly && control.label !== ""
        readonly property real iconSpace: showIcon ? glyph.width + (showLabel ? row.spacing : 0) : 0

        implicitWidth: iconSpace + (showLabel ? Math.ceil(measure.implicitWidth) : 0)
        implicitHeight: control.fontSize

        // The label travels with the face of the button.
        transform: Translate { x: surface.faceX; y: surface.faceY }

        // The label's natural width. Measured apart from the drawn Text, whose
        // own width and fitted size depend on the room there is.
        Text {
            id: measure
            visible: false
            text: control.label
            font: caption.font
        }

        Row {
            id: row
            anchors.centerIn: parent
            spacing: 10

            Icon {
                id: glyph
                anchors.verticalCenter: parent.verticalCenter
                visible: content.showIcon
                name: control.iconName
                color: control.labelColor
                size: control.fontSize
            }

            Text {
                id: caption
                anchors.verticalCenter: parent.verticalCenter
                visible: content.showLabel
                width: Math.min(Math.ceil(measure.implicitWidth),
                                Math.max(0, content.width - content.iconSpace))
                height: content.height
                text: control.label
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                // A long translation shrinks to fit before it is cut short.
                fontSizeMode: Text.Fit
                minimumPixelSize: 11
                elide: Text.ElideRight
                font.family: Theme.heading
                font.pixelSize: control.fontSize
                font.weight: Theme.headingWeight
                font.capitalization: Font.AllUppercase
                color: control.labelColor
            }
        }
    }

    background: ArcadeSurface {
        id: surface
        fill: control.primary ? Theme.coral : Theme.panel
        // A button that cannot be pressed stands flat.
        shadowOffset: control.enabled ? control.shadowOffset : 0
        sunk: control.down
    }

    FocusRing { controlRadius: Theme.radiusControl }
}
