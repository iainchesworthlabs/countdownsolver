// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtTest
import Countdown

// Host: the set-up, taking turns to choose, a letters or numbers round from declaring to the
// scores, a conundrum with buzzers, the overrides, the end, resuming and leaving.
TestCase {
    id: testCase
    name: "HostPage"
    when: windowShown
    visible: true
    width: 1000
    height: 760

    Component { id: hostComponent; HostPage {} }
    SignalSpy { id: homeSpy; signalName: "goHome" }

    // Fixed rounds (nothing is dealt in the tests that check scoring). "tronkeasd": darkest (7),
    // stoned (6), darken (6) are words; "dnrkas" is on the rack and is not.
    readonly property var lettersRound: ({
        type: "letters", rack: "tronkeasd", rackSize: 9, difficulty: "normal",
        tiles: ["T", "R", "O", "N", "K", "E", "A", "S", "D"]
    })
    readonly property var numbersRound: ({
        type: "numbers", tiles: [25, 50, 75, 100, 3, 6], target: 106, fewestSteps: 1, difficulty: "normal"
    })
    // "adventure" scrambled.
    readonly property var conundrumRound: ({
        type: "conundrum", scramble: "veradnetu", difficulty: "normal",
        tiles: ["V", "E", "R", "A", "D", "N", "E", "T", "U"]
    })

    function cleanup() {
        gameStore.clearHostGame()
        gameStore.resetStatisticsAndHistory()
        preferences.clockSeconds = 30
        preferences.difficulty = "normal"
        Metrics.formFactor = FormFactor.desktop
        homeSpy.target = null
        homeSpy.clear()
    }

    function open(w, h) {
        const page = createTemporaryObject(hostComponent, testCase, { width: w || 1000, height: h || 720 })
        verify(page !== null, "the page is created")
        wait(30)
        return page
    }

    // A page with `count` named players and the game started.
    function begin(kind, count) {
        const page = open()
        const names = ["Ann", "Bob", "Cy", "Di", "Ed", "Flo", "Gus", "Hal"]
        for (let i = page.nameCount; i < (count || 3); ++i) page.addPlayer()
        for (let i = 0; i < page.nameCount; ++i) page.setName(i, names[i])
        page.chooseGame(kind || "short")
        page.startGame()
        compare(page.phase, "choose", "the first turn is a choice of tiles")
        return page
    }

    // A letters round with the fixed rack, stopped, at the declare step.
    function toDeclare(page, round) {
        page.startRoundWith(round || lettersRound)
        compare(page.phase, "round")
        page.finishNow()
        compare(page.phase, "declare")
    }

    function click(page, name) {
        const button = findChild(page, name)
        verify(button !== null, name + " exists")
        button.clicked()
    }

    // ---- set-up ----

    function test_setUpStartsWithTwoDefaultPlayers() {
        const page = open()
        compare(page.phase, "setup")
        compare(page.inGame, false)
        compare(page.nameCount, 2)
        compare(findChild(page, "playerName0").text, "Player 1")
        compare(findChild(page, "playerName1").text, "Player 2")
        verify(findChild(page, "playerName2") === null, "only two fields")
        compare(page.gameKind, "short")
    }

    function test_theNumberOfPlayersIsKeptBetweenTwoAndEight() {
        const page = open()
        verify(!findChild(page, "removePlayer0").enabled, "cannot go below two")
        for (let i = 0; i < 10; ++i) page.addPlayer()
        compare(page.nameCount, 8, "no more than eight")
        verify(!findChild(page, "addPlayer").enabled, "add is off at eight")
        compare(findChild(page, "playerName7").text, "Player 8")
        page.removePlayer(0)
        compare(page.nameCount, 7)
        compare(findChild(page, "playerName0").text, "Player 2", "the others keep their names")
        for (let i = 0; i < 10; ++i) page.removePlayer(0)
        compare(page.nameCount, 2, "no fewer than two")
    }

    function test_theRoundTitleIsNotCutOffOnAPhone() {
        Metrics.formFactor = FormFactor.phonePortrait
        for (const language of languageManager.availableLanguages()) {
            const code = language.code
            verify(languageManager.setLanguage(code))
            const page = open(390, 800)
            page.beginGame(["Ann", "Bob"], ["letters", "numbers", "conundrum"])
            const title = findChild(page, "hostTitle")
            // The clock is on, so Pause and Scores are both beside the title.
            for (const round of [lettersRound, numbersRound, conundrumRound]) {
                page.roundIndex = ["letters", "numbers", "conundrum"].indexOf(round.type)
                page.startRoundWith(round)
                wait(10)
                verify(!title.truncated && title.contentWidth <= title.width + 0.5 && title.contentHeight <= title.height + 1,
                       code + ": " + title.text + " " + title.contentWidth + "x" + title.contentHeight
                       + " in " + title.width + "x" + title.height)
            }
            page.destroy()
        }
        languageManager.setLanguage("en")
    }

    function test_aBlankNameFallsBackToItsDefault() {
        const page = open()
        page.setName(0, "Ann")
        page.setName(1, "   ")
        page.startGame()
        compare(page.players[0], "Ann")
        compare(page.players[1], "Player 2")
    }

    function test_theGameKindsMakeTheRightPlans() {
        const page = open()
        page.chooseGame("short")
        compare(page.planFor("short").join(","), "letters,numbers,letters,conundrum")
        compare(page.planFor("short").length, 4)
        compare(page.planFor("full").join(","), "letters,letters,numbers,letters,letters,numbers,conundrum")
        compare(page.planFor("full").length, 7)
        // Custom: 1 to 20 rounds in any order.
        page.chooseGame("custom")
        compare(page.planFor("custom").length, page.customPlan.length)
        for (let i = 0; i < 30; ++i) page.addCustomRound("numbers")
        compare(page.customPlan.length, 20, "no more than twenty")
        page.startGame()
        compare(page.plan.length, 20)
        page.leave()
    }

    function test_aCustomGameNeedsAtLeastOneRound() {
        const page = open()
        page.chooseGame("custom")
        while (page.customPlan.length > 0) page.removeCustomRound(0)
        verify(!page.canStart, "nothing to play")
        verify(!findChild(page, "startGame").enabled)
        page.addCustomRound("conundrum")
        page.addCustomRound("letters")
        compare(page.customPlan.join(","), "conundrum,letters")
        verify(page.canStart)
        page.startGame()
        compare(page.plan.join(","), "conundrum,letters")
    }

    function test_theClockAndDifficultyAreTheSettings() {
        const page = open()
        const clockChoice = findChild(page, "clockChoice")
        compare(clockChoice.currentIndex, 0)
        clockChoice.activated(1)
        compare(preferences.clockSeconds, 60)
        compare(clockChoice.currentIndex, 1)
        clockChoice.activated(2)
        compare(preferences.clockSeconds, 0)
        findChild(page, "difficulty").activated(2)
        compare(preferences.difficulty, "hard")
    }

    // ---- turns and choosing ----

    function test_theGameStartsWithTheFirstPlayerChoosing() {
        const page = begin("short", 3)
        compare(page.inGame, true)
        compare(page.chooserName, "Ann")
        compare(findChild(page, "chooserPrompt").text, "Ann selects the letters")
        compare(page.scores.length, 3)
        compare(page.scores.join(","), "0,0,0")
    }

    function test_theTurnToChooseRotatesInTheOrderEntered() {
        const page = begin("full", 3)
        const chosen = []
        for (let i = 0; i < 4; ++i) {
            chosen.push(page.chooserName)
            toDeclare(page, i === 2 ? numbersRound : lettersRound)
            for (let p = 0; p < 3; ++p) page.declareNothing(p)
            page.checkAnswers()
            compare(page.phase, "reveal")
            page.nextRound()
            compare(page.phase, "choose")
        }
        compare(chosen.join(","), "Ann,Bob,Cy,Ann")
    }

    function test_theChooserDealsLettersForTheHost() {
        const page = begin("short", 2)
        click(page, "dealForMe")
        tryVerify(function () { return page.phase === "round" }, 10000)
        compare(page.round.type, "letters")
        compare(page.round.tiles.length, 9)
    }

    function test_theChooserBuildsARackATileAtATime() {
        const page = begin("short", 2)
        click(page, "pickVowel")
        click(page, "pickConsonant")
        compare(page.round, null, "not complete yet")
        click(page, "fillRest")
        compare(page.phase, "round")
        compare(page.round.tiles.length, 9)
    }

    function test_numbersTakeTheChosenNumberOfLargeTiles() {
        const page = begin("full", 2)
        toDeclare(page, lettersRound)
        page.declareNothing(0)
        page.declareNothing(1)
        page.checkAnswers()
        page.nextRound()
        page.nextRound()   // not in the reveal: ignored
        compare(page.phase, "choose")
        compare(page.currentKind, "letters", "full game: letters, letters, numbers")
        // Skip to the numbers round.
        page.roundIndex = 2
        page.beginTurn()
        compare(findChild(page, "chooserPrompt").text, "%1 selects the numbers".arg(page.chooserName))
        click(page, "large_2")
        tryVerify(function () { return page.phase === "round" }, 10000)
        compare(page.round.type, "numbers")
        let large = 0
        for (const t of page.round.tiles) large += t >= 25 ? 1 : 0
        compare(large, 2)
    }

    function test_aConundrumIsDealtAtOnceAndPlayedByEveryone() {
        const page = open()
        page.chooseGame("custom")
        while (page.customPlan.length > 0) page.removeCustomRound(0)
        page.addCustomRound("conundrum")
        page.startGame()
        tryVerify(function () { return page.phase === "conundrum" }, 10000)
        compare(page.round.type, "conundrum")
        compare(page.round.tiles.length, 9)
        compare(page.contenders.length, 2, "everyone may buzz")
    }

    // ---- a letters round ----

    function test_theRoundShowsTheTilesAndRunsTheClock() {
        const page = begin("short", 2)
        page.startRoundWith(lettersRound)
        compare(page.phase, "round")
        verify(page.clock.running, "the clock runs")
        verify(findChild(page, "roundTimer").visible)
        compare(findChild(page, "roundTimer").duration, 30)
        verify(findChild(page, "stopRound").visible)
        page.finishNow()
        compare(page.phase, "declare")
        verify(!page.clock.running, "the clock stopped")
    }

    function test_onAPhoneHeldUprightTheTimerLiesAboveTheTiles() {
        const page = begin("short", 2)
        Metrics.formFactor = FormFactor.phonePortrait
        page.width = 390
        for (const [round, timerName, boardName] of [[lettersRound, "roundTimer", "roundBoard"],
                                                     [conundrumRound, "conundrumTimer", "conundrumBoard"]]) {
            if (round.type === "conundrum") page.startConundrumWith(round)
            else page.startRoundWith(round)
            const timer = findChild(page, timerName)
            const board = findChild(page, boardName)
            tryVerify(function () { return timer.visible && timer.width > 300 }, 1000, timerName)
            verify(timer.horizontal)
            verify(board.width > 340, boardName + " has the width: " + board.width)
            verify(board.mapToItem(page, 0, 0).y >= timer.mapToItem(page, 0, timer.height).y, boardName)
        }
    }

    function test_theTilesAreSizedForTheRoom() {
        const page = begin("short", 2)
        page.startRoundWith(numbersRound)
        const board = findChild(page, "roundBoard")
        tryVerify(function () { return board.tileSize > 100 }, 1000, "large on a wide screen")
        const row = findChild(board, "tileRow")
        verify(Math.abs(row.x + row.width / 2 - board.width / 2) <= 1, "in the middle")
    }

    function test_withNoClockTheHostStopsTheRound() {
        preferences.clockSeconds = 0
        const page = begin("short", 2)
        page.startRoundWith(lettersRound)
        verify(!findChild(page, "roundTimer").visible, "no timer")
        verify(findChild(page, "noClockNote").visible)
        findChild(page, "stopRound").clicked()
        compare(page.phase, "declare")
    }

    function test_checkNeedsEveryPlayerToHaveAClaim() {
        const page = begin("short", 3)
        toDeclare(page)
        verify(!page.canCheck)
        verify(!findChild(page, "checkAnswers").enabled)
        page.declare(0, 7)
        page.declare(1, 6)
        verify(!page.canCheck, "one player has not claimed")
        page.checkAnswers()
        compare(page.phase, "declare", "nothing is checked yet")
        page.declareNothing(2)
        verify(page.canCheck)
        verify(findChild(page, "checkAnswers").enabled)
        page.declareNothing(2)
        verify(!page.canCheck, "Nothing toggles off again")
    }

    function test_aClaimOutsideTheRangeIsNotAClaim() {
        const page = begin("short", 2)
        toDeclare(page)
        page.declare(0, 2)
        compare(page.claimValues[0], -1, "a word has at least 3 letters")
        page.declare(0, 10)
        compare(page.claimValues[0], -1, "the rack has 9")
        page.declare(0, 9)
        compare(page.claimValues[0], 9)
        compare(page.claimMin, 3)
        compare(page.claimMax, 9)
    }

    function test_onlyTheBestValidClaimScores() {
        const page = begin("short", 3)
        toDeclare(page)
        page.declare(0, 7)
        page.declare(1, 6)
        page.declareNothing(2)
        page.checkAnswers()
        compare(page.phase, "check")
        compare(page.toShow.length, 1)
        compare(page.showPlayer, 0, "the best claim is checked first")
        page.submitWord("darkest")
        compare(page.phase, "reveal")
        compare(page.roundPoints.join(","), "7,0,0", "the others score nothing")
        compare(page.scores.join(","), "7,0,0")
    }

    function test_aFailedBestClaimFallsThroughToTheNext() {
        const page = begin("short", 3)
        toDeclare(page)
        page.declare(0, 7)
        page.declare(1, 6)
        page.declareNothing(2)
        page.checkAnswers()
        compare(page.showPlayer, 0)
        page.cannotShow()
        compare(page.phase, "check", "still checking")
        compare(page.showPlayer, 1, "the next best claim")
        page.submitWord("stoned")
        compare(page.phase, "reveal")
        compare(page.roundPoints.join(","), "0,6,0")
        compare(page.scores.join(","), "0,6,0")
    }

    function test_aWordOfTheWrongLengthDoesNotCount() {
        const page = begin("short", 2)
        toDeclare(page)
        page.declare(0, 6)
        page.declareNothing(1)
        page.checkAnswers()
        page.submitWord("darkest")   // a word, but seven letters
        compare(page.phase, "check", "not accepted: the host can try again")
        verify(page.checkNote !== "", "the host is told why")
        verify(!page.canAccept, "a real word of the wrong length is not an override")
        page.submitWord("stoned")
        compare(page.phase, "reveal")
        compare(page.roundPoints[0], 6)
    }

    function test_allTheClaimsAreEnteredBeforeAnyIsChecked() {
        const page = begin("short", 3)
        toDeclare(page)
        page.declare(0, 7)
        compare(page.phase, "declare")
        compare(page.shown.length, 3)
        compare(page.shown[0], "notYet", "nothing has been shown")
        page.declare(1, 5)
        page.declare(2, 4)
        page.checkAnswers()
        compare(page.phase, "check")
    }

    function test_everyoneClaimingNothingScoresNothing() {
        const page = begin("short", 3)
        toDeclare(page)
        for (let p = 0; p < 3; ++p) page.declareNothing(p)
        page.checkAnswers()
        compare(page.phase, "reveal")
        compare(page.roundPoints.join(","), "0,0,0")
    }

    function test_playersTiedAtTheBestClaimAreAllAskedAndAllScore() {
        const page = begin("short", 3)
        toDeclare(page)
        page.declare(0, 6)
        page.declare(1, 6)
        page.declareNothing(2)
        page.checkAnswers()
        compare(page.toShow.length, 2)
        page.submitWord("stoned")
        compare(page.phase, "check", "the second still has to show theirs")
        compare(page.showPlayer, 1)
        page.submitWord("darken")
        compare(page.phase, "reveal")
        compare(page.roundPoints.join(","), "6,6,0")
    }

    // ---- overrides ----

    function test_theHostCanAcceptAWordTheListLacks() {
        const page = begin("short", 2)
        toDeclare(page)
        page.declare(0, 6)
        page.declareNothing(1)
        page.checkAnswers()
        page.submitWord("dnrkas")   // on the rack, six letters, not a word
        compare(page.phase, "check")
        verify(page.canAccept, "the host may override")
        verify(findChild(page, "acceptAnyway").visible)
        findChild(page, "acceptAnyway").clicked()
        compare(page.phase, "reveal")
        compare(page.roundPoints.join(","), "6,0")
    }

    function test_undoTakesTheRoundsPointsBackAndReturnsToDeclaring() {
        const page = begin("short", 2)
        toDeclare(page)
        page.declare(0, 7)
        page.declareNothing(1)
        page.checkAnswers()
        page.submitWord("darkest")
        compare(page.scores.join(","), "7,0")
        compare(page.history.length, 1)
        click(page, "undoRound")
        compare(page.phase, "declare")
        compare(page.scores.join(","), "0,0")
        compare(page.history.length, 0)
        compare(page.claimValues[0], 7, "the claims are kept")
        compare(page.claimValues[1], 0)
        // And it can be played again, differently.
        page.declare(0, 6)
        page.checkAnswers()
        page.submitWord("stoned")
        compare(page.scores.join(","), "6,0")
    }

    function test_undoIsOnlyForTheRoundJustPlayed() {
        const page = begin("short", 2)
        toDeclare(page)
        page.declareNothing(0)
        page.declareNothing(1)
        page.checkAnswers()
        page.nextRound()
        page.undoRound()   // not in a reveal: ignored
        compare(page.history.length, 1)
        compare(page.phase, "choose")
    }

    // ---- numbers ----

    function test_aNumbersRoundIsCheckedByItsWorking() {
        const page = begin("short", 3)
        toDeclare(page, numbersRound)
        compare(page.claimMax, 9999)
        page.declare(0, 106)
        page.declare(1, 108)
        page.declareNothing(2)
        page.checkAnswers()
        compare(page.phase, "check")
        compare(page.showPlayer, 0, "the nearest claim first")
        page.submitNumbers({ steps: [[100, "+", 6]], answer: 106 })
        compare(page.phase, "reveal")
        verify(page.roundPoints[0] > 0, "an exact answer scores")
        compare(page.roundPoints[1], 0)
        compare(page.roundPoints[2], 0)
    }

    function test_workingThatMissesTheClaimDoesNotCount() {
        const page = begin("short", 2)
        toDeclare(page, numbersRound)
        page.declare(0, 106)
        page.declare(1, 109)
        page.checkAnswers()
        compare(page.showPlayer, 0)
        page.submitNumbers({ steps: [[100, "+", 3]], answer: 103 })   // reaches 103, not 106
        compare(page.phase, "check", "falls through to the next claim")
        compare(page.showPlayer, 1)
        page.cannotShow()
        compare(page.phase, "reveal")
        compare(page.roundPoints.join(","), "0,0")
    }

    function test_theNumbersEntryIsUsedToEnterTheWorking() {
        const page = begin("short", 2)
        toDeclare(page, numbersRound)
        page.declare(0, 106)
        page.declareNothing(1)
        page.checkAnswers()
        const entry = findChild(page, "workLoader")
        verify(entry !== null && entry.active, "the working is entered with the numbers entry")
        tryVerify(function () { return entry.item !== null }, 2000)
        compare(entry.item.round.target, 106)
    }

    // ---- the conundrum ----

    function test_aWrongBuzzPutsThePlayerOutAndTheClockResumes() {
        const page = begin("short", 3)
        page.startConundrumWith(conundrumRound)
        compare(page.phase, "conundrum")
        verify(page.clock.running)
        page.buzz(1)
        compare(page.buzzed, 1)
        verify(page.clock.paused, "the clock stops while someone answers")
        page.buzz(0)
        compare(page.buzzed, 1, "one at a time")
        page.answerConundrum("notaword")
        compare(page.buzzed, -1)
        compare(page.outPlayers[1], true)
        compare(page.phase, "conundrum")
        verify(!page.clock.paused, "the clock resumes")
        page.buzz(1)
        compare(page.buzzed, -1, "someone who is out cannot buzz again")
    }

    function test_aCorrectBuzzScoresTenAndEndsTheRound() {
        const page = begin("short", 3)
        page.startConundrumWith(conundrumRound)
        page.buzz(1)
        page.answerConundrum("notaword")
        page.buzz(2)
        page.answerConundrum("adventure")
        compare(page.phase, "reveal")
        compare(page.roundPoints.join(","), "0,0,10")
        compare(page.scores.join(","), "0,0,10")
        compare(page.winner, 2)
    }

    function test_theConundrumEndsWhenEveryoneIsOut() {
        const page = begin("short", 2)
        page.startConundrumWith(conundrumRound)
        page.buzz(0)
        page.answerConundrum("nope")
        compare(page.phase, "conundrum")
        page.buzz(1)
        page.answerConundrum("nada")
        compare(page.phase, "reveal")
        compare(page.roundPoints.join(","), "0,0")
        compare(page.winner, -1)
    }

    function test_theConundrumEndsWhenTimeIsUp() {
        const page = begin("short", 2)
        page.startConundrumWith(conundrumRound)
        page.finishNow()
        compare(page.phase, "reveal")
        compare(page.scores.join(","), "0,0")
    }

    function test_theNumberKeysBuzz() {
        const page = begin("short", 3)
        page.startConundrumWith(conundrumRound)
        page.forceActiveFocus()
        keyClick(Qt.Key_2)
        compare(page.buzzed, 1, "key 2 is the second player")
        page.cancelBuzz()
        compare(page.buzzed, -1)
        page.forceActiveFocus()
        keyClick(Qt.Key_8)
        compare(page.buzzed, -1, "there is no eighth player")
        keyClick(Qt.Key_3)
        compare(page.buzzed, 2)
    }

    function test_theNameButtonsBuzz() {
        const page = begin("short", 3)
        page.startConundrumWith(conundrumRound)
        wait(100)
        const button = findChild(page, "buzz2")
        verify(button.height >= Theme.touchTarget)
        compare(a11y.info(button).role, "Button")
        compare(a11y.info(button).name, "Buzz: Cy, key 3")
        button.clicked()
        compare(page.buzzed, 2)
    }

    function test_withNoClockTheHostEndsTheConundrum() {
        preferences.clockSeconds = 0
        const page = begin("short", 2)
        page.startConundrumWith(conundrumRound)
        verify(findChild(page, "endRound").visible)
        findChild(page, "endRound").clicked()
        compare(page.phase, "reveal")
    }

    // ---- the standings and the end ----

    function test_equalScoresShareAPlace() {
        const page = begin("short", 4)
        page.scores = [10, 10, 5, 0]
        const places = page.ranking.map(function (e) { return e.place })
        compare(places.join(","), "1,1,3,4")
        compare(page.tiedLeaders.length, 2)
        page.scores = [3, 9, 9, 9]
        compare(page.ranking.map(function (e) { return e.place }).join(","), "1,1,1,4")
        page.scores = [3, 9, 5, 1]
        compare(page.ranking[0].name, "Bob")
        compare(page.tiedLeaders.length, 0, "nobody to play off")
    }

    function test_theFinalScreenRanksThePlayers() {
        const page = begin("short", 3)
        page.scores = [4, 12, 8]
        page.toFinal()
        compare(page.phase, "final")
        const board = findChild(page, "finalBoard")
        verify(board !== null)
        wait(100)
        compare(findChild(board, "scoreRow0Score").text, "12")
        compare(findChild(board, "scoreRow1Score").text, "8")
        compare(findChild(board, "scoreRow2Score").text, "4")
        verify(!findChild(page, "playDecider").visible, "no tie, no decider")
    }

    function test_aTieForFirstOffersADecidingConundrum() {
        const page = begin("short", 4)
        page.scores = [10, 10, 5, 0]
        page.toFinal()
        wait(100)
        const decider = findChild(page, "playDecider")
        verify(decider.visible)
        compare(decider.text, "Play a deciding conundrum")
        decider.clicked()
        tryVerify(function () { return page.phase === "conundrum" }, 10000)
        compare(page.contenders.join(","), "0,1", "only the tied players")
        compare(page.outPlayers.join(","), "false,false,true,true")
        page.buzz(2)
        compare(page.buzzed, -1, "a player not in the play-off cannot buzz")
        page.buzz(1)
        compare(page.buzzed, 1)
        page.cancelBuzz()
        page.finishNow()
        compare(page.phase, "reveal")
        page.nextRound()
        compare(page.phase, "final", "the end again")
        compare(page.tiedLeaders.length, 2, "still tied: another play-off is offered")
    }

    function test_aDecidingConundrumCanBreakTheTie() {
        const page = begin("short", 3)
        page.scores = [10, 10, 2]
        page.toFinal()
        page.playDecider()
        tryVerify(function () { return page.phase === "conundrum" }, 10000)
        compare(page.contenders.join(","), "0,1")
        page.startConundrumWith(conundrumRound, [0, 1])   // a known word to type
        page.buzz(1)
        page.answerConundrum("adventure")
        compare(page.phase, "reveal")
        page.nextRound()
        compare(page.phase, "final")
        compare(page.scores.join(","), "10,20,2")
        compare(page.tiedLeaders.length, 0)
        compare(page.ranking[0].name, "Bob")
    }

    function test_playAgainKeepsThePlayersAndTheGame() {
        const page = begin("full", 3)
        page.scores = [4, 12, 8]
        page.toFinal()
        click(page, "playAgain")
        compare(page.phase, "choose")
        compare(page.players.join(","), "Ann,Bob,Cy")
        compare(page.plan.length, 7)
        compare(page.roundIndex, 0)
        compare(page.scores.join(","), "0,0,0")
        compare(page.chooserName, "Ann")
    }

    function test_homeFromTheEndGoesHomeWithNothingSaved() {
        const page = begin("short", 2)
        homeSpy.target = page
        page.toFinal()
        click(page, "finalHome")
        compare(homeSpy.count, 1)
        compare(Object.keys(gameStore.hostGame()).length, 0, "nothing to resume")
    }

    function test_theScoresSheetShowsTheStandingsDuringAGame() {
        const page = begin("short", 3)
        page.scores = [1, 2, 3]
        compare(page.scoresSheet.visible, false)
        verify(findChild(page, "scoresButton").visible)
        findChild(page, "scoresButton").clicked()
        tryVerify(function () { return page.scoresSheet.visible }, 2000)
        compare(page.ranking[0].name, "Cy")
    }

    function test_thePausedClockHoldsWhileASheetIsOpen() {
        const page = begin("short", 2)
        page.startRoundWith(lettersRound)
        verify(page.clock.running && !page.clock.paused)
        page.scoresSheet.open()
        tryVerify(function () { return page.clock.paused }, 2000)
        page.scoresSheet.close()
        tryVerify(function () { return !page.clock.paused }, 2000)
        page.pausedByHost = true
        verify(page.clock.paused)
        verify(findChild(page, "pauseOverlay").visible, "the tiles are hidden")
        findChild(page, "resumeButton").clicked()
        verify(!page.clock.paused)
    }

    // ---- saving, resuming and leaving ----

    function test_theGameIsSavedAfterEveryStep() {
        const page = begin("short", 2)
        compare(gameStore.hostGame().phase, "choose")
        compare(gameStore.hostGame().players.length, 2)
        toDeclare(page)
        compare(gameStore.hostGame().phase, "declare")
        page.declare(0, 7)
        page.declareNothing(1)
        page.checkAnswers()
        page.submitWord("darkest")
        compare(gameStore.hostGame().phase, "reveal")
        compare(gameStore.hostGame().scores.join(","), "7,0")
        page.nextRound()
        compare(gameStore.hostGame().phase, "choose")
        compare(gameStore.hostGame().roundIndex, 1)
    }

    function test_aSavedGameCanBeResumed() {
        gameStore.saveHostGame({
            version: 1, phase: "declare", players: ["Ann", "Bob"],
            plan: ["letters", "numbers", "letters", "conundrum"],
            basePlan: ["letters", "numbers", "letters", "conundrum"],
            roundIndex: 1, turn: 2, scores: [7, 3],
            history: [{ kind: "letters", points: [7, 3] }],
            deciding: false, contenders: [0, 1], round: numbersRound,
            claimTexts: ["106", ""], roundPoints: [], bestAnswer: null, revealNote: ""
        })
        const page = open()
        compare(page.phase, "resume")
        compare(page.inGame, false)
        verify(findChild(page, "resumeGame").visible)
        compare(findChild(page, "resumeGame").text, "Continue the game")
        compare(findChild(page, "startNew").text, "Start a new game")
        findChild(page, "resumeGame").clicked()
        compare(page.phase, "declare")
        compare(page.players.join(","), "Ann,Bob")
        compare(page.scores.join(","), "7,3")
        compare(page.roundIndex, 1)
        compare(page.currentKind, "numbers")
        compare(page.round.type, "numbers")
        compare(page.claimValues[0], 106)
        compare(page.claimValues[1], -1)
        compare(page.chooserName, "Ann", "turn 2 of two players")
        compare(page.inGame, true)
    }

    function test_aSavedRevealIsResumedAtTheScores() {
        gameStore.saveHostGame({
            version: 1, phase: "reveal", players: ["Ann", "Bob"],
            plan: ["letters", "numbers"], basePlan: ["letters", "numbers"],
            roundIndex: 0, turn: 1, scores: [7, 0],
            history: [{ kind: "letters", points: [7, 0] }],
            deciding: false, contenders: [0, 1], round: lettersRound,
            claimTexts: ["7", "0"], roundPoints: [7, 0], bestAnswer: { word: "darkest" },
            revealNote: "Best word shown: DARKEST."
        })
        const page = open()
        findChild(page, "resumeGame").clicked()
        compare(page.phase, "reveal")
        compare(page.roundPoints.join(","), "7,0")
        compare(page.revealEntries.length, 2)
        page.nextRound()
        compare(page.phase, "choose")
        compare(page.currentKind, "numbers")
    }

    function test_startingNewDropsTheSavedGame() {
        const first = begin("short", 2)
        first.leave()
        const page = open()
        compare(page.phase, "resume")
        findChild(page, "startNew").clicked()
        compare(page.phase, "setup")
        compare(Object.keys(gameStore.hostGame()).length, 0)
    }

    function test_anIncompleteSavedGameIsNotOffered() {
        gameStore.saveHostGame({ version: 1, phase: "declare", players: ["Ann"] })
        const page = open()
        compare(page.phase, "setup", "one player and no plan is not a game")
    }

    function test_leavingAGameAsksFirstAndKeepsItSaved() {
        const page = begin("short", 2)
        homeSpy.target = page
        wait(100)   // the screen is laid out on the next frame
        mouseClick(findChild(page, "leaveButton"))
        tryVerify(function () { return page.leaveSheet.visible }, 2000)
        compare(page.phase, "choose", "still in the game until it is confirmed")
        compare(homeSpy.count, 0)
        page.confirmLeaveButton.clicked()
        compare(homeSpy.count, 1)
        compare(page.inGame, false)
        compare(page.phase, "resume", "the saved game is offered next time")
        compare(gameStore.hostGame().phase, "choose", "and is still saved")
    }

    function test_leavingTheSetUpGoesStraightHome() {
        const page = open()
        homeSpy.target = page
        wait(100)
        mouseClick(findChild(page, "leaveButton"))
        compare(homeSpy.count, 1)
        verify(!page.leaveSheet.visible)
    }

    // ---- statistics ----

    function test_hostRoundsAreNeverRecordedInTheStatistics() {
        const before = JSON.stringify(gameStore.statistics())
        const page = begin("short", 2)
        toDeclare(page)
        page.declare(0, 7)
        page.declareNothing(1)
        page.checkAnswers()
        page.submitWord("darkest")
        page.nextRound()
        toDeclare(page, numbersRound)
        page.declare(0, 106)
        page.declareNothing(1)
        page.checkAnswers()
        page.submitNumbers({ steps: [[100, "+", 6]], answer: 106 })
        page.nextRound()
        page.nextRound()   // ignored: not in a reveal
        page.startConundrumWith(conundrumRound)
        page.buzz(0)
        page.answerConundrum("adventure")
        compare(JSON.stringify(gameStore.statistics()), before, "Host results do not count")
    }

    // ---- accessibility and size ----

    function test_theSetUpControlsHaveNamesAndRoomForAFinger() {
        const page = open()
        wait(100)
        compare(a11y.info(findChild(page, "playerName0")).name, "Name of player 1")
        compare(a11y.info(findChild(page, "addPlayer")).role, "Button")
        compare(a11y.info(findChild(page, "removePlayer0")).name, "Remove player 1")
        compare(a11y.info(findChild(page, "gameShort")).name, "Short")
        compare(a11y.info(findChild(page, "clockChoice")).name, "Clock")
        for (const name of ["addPlayer", "removePlayer0", "gameShort", "gameFull", "gameCustom", "startGame", "leaveButton"]) {
            const control = findChild(page, name)
            verify(control !== null, name)
            verify(control.height >= Theme.touchTarget, name + " is at least 44 tall")
            verify(control.width >= Theme.touchTarget, name + " is at least 44 wide")
        }
    }

    function test_theDeclareControlsHaveNames() {
        const page = begin("short", 2)
        toDeclare(page)
        wait(100)
        compare(a11y.info(findChild(page, "declare0")).name, "Ann: letters in the word")
        compare(a11y.info(findChild(page, "declareNothing1")).name, "Bob: nothing")
        compare(a11y.info(findChild(page, "checkAnswers")).role, "Button")
        verify(findChild(page, "declare0").height >= Theme.touchTarget)
        verify(findChild(page, "declareNothing1").height >= Theme.touchTarget)
    }

    function test_theCheckControlsHaveNamesAndSizes() {
        const page = begin("short", 2)
        toDeclare(page)
        page.declare(0, 6)
        page.declareNothing(1)
        page.checkAnswers()
        wait(100)
        compare(a11y.info(findChild(page, "wordField")).name, "The word shown")
        for (const name of ["checkWord", "cannotShow"]) {
            verify(findChild(page, name).height >= Theme.touchTarget, name)
        }
        compare(findChild(page, "checkHeading").text, "Ann shows their answer")
    }

    function test_scoreRowsAreNamedByPlaceNameAndPoints() {
        const page = begin("short", 3)
        page.scores = [4, 12, 8]
        page.toFinal()
        wait(100)
        const row = findChild(findChild(page, "finalBoard"), "scoreRow0")
        verify(row !== null)
        compare(a11y.info(row).name, "Position 1, Bob, 12 points")
    }

    function test_theScoreboardHasTwoColumnsOnAWideScreenAndOneOnAPhone() {
        const wide = begin("short", 4)
        wide.toFinal()
        wait(100)
        verify(wide.twoColumns)
        verify(findChild(wide, "finalBoard").twoColumns)

        Metrics.formFactor = FormFactor.phonePortrait
        const phone = open(390, 760)
        verify(!phone.twoColumns)
        phone.addPlayer()
        phone.startGame()
        phone.toFinal()
        wait(100)
        verify(!findChild(phone, "finalBoard").twoColumns)
        const row = findChild(findChild(phone, "finalBoard"), "scoreRow0")
        verify(row.width <= phone.width, "a row fits the screen")
    }

    function test_theSetUpFitsAPhone() {
        Metrics.formFactor = FormFactor.phonePortrait
        const page = open(360, 740)
        wait(100)
        for (const name of ["playerName0", "addPlayer", "gameShort", "gameFull", "gameCustom", "startGame"]) {
            const control = findChild(page, name)
            verify(control !== null, name)
            const at = control.mapToItem(page, 0, 0)
            verify(at.x >= 0 && at.x + control.width <= page.width, name + " is inside the screen")
        }
    }

    function test_thePhoneBuzzersAreEasyToHit() {
        Metrics.formFactor = FormFactor.phonePortrait
        const page = open(360, 740)
        page.addPlayer()
        page.startGame()
        page.startConundrumWith(conundrumRound)
        wait(100)
        for (let i = 0; i < 3; ++i) {
            const button = findChild(page, "buzz" + i)
            verify(button.height >= Theme.touchTarget, "buzz" + i)
            const at = button.mapToItem(page, 0, 0)
            verify(at.x >= 0 && at.x + button.width <= page.width, "buzz" + i + " is inside the screen")
        }
    }
}
