// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// What a conundrum shows when it ends: whether the player got it, the answer or answers, the
// player's tries. Nothing here changes the score.
//
// round: { type: "conundrum", scramble, tiles, difficulty }; answer: { solved, words }
Item {
    id: root

    property var round: null
    property var answer: null
    // The word list the round was made from ("" is the list in use). Only a Daily round names one.
    readonly property string language: round && round.language ? String(round.language) : ""

    // Every answer the dictionary has, once it arrives (null until then).
    property var answers: null
    property bool failed: false
    readonly property bool settled: answers !== null || failed
    readonly property bool solved: !!(answer && answer.solved)
    readonly property var tries: answer && answer.words ? Array.from(answer.words) : []
    readonly property int points: solved ? game.maxPoints("conundrum") : 0

    signal scored(var summary)
    signal openInSolve(string text)

    property int _requestId: -1

    Component.onCompleted: {
        scored({
            type: "conundrum",
            points: root.points,
            maxPoints: game.maxPoints("conundrum"),
            wordLength: 0,
            exact: false
        })
        _requestId = game.revealConundrum(round && round.scramble ? String(round.scramble) : "", language)
    }

    // The listed tries, for the tests.
    property alias triesRepeater: triesRepeater

    Connections {
        target: game
        function onFinished(id, result) {
            if (id !== root._requestId) {
                return
            }
            if (result.ok === false) {
                root.failed = true
                return
            }
            root.answers = result.answers || []
        }
    }

    Flickable {
        anchors.fill: parent
        contentWidth: width
        contentHeight: column.implicitHeight + 2 * Theme.focusRingOutset
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        ColumnLayout {
            id: column
            x: Theme.focusRingOutset
            y: Theme.focusRingOutset
            width: Math.max(0, root.width - 2 * Theme.focusRingOutset)
            spacing: Metrics.compactIndex < 0 ? 16 : 12

            ResultBanner {
                objectName: "verdict"
                Layout.fillWidth: true
                compact: true
                tone: root.solved ? "success" : "neutral"
                kicker: root.solved ? qsTr("Got it!") : qsTr("Not this time")
                value: String(root.points)
                unit: root.points === 1 ? qsTr("point") : qsTr("points")
                detail: root.tries.length === 0
                        ? qsTr("You did not try a word.")
                        : qsTr("%n try(s)", "", root.tries.length)
                Component.onCompleted: land()
            }

            RowLayout {
                Layout.fillWidth: true
                visible: !root.settled
                spacing: 10
                BusyIndicator {
                    running: !root.settled && Motion.enabled
                    implicitWidth: 32
                    implicitHeight: 32
                    Accessible.ignored: true
                }
                Text {
                    objectName: "working"
                    Layout.fillWidth: true
                    text: qsTr("The solver finds the answer…")
                    color: Theme.muted
                    font.family: Theme.sans
                    font.pixelSize: Theme.sizeBody
                    wrapMode: Text.WordWrap
                }
            }

            // The answer, or all of them.
            ColumnLayout {
                objectName: "answers"
                Layout.fillWidth: true
                visible: root.answers !== null && root.answers.length > 0
                spacing: 8

                Text {
                    text: root.answers && root.answers.length > 1 ? qsTr("The answers") : qsTr("The answer")
                    color: Theme.faint
                    font.family: Theme.sans
                    font.pixelSize: Theme.sizeLabel
                    font.weight: Font.Bold
                    font.letterSpacing: Theme.labelTracking
                    font.capitalization: Font.AllUppercase
                }
                Flow {
                    Layout.fillWidth: true
                    spacing: 8
                    Repeater {
                        model: root.answers ? root.answers : []
                        delegate: Chip {
                            tone: "best"
                            fontSize: 22
                            implicitHeight: 44
                            text: modelData
                        }
                    }
                }
            }

            // The player's tries, in order. Only the correct last one is marked.
            ColumnLayout {
                objectName: "triesList"
                Layout.fillWidth: true
                visible: root.tries.length > 0
                spacing: 8

                Text {
                    text: qsTr("Your tries")
                    color: Theme.faint
                    font.family: Theme.sans
                    font.pixelSize: Theme.sizeLabel
                    font.weight: Font.Bold
                    font.letterSpacing: Theme.labelTracking
                    font.capitalization: Font.AllUppercase
                }
                Flow {
                    Layout.fillWidth: true
                    spacing: 8
                    Repeater {
                        id: triesRepeater
                        model: root.tries
                        delegate: Chip {
                            objectName: "try" + index
                            text: modelData
                            detail: root.solved && index === root.tries.length - 1 ? qsTr("Correct") : ""
                        }
                    }
                }
            }

            FlatButton {
                objectName: "openInSolve"
                // Solve uses the list in use, which can lack the letters of a Daily round.
                visible: (solver.dictionariesReady, game.solvesLanguage(root.language))
                Layout.fillWidth: true
                implicitHeight: Metrics.touchSize(Metrics.pick(Metrics.actionButton.size, 46))
                text: qsTr("Open in Solve")
                onClicked: root.openInSolve(root.round && root.round.scramble ? String(root.round.scramble) : "")
            }
        }
    }
}
