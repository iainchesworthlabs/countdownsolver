// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Countdown

// One round from its first tile to its reveal: the clock, the entry for the kind of round, and
// the coaching once the answer is in. Play and Daily both play their rounds through this.
//
// The clock starts when the round is set (or, with `startedAt`, as if it had started then, which
// is how Daily carries on after the app was closed). With no clock (`clockSeconds` 0) the player
// ends the round. The entry is hidden while the app is in the background or the round is paused.
Item {
    id: root

    property var round: null
    // 30, 60, or 0 for no clock.
    property int clockSeconds: 30
    // When the round began, in milliseconds since the epoch; 0 to start now.
    property real startedAt: 0
    // Play and Host pause when the app goes to the background and have a pause button; Daily's
    // clock keeps running.
    property bool pausable: true
    property string title: ""
    property string nextText: qsTr("Next")
    // A second choice beside Next in the reveal (Play's "Another"); empty for none.
    property string secondaryText: ""
    // What an earlier run of this round left (see edited), to carry on from.
    property var restoreSnapshot: null
    // Show the leave button.
    property bool leavable: true

    // "entry" | "reveal"
    property string phase: "entry"
    property var answer: null
    property var summary: null

    readonly property bool appAway: Qt.application.state === Qt.ApplicationHidden
                                    || Qt.application.state === Qt.ApplicationSuspended
                                    || (Qt.application.state === Qt.ApplicationInactive
                                        && Metrics.formFactor !== FormFactor.desktop)
    readonly property bool paused: pausedByPlayer || (pausable && appAway)
    property bool pausedByPlayer: false
    readonly property bool concealed: phase === "entry" && (paused || (appAway && !pausable))
    readonly property alias clock: clock
    readonly property bool wide: Metrics.compactIndex < 0

    // The answer has been given (the player is done, time is up, or a conundrum was solved).
    signal submitted(var answer)
    // The entry changed; `snapshot` rebuilds it, `startedAt` is when the clock began.
    signal edited(var snapshot, real startedAt)
    // The reveal has worked out the score.
    signal scored(var summary)
    signal nextRequested()
    signal secondaryRequested()
    signal leaveRequested()
    // The reveal's "Open in Solve": { type, tiles, target, text }.
    signal openInSolve(var request)

    readonly property var entryItem: entryLoader.item

    function begin() {
        phase = "entry"
        answer = null
        summary = null
        pausedByPlayer = false
        if (!round) {
            return
        }
        if (clockSeconds > 0) {
            if (startedAt > 0) clock.startAt(startedAt, clockSeconds)
            else clock.start(clockSeconds)
        } else {
            clock.start(0)
        }
        const kind = round.type
        live.say(kind === "numbers"
                 ? qsTr("Target %1. Your numbers: %2.").arg(round.target).arg(round.tiles.join(", "))
                 : kind === "conundrum"
                   ? qsTr("Conundrum. Your letters: %1.").arg(round.tiles.join(", "))
                   : qsTr("Your letters: %1.").arg(round.tiles.join(", ")))
    }

    // The player says they are done, or the clock ran out.
    function finishRound() {
        if (phase !== "entry" || !entryItem) {
            return
        }
        clock.stop()
        entryItem.finish()
    }

    // Started on the next turn of the event loop, so that whatever else the owner sets along with
    // the round (startedAt, clockSeconds) has been set by then.
    Timer {
        id: beginSoon
        interval: 0
        onTriggered: root.begin()
    }
    onRoundChanged: beginSoon.restart()
    Component.onCompleted: beginSoon.restart()

    RoundClock {
        id: clock
        onTimeUp: {
            Feedback.play("timeUp")
            live.say(qsTr("Time is up."))
            root.finishRound()
        }
        onWarning: seconds => live.say(qsTr("%n second(s) left.", "", seconds))
        onSecondsLeftChanged: {
            if (secondsLeft > 0 && secondsLeft <= 10 && running) {
                Feedback.play("tick", secondsLeft)
            }
        }
    }

    onPausedChanged: {
        if (paused) clock.pause()
        else clock.resume()
    }

    LiveRegion { id: live }

    Component { id: lettersEntry; LettersEntry { } }
    Component { id: numbersEntry; NumbersEntry { } }
    Component { id: conundrumEntry; ConundrumEntry { } }
    // The reveals work out their score as they are created, so what they need is handed over in
    // the declaration (not after loading) and the handlers are attached the same way.
    Component {
        id: lettersReveal
        LettersReveal {
            round: root.round; answer: root.answer
            onScored: summary => root.revealScored(summary)
            onOpenInSolve: text => root.openInSolve({ type: "letters", tiles: [], target: 0, text: text })
        }
    }
    Component {
        id: numbersReveal
        NumbersReveal {
            round: root.round; answer: root.answer
            onScored: summary => root.revealScored(summary)
            onOpenInSolve: (tiles, target) => root.openInSolve({ type: "numbers", tiles: tiles, target: target, text: "" })
        }
    }
    Component {
        id: conundrumReveal
        ConundrumReveal {
            round: root.round; answer: root.answer
            onScored: summary => root.revealScored(summary)
            onOpenInSolve: text => root.openInSolve({ type: "conundrum", tiles: [], target: 0, text: text })
        }
    }

    function revealScored(summary) {
        root.summary = summary
        live.say(qsTr("%n point(s).", "", summary.points))
        root.scored(summary)
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Theme.gap

        // ---- top bar ----
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.gap

            ArcadeButton {
                objectName: "leaveButton"
                visible: root.leavable
                iconOnly: true
                iconName: "back"
                text: qsTr("Leave")
                onClicked: root.leaveRequested()
            }
            Text {
                objectName: "roundTitle"
                Layout.fillWidth: true
                text: root.title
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
            ArcadeButton {
                objectName: "pauseButton"
                visible: root.pausable && root.clockSeconds > 0 && root.phase === "entry" && !clock.expired
                iconOnly: true
                iconName: "pause"
                text: qsTr("Pause")
                onClicked: root.pausedByPlayer = true
            }
        }

        // ---- entry ----
        // The timer stands beside the entry, or lies above it on a phone held upright.
        GridLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.phase === "entry"
            columnSpacing: Theme.gap
            rowSpacing: Theme.gap

            Item {
                Layout.row: 1
                Layout.column: 0
                Layout.fillWidth: true
                Layout.fillHeight: true

                Loader {
                    id: entryLoader
                    anchors.fill: parent
                    sourceComponent: !root.round ? null
                                    : root.round.type === "numbers" ? numbersEntry
                                    : root.round.type === "conundrum" ? conundrumEntry
                                    : lettersEntry
                    onLoaded: {
                        item.round = Qt.binding(() => root.round)
                        item.active = Qt.binding(() => root.phase === "entry" && !root.paused && !clock.expired)
                        item.concealed = Qt.binding(() => root.concealed)
                        if (root.restoreSnapshot) item.restore(root.restoreSnapshot)
                    }
                }
                Connections {
                    target: entryLoader.item
                    function onChanged() { root.edited(entryLoader.item.snapshot(), clock.startedAt()) }
                    function onDoneRequested() { root.finishRound() }
                    function onAnswerReady(answer) {
                        clock.stop()
                        root.answer = answer
                        root.phase = "reveal"
                        root.submitted(answer)
                    }
                }

                // Paused: the tiles are hidden behind this.
                Rectangle {
                    objectName: "pauseOverlay"
                    anchors.fill: parent
                    visible: root.pausedByPlayer
                    color: Theme.bg
                    border.width: Theme.outline
                    border.color: Theme.line
                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: Theme.gap
                        Text {
                            text: qsTr("Paused")
                            color: Theme.ink
                            font.family: Theme.heading
                            font.pixelSize: 48
                            font.weight: Theme.headingWeight
                            font.italic: Theme.leanHeadings
                            font.capitalization: Font.AllUppercase
                            Layout.alignment: Qt.AlignHCenter
                        }
                        ArcadeButton {
                            objectName: "resumeButton"
                            primary: true
                            text: qsTr("Resume")
                            Layout.alignment: Qt.AlignHCenter
                            onClicked: root.pausedByPlayer = false
                        }
                    }
                }
            }

            RoundTimer {
                objectName: "roundTimer"
                visible: root.clockSeconds > 0
                horizontal: Metrics.timerAbove
                Layout.row: horizontal ? 0 : 1
                Layout.column: horizontal ? 0 : 1
                Layout.fillWidth: horizontal
                Layout.fillHeight: !horizontal
                Layout.preferredWidth: root.wide ? 72 : 56
                duration: root.clockSeconds
                remaining: clock.remaining
                showCount: true
            }
        }

        // No clock: the player says when they are done (the entry has its own Done too, so this
        // is only the sentence that says why there is no timer).
        Text {
            objectName: "noClockNote"
            Layout.fillWidth: true
            visible: root.phase === "entry" && root.clockSeconds === 0
            text: qsTr("No clock. Take your time. Press Done when you are ready.")
            color: Theme.muted
            font.family: Theme.sans
            font.pixelSize: Theme.sizeSmall
            wrapMode: Text.WordWrap
            horizontalAlignment: Text.AlignLeft
        }

        // ---- reveal ----
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.phase === "reveal"
            spacing: Theme.gap

            Loader {
                id: revealLoader
                Layout.fillWidth: true
                Layout.fillHeight: true
                active: root.phase === "reveal" && root.answer !== null
                sourceComponent: !root.round ? null
                                : root.round.type === "numbers" ? numbersReveal
                                : root.round.type === "conundrum" ? conundrumReveal
                                : lettersReveal
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.gap
                Item { Layout.fillWidth: true }
                ArcadeButton {
                    objectName: "secondaryButton"
                    visible: root.secondaryText !== ""
                    text: root.secondaryText
                    onClicked: root.secondaryRequested()
                }
                ArcadeButton {
                    objectName: "nextButton"
                    primary: true
                    text: root.nextText
                    iconName: "forward"
                    onClicked: root.nextRequested()
                }
            }
        }
    }
}
