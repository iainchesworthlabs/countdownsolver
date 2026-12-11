// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts

// The verdict field of the reveal: "So close!", a huge "5", "away", and a line
// of detail. Children go underneath. Call land() to slam it in.
Item {
    id: banner

    property string kicker: ""
    property string value: ""
    property string unit: ""
    property string detail: ""
    // "success" | "close" | "neutral". The kicker's words carry the verdict
    // too, so it never rests on the colour.
    property string tone: "neutral"

    default property alias content: slot.data

    readonly property color fill: tone === "success" ? Theme.lime
                                : tone === "close"   ? Theme.coral
                                :                      Theme.violet
    readonly property color inkColor: tone === "success" || tone === "close" ? Theme.brightInk : Theme.violetInk
    // Digits and arithmetic read left to right in every language; the marks
    // stop a right-to-left paragraph from reordering them. A word is left as
    // it is.
    readonly property string shownValue: /^[0-9 +\-−×÷=.,\/()#]+$/.test(value)
                                         ? "‎" + value + "‎" : value
    readonly property bool landing: slamIn.running
    // A shorter form, for a phone or a short pane that also has to show the
    // working.
    property bool compact: false
    // Wide enough to stack the unit under a bigger number.
    readonly property bool wide: !compact && width >= 480
    readonly property int pad: wide ? 32 : (compact ? 12 : Theme.pad)

    function land() {
        slamIn.stop()
        stage.scale = 1
        if (Motion.enabled) {
            slamIn.start()
        }
    }

    implicitWidth: 320
    implicitHeight: column.implicitHeight + 2 * pad

    Accessible.role: Accessible.StaticText
    Accessible.name: [kicker, value, unit, detail].filter(function (part) { return part !== "" }).join(" ")

    NumberAnimation {
        id: slamIn
        target: stage
        property: "scale"
        from: 1.25
        to: 1
        duration: Motion.slam
        easing.type: Easing.OutBack
        easing.overshoot: Motion.overshoot
    }

    ArcadeSurface {
        id: stage
        anchors.fill: parent
        fill: banner.fill
        shadowOffset: Theme.shadowPanel

        ColumnLayout {
            id: column
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: banner.pad
            spacing: banner.compact ? 0 : 6

            Text {
                visible: banner.kicker !== ""
                Layout.fillWidth: true
                text: banner.kicker
                color: banner.inkColor
                font.family: Theme.heading
                font.pixelSize: banner.wide ? 44 : (banner.compact ? 20 : 24)
                font.weight: Theme.headingWeight
                font.capitalization: Font.AllUppercase
                wrapMode: Text.WordWrap
                horizontalAlignment: Text.AlignLeft
                Accessible.ignored: true
            }

            GridLayout {
                id: headline
                Layout.fillWidth: true
                columns: banner.wide ? 1 : 3
                columnSpacing: 10
                rowSpacing: 0

                Text {
                    id: valueText
                    objectName: "bannerValue"
                    // Beside a unit, the number gets at most two thirds; a long
                    // word shrinks to fit. Measured from the banner, whose width
                    // does not depend on this text.
                    readonly property real room: (banner.width - 2 * banner.pad)
                        * (banner.wide || banner.unit === "" ? 1 : 0.66)
                    Layout.minimumWidth: 0
                    Layout.preferredWidth: Math.min(implicitWidth, room)
                    Layout.maximumWidth: room
                    Layout.alignment: Qt.AlignBottom
                    text: banner.shownValue
                    color: banner.inkColor
                    font.family: Theme.display
                    font.pixelSize: banner.wide ? 220 : (banner.compact ? 68 : 116)
                    font.weight: Font.Bold
                    font.italic: true
                    font.capitalization: Font.AllUppercase
                    fontSizeMode: Text.HorizontalFit
                    minimumPixelSize: 32
                    horizontalAlignment: Text.AlignLeft
                    rightPadding: 8
                    Accessible.ignored: true

                    // The hard drop shadow behind the numerals.
                    Text {
                        z: -1
                        x: Theme.mirrored ? -Theme.shadowPanel : Theme.shadowPanel
                        y: Theme.shadowPanel
                        width: valueText.width
                        height: valueText.height
                        text: valueText.text
                        color: banner.tone === "neutral" ? Theme.brightInk : Theme.cream
                        font: valueText.font
                        fontSizeMode: valueText.fontSizeMode
                        minimumPixelSize: valueText.minimumPixelSize
                        horizontalAlignment: valueText.horizontalAlignment
                        rightPadding: valueText.rightPadding
                        Accessible.ignored: true
                    }
                }

                Text {
                    visible: banner.unit !== ""
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    Layout.alignment: Qt.AlignBottom
                    bottomPadding: banner.wide ? 0 : (banner.compact ? 4 : 8)
                    text: banner.unit
                    color: banner.inkColor
                    font.family: Theme.heading
                    font.pixelSize: banner.wide ? 96 : (banner.compact ? 34 : 56)
                    font.weight: Theme.headingWeight
                    font.italic: Theme.leanHeadings
                    font.capitalization: Font.AllUppercase
                    fontSizeMode: Text.HorizontalFit
                    minimumPixelSize: 20
                    elide: Text.ElideRight
                    horizontalAlignment: Text.AlignLeft
                    Accessible.ignored: true
                }
            }

            Text {
                visible: banner.detail !== ""
                Layout.fillWidth: true
                Layout.topMargin: 4
                text: banner.detail
                color: banner.inkColor
                font.family: Theme.sans
                font.pixelSize: Theme.sizeBody
                font.weight: Font.Bold
                wrapMode: Text.WordWrap
                horizontalAlignment: Text.AlignLeft
                Accessible.ignored: true
            }

            ColumnLayout {
                id: slot
                Layout.fillWidth: true
                spacing: 10
            }
        }
    }
}
