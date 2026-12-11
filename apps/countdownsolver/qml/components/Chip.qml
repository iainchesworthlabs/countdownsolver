// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls

// A word or a tag: a small outlined block. `detail` (points, a count) sits
// after the text in its own ink block. `tone` is "neutral" (panel), "best"
// (lime) or "accent" (violet).
//
// By default it is only something to read. With interactive=true it is a
// button: it casts a shadow, takes Tab focus and activates with Space/Enter.
AbstractButton {
    id: control

    property string detail: ""
    property string tone: "neutral"
    property bool interactive: false
    property int fontSize: 18

    readonly property color fillColor: tone === "best" ? Theme.lime
                                     : tone === "accent" ? Theme.violet : Theme.panel
    readonly property color textColor: tone === "best" ? Theme.brightInk
                                     : tone === "accent" ? Theme.violetInk : Theme.ink

    implicitHeight: 36
    implicitWidth: implicitContentWidth + leftPadding + rightPadding
    // The detail block sits closer to the end edge than the text does to the
    // start. Padding does not mirror by itself.
    leftPadding: detail !== "" && Theme.mirrored ? 5 : 12
    rightPadding: detail !== "" && !Theme.mirrored ? 5 : 12
    topPadding: 0
    bottomPadding: 0
    opacity: control.enabled ? 1.0 : 0.45

    hoverEnabled: control.interactive
    focusPolicy: control.interactive ? Qt.TabFocus : Qt.NoFocus
    Accessible.role: control.interactive ? Accessible.Button : Accessible.StaticText
    Accessible.name: control.detail === "" ? control.text : control.text + ", " + control.detail
    Accessible.focusable: control.interactive

    Keys.onReturnPressed: event => {
        if (control.interactive) control.clicked()
        else event.accepted = false
    }
    Keys.onEnterPressed: event => {
        if (control.interactive) control.clicked()
        else event.accepted = false
    }

    contentItem: Item {
        id: content

        readonly property real detailSpace: tag.visible ? tag.width + row.spacing : 0

        implicitWidth: Math.ceil(measure.implicitWidth) + detailSpace
        implicitHeight: control.fontSize

        transform: Translate { x: surface.faceX; y: surface.faceY }

        // The text's natural width, apart from the drawn Text, which may have
        // less room than that.
        Text {
            id: measure
            visible: false
            text: control.text
            font: word.font
            Accessible.ignored: true
        }

        Row {
            id: row
            anchors.centerIn: parent
            spacing: 8

            Text {
                id: word
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(Math.ceil(measure.implicitWidth),
                                Math.max(0, content.width - content.detailSpace))
                height: content.height
                text: control.text
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                fontSizeMode: Text.Fit
                minimumPixelSize: 12
                elide: Text.ElideRight
                font.family: Theme.heading
                font.pixelSize: control.fontSize
                font.weight: Theme.headingWeight
                font.capitalization: Font.AllUppercase
                font.letterSpacing: Theme.labelTracking
                color: control.textColor
                // The chip itself carries the name.
                Accessible.ignored: true
            }

            Rectangle {
                id: tag
                anchors.verticalCenter: parent.verticalCenter
                visible: control.detail !== ""
                width: detailText.implicitWidth + 12
                height: Math.max(detailText.implicitHeight, control.height - 12)
                color: control.tone === "neutral" ? Theme.ink : Theme.brightInk

                Text {
                    id: detailText
                    anchors.centerIn: parent
                    text: control.detail
                    font.family: Theme.display
                    font.pixelSize: Theme.sizeBody
                    font.weight: Font.Bold
                    color: control.tone === "neutral" ? Theme.panel : Theme.cream
                    Accessible.ignored: true
                }
            }
        }
    }

    background: ArcadeSurface {
        id: surface
        fill: control.fillColor
        // The best word also gets the heavier outline, so it is not marked by
        // colour alone.
        outlineWidth: control.tone === "best" ? Theme.outline : Theme.outlineThin
        // Only something that can be pressed stands off the page.
        shadowOffset: control.interactive && control.enabled ? Theme.shadowSmall : 0
        sunk: control.interactive && control.down
    }

    FocusRing { controlRadius: Theme.radiusControl }
}
