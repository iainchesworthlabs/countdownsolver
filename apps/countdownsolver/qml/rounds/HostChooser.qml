// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Countdown

// Host's chooser: the player whose turn it is picks the tiles. For letters they pick vowels and
// consonants a tile at a time (or let the app fill the rest, or deal the whole rack); for numbers
// they pick how many large numbers (or leave it to chance). A conundrum needs no chooser.
//
// The owner calls begin() when the turn starts, and deals through the signals: `rackComplete`
// hands over a finished rack as a letters round; `dealLettersRequested` and `dealNumbersRequested`
// leave the dealing to the owner (it is asynchronous).
ColumnLayout {
    id: root

    // "letters" | "numbers"
    property string kind: "letters"
    // "Ann selects the letters".
    property string prompt: ""
    // The rack being built (see Game::rackState).
    property var rack: ({ tiles: [], size: 9, canVowel: true, canConsonant: true, complete: false, hasVowelRule: true })

    signal rackComplete(var round)
    signal dealLettersRequested()
    signal dealNumbersRequested(int largeCount)

    spacing: Theme.gap

    function begin() {
        if (kind === "letters") {
            game.beginRack()
            rack = game.rackState()
        }
    }

    function pickLetter(which) {
        if (game.pickLetter(which)) {
            Feedback.play("pick")
        } else {
            Feedback.play("reject")
        }
        afterRackChange()
    }

    function fillRest() {
        game.fillRack()
        afterRackChange()
    }

    function afterRackChange() {
        rack = game.rackState()
        if (rack.complete) {
            rackComplete(game.rackRound())
        }
    }

    Text {
        objectName: "chooserPrompt"
        Layout.fillWidth: true
        text: root.prompt
        color: Theme.ink
        font.family: Theme.heading
        font.pixelSize: Metrics.compactIndex < 0 ? Theme.sizeTitleWide : Theme.sizeTitle
        font.weight: Theme.headingWeight
        font.italic: Theme.leanHeadings
        font.capitalization: Font.AllUppercase
        wrapMode: Text.WordWrap
        horizontalAlignment: Text.AlignLeft
        Accessible.role: Accessible.Heading
        Accessible.name: text
    }

    // ---- letters: build the rack ----
    ColumnLayout {
        visible: root.kind === "letters"
        Layout.fillWidth: true
        spacing: Theme.gap

        Text {
            Layout.fillWidth: true
            text: root.rack.hasVowelRule
                  ? qsTr("Select vowels and consonants, one tile at a time.")
                  : qsTr("Deal the letters.")
            color: Theme.muted
            font.family: Theme.sans
            font.pixelSize: Theme.sizeBody
            wrapMode: Text.WordWrap
            horizontalAlignment: Text.AlignLeft
        }
        Flow {
            objectName: "rackSoFar"
            Layout.fillWidth: true
            spacing: 6
            Accessible.role: Accessible.Grouping
            Accessible.name: qsTr("Letters so far: %1").arg(root.rack.tiles.join(", "))
            Repeater {
                model: root.rack.size
                delegate: Tile {
                    width: Metrics.pick(Metrics.rackTile.size, 72)
                    height: width
                    kind: "letter"
                    mono: false
                    fontSize: Metrics.pick(Metrics.rackTile.font, 42)
                    label: index < root.rack.tiles.length ? root.rack.tiles[index] : ""
                    Accessible.ignored: label === ""
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            visible: root.rack.hasVowelRule
            spacing: Theme.gap
            ArcadeButton {
                objectName: "pickVowel"
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                text: qsTr("Vowel")
                enabled: root.rack.canVowel
                onClicked: root.pickLetter("vowel")
            }
            ArcadeButton {
                objectName: "pickConsonant"
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                text: qsTr("Consonant")
                enabled: root.rack.canConsonant
                onClicked: root.pickLetter("consonant")
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.gap
            ArcadeButton {
                objectName: "fillRest"
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                visible: root.rack.hasVowelRule
                text: qsTr("Fill the other tiles")
                onClicked: root.fillRest()
            }
            ArcadeButton {
                objectName: "dealForMe"
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                primary: true
                text: qsTr("Deal for me")
                onClicked: root.dealLettersRequested()
            }
        }
    }

    // ---- numbers: how many large tiles ----
    ColumnLayout {
        visible: root.kind === "numbers"
        Layout.fillWidth: true
        spacing: Theme.gap

        Text {
            Layout.fillWidth: true
            text: qsTr("How many large numbers (25, 50, 75, 100)? The others are small.")
            color: Theme.muted
            font.family: Theme.sans
            font.pixelSize: Theme.sizeBody
            wrapMode: Text.WordWrap
            horizontalAlignment: Text.AlignLeft
        }
        Flow {
            Layout.fillWidth: true
            spacing: Theme.gap
            Repeater {
                model: 5
                delegate: ArcadeButton {
                    objectName: "large_" + index
                    width: Math.max(Theme.touchTarget + 8, 64)
                    text: String(index)
                    Accessible.name: qsTr("%n large number(s)", "", index)
                    onClicked: root.dealNumbersRequested(index)
                }
            }
            ArcadeButton {
                objectName: "large_random"
                primary: true
                text: qsTr("Random")
                onClicked: root.dealNumbersRequested(-1)
            }
        }
    }
}
