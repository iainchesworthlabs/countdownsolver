// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts

// The Daily result as something to send: a violet card with the set, the score and one mark for
// each round, drawn on the result screen and rendered to an image from there. `shareText` is the
// same content as text.
//
// It never holds letters, numbers, words or working, and no name or identifier. A mark says the
// kind of round and how it went by its shape (a tick, a half, a dash) as well as by its colour.
Item {
    id: card

    property int number: 0
    property string dateText: ""
    // The language the set was made in, as a short code ("EN").
    property string language: ""
    property int total: 0
    property int maximum: 0
    // [{ kind: "letters" | "numbers" | "conundrum", state: "full" | "some" | "none" }, ...]
    property var marks: []
    property int streak: 0
    // "", or the clock setting when it was not 30 seconds on every round.
    property string clockNote: ""

    readonly property string link: "https://iainchesworthlabs.com/countdownsolver/"

    function kindSymbol(kind) {
        return kind === "numbers" ? "#" : kind === "conundrum" ? "?" : "A"
    }
    function stateSymbol(state) {
        return state === "full" ? "●" : state === "some" ? "◐" : "○"
    }
    function stateWord(state) {
        return state === "full" ? qsTr("full points") : state === "some" ? qsTr("some points") : qsTr("no points")
    }
    function kindWord(kind) {
        return kind === "numbers" ? qsTr("Numbers") : kind === "conundrum" ? qsTr("Conundrum") : qsTr("Letters")
    }

    readonly property string markLine: {
        const parts = []
        for (const m of marks) parts.push(kindSymbol(m.kind) + stateSymbol(m.state))
        return parts.join(" ")
    }

    readonly property string shareText: {
        const lines = [qsTr("Countdown Solver Daily #%1 · %2 · %3").arg(number).arg(dateText).arg(language),
                       qsTr("%1/%2").arg(total).arg(maximum),
                       markLine]
        if (streak > 0) lines.push(qsTr("%n day streak", "", streak))
        if (clockNote !== "") lines.push(clockNote)
        lines.push(link)
        return lines.join("\n")
    }

    implicitWidth: 340
    implicitHeight: column.implicitHeight + 2 * Theme.pad + Theme.shadowPanel

    Accessible.role: Accessible.Graphic
    Accessible.name: qsTr("Result card: %1 out of %2 points").arg(total).arg(maximum)

    ArcadeSurface {
        anchors.fill: parent
        anchors.rightMargin: Theme.shadowPanel
        anchors.bottomMargin: Theme.shadowPanel
        fill: Theme.violet
        shadowOffset: Theme.shadowPanel

        ColumnLayout {
            id: column
            anchors.fill: parent
            anchors.margins: Theme.pad
            spacing: 8

            Text {
                objectName: "cardTitle"
                Layout.fillWidth: true
                text: qsTr("Countdown Solver Daily")
                color: Theme.violetInk
                font.family: Theme.heading
                font.pixelSize: 24
                font.weight: Theme.headingWeight
                font.italic: Theme.leanHeadings
                font.capitalization: Font.AllUppercase
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: 14
                horizontalAlignment: Text.AlignLeft
                elide: Text.ElideRight
                Accessible.ignored: true
            }
            Text {
                Layout.fillWidth: true
                text: "#" + card.number + " · " + card.dateText + " · " + card.language
                color: Theme.violetInk
                font.family: Theme.sans
                font.pixelSize: Theme.sizeSmall
                font.weight: Font.Bold
                horizontalAlignment: Text.AlignLeft
                Accessible.ignored: true
            }

            // Numerals read left to right in every language.
            Text {
                Layout.alignment: Qt.AlignLeft
                text: "‎" + card.total + "/" + card.maximum + "‎"
                color: Theme.lime
                font.family: Theme.display
                font.pixelSize: 72
                font.weight: Font.Bold
                font.italic: true
                Accessible.ignored: true
            }

            Row {
                objectName: "cardMarks"
                spacing: 8
                Repeater {
                    model: card.marks
                    delegate: ArcadeSurface {
                        objectName: "cardMark" + index
                        width: 52
                        height: 52
                        shadowOffset: 0
                        outlineWidth: Theme.outlineThin
                        outlineColor: Theme.brightInk
                        fill: modelData.state === "full" ? Theme.lime
                              : modelData.state === "some" ? Theme.pink : "transparent"
                        dashed: modelData.state === "none"
                        Accessible.role: Accessible.StaticText
                        Accessible.name: card.kindWord(modelData.kind) + ": " + card.stateWord(modelData.state)

                        // The kind of round...
                        Text {
                            anchors.centerIn: parent
                            anchors.verticalCenterOffset: -6
                            text: card.kindSymbol(modelData.kind)
                            color: modelData.state === "none" ? Theme.violetInk : Theme.brightInk
                            font.family: Theme.display
                            font.pixelSize: 24
                            font.weight: Font.Bold
                            Accessible.ignored: true
                        }
                        // ...and how it went: a tick, a half bar or a dash.
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: 6
                            height: 5
                            width: modelData.state === "full" ? 30 : modelData.state === "some" ? 15 : 6
                            color: modelData.state === "none" ? Theme.violetInk : Theme.brightInk
                        }
                    }
                }
            }

            Text {
                Layout.fillWidth: true
                visible: card.streak > 0
                text: qsTr("%n day streak", "", card.streak)
                color: Theme.violetInk
                font.family: Theme.heading
                font.pixelSize: 20
                font.weight: Theme.headingWeight
                horizontalAlignment: Text.AlignLeft
                Accessible.ignored: true
            }
            Text {
                Layout.fillWidth: true
                visible: card.clockNote !== ""
                text: card.clockNote
                color: Theme.violetInk
                font.family: Theme.sans
                font.pixelSize: Theme.sizeSmall
                font.weight: Font.Bold
                horizontalAlignment: Text.AlignLeft
                Accessible.ignored: true
            }
            Text {
                Layout.fillWidth: true
                text: card.link
                color: Theme.violetInk
                font.family: Theme.sans
                font.pixelSize: 12
                horizontalAlignment: Text.AlignLeft
                elide: Text.ElideRight
                Accessible.ignored: true
            }
        }
    }
}
