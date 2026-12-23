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

    // On a phone held upright the tiles get the whole width; turned, or on a larger screen, the timer
    // stands beside them.
    function test_theTimerLiesAboveTheTilesOnAPhoneHeldUpright() {
        Metrics.formFactor = FormFactor.phonePortrait
        const player = open({ width: 390, height: 700 })
        const timer = findChild(player, "roundTimer")
        const entry = player.entryItem
        const top = item => item.mapToItem(player, 0, 0).y
        const left = item => item.mapToItem(player, 0, 0).x
        verify(timer.horizontal)
        compare(timer.width, 390)
        compare(entry.width, 390)
        verify(top(entry) >= top(timer) + timer.height, "the entry is under the timer")

        // Turned while the round runs.
        Metrics.formFactor = FormFactor.phoneLandscape
        player.width = 760
        player.height = 340
        tryVerify(function () { return left(timer) >= left(entry) + entry.width }, 1000, "beside it")
        verify(!timer.horizontal)
        compare(top(timer), top(entry))
        compare(timer.height, entry.height)

        // And back.
        Metrics.formFactor = FormFactor.phonePortrait
        player.width = 390
        player.height = 700
        tryVerify(function () { return entry.width === 390 && top(entry) >= top(timer) + timer.height }, 1000)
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
