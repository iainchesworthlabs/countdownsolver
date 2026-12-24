// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts

// Where a player works a conundrum while the clock runs: the scrambled tiles to tap, the line they
// spell, and Try it. This is the one round that checks as it goes: each try is checked at once. A
// correct try ends the round (answerReady fires at once); a wrong one shakes the line, says "Not it"
// and joins the list of tries. Nothing else about validity is shown.
//
// round: { type: "conundrum", scramble, tiles: [..], difficulty }
// snapshot(): { line: [tileIndex, ..], tries: ["word", ..] }
// answerReady({ solved, words: [tries..] })
Item {
    id: root

    property var round: null
    property bool active: true
    property bool concealed: false

    readonly property var tiles: round && round.tiles ? round.tiles : []
    readonly property string scramble: round && round.scramble ? round.scramble : ""
    readonly property int tileCount: tiles.length
    // The word list the round was made from ("" is the list in use). Only a Daily round names one.
    readonly property string language: round && round.language ? String(round.language) : ""
    // Words read in the direction of their own language, whatever the direction of the interface.
    readonly property bool mirrorTiles: language === "" ? Theme.mirrored
                                                        : ["ar", "he", "yi"].indexOf(language) >= 0
    property var line: []
    property var tries: []
    property bool ended: false
    // What the last try said ("Not it", "Use all the letters"), or "".
    property string message: ""

    readonly property string lineWord: wordOf(line)
    readonly property bool hasAnswer: tries.length > 0 || line.length > 0
    readonly property bool editable: active && !concealed && !ended

    signal changed()
    signal doneRequested()
    signal answerReady(var answer)

    // ---- layout numbers -------------------------------------------------------------------

    readonly property int gap: Theme.shadowControl + 4
    readonly property int pad: Metrics.compactIndex < 0 ? 18 : Metrics.pick(Metrics.cardPadding.value, 16)
    readonly property real tileHeight: Metrics.compactIndex < 0 ? 66 : Metrics.conundrumTile.h[Metrics.compactIndex]
    readonly property real maxTileWidth: Metrics.compactIndex < 0 ? 58 : Metrics.conundrumTile.w[Metrics.compactIndex]
    readonly property real room: Math.max(0, width - 2 * pad - 2 * Theme.focusRingOutset)
    readonly property int columns: {
        const count = Math.max(1, tileCount)
        const fit = Math.max(1, Math.floor((room + gap) / (Theme.touchTarget + gap)))
        return count <= fit ? count : Math.ceil(count / Math.ceil(count / fit))
    }
    readonly property real tileWidth: Math.min(maxTileWidth,
        Math.max(Theme.touchTarget, Math.floor((room - (columns - 1) * gap) / columns)))
    readonly property int tileFont: Metrics.compactIndex < 0 ? 40 : Metrics.conundrumTile.font[Metrics.compactIndex]

    // ---- the answer -----------------------------------------------------------------------

    function wordOf(indices) {
        let word = ""
        for (let i = 0; i < indices.length; ++i) {
            word += String(tiles[indices[i]] || "")
        }
        return word.toLowerCase()
    }

    function isUsed(index) {
        return line.indexOf(index) >= 0
    }

    function say(text) {
        message = text
        if (text !== "") {
            announcer.say(text)
        }
    }

    function addTile(index) {
        if (!editable || index < 0 || index >= tileCount || isUsed(index)) {
            return false
        }
        line = line.concat([index])
        message = ""
        Feedback.play("pick")
        changed()
        return true
    }

    function removeAt(position) {
        if (!editable || position < 0 || position >= line.length) {
            return
        }
        const next = line.slice()
        next.splice(position, 1)
        line = next
        message = ""
        Feedback.play("pick")
        changed()
    }

    function backspace() {
        if (line.length > 0) {
            removeAt(line.length - 1)
        }
    }

    function clearLine() {
        if (!editable || line.length === 0) {
            return
        }
        line = []
        message = ""
        changed()
    }

    function typeLetter(text) {
        const index = game.tileForTyped(tiles, line, text, language)
        if (index < 0) {
            Feedback.play("reject")
            return
        }
        addTile(index)
    }

    // Checks the line as a try. A correct one ends the round on the spot.
    function tryIt() {
        if (!editable || line.length === 0) {
            return
        }
        const word = lineWord
        const checked = game.checkConundrum(scramble, word, language)
        if (checked.correct) {
            tries = tries.concat([word])
            ended = true
            message = ""
            Feedback.play("exact")
            changed()
            _emit(true)
            return
        }
        if (checked.fault === "tooShort") {
            // Not a try yet: the line stays so the player can add the rest.
            say(qsTr("Use all the letters"))
            Feedback.play("reject")
            shake()
            return
        }
        tries = tries.concat([word])
        line = []
        say(qsTr("Not it"))
        Feedback.play("reject")
        shake()
        changed()
    }

    function shake() {
        shakeAnimation.stop()
        if (Motion.enabled) {
            shakeAnimation.start()
        }
    }

    // ---- the round's interface ------------------------------------------------------------

    property bool _emitted: false

    function _emit(solved) {
        if (_emitted) {
            return
        }
        _emitted = true
        answerReady({ solved: solved, words: tries.slice() })
    }

    // The round is over without a solution.
    function finish() {
        if (ended) {
            return
        }
        ended = true
        _emit(false)
    }

    function snapshot() {
        return { line: line.slice(), tries: tries.slice() }
    }

    function restore(state) {
        const saved = state || {}
        const next = []
        const source = saved.line ? Array.from(saved.line) : []
        for (let i = 0; i < source.length; ++i) {
            const index = Number(source[i])
            if (Number.isInteger(index) && index >= 0 && index < tileCount && next.indexOf(index) < 0) {
                next.push(index)
            }
        }
        line = next
        tries = saved.tries ? Array.from(saved.tries).map(String) : []
        message = ""
    }

    onActiveChanged: {
        if (active) {
            forceActiveFocus()
        }
    }
    Component.onCompleted: {
        if (active) {
            forceActiveFocus()
        }
    }

    focus: true
    activeFocusOnTab: false

    Keys.onPressed: event => {
        if (!editable) {
            return
        }
        if (event.key === Qt.Key_Backspace) {
            backspace()
            event.accepted = true
        } else if (event.key === Qt.Key_Escape) {
            clearLine()
            event.accepted = true
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            tryIt()
            event.accepted = true
        } else if (event.text.length > 0
                   && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))
                   && event.text.toLowerCase() !== event.text.toUpperCase()) {
            typeLetter(event.text)
            event.accepted = true
        }
    }

    // ---- the view -------------------------------------------------------------------------

    LiveRegion { id: announcer }

    Flickable {
        anchors.fill: parent
        contentWidth: width
        contentHeight: column.implicitHeight + 2 * Theme.focusRingOutset
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        ColumnLayout {
            id: column
            x: root.pad
            y: Theme.focusRingOutset
            width: Math.max(0, root.width - 2 * root.pad)
            spacing: Metrics.compactIndex < 0 ? 16 : 12

            // The line the player is spelling.
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    text: qsTr("Your try")
                    color: Theme.faint
                    font.family: Theme.sans
                    font.pixelSize: Theme.sizeLabel
                    font.weight: Font.Bold
                    font.letterSpacing: Theme.labelTracking
                    font.capitalization: Font.AllUppercase
                    Accessible.ignored: true
                }

                GridLayout {
                    id: lineGrid
                    objectName: "answerLine"
                    LayoutMirroring.enabled: root.mirrorTiles
                    LayoutMirroring.childrenInherit: true
                    Layout.alignment: Qt.AlignHCenter
                    columns: root.columns
                    columnSpacing: root.gap
                    rowSpacing: root.gap
                    Accessible.role: Accessible.Grouping
                    Accessible.name: qsTr("Your try")

                    transform: Translate { id: shiver; x: 0 }

                    SequentialAnimation {
                        id: shakeAnimation
                        NumberAnimation { target: shiver; property: "x"; to: -Motion.shakeDistance; duration: Motion.shake / 4 }
                        NumberAnimation { target: shiver; property: "x"; to: Motion.shakeDistance; duration: Motion.shake / 2 }
                        NumberAnimation { target: shiver; property: "x"; to: 0; duration: Motion.shake / 4 }
                    }

                    Repeater {
                        model: root.tileCount
                        delegate: Tile {
                            objectName: "lineTile" + index
                            Layout.preferredWidth: root.tileWidth
                            Layout.preferredHeight: root.tileHeight
                            fontSize: root.tileFont
                            mono: false
                            leftPadding: 2
                            rightPadding: 2
                            label: !root.concealed && index < root.line.length
                                   ? String(root.tiles[root.line[index]]) : ""
                            interactive: root.editable && index < root.line.length
                            Accessible.description: filled ? qsTr("Tap to remove") : ""
                            onClicked: root.removeAt(index)
                        }
                    }
                }

                // What the last try said. Also announced, through the live region.
                Text {
                    objectName: "tryMessage"
                    Layout.fillWidth: true
                    visible: root.message !== ""
                    text: root.message
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    color: Theme.ink
                    font.family: Theme.heading
                    font.pixelSize: Theme.sizeBody + 4
                    font.weight: Theme.headingWeight
                    font.capitalization: Font.AllUppercase
                    Accessible.ignored: true
                }
            }

            // The scrambled tiles.
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    text: qsTr("Scrambled")
                    color: Theme.faint
                    font.family: Theme.sans
                    font.pixelSize: Theme.sizeLabel
                    font.weight: Font.Bold
                    font.letterSpacing: Theme.labelTracking
                    font.capitalization: Font.AllUppercase
                    Accessible.ignored: true
                }

                GridLayout {
                    objectName: "scramble"
                    LayoutMirroring.enabled: root.mirrorTiles
                    LayoutMirroring.childrenInherit: true
                    Layout.alignment: Qt.AlignHCenter
                    columns: root.columns
                    columnSpacing: root.gap
                    rowSpacing: root.gap
                    Accessible.role: Accessible.Grouping
                    Accessible.name: qsTr("Scrambled")

                    Repeater {
                        model: root.tileCount
                        delegate: Tile {
                            objectName: "scrambleTile" + index
                            Layout.preferredWidth: root.tileWidth
                            Layout.preferredHeight: root.tileHeight
                            fontSize: root.tileFont
                            mono: false
                            leftPadding: 2
                            rightPadding: 2
                            label: root.concealed ? "" : String(root.tiles[index])
                            placed: !root.concealed && root.isUsed(index)
                            interactive: root.editable && !root.concealed
                            onClicked: root.addTile(index)
                        }
                    }
                }
            }

            // The actions.
            GridLayout {
                Layout.fillWidth: true
                columns: 3
                columnSpacing: 10
                rowSpacing: 10

                FlatButton {
                    objectName: "doneButton"
                    Layout.fillWidth: true
                    implicitHeight: Metrics.touchSize(Metrics.pick(Metrics.actionButton.size, 46))
                    text: qsTr("Done")
                    enabled: root.editable
                    onClicked: root.doneRequested()
                }
                FlatButton {
                    objectName: "backspaceButton"
                    implicitHeight: Metrics.touchSize(Metrics.pick(Metrics.actionButton.size, 46))
                    text: "←"
                    Accessible.name: qsTr("Backspace")
                    enabled: root.editable && root.line.length > 0
                    onClicked: root.backspace()
                }
                FlatButton {
                    objectName: "clearButton"
                    Layout.fillWidth: true
                    implicitHeight: Metrics.touchSize(Metrics.pick(Metrics.actionButton.size, 46))
                    text: qsTr("Clear")
                    enabled: root.editable && root.line.length > 0
                    onClicked: root.clearLine()
                }
                FlatButton {
                    objectName: "tryButton"
                    Layout.columnSpan: 3
                    Layout.fillWidth: true
                    implicitHeight: Metrics.touchSize(Metrics.pick(Metrics.solveButton.size, 52))
                    primary: true
                    text: qsTr("Try it")
                    enabled: root.editable && root.line.length > 0
                    onClicked: root.tryIt()
                }
            }

            // The tries so far, plain.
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
                    Accessible.ignored: true
                }
                Flow {
                    Layout.fillWidth: true
                    spacing: 8
                    Repeater {
                        model: root.tries
                        delegate: Chip {
                            objectName: "try" + index
                            text: modelData
                        }
                    }
                }
            }
        }
    }
}
