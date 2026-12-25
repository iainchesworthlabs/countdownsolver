// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// What a letters round shows when it ends: the player's word, whether it counts and why not, its
// points, then the coaching: the longest words, and how many words there were of each length.
// Coaching never changes the score.
//
// round: { type: "letters", rack, tiles, rackSize, difficulty }; answer: { word }
Item {
    id: root

    property var round: null
    property var answer: null
    // The word list the round was made from ("" is the list in use). Only a Daily round names one.
    readonly property string language: round && round.language ? String(round.language) : ""
    // Words read in the direction of their own language, whatever the direction of the interface.
    readonly property bool mirrorTiles: language === "" ? Theme.mirrored
                                                        : ["ar", "he", "yi"].indexOf(language) >= 0

    // { valid, length, points, fault }, set when the reveal is made.
    property var check: ({ valid: false, length: 0, points: 0, fault: "" })
    // The coaching, once it arrives: { longest, maxLen, groups } (null until then).
    property var coaching: null
    property bool coachingFailed: false
    readonly property bool settled: coaching !== null || coachingFailed
    readonly property int points: check.points
    readonly property string word: answer && answer.word ? String(answer.word) : ""
    readonly property bool counts: word !== "" && check.valid
    readonly property bool isBest: counts && coaching !== null && check.length >= coaching.maxLen
    // The length whose words are open, or -1.
    property int openLength: -1
    readonly property int wordCap: 60

    signal scored(var summary)
    signal openInSolve(string text)

    property int _requestId: -1
    property bool _scoredEmitted: false

    function faultText(fault) {
        switch (fault) {
        case "tooShort":
            return qsTr("Too short: a word must have 3 letters or more.")
        case "notOnRack":
            return qsTr("It uses a letter that is not on the rack, or it uses a letter too many times.")
        case "notInWordList":
            return qsTr("It is not in the word list.")
        case "unrecognised":
            return qsTr("It has a character this language does not use.")
        default:
            return qsTr("It is not correct.")
        }
    }

    function begin() {
        const rack = round && round.rack ? String(round.rack) : ""
        check = word === "" ? { valid: false, length: 0, points: 0, fault: "" }
                            : game.checkWord(rack, word, language)
        if (!_scoredEmitted) {
            _scoredEmitted = true
            scored({
                type: "letters",
                points: check.points,
                maxPoints: round && round.rackSize ? 2 * round.rackSize : game.maxPoints("letters"),
                wordLength: check.valid ? check.length : 0,
                exact: false
            })
        }
        _requestId = game.revealLetters(rack, language)
    }

    Component.onCompleted: begin()

    Connections {
        target: game
        function onFinished(id, result) {
            if (id !== root._requestId) {
                return
            }
            if (result.ok === false) {
                root.coachingFailed = true
                return
            }
            root.coaching = {
                longest: result.longest || [],
                maxLen: result.maxLen || 0,
                groups: result.groups || []
            }
        }
    }

    function openGroupWords() {
        if (!coaching || openLength < 0) {
            return []
        }
        for (let i = 0; i < coaching.groups.length; ++i) {
            if (coaching.groups[i].len === openLength) {
                return coaching.groups[i].words || []
            }
        }
        return []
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
                id: banner
                objectName: "verdict"
                Layout.fillWidth: true
                compact: true
                tone: root.isBest ? "success" : (root.counts ? "close" : "neutral")
                kicker: root.word === "" ? qsTr("No word")
                      : root.isBest ? qsTr("Best possible")
                      : root.counts ? qsTr("It counts")
                      : qsTr("Not correct")
                value: String(root.points)
                unit: root.points === 1 ? qsTr("point") : qsTr("points")
                detail: root.word === "" ? qsTr("You did not enter a word.")
                      : root.counts ? qsTr("Your word: %1").arg(root.word.toUpperCase())
                      : qsTr("Your word: %1. %2").arg(root.word.toUpperCase()).arg(root.faultText(root.check.fault))
                Component.onCompleted: land()
            }

            // The word as tiles.
            Flow {
                objectName: "wordTiles"
                LayoutMirroring.enabled: root.mirrorTiles
                LayoutMirroring.childrenInherit: true
                Layout.fillWidth: true
                visible: root.word !== ""
                spacing: 6
                Repeater {
                    model: root.word.toUpperCase().split("")
                    delegate: Tile {
                        width: 44
                        height: 52
                        mono: false
                        fontSize: 28
                        leftPadding: 2
                        rightPadding: 2
                        label: modelData
                    }
                }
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
                    text: qsTr("The solver finds the best words…")
                    color: Theme.muted
                    font.family: Theme.sans
                    font.pixelSize: Theme.sizeBody
                    wrapMode: Text.WordWrap
                }
            }

            // The longest words.
            ColumnLayout {
                objectName: "longestWords"
                Layout.fillWidth: true
                visible: root.coaching !== null
                spacing: 8

                Text {
                    Layout.fillWidth: true
                    text: root.coaching && root.coaching.longest.length === 0
                          ? qsTr("You cannot make a word from this rack.")
                          : qsTr("Longest: %n letter(s)", "", root.coaching ? root.coaching.maxLen : 0)
                    color: Theme.faint
                    font.family: Theme.sans
                    font.pixelSize: Theme.sizeLabel
                    font.weight: Font.Bold
                    font.letterSpacing: Theme.labelTracking
                    font.capitalization: Font.AllUppercase
                    wrapMode: Text.WordWrap
                }
                Flow {
                    Layout.fillWidth: true
                    spacing: 8
                    Repeater {
                        model: root.coaching ? root.coaching.longest : []
                        delegate: Chip {
                            tone: "best"
                            text: modelData
                        }
                    }
                }
            }

            // How many words of each length.
            ColumnLayout {
                objectName: "lengthGroups"
                Layout.fillWidth: true
                visible: root.coaching !== null && root.coaching.groups.length > 0
                spacing: 8

                Text {
                    text: qsTr("Words by length")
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
                        model: root.coaching ? root.coaching.groups : []
                        delegate: Chip {
                            objectName: "group" + modelData.len
                            interactive: true
                            implicitHeight: Metrics.touchSize(44)
                            text: qsTr("%n letter(s)", "", modelData.len)
                            detail: String(modelData.count)
                            tone: root.openLength === modelData.len ? "accent" : "neutral"
                            Accessible.name: qsTr("%n letter(s)", "", modelData.len) + ", "
                                             + qsTr("%n word(s)", "", modelData.count)
                            Accessible.checkable: true
                            Accessible.checked: root.openLength === modelData.len
                            onClicked: root.openLength = root.openLength === modelData.len ? -1 : modelData.len
                        }
                    }
                }

                Flow {
                    objectName: "groupWords"
                    Layout.fillWidth: true
                    visible: root.openLength >= 0
                    spacing: 6
                    Repeater {
                        model: root.openLength >= 0 ? root.openGroupWords().slice(0, root.wordCap) : []
                        delegate: Chip {
                            fontSize: 16
                            implicitHeight: 32
                            text: modelData
                        }
                    }
                }
                Text {
                    objectName: "groupMore"
                    Layout.fillWidth: true
                    readonly property int extra: root.openLength >= 0
                                                 ? root.openGroupWords().length - root.wordCap : 0
                    visible: extra > 0
                    text: qsTr("and %n more", "", extra)
                    color: Theme.muted
                    font.family: Theme.sans
                    font.pixelSize: Theme.sizeBody
                }
            }

            FlatButton {
                objectName: "openInSolve"
                // Solve uses the list in use, which can lack the letters of a Daily round.
                visible: (solver.dictionariesReady, game.solvesLanguage(root.language))
                Layout.fillWidth: true
                implicitHeight: Metrics.touchSize(Metrics.pick(Metrics.actionButton.size, 46))
                text: qsTr("Open in Solve")
                onClicked: root.openInSolve(root.round && root.round.rack ? String(root.round.rack) : "")
            }
        }
    }
}
