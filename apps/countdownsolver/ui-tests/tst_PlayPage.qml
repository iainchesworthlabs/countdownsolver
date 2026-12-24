// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtTest
import Countdown

// Play: the menu, the set-up of each kind of round, the round itself, the end of a game.
TestCase {
    id: testCase
    name: "PlayPage"
    when: windowShown
    visible: true
    width: 1000
    height: 760

    Component { id: playComponent; PlayPage {} }
    SignalSpy { id: homeSpy; signalName: "goHome" }

    function cleanup() {
        gameStore.resetStatisticsAndHistory()
        preferences.clockSeconds = 30
        preferences.difficulty = "normal"
        Metrics.formFactor = FormFactor.desktop
        homeSpy.target = null
        homeSpy.clear()
    }

    function open(w, h) {
        const page = createTemporaryObject(playComponent, testCase, { width: w || 1000, height: h || 720 })
        verify(page !== null)
        wait(30)
        return page
    }

    function reachRound(page) {
        tryVerify(function () { return page.phase === "round" }, 10000)
    }

    // ---- the menu ----

    function test_theMenuOffersDifficultyOneRoundsAndAGame() {
        const page = open()
        compare(page.phase, "menu")
        const seg = findChild(page, "difficulty")
        compare(a11y.info(seg).name, "Difficulty")
        compare(seg.options, ["Easy", "Normal", "Hard"])
        compare(seg.currentIndex, 1)
        for (const kind of ["numbers", "letters", "conundrum"]) {
            const button = findChild(page, "one_" + kind)
            verify(button !== null, kind)
            compare(a11y.info(button).role, "Button")
            verify(button.height >= Theme.touchTarget)
        }
        verify(findChild(page, "gameCard") !== null)
        compare(page.gameMaximum, 102)
    }

    function test_theDifficultyChoiceIsRemembered() {
        const page = open()
        findChild(page, "difficulty").activated(2)
        compare(preferences.difficulty, "hard")
        compare(page.difficulty, "hard")
        compare(findChild(page, "difficulty").currentIndex, 2)
    }

    // ---- one round of each kind ----

    function test_aConundrumIsDealtAtOnceAndPlayed() {
        const page = open()
        mouseClick(findChild(page, "one_conundrum"))
        reachRound(page)
        compare(page.round.type, "conundrum")
        compare(page.round.tiles.length, 9)
        compare(page.currentKind, "conundrum")
    }

    function test_lettersAreChosenATileAtATimeThenTheRoundStarts() {
        const page = open()
        mouseClick(findChild(page, "one_letters"))
        compare(page.phase, "setup")
        compare(page.rack.tiles.length, 0)
        mouseClick(findChild(page, "pickVowel"))
        mouseClick(findChild(page, "pickConsonant"))
        compare(page.rack.tiles.length, 2)
        mouseClick(findChild(page, "fillRest"))
        reachRound(page)
        compare(page.round.tiles.length, 9)
        compare(page.round.type, "letters")
    }

    function test_theVowelRuleMakesAnImpossibleChoiceUnavailable() {
        const page = open()
        mouseClick(findChild(page, "one_letters"))
        for (let i = 0; i < 5; ++i) mouseClick(findChild(page, "pickVowel"))
        verify(!findChild(page, "pickVowel").enabled, "no sixth vowel")
        verify(findChild(page, "pickConsonant").enabled)
    }

    function test_dealForMeDealsAWholeRack() {
        const page = open()
        mouseClick(findChild(page, "one_letters"))
        mouseClick(findChild(page, "dealForMe"))
        reachRound(page)
        compare(page.round.tiles.length, 9)
    }

    function test_numbersTakeTheChosenNumberOfLargeTiles() {
        const page = open()
        mouseClick(findChild(page, "one_numbers"))
        compare(page.phase, "setup")
        compare(a11y.info(findChild(page, "large_2")).name, "2 large number(s)")
        mouseClick(findChild(page, "large_2"))
        reachRound(page)
        compare(page.round.type, "numbers")
        let large = 0
        for (const t of page.round.tiles) large += t >= 25 ? 1 : 0
        compare(large, 2)
        verify(page.round.target >= 101 && page.round.target <= 999)
    }

    // ---- the round and what follows ----

    function test_theClockSettingReachesTheRound() {
        preferences.clockSeconds = 60
        const page = open()
        mouseClick(findChild(page, "one_conundrum"))
        reachRound(page)
        const timer = findChild(page, "roundTimer")
        verify(timer.visible)
        compare(timer.duration, 60)
        page.leave()
        preferences.clockSeconds = 0
        mouseClick(findChild(page, "one_conundrum"))
        reachRound(page)
        verify(!findChild(page, "roundTimer").visible, "no clock, no timer")
        verify(findChild(page, "noClockNote").visible)
    }

    function test_finishingARoundRevealsItAndCountsItInTheStatistics() {
        const page = open()
        mouseClick(findChild(page, "one_conundrum"))
        reachRound(page)
        const before = gameStore.statistics().conundrum.played
        page.finishNow()
        tryVerify(function () { return page.finished.length === 1 }, 10000)
        compare(page.finished[0].kind, "conundrum")
        compare(gameStore.statistics().conundrum.played, before + 1)
    }

    function test_aSingleRoundOffersAnotherAndHome() {
        const page = open()
        homeSpy.target = page
        mouseClick(findChild(page, "one_conundrum"))
        reachRound(page)
        page.finishNow()
        tryVerify(function () { return page.finished.length === 1 }, 10000)
        verify(findChild(page, "secondaryButton").visible)
        compare(findChild(page, "secondaryButton").text, "Another")
        mouseClick(findChild(page, "nextButton"))
        compare(homeSpy.count, 1)
        compare(page.phase, "menu")
    }

    function test_leavingASingleRoundGoesStraightBack() {
        const page = open()
        mouseClick(findChild(page, "one_conundrum"))
        reachRound(page)
        mouseClick(findChild(page, "leaveButton"))
        compare(page.phase, "menu")
    }

    function test_aDealThatFinishesAfterLeavingIsDropped() {
        const page = open()
        mouseClick(findChild(page, "one_conundrum"))
        compare(page.phase, "dealing")
        page.leave()
        wait(1500)
        compare(page.phase, "menu")
        compare(page.round, null)
    }

    function test_leavingAGameAsksFirst() {
        const page = open()
        mouseClick(findChild(page, "gameCard"))
        compare(page.isGame, true)
        compare(page.plan.length, 7)
        compare(page.plan.join(","), "letters,letters,numbers,letters,letters,numbers,conundrum")
        wait(100)   // the set-up screen is laid out on the next frame
        mouseClick(findChild(page, "setupLeave"))
        tryVerify(function () { return page.leaveSheet.visible }, 2000)
        compare(page.phase, "setup", "still in the game until it is confirmed")
        page.confirmLeaveButton.clicked()
        compare(page.phase, "menu")
        compare(page.finished.length, 0)
    }

    function test_theNavigationStaysOutOfTheWayDuringAGame() {
        const page = open()
        compare(page.inGame, false)
        mouseClick(findChild(page, "one_conundrum"))
        compare(page.inGame, true)
    }

    function test_theMenuFitsAPhone() {
        Metrics.formFactor = FormFactor.phonePortrait
        const page = open(390, 760)
        for (const kind of ["numbers", "letters", "conundrum"]) {
            const button = findChild(page, "one_" + kind)
            verify(button.width >= Theme.touchTarget, kind)
            verify(button.mapToItem(page, 0, 0).x + button.width <= page.width, kind + " inside the screen")
        }
    }
}
