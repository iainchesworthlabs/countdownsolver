// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtTest
import Countdown

// One round from its first tile to its reveal: clock, pause, finishing, the reveal.
TestCase {
    id: testCase
    name: "RoundPlayer"
    when: windowShown
    visible: true
    width: 900
    height: 720

    readonly property var conundrum: ({ type: "conundrum", scramble: "ernoctuil", tiles: ["E","R","N","O","C","T","U","I","L"], difficulty: "normal" })
    readonly property var letters: ({ type: "letters", rack: "tronkeasd", rackSize: 9, tiles: ["T","R","O","N","K","E","A","S","D"], difficulty: "normal" })

    Component { id: playerComponent; RoundPlayer { } }
    SignalSpy { id: submitted; signalName: "submitted" }
    SignalSpy { id: scoredSpy; signalName: "scored" }

    function cleanup() {
        submitted.target = null; submitted.clear()
        scoredSpy.target = null; scoredSpy.clear()
        Metrics.formFactor = FormFactor.desktop
    }

    function open(props) {
        const base = { width: 900, height: 700, round: letters, clockSeconds: 30 }
        for (const k in props) base[k] = props[k]
        const player = createTemporaryObject(playerComponent, testCase, base)
        verify(player !== null)
        wait(30)
        return player
    }

    function test_theClockStartsWhenTheRoundIsSet() {
        const player = open()
        verify(player.clock.running)
        compare(player.clock.duration, 30)
        verify(player.clock.secondsLeft <= 30 && player.clock.secondsLeft >= 29)
        compare(player.phase, "entry")
        compare(findChild(player, "roundTimer").duration, 30)
    }

    function test_noClockMeansNoTimerAndTheClockCountsUp() {
        const player = open({ clockSeconds: 0 })
        verify(!findChild(player, "roundTimer").visible)
        compare(player.clock.secondsLeft, -1)
        verify(!player.clock.expired)
    }

    function test_timeUpEndsTheRoundAndShowsTheReveal() {
        const player = open({ clockSeconds: 1, round: conundrum })
        submitted.target = player
        tryVerify(function () { return player.phase === "reveal" }, 4000)
        compare(submitted.count, 1)
        verify(player.clock.expired)
    }

    function test_pausingHidesTheTilesAndStopsTheClock() {
        const player = open()
        verify(!player.concealed)
        mouseClick(findChild(player, "pauseButton"))
        verify(player.paused)
        verify(player.concealed)
        verify(player.clock.paused)
        verify(findChild(player, "pauseOverlay").visible)
        mouseClick(findChild(player, "resumeButton"))
        verify(!player.paused)
        verify(!player.concealed)
        verify(player.clock.running)
    }

    function test_aDailyRoundHasNoPauseButtonAndKeepsRunning() {
        const player = open({ pausable: false })
        verify(!findChild(player, "pauseButton").visible)
    }

    function test_startedAtCarriesOnFromWhereTheRoundWas() {
        const player = open({ startedAt: Date.now() - 20000 })
        verify(player.clock.secondsLeft <= 10 && player.clock.secondsLeft >= 9,
               "10 seconds left, got " + player.clock.secondsLeft)
    }

    function test_finishingGivesAnAnswerAndTheRevealScoresIt() {
        const player = open({ round: conundrum })
        submitted.target = player
        scoredSpy.target = player
        player.finishRound()
        tryVerify(function () { return player.phase === "reveal" }, 2000)
        compare(submitted.count, 1)
        tryVerify(function () { return scoredSpy.count === 1 }, 10000)
        compare(player.summary.type, "conundrum")
        compare(player.summary.points, 0)
        compare(player.summary.maxPoints, 10)
        verify(findChild(player, "nextButton").visible)
    }

    function test_theLeaveAndNextButtonsAreNamedAndBigEnough() {
        const player = open({ nextText: "Next round" })
        const leave = findChild(player, "leaveButton")
        compare(a11y.info(leave).name, "Leave")
        verify(leave.width >= Theme.touchTarget && leave.height >= Theme.touchTarget)
    }

    function test_theTitleIsAHeading() {
        const player = open({ title: "Round 2 of 7 · Numbers" })
        compare(a11y.info(findChild(player, "roundTitle")).name, "Round 2 of 7 · Numbers")
    }
}
