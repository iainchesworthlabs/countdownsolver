// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Countdown

// Play: one round of any kind, or a whole game (letters, letters, numbers, letters, letters,
// numbers, conundrum). Choose a difficulty, set the round up, play it against the clock, read the
// coaching, go on. Finished rounds count towards the statistics.
Item {
    id: root

    // "menu" | "setup" | "dealing" | "round" | "summary" | "review"
    property string phase: "menu"
    // The kinds still to play, in order, and where we are in them.
    property var plan: []
    property int index: 0
    // One entry per finished round: { kind, round, answer, summary }.
    property var finished: []
    property var round: null
    property bool isGame: false
    // The set-up of a letters round is a rack built tile by tile.
    property var rack: ({ tiles: [], size: 9, canVowel: true, canConsonant: true, complete: false, hasVowelRule: true })
    property int reviewIndex: -1
    property string error: ""
    property int pendingDeal: 0

    // True from the moment a round is chosen until the player is back at the menu: the shell
    // hides its navigation so that nothing is left by accident.
    readonly property bool inGame: phase !== "menu"
    readonly property string difficulty: preferences ? preferences.difficulty : "normal"
    readonly property int clockSeconds: preferences ? preferences.clockSeconds : 30
    readonly property string currentKind: plan.length > index ? plan[index] : ""
    readonly property bool wide: Metrics.compactIndex < 0
    readonly property real sideMargin: Metrics.pick(Metrics.headerPadding.side, 24)

    readonly property var gamePlan: ["letters", "letters", "numbers", "letters", "letters", "numbers", "conundrum"]
    readonly property int gameMaximum: 4 * game.maxPoints("letters") + 2 * game.maxPoints("numbers")
                                       + game.maxPoints("conundrum")
    readonly property int total: {
        let sum = 0
        for (const f of finished) sum += f.summary ? f.summary.points : 0
        return sum
    }

    signal goHome()
    // A reveal asked to open its round in Solve: { type, tiles, target, text }.
    signal openInSolve(var request)

    function kindName(kind) {
        return kind === "numbers" ? qsTr("Numbers") : kind === "letters" ? qsTr("Letters") : qsTr("Conundrum")
    }

    function start(kinds, asGame) {
        plan = kinds
        isGame = asGame
        index = 0
        finished = []
        reviewIndex = -1
        beginSetup()
    }

    // The next round's set-up, or its deal at once where it needs no choices.
    function beginSetup() {
        round = null
        error = ""
        if (currentKind === "conundrum") {
            deal(game.dealConundrum(difficulty))
        } else {
            if (currentKind === "letters") {
                game.beginRack()
                rack = game.rackState()
            }
            phase = "setup"
        }
    }

    function deal(id) {
        pendingDeal = id
        phase = "dealing"
    }

    function pickLetter(kind) {
        if (game.pickLetter(kind)) {
            Feedback.play("pick")
        } else {
            Feedback.play("reject")
        }
        afterRackChange()
    }

    function fillRack() {
        game.fillRack()
        afterRackChange()
    }

    function afterRackChange() {
        rack = game.rackState()
        if (rack.complete) {
            round = game.rackRound()
            phase = "round"
        }
    }

    function roundFinished(summary) {
        finished = finished.concat([{ kind: currentKind, round: round, answer: player.answer, summary: summary }])
    }

    function next() {
        if (index + 1 < plan.length) {
            index += 1
            beginSetup()
        } else {
            phase = isGame ? "summary" : "menu"
            if (!isGame) {
                // One round: "One more" has already started the next one, so this is only "home".
                goHome()
            }
        }
    }

    // Ends the round now, as Done does (for the tests, and the Done key).
    function finishNow() {
        player.finishRound()
    }

    // The back button: a game asks first, a single round goes straight back.
    function requestLeave() {
        if (isGame) leaveSheet.open()
        else leave()
    }

    function leave() {
        // A deal still under way is dropped.
        pendingDeal = 0
        phase = "menu"
        finished = []
        round = null
    }

    Connections {
        target: game
        function onFinished(id, result) {
            if (id !== root.pendingDeal) {
                return
            }
            root.pendingDeal = 0
            if (!result.ok) {
                root.error = qsTr("The app cannot deal the round.")
                root.phase = "menu"
                return
            }
            root.round = result
            root.phase = "round"
        }
    }

    LiveRegion { id: live }

    // ---------------------------------------------------------------- the menu
    Flickable {
        id: menuFlick
        anchors.fill: parent
        visible: root.phase === "menu"
        contentWidth: width
        contentHeight: menuColumn.implicitHeight + 2 * root.sideMargin
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        ColumnLayout {
            id: menuColumn
            x: root.sideMargin
            y: root.sideMargin / 2
            width: Math.min(menuFlick.width - 2 * root.sideMargin - Theme.shadowPanel, 760)
            spacing: Metrics.pick(Metrics.cardSpacing.outer, 18)

            Text {
                Layout.fillWidth: true
                visible: root.error !== ""
                text: root.error
                color: Theme.ink
                font.family: Theme.sans
                wrapMode: Text.WordWrap
            }

            SectionLabel { text: qsTr("Difficulty") }
            SegControl {
                objectName: "difficulty"
                Layout.fillWidth: true
                stretch: true
                accessibleName: qsTr("Difficulty")
                options: [qsTr("Easy"), qsTr("Normal"), qsTr("Hard")]
                currentIndex: ["easy", "normal", "hard"].indexOf(root.difficulty)
                onActivated: index => { if (preferences) preferences.difficulty = ["easy", "normal", "hard"][index] }
            }
            Text {
                Layout.fillWidth: true
                text: qsTr("Difficulty changes the rounds that you get. It does not change the rules, the clock or the scores.")
                color: Theme.muted
                font.family: Theme.sans
                font.pixelSize: Theme.sizeSmall
                wrapMode: Text.WordWrap
                horizontalAlignment: Text.AlignLeft
            }

            SectionLabel { text: qsTr("One round") }
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.gap
                Repeater {
                    model: ["numbers", "letters", "conundrum"]
                    delegate: ArcadeButton {
                        objectName: "one_" + modelData
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.minimumWidth: 0
                        text: root.kindName(modelData)
                        iconName: modelData
                        fontSize: root.wide ? Theme.sizeButton : Theme.sizeBody
                        leftPadding: root.wide ? 16 : 6
                        rightPadding: root.wide ? 16 : 6
                        onClicked: root.start([modelData], false)
                    }
                }
            }

            SectionLabel { text: qsTr("A game") }
            ModeCard {
                objectName: "gameCard"
                Layout.fillWidth: true
                Layout.preferredHeight: 190
                heading: qsTr("Full game")
                summary: qsTr("Seven rounds: letters, letters, numbers, letters, letters, numbers and a conundrum. Up to %1 points.").arg(root.gameMaximum)
                tone: "play"
                headingSize: 56
                iconName: "play"
                onClicked: root.start(root.gamePlan, true)
            }
            Item { Layout.preferredHeight: 4 }
        }
    }

    // ---------------------------------------------------------------- set-up
    Flickable {
        id: setupFlick
        anchors.fill: parent
        visible: root.phase === "setup"
        contentWidth: width
        contentHeight: setupColumn.implicitHeight + 2 * root.sideMargin
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        ColumnLayout {
            id: setupColumn
            x: root.sideMargin
            y: root.sideMargin / 2
            width: Math.min(setupFlick.width - 2 * root.sideMargin - Theme.shadowPanel, 760)
            spacing: Theme.gap

            RowLayout {
                Layout.fillWidth: true
                ArcadeButton {
                    objectName: "setupLeave"
                    iconOnly: true
                    iconName: "back"
                    text: qsTr("Leave")
                    onClicked: root.requestLeave()
                }
                Text {
                    Layout.fillWidth: true
                    text: root.isGame
                          ? qsTr("Round %1 of %2 · %3").arg(root.index + 1).arg(root.plan.length).arg(root.kindName(root.currentKind))
                          : root.kindName(root.currentKind)
                    color: Theme.ink
                    font.family: Theme.heading
                    font.pixelSize: Theme.sizeTitle
                    font.weight: Theme.headingWeight
                    font.italic: Theme.leanHeadings
                    font.capitalization: Font.AllUppercase
                    elide: Text.ElideRight
                    horizontalAlignment: Text.AlignLeft
                    Accessible.role: Accessible.Heading
                    Accessible.name: text
                }
            }

            // ---- letters: build the rack ----
            ColumnLayout {
                visible: root.currentKind === "letters"
                Layout.fillWidth: true
                spacing: Theme.gap

                Text {
                    Layout.fillWidth: true
                    text: root.rack.hasVowelRule
                          ? qsTr("Select vowels and consonants, one tile at a time.")
                          : qsTr("Deal the letters.")
                    color: Theme.muted
                    font.family: Theme.sans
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
                            width: Metrics.pick(Metrics.rackTile.size, 60)
                            height: width
                            kind: "letter"
                            mono: false
                            fontSize: Metrics.pick(Metrics.rackTile.font, 34)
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
                        onClicked: root.fillRack()
                    }
                    ArcadeButton {
                        objectName: "dealForMe"
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        primary: true
                        text: qsTr("Deal for me")
                        onClicked: root.deal(game.dealLetters(root.difficulty))
                    }
                }
            }

            // ---- numbers: how many large tiles ----
            ColumnLayout {
                visible: root.currentKind === "numbers"
                Layout.fillWidth: true
                spacing: Theme.gap

                Text {
                    Layout.fillWidth: true
                    text: qsTr("How many large numbers (25, 50, 75, 100)? The others are small.")
                    color: Theme.muted
                    font.family: Theme.sans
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
                            onClicked: root.deal(game.dealNumbers(index, root.difficulty))
                        }
                    }
                    ArcadeButton {
                        objectName: "large_random"
                        primary: true
                        text: qsTr("Random")
                        onClicked: root.deal(game.dealNumbers(-1, root.difficulty))
                    }
                }
            }
        }
    }

    // ---------------------------------------------------------------- dealing
    ColumnLayout {
        anchors.centerIn: parent
        visible: root.phase === "dealing"
        spacing: Theme.gap
        BusyIndicator {
            Layout.alignment: Qt.AlignHCenter
            running: root.phase === "dealing"
        }
        Text {
            objectName: "dealingLabel"
            text: qsTr("Dealing…")
            color: Theme.muted
            font.family: Theme.sans
            Layout.alignment: Qt.AlignHCenter
        }
    }

    // ---------------------------------------------------------------- a round
    RoundPlayer {
        id: player
        anchors.fill: parent
        anchors.margins: root.sideMargin / 2
        visible: root.phase === "round"
        round: root.phase === "round" ? root.round : null
        clockSeconds: root.clockSeconds
        pausable: true
        title: root.isGame
               ? qsTr("Round %1 of %2 · %3").arg(root.index + 1).arg(root.plan.length).arg(root.kindName(root.currentKind))
               : root.kindName(root.currentKind)
        nextText: root.index + 1 < root.plan.length ? qsTr("Next round")
                  : root.isGame ? qsTr("See results") : qsTr("Done")
        onScored: summary => {
            gameStore.recordRound(summary)
            root.roundFinished(summary)
        }
        // A single round offers another of the same kind.
        secondaryText: root.isGame ? "" : qsTr("One more")
        onSecondaryRequested: root.start([root.currentKind], false)
        onNextRequested: root.next()
        onLeaveRequested: root.requestLeave()
        onOpenInSolve: request => root.openInSolve(request)
    }

    // ---------------------------------------------------------------- end of a game
    Flickable {
        id: summaryFlick
        anchors.fill: parent
        visible: root.phase === "summary"
        contentWidth: width
        contentHeight: summaryColumn.implicitHeight + 2 * root.sideMargin
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        ColumnLayout {
            id: summaryColumn
            x: root.sideMargin
            y: root.sideMargin / 2
            width: Math.min(summaryFlick.width - 2 * root.sideMargin - Theme.shadowPanel, 760)
            spacing: Theme.gap

            ResultBanner {
                objectName: "gameBanner"
                Layout.fillWidth: true
                kicker: qsTr("End of the game")
                value: String(root.total)
                unit: qsTr("out of %1").arg(root.gameMaximum)
                tone: root.total >= root.gameMaximum * 0.6 ? "success" : "neutral"
                compact: !root.wide
                Accessible.role: Accessible.StaticText
                Accessible.name: qsTr("End of the game. %1 out of %2 points.").arg(root.total).arg(root.gameMaximum)
            }

            SectionLabel { text: qsTr("See a round again") }
            Repeater {
                model: root.finished
                delegate: ArcadeButton {
                    objectName: "reviewRound_" + index
                    Layout.fillWidth: true
                    text: qsTr("%1. %2 · %3 points").arg(index + 1).arg(root.kindName(modelData.kind)).arg(modelData.summary.points)
                    iconName: modelData.kind
                    onClicked: { root.reviewIndex = index; root.phase = "review" }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.gap
                ArcadeButton {
                    objectName: "playAgain"
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    primary: true
                    text: qsTr("Play again")
                    onClicked: root.start(root.gamePlan, true)
                }
                ArcadeButton {
                    objectName: "summaryHome"
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    text: qsTr("Home")
                    onClicked: { root.leave(); root.goHome() }
                }
            }
        }
    }

    // ---------------------------------------------------------------- review of one round
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: root.sideMargin / 2
        visible: root.phase === "review" && root.reviewIndex >= 0
        spacing: Theme.gap

        ArcadeButton {
            objectName: "reviewBack"
            iconOnly: true
            iconName: "back"
            text: qsTr("Back to results")
            onClicked: root.phase = "summary"
        }
        Loader {
            id: reviewLoader
            Layout.fillWidth: true
            Layout.fillHeight: true
            active: root.phase === "review" && root.reviewIndex >= 0
            sourceComponent: {
                const kind = root.finished[root.reviewIndex] ? root.finished[root.reviewIndex].kind : ""
                return kind === "numbers" ? numbersReview : kind === "conundrum" ? conundrumReview : lettersReview
            }
            onLoaded: {
                item.round = root.finished[root.reviewIndex].round
                item.answer = root.finished[root.reviewIndex].answer
            }
        }
        Component { id: lettersReview; LettersReveal { } }
        Component { id: numbersReview; NumbersReveal { } }
        Component { id: conundrumReview; ConundrumReveal { } }
    }

    // The sheet and its button, for the tests (a popup is not found among an item's children).
    property alias leaveSheet: leaveSheet
    property alias confirmLeaveButton: confirmLeave

    // ---------------------------------------------------------------- leaving a game
    Sheet {
        id: leaveSheet
        objectName: "leaveSheet"
        parent: root
        heading: qsTr("Leave this game?")
        subheading: qsTr("The app will erase this game.")
        closeText: qsTr("Keep playing")
        ArcadeButton {
            id: confirmLeave
            objectName: "confirmLeave"
            Layout.fillWidth: true
            primary: true
            text: qsTr("Leave game")
            onClicked: { leaveSheet.close(); root.leave() }
        }
    }
}
