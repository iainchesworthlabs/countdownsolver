// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtTest
import Countdown

// Daily: starting a date, one attempt, carrying on after the app was closed, the result and the
// share card.
TestCase {
    id: testCase
    name: "DailyPage"
    when: windowShown
    visible: true
    width: 1000
    height: 760

    Component { id: dailyComponent; DailyPage {} }
    SignalSpy { id: madeSpy; target: game; signalName: "finished" }
    SignalSpy { id: sharedSpy; target: shareService; signalName: "shared" }

    readonly property string date: "2027-02-10"

    function cleanup() {
        gameStore.resetStatisticsAndHistory()
        preferences.clockSeconds = 30
        Metrics.formFactor = FormFactor.desktop
        languageManager.setLanguage("en")
        madeSpy.clear()
        sharedSpy.clear()
    }

    function open(today, w, h) {
        const page = createTemporaryObject(dailyComponent, testCase,
                                           { width: w || 1000, height: h || 720, todayOverride: today || date })
        verify(page !== null)
        wait(30)
        return page
    }

    // The set for a date, from the backend.
    function makeSet(day) {
        madeSpy.clear()
        const id = game.makeDailySet(day)
        tryVerify(function () {
            for (let i = 0; i < madeSpy.count; ++i) if (madeSpy.signalArguments[i][0] === id) return true
            return false
        }, 20000)
        for (let i = 0; i < madeSpy.count; ++i) if (madeSpy.signalArguments[i][0] === id) return madeSpy.signalArguments[i][1]
        return null
    }

    function round(points, max, clock) {
        return { submitted: true, points: points, maxPoints: max, clock: clock === undefined ? 30 : clock,
                 startedAt: Date.now() - 60000, recorded: true, answer: { word: "", solved: false, steps: [], answer: 0 } }
    }

    // A saved date with the rounds given (a list of round records).
    function saveDay(day, set, rounds) {
        verify(gameStore.saveDaily({ date: day, language: set.language,
                                     version: set.version, set: set.rounds, rounds: rounds }))
    }

    function completedDay(day, clock) {
        const set = makeSet(day)
        saveDay(day, set, [round(18, 18, clock), round(10, 10, clock), round(7, 18, clock), round(0, 10, clock), round(10, 10, clock)])
        return set
    }

    function test_theBannerHoldsItsWordsInEveryLanguage() {
        for (const language of languageManager.availableLanguages()) {
            verify(languageManager.setLanguage(language.code))
            for (const formFactor of [FormFactor.phonePortrait, FormFactor.desktop]) {
                Metrics.formFactor = formFactor
                const page = open(date, formFactor === FormFactor.desktop ? 1000 : 320, 700)
                const banner = findChild(page, "dailyBanner")
                const summary = findChild(banner, "modeSummary")
                const bottom = summary.mapToItem(banner, 0, summary.height).y
                verify(summary.height > 0)
                verify(bottom <= banner.height - banner.bottomPadding + 1,
                       language.code + ": " + bottom + " of " + banner.height)
                page.destroy()
            }
        }
    }

    // ---- starting the date ----

    function test_aFreshDateOffersToStartAndMakesTheSet() {
        const page = open()
        compare(page.phase, "intro")
        compare(page.dayText(page.today), "10 Feb")
        const start = findChild(page, "startToday")
        verify(start.visible)
        compare(a11y.info(start).role, "Button")
        verify(start.height >= Theme.touchTarget)
        mouseClick(start)
        tryVerify(function () { return page.started }, 20000)
        compare(page.phase, "intro")
        compare(page.set.length, 5)
        compare(page.record.language, "en")
        compare(page.record.date, date)
        compare(page.roundIndex, 0)
        verify(findChild(page, "startRound").visible)
        compare(findChild(page, "nextRoundKind").text, "Letters")
        // Saved at once: closing the app now does not lose the date.
        compare(gameStore.dailyRecord(date).set.length, 5)
    }

    function test_theSetIsTheSameAsTheBackendMakesForTheDate() {
        const page = open()
        mouseClick(findChild(page, "startToday"))
        tryVerify(function () { return page.started }, 20000)
        const direct = makeSet(date)
        compare(JSON.stringify(page.set), JSON.stringify(direct.rounds))
    }

    function test_startingARoundSavesWhenItStartedAndTheClock() {
        preferences.clockSeconds = 60
        const page = open()
        mouseClick(findChild(page, "startToday"))
        tryVerify(function () { return page.started }, 20000)
        const before = Date.now()
        mouseClick(findChild(page, "startRound"))
        compare(page.phase, "round")
        const saved = gameStore.dailyRecord(date).rounds[0]
        verify(saved.startedAt >= before && saved.startedAt <= Date.now())
        compare(saved.clock, 60)
        tryVerify(function () { return findChild(page, "roundTimer").duration === 60 }, 2000)
    }

    // ---- one round, then the next ----

    function test_finishingARoundSavesItsAnswerScoresItAndOffersTheNext() {
        const page = open()
        mouseClick(findChild(page, "startToday"))
        tryVerify(function () { return page.started }, 20000)
        mouseClick(findChild(page, "startRound"))
        page.finishNow()
        tryVerify(function () { return page.rounds[0] && page.rounds[0].points !== undefined }, 20000)
        verify(page.rounds[0].submitted)
        compare(page.rounds[0].maxPoints, 18)
        compare(gameStore.statistics().letters.played, 1)
        mouseClick(findChild(page, "nextButton"))
        compare(page.phase, "intro")
        compare(page.roundIndex, 1)
        compare(findChild(page, "nextRoundKind").text, "Numbers")
    }

    // ---- carrying on after the app was closed ----

    function test_aStartedRoundCarriesOnWithTheTimeThatIsLeft() {
        const set = makeSet(date)
        const started = round(18, 18)
        saveDay(date, set, [started, { startedAt: Date.now() - 20000, clock: 30, submitted: false }])
        const page = open()
        compare(page.phase, "round")
        compare(page.roundIndex, 1)
        const timer = findChild(page, "roundTimer")
        tryVerify(function () { return timer.secondsLeft <= 10 && timer.secondsLeft >= 8 }, 3000,
                  "about 10 seconds left, got " + timer.secondsLeft)
        verify(!findChild(page, "pauseButton").visible, "Daily has no pause")
    }

    function test_withNoTimeLeftTheSavedAnswerIsSubmitted() {
        const set = makeSet(date)
        saveDay(date, set, [round(18, 18), { startedAt: Date.now() - 100000, clock: 30, submitted: false }])
        const page = open()
        tryVerify(function () { return page.rounds[1] && page.rounds[1].submitted }, 10000)
        tryVerify(function () { return page.rounds[1].points !== undefined }, 20000)
    }

    function test_aDateAnsweredButNotScoredIsScoredOnReturn() {
        const set = makeSet(date)
        const unscored = { submitted: true, clock: 30, startedAt: Date.now() - 50000,
                           answer: { word: "", kept: "" } }
        saveDay(date, set, [unscored])
        const page = open()
        compare(page.rounds[0].points, 0)
        compare(page.rounds[0].maxPoints, 18)
        compare(gameStore.statistics().letters.played, 1, "and it counts once")
        page.refresh()
        compare(gameStore.statistics().letters.played, 1)
    }

    // ---- another language ----

    function test_anEnglishSetScoresEnglishWordsInEveryLanguage() {
        const set = makeSet(date)
        const rack = set.rounds[0].rack
        madeSpy.clear()
        const id = game.revealLetters(rack)
        tryVerify(function () { return madeSpy.count > 0 && madeSpy.signalArguments[0][0] === id }, 20000)
        const word = madeSpy.signalArguments[0][1].longest[0]
        verify(languageManager.setLanguage("fr"))
        saveDay(date, set, [{ submitted: true, clock: 30, startedAt: Date.now() - 50000,
                              answer: { word: word, kept: "" } }])
        const page = open()
        verify(page.rounds[0].points > 0, word + " counts")
        page.reviewIndex = 0
        page.phase = "review"
        const verdict = findChild(page, "verdict")
        compare(verdict.value, String(page.rounds[0].points))
    }

    // ---- midnight ----

    function test_aSetStartedBeforeMidnightCanBeFinishedAfterIt() {
        const set = makeSet(date)
        const now = Date.now() - 60000
        const done = { submitted: true, points: 0, maxPoints: 10, clock: 30, startedAt: now, recorded: true,
                       answer: { word: "", solved: false, steps: [], answer: 0 } }
        saveDay(date, set, [done, done, done])
        const page = open()
        compare(page.roundIndex, 3)
        page.todayOverride = "2027-02-11"
        compare(page.today, date, "the date it started")
        for (let i = 3; i < 5; ++i) {
            mouseClick(findChild(page, "startRound"))
            page.finishNow()
            tryVerify(function () { return page.rounds[i] && page.rounds[i].points !== undefined }, 20000)
            const next = findChild(page, "nextButton")
            tryVerify(function () { return next.visible }, 5000)
            next.clicked()
            wait(50)
        }
        compare(page.phase, "result")
        compare(page.today, date)
        verify(gameStore.dailyRecord(date).completed)
        page.checkDate()
        compare(page.phase, "result", "the late result stays until the player leaves")
        page.refresh()
        compare(page.today, "2027-02-11")
        compare(page.phase, "intro")
    }

    function test_midnightWhileTheSetIsMadeStartsNothing() {
        const page = open()
        page.startToday()
        compare(page.phase, "dealing")
        page.todayOverride = "2027-02-11"
        tryVerify(function () { return page.pendingSet === 0 }, 20000)
        compare(page.phase, "intro")
        verify(!page.started)
        compare(gameStore.dailyRecord(date).set, undefined)
        compare(gameStore.dailyRecord("2027-02-11").set, undefined)
    }

    // ---- the result ----

    function test_aCompletedDateShowsTheResultAndCannotBePlayedAgain() {
        completedDay(date)
        const page = open()
        compare(page.phase, "result")
        compare(page.total, 45)
        compare(page.maximum, 66)
        verify(!findChild(page, "startToday").visible)
        const banner = findChild(page, "dailyResult")
        compare(banner.value, "45")
        compare(a11y.info(banner).name, "Daily " + page.dateText("2027-02-10") + ". 45 out of 66 points.")
        compare(page.streak, 1)
        // Opening it again, and with the device date moved back and forward, shows the same.
        page.refresh()
        compare(page.phase, "result")
        const back = open("2027-02-09")
        compare(back.phase, "intro", "the day before was never played")
        back.todayOverride = date
        compare(back.phase, "result")
    }

    function test_theResultHasOneReviewButtonForEachRound() {
        completedDay(date)
        const page = open()
        for (let i = 0; i < 5; ++i) {
            const button = findChild(page, "reviewRound_" + i)
            verify(button !== null, "round " + i)
            verify(button.height >= Theme.touchTarget)
        }
        mouseClick(findChild(page, "reviewRound_1"))
        compare(page.phase, "review")
        mouseClick(findChild(page, "reviewBack"))
        compare(page.phase, "result")
    }

    function test_theResultGivesTheAnswerToTheConundrum() {
        const set = completedDay(date)
        const page = open()
        compare(page.phase, "result")
        tryVerify(function () { return page.conundrumAnswers.length > 0 }, 20000)
        verify(findChild(page, "resultAnswers").visible)
        const letters = word => String(word).toLowerCase().split("").sort().join("")
        compare(letters(page.conundrumAnswers[0]), letters(set.rounds[4].scramble))
    }

    // Time runs out on a conundrum with no word entered; the player goes away and comes back.
    function test_theAnswerStaysOnScreenUntilThePlayerGoesOn() {
        const set = makeSet(date)
        saveDay(date, set, [round(18, 18), round(10, 10), round(7, 18), round(0, 10),
                            { startedAt: Date.now() - 100000, clock: 30, submitted: false }])
        const page = open()
        tryVerify(function () { return page.rounds[4].points !== undefined }, 20000)
        const answers = findChild(page, "answers")
        tryVerify(function () { return answers.visible }, 20000)
        page.visible = false
        page.visible = true
        compare(page.phase, "round")
        verify(findChild(page, "answers").visible)
        mouseClick(findChild(page, "nextButton"))
        compare(page.phase, "result")
    }

    function test_theStreakCountsConsecutiveCompletedDates() {
        completedDay("2027-02-08")
        completedDay("2027-02-09")
        completedDay(date)
        const page = open()
        compare(page.streak, 3)
    }

    // ---- the share card ----

    function test_theShareCardHasTheMarksAndNeverTheTiles() {
        const set = completedDay(date)
        const page = open()
        const card = findChild(page, "shareCard")
        compare(card.total, 45)
        compare(card.maximum, 66)
        compare(card.marks.map(function (m) { return m.kind + ":" + m.state }),
                ["letters:full", "numbers:full", "letters:some", "numbers:none", "conundrum:full"])
        const text = card.shareText
        verify(text.indexOf("Countdown Solver Daily · 2027-02-10 · EN") === 0, text)
        verify(text.indexOf("45/66") >= 0)
        verify(text.indexOf("A● #● A◐ #○ ?●") >= 0, text)
        verify(text.indexOf("https://iainchesworthlabs.com/countdownsolver/") >= 0)
        verify(text.indexOf("60 s") < 0 && text.indexOf("no clock") < 0, "30 seconds is not noted")
        // Nothing of the rounds themselves.
        for (const r of set.rounds) {
            for (const t of (r.tiles || [])) {
                if (r.type === "letters" || r.type === "conundrum") {
                    verify(text.indexOf(" " + t + " ") < 0, "tile " + t)
                }
            }
            if (r.type === "numbers") verify(text.indexOf("target " + r.target) < 0)
        }
        compare(a11y.info(card).name, "Result card: 45 out of 66 points")
    }

    function test_theShareCardNotesAClockThatWasNotThirtySeconds() {
        completedDay(date, 60)
        let page = open()
        verify(findChild(page, "shareCard").shareText.indexOf("60 s") >= 0)
        page.destroy()
        gameStore.resetStatisticsAndHistory()
        completedDay(date, 0)
        page = open()
        verify(findChild(page, "shareCard").shareText.indexOf("no clock") >= 0)
    }

    function test_eachMarkSaysItsKindAndHowItWentInWords() {
        completedDay(date)
        const page = open()
        const mark = findChild(page, "cardMark3")
        compare(a11y.info(mark).name, "Numbers: no points")
        compare(a11y.info(findChild(page, "cardMark0")).name, "Letters: full points")
        compare(a11y.info(findChild(page, "cardMark2")).name, "Letters: some points")
    }

    function test_sharingHandsTheTextToTheShareService() {
        completedDay(date)
        const page = open()
        const button = findChild(page, "shareButton")
        compare(button.text, "Copy result", "no share sheet in the tests, so it copies")
        sharedSpy.clear()
        button.clicked()   // the button is below the fold of the test window
        tryVerify(function () { return sharedSpy.count === 1 }, 5000)
        compare(sharedSpy.signalArguments[0][0], findChild(page, "shareCard").shareText)
    }

    function test_theResultFitsAPhone() {
        completedDay(date)
        Metrics.formFactor = FormFactor.phonePortrait
        const page = open(date, 390, 760)
        const button = findChild(page, "shareButton")
        verify(button.height >= Theme.touchTarget)
        verify(findChild(page, "shareCard").width <= 390)
    }
}
