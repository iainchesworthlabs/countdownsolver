// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtTest
import Countdown

// The home screen: a card for each mode, Daily's streak and date, and how each is reached.
TestCase {
    id: testCase
    name: "HomePage"
    when: windowShown
    visible: true
    width: 1000
    height: 720

    Component { id: homeComponent; HomePage {} }
    SignalSpy { id: requests; signalName: "modeRequested" }

    function cleanup() {
        gameStore.resetStatisticsAndHistory()
        Metrics.formFactor = FormFactor.desktop
        languageManager.setLanguage("en")
        requests.target = null
        requests.clear()
    }

    function open(today, w, h) {
        const page = createTemporaryObject(homeComponent, testCase,
                                           { width: w || 1000, height: h || 700, todayOverride: today || "2027-02-10" })
        verify(page !== null)
        wait(30)
        return page
    }

    // The arguments of the nth signal, as a plain array.
    function sent(n) {
        return [requests.signalArguments[n][0], requests.signalArguments[n][1]]
    }

    function day(date, completed) {
        const rounds = []
        for (let i = 0; i < 5; ++i) rounds.push({ submitted: completed || i < 2, points: 3 })
        verify(gameStore.saveDaily({ date: date, rounds: rounds }))
    }

    function test_everyModeHasACardNamedForIt() {
        const page = open()
        for (const [name, label] of [["playCard", "Play"], ["dailyCard", "Daily"], ["hostCard", "Host"], ["solveCard", "Solve"]]) {
            const card = findChild(page, name)
            verify(card !== null, name)
            compare(a11y.info(card).role, "Button")
            compare(a11y.info(card).name, label)
            verify(card.width >= Theme.touchTarget && card.height >= Theme.touchTarget)
        }
    }

    function test_theCardsAskForTheirMode() {
        const page = open()
        requests.target = page
        mouseClick(findChild(page, "hostCard"))
        compare(requests.count, 1)
        compare(sent(0), ["host", ""])
        mouseClick(findChild(page, "solveCard"))
        compare(sent(1), ["solve", ""])
        mouseClick(findChild(page, "dailyCard"))
        compare(sent(2), ["daily", ""])
        mouseClick(findChild(page, "playCard"))
        compare(sent(3), ["play", ""])
    }

    function test_theKindsOnThePlayCardAreButtonsThatNameTheKind() {
        const page = open()
        requests.target = page
        for (const kind of ["numbers", "letters", "conundrum"]) {
            const chip = findChild(page, "play_" + kind)
            verify(chip !== null, kind)
            compare(a11y.info(chip).role, "Button")
            mouseClick(chip)
        }
        compare(requests.count, 3)
        compare(sent(0), ["play", "numbers"])
        compare(sent(2), ["play", "conundrum"])
    }

    function test_aCardOpensWithTheKeyboard() {
        const page = open()
        requests.target = page
        const host = findChild(page, "hostCard")
        host.forceActiveFocus(Qt.TabFocusReason)
        keyClick(Qt.Key_Return)
        compare(requests.count, 1)
        compare(sent(0), ["host", ""])
    }

    function test_dailyShowsTheDateAndTheStreak() {
        day("2027-02-07", true)
        day("2027-02-08", true)
        day("2027-02-09", true)
        const page = open("2027-02-10")
        compare(page.streak, 3)
        compare(page.dailyDone, false)
        compare(findChild(findChild(page, "dailyCard"), "modeBadge").text, "10 Feb")
        verify(page.dailySummary.indexOf("available") >= 0)
        compare(findChild(page, "streakDays").text, "3")
        compare(a11y.info(findChild(page, "dailyCard")).description, page.dailySummary)
    }

    function test_theWeekShowsDoneTodayAndMissedDaysByShape() {
        day("2027-02-08", true)
        day("2027-02-09", true)
        const page = open("2027-02-10")
        const states = page.week.map(function (m) { return m.state })
        compare(states, ["missed", "missed", "missed", "missed", "done", "done", "today"])
        compare(page.week.length, 7)
    }

    function test_afterTodaysSetIsDoneTheCardSaysSo() {
        const page = open("2027-02-10")
        compare(page.dailyDone, false)
        day("2027-02-10", true)   // the store tells the page, which reads it again
        compare(page.dailyDone, true)
        compare(page.streak, 1)
        verify(page.dailySummary.indexOf("Done") >= 0)
        compare(page.week[6].state, "done")
    }

    function test_aStartedButUnfinishedSetDoesNotCount() {
        day("2027-02-10", false)
        const page = open("2027-02-10")
        compare(page.dailyDone, false)
        compare(page.streak, 0)
    }

    function test_stacksOnAPhoneAndSitsSideBySideOnADesktop() {
        Metrics.formFactor = FormFactor.phonePortrait
        let page = open("2027-02-10", 390, 760)
        verify(findChild(page, "wordmark").visible, "the name heads a phone's home")
        const play = findChild(page, "playCard")
        const daily = findChild(page, "dailyCard")
        verify(play.width > 300, "Play is as wide as the screen: " + play.width)
        verify(daily.mapToItem(page, 0, 0).y >= play.mapToItem(page, 0, 0).y + play.height,
               "Daily is under Play")
        page.destroy()
        Metrics.formFactor = FormFactor.desktop
        page = open("2027-02-10", 1100, 700)
        verify(findChild(page, "wordmark") === null, "a wide window has the rail's name instead")
        const wideDaily = findChild(page, "dailyCard")
        const widePlay = findChild(page, "playCard")
        verify(wideDaily.mapToItem(page, 0, 0).x >= widePlay.mapToItem(page, 0, 0).x + widePlay.width,
               "Daily is beside Play")
    }

    // The summary is the last line of a card: when it is inside, everything above it is too.
    function test_everyCardHoldsItsWordsOnAPhoneInEveryLanguage() {
        Metrics.formFactor = FormFactor.phonePortrait
        for (const language of languageManager.availableLanguages()) {
            verify(languageManager.setLanguage(language.code))
            for (const width of [320, 390]) {
                const page = open("2027-02-10", width, 700)
                for (const name of ["playCard", "dailyCard", "hostCard", "solveCard"]) {
                    const card = findChild(page, name)
                    const summary = findChild(card, "modeSummary")
                    const bottom = summary.mapToItem(card, 0, summary.height).y
                    const where = [name, language.code, width].join(" ")
                    verify(summary.height > 0, where)
                    verify(bottom <= card.height - card.bottomPadding + 1,
                           where + ": " + bottom + " of " + card.height)
                }
                page.destroy()
            }
        }
    }

    // What a 6.3-inch iPhone leaves for the screen, between its status bar and the tab bar.
    function test_aPhoneShowsEveryCardWithoutScrolling() {
        Metrics.formFactor = FormFactor.phonePortrait
        const page = open("2027-02-10", 402, 712)
        for (const name of ["wordmark", "playCard", "dailyCard", "hostCard", "solveCard"]) {
            const item = findChild(page, name)
            const top = item.mapToItem(page, 0, 0).y
            verify(top >= 0, name + " starts at " + top)
            verify(top + item.height + Theme.shadowPanel <= page.height,
                   name + " ends at " + (top + item.height) + " of " + page.height)
        }
    }

    Component {
        id: mirroredHome
        Item {
            width: 1100
            height: 700
            LayoutMirroring.enabled: true
            LayoutMirroring.childrenInherit: true
            property alias page: inner
            HomePage { id: inner; anchors.fill: parent; todayOverride: "2027-02-10" }
        }
    }

    function test_theCardsMirrorInARightToLeftLanguage() {
        const holder = createTemporaryObject(mirroredHome, testCase)
        wait(30)
        const page = holder.page
        const play = findChild(page, "playCard").mapToItem(page, 0, 0).x
        const daily = findChild(page, "dailyCard").mapToItem(page, 0, 0).x
        verify(play > daily, "Play is on the right when mirrored")
    }
}
