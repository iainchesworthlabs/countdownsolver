// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick

// How hard a round is, as a labelled chip: "Difficulty  [Normal]". It asks the game for the
// rating itself (asynchronously) whenever what it rates changes, and shows nothing until the
// rating is known. `kind` is "numbers" (tiles, target), "letters" (subject is the rack) or
// "conundrum" (subject is the scramble). Numbers that cannot make the target exactly have no
// rating and say "No exact solution" instead; a rack or scramble with no rating shows nothing.
Item {
    id: root

    property string kind: "numbers"
    property var tiles: []
    property int target: 0
    // The rack or the scramble, lower-case.
    property string subject: ""
    // False while there is nothing solved to rate; clears the rating.
    property bool active: true

    // "easy", "normal", "hard" or "" (none).
    property string difficulty: ""
    // True once the game has answered for the current input.
    property bool settled: false
    property int requestId: -1

    readonly property string label: difficulty === "easy" ? qsTr("Easy")
                                  : difficulty === "normal" ? qsTr("Normal")
                                  : difficulty === "hard" ? qsTr("Hard")
                                  : (kind === "numbers" && settled ? qsTr("No exact solution") : "")
    readonly property string inputKey: kind + "|" + JSON.stringify(tiles) + "|" + target + "|"
                                       + subject + "|" + active

    visible: label !== ""
    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    function request() {
        requestId = -1
        difficulty = ""
        settled = false
        if (!active || typeof game === "undefined" || !game) {
            return
        }
        if (kind === "numbers") {
            if (!tiles || tiles.length === 0 || target <= 0) {
                return
            }
            requestId = game.rateNumbers(tiles, target)
        } else if (kind === "letters") {
            if (subject === "") {
                return
            }
            requestId = game.rateLetters(subject)
        } else {
            if (subject === "") {
                return
            }
            requestId = game.rateConundrum(subject)
        }
    }

    onInputKeyChanged: request()
    Component.onCompleted: request()

    Connections {
        target: game
        function onFinished(id, result) {
            if (id !== root.requestId) {
                return
            }
            root.difficulty = result.ok && result.difficulty ? String(result.difficulty) : ""
            root.settled = true
        }
    }

    Row {
        id: row
        spacing: 10
        SectionLabel {
            anchors.verticalCenter: parent.verticalCenter
            text: qsTr("Difficulty")
            Accessible.ignored: true
        }
        Chip {
            objectName: "ratingBadge"
            anchors.verticalCenter: parent.verticalCenter
            text: root.label
            tone: root.difficulty === "easy" ? "best"
                  : root.difficulty === "hard" ? "accent" : "neutral"
            Accessible.name: root.difficulty !== "" ? qsTr("Difficulty: %1").arg(root.label) : root.label
        }
    }
}
