// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts

// Where a player builds a letters answer while the clock runs: the rack as tiles to tap, the answer
// line above it, Keep to set a word aside, Clear, Backspace and Done. Nothing here says whether a
// word is any good; that waits for the reveal.
//
// round: { type: "letters", rack, tiles: [..], rackSize, difficulty }
// snapshot(): { line: [tileIndex, ..], kept: "word" or "" }
// answerReady({ word, kept }): `word` is the one submitted, in lower case.
Item {
    id: root

    property var round: null
    property bool active: true
    property bool concealed: false

    readonly property var tiles: round && round.tiles ? round.tiles : []
    readonly property int rackSize: tiles.length
    // The word list the round was made from ("" is the list in use). Only a Daily round names one.
    readonly property string language: round && round.language ? String(round.language) : ""
    // Words read in the direction of their own language, whatever the direction of the interface.
    readonly property bool mirrorTiles: language === "" ? Theme.mirrored
                                                        : ["ar", "he", "yi"].indexOf(language) >= 0
    // Indices into `tiles`, in the order the player picked them.
    property var line: []
    // A word set aside while the player keeps looking.
    property string kept: ""
    // True once finish() has been called: input has ended.
    property bool ended: false
    // True while the player is choosing between the kept word and the word on the line.
    property bool choosing: false

    readonly property string lineWord: wordOf(line)
    readonly property bool hasAnswer: line.length > 0 || kept !== ""
    readonly property bool editable: active && !concealed && !ended

    signal changed()
    signal doneRequested()
    signal answerReady(var answer)

    // ---- layout numbers -------------------------------------------------------------------

    readonly property int gap: Theme.shadowControl + 4
    readonly property int pad: Metrics.compactIndex < 0 ? 18 : Metrics.pick(Metrics.cardPadding.value, 16)
    readonly property real tileHeight: Metrics.pick(Metrics.rackTile.size, 58) + (Metrics.compactIndex < 0 ? 6 : 0)
    readonly property real maxTileWidth: Math.max(Theme.touchTarget, tileHeight)
    readonly property real room: Math.max(0, width - 2 * pad - 2 * Theme.focusRingOutset)
    // Tiles keep at least the touch size, so a long rack on a narrow screen takes two rows.
    readonly property int columns: {
        const count = Math.max(1, rackSize)
        const fit = Math.max(1, Math.floor((room + gap) / (Theme.touchTarget + gap)))
        return count <= fit ? count : Math.ceil(count / Math.ceil(count / fit))
    }
    readonly property real tileWidth: Math.min(maxTileWidth,
        Math.max(Theme.touchTarget, Math.floor((room - (columns - 1) * gap) / columns)))
    readonly property int tileFont: Metrics.pick(Metrics.rackTile.font, 36)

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

    function addTile(index) {
        if (!editable || index < 0 || index >= rackSize || isUsed(index)) {
            return false
        }
        line = line.concat([index])
        Feedback.play("pick")
        changed()
        return true
    }

    // Takes back the tile at `position` on the line.
    function removeAt(position) {
        if (!editable || position < 0 || position >= line.length) {
            return
        }
        const next = line.slice()
        next.splice(position, 1)
        line = next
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
        changed()
    }

    // Sets the word on the line aside and starts a new one.
    function keepWord() {
        if (!editable || line.length === 0) {
            return
        }
        kept = lineWord
        line = []
        Feedback.play("combine")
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

    // ---- the round's interface ------------------------------------------------------------

    property bool _emitted: false

    function _emit(word) {
        if (_emitted) {
            return
        }
        _emitted = true
        choosing = false
        answerReady({ word: word, kept: kept })
    }

    // Ends input. With a kept word and a different word on the line, the player chooses between
    // them first (neither is marked); otherwise the one there is, or none, is the answer.
    function finish() {
        if (ended) {
            return
        }
        ended = true
        if (kept !== "" && lineWord !== "" && kept !== lineWord) {
            choosing = true
            Feedback.play("tick")
            return
        }
        _emit(lineWord !== "" ? lineWord : kept)
    }

    function snapshot() {
        return { line: line.slice(), kept: kept }
    }

    function restore(state) {
        const saved = state || {}
        const next = []
        const source = saved.line ? Array.from(saved.line) : []
        for (let i = 0; i < source.length; ++i) {
            const index = Number(source[i])
            if (Number.isInteger(index) && index >= 0 && index < rackSize && next.indexOf(index) < 0) {
                next.push(index)
            }
        }
        line = next
        kept = typeof saved.kept === "string" ? saved.kept : ""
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
        if (!editable || choosing) {
            return
        }
        if (event.key === Qt.Key_Backspace) {
            backspace()
            event.accepted = true
        } else if (event.key === Qt.Key_Escape) {
            clearLine()
            event.accepted = true
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            doneRequested()
            event.accepted = true
        } else if (event.text.length > 0
                   && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))
                   && event.text.toLowerCase() !== event.text.toUpperCase()) {
            typeLetter(event.text)
            event.accepted = true
        }
    }

    // ---- the view -------------------------------------------------------------------------

    Flickable {
        id: scroller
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

            // The answer line: one slot per tile, filled from the start. Tap a letter to remove it.
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 8
                visible: !root.choosing

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    Text {
                        text: qsTr("Your word")
                        color: Theme.faint
                        font.family: Theme.sans
                        font.pixelSize: Theme.sizeLabel
                        font.weight: Font.Bold
                        font.letterSpacing: Theme.labelTracking
                        font.capitalization: Font.AllUppercase
                        Accessible.ignored: true
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        objectName: "lineLength"
                        text: qsTr("%n letter(s)", "", root.line.length)
                        color: Theme.muted
                        font.family: Theme.sans
                        font.pixelSize: Theme.sizeLabel
                        font.weight: Font.Bold
                        Accessible.ignored: true
                    }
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
                    Accessible.name: qsTr("Your word")

                    Repeater {
                        model: root.rackSize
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
            }

            // Kept word.
            RowLayout {
                objectName: "keptRow"
                Layout.fillWidth: true
                visible: root.kept !== "" && !root.concealed && !root.choosing
                spacing: 10
                Text {
                    text: qsTr("Kept")
                    color: Theme.faint
                    font.family: Theme.sans
                    font.pixelSize: Theme.sizeLabel
                    font.weight: Font.Bold
                    font.letterSpacing: Theme.labelTracking
                    font.capitalization: Font.AllUppercase
                    Accessible.ignored: true
                }
                Chip {
                    objectName: "keptWord"
                    text: root.kept
                    Accessible.name: qsTr("Kept word: %1").arg(root.kept)
                }
                Item { Layout.fillWidth: true }
            }

            // The rack.
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 8
                visible: !root.choosing

                Text {
                    text: qsTr("Rack")
                    color: Theme.faint
                    font.family: Theme.sans
                    font.pixelSize: Theme.sizeLabel
                    font.weight: Font.Bold
                    font.letterSpacing: Theme.labelTracking
                    font.capitalization: Font.AllUppercase
                    Accessible.ignored: true
                }

                GridLayout {
                    objectName: "rack"
                    LayoutMirroring.enabled: root.mirrorTiles
                    LayoutMirroring.childrenInherit: true
                    Layout.alignment: Qt.AlignHCenter
                    columns: root.columns
                    columnSpacing: root.gap
                    rowSpacing: root.gap
                    Accessible.role: Accessible.Grouping
                    Accessible.name: qsTr("Rack")

                    Repeater {
                        model: root.rackSize
                        delegate: Tile {
                            objectName: "rackTile" + index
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
                visible: !root.choosing
                columns: 3
                columnSpacing: 10
                rowSpacing: 10

                FlatButton {
                    objectName: "keepButton"
                    Layout.fillWidth: true
                    implicitHeight: Metrics.touchSize(Metrics.pick(Metrics.actionButton.size, 46))
                    text: qsTr("Keep")
                    Accessible.description: qsTr("Set this word aside and keep looking")
                    enabled: root.editable && root.line.length > 0
                    onClicked: root.keepWord()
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
                    objectName: "doneButton"
                    Layout.columnSpan: 3
                    Layout.fillWidth: true
                    implicitHeight: Metrics.touchSize(Metrics.pick(Metrics.solveButton.size, 52))
                    primary: true
                    text: qsTr("Done")
                    enabled: root.editable
                    onClicked: root.doneRequested()
                }
            }

            // Which of two words to submit. Neither is marked.
            ColumnLayout {
                objectName: "chooser"
                Layout.fillWidth: true
                visible: root.choosing
                spacing: 12

                Text {
                    Layout.fillWidth: true
                    text: qsTr("Which word do you want to submit?")
                    wrapMode: Text.WordWrap
                    color: Theme.ink
                    font.family: Theme.sans
                    font.pixelSize: Theme.sizeBody
                    font.weight: Font.Bold
                    Accessible.role: Accessible.StaticText
                }
                FlatButton {
                    objectName: "chooseKept"
                    Layout.fillWidth: true
                    implicitHeight: Metrics.touchSize(Metrics.pick(Metrics.solveButton.size, 52))
                    text: root.kept.toUpperCase()
                    Accessible.name: qsTr("Kept word: %1").arg(root.kept)
                    onClicked: root._emit(root.kept)
                }
                FlatButton {
                    objectName: "chooseLine"
                    Layout.fillWidth: true
                    implicitHeight: Metrics.touchSize(Metrics.pick(Metrics.solveButton.size, 52))
                    text: root.lineWord.toUpperCase()
                    Accessible.name: qsTr("Word on the line: %1").arg(root.lineWord)
                    onClicked: root._emit(root.lineWord)
                }
            }
        }
    }
}
