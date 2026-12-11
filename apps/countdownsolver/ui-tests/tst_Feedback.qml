// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtTest
import Countdown

// Which events the screens raise, and the two switches in Settings. What each
// event sounds and feels like is tested in C++ (tests/feedback_test.cpp).
TestCase {
    id: testCase
    name: "Feedback"
    when: windowShown
    visible: true
    width: 900
    height: 700

    Component { id: numbersComponent; NumbersPage {} }
    Component { id: lettersComponent; LettersPage {} }
    Component { id: conundrumComponent; ConundrumPage {} }
    Component { id: timerComponent; RoundTimer {} }
    Component { id: settingsComponent; SettingsPage { width: 900; height: 700 } }

    SignalSpy { id: events; target: Feedback; signalName: "played" }

    function initTestCase() {
        tryCompare(solver, "dictionariesReady", true, 30000)
    }

    function init() {
        Feedback.cancelReveal()
        events.clear()
    }

    function cleanup() {
        Feedback.cancelReveal()
        Feedback.sound = false
        Feedback.haptics = true
        Feedback.hapticsAvailable = false
    }

    // The events so far, as "name" or "name:level".
    function heard() {
        const out = []
        for (let i = 0; i < events.count; ++i) {
            const event = events.signalArguments[i][0]
            const level = events.signalArguments[i][1]
            out.push(event === "tick" || event === "step" ? event + ":" + level : event)
        }
        return out
    }

    function make(component) {
        const item = createTemporaryObject(component, testCase)
        verify(item !== null)
        events.clear()
        return item
    }

    function test_defaults() {
        compare(Feedback.sound, false)
        compare(Feedback.haptics, true)
    }

    function test_settingsAreSaved() {
        Feedback.sound = true
        Feedback.haptics = false
        compare(preferences.soundEnabled, true)
        compare(preferences.hapticsEnabled, false)
        compare(appRestart.afterRestart("Feedback.sound"), true)
        compare(appRestart.afterRestart("Feedback.haptics"), false)
    }

    function test_choosingNumbers() {
        const page = make(numbersComponent)
        page.addNumber(25)
        page.addNumber(25) // There is only one 25.
        compare(heard(), ["pick", "reject"])
    }

    function test_typingANumberThatIsNotOnTheBoard() {
        const page = make(numbersComponent)
        page.typeDigit("1")
        page.typeDigit("1")
        page.commitBuffer()
        compare(heard(), ["reject"])
    }

    function test_theTargetTakesThreeDigits() {
        const page = make(numbersComponent)
        page.targetDigit("1")
        page.targetDigit("2")
        page.targetDigit("3")
        page.targetDigit("4")
        compare(heard(), ["pick", "pick", "pick", "reject"])
    }

    function test_anExactRevealStepsThenCelebrates() {
        Feedback.reveal(3, true)
        tryCompare(events, "count", 4)
        compare(heard(), ["step:0", "step:1", "step:2", "exact"])
    }

    function test_aCloseRevealOnlySteps() {
        Feedback.reveal(2, false)
        tryCompare(events, "count", 2)
        wait(Feedback.revealInterval * 3)
        compare(heard(), ["step:0", "step:1"])
    }

    function test_aCancelledRevealGoesQuiet() {
        Feedback.reveal(5, true)
        Feedback.cancelReveal()
        wait(Feedback.revealInterval * 3)
        compare(heard(), ["step:0"])
    }

    function test_solvingNumbersReveals() {
        const page = make(numbersComponent)
        page.numbers = [25, 50, 1, 2, 3, 4]
        page.target = "100"
        page.recalc()
        tryVerify(function () { return page.result !== null }, 30000)
        tryVerify(function () { return heard().indexOf("exact") >= 0 })
        compare(heard()[0], "step:0")
    }

    function test_lettersPicksAndSolves() {
        const page = make(lettersComponent)
        page.addLetter("A")
        compare(heard(), ["pick"])
        events.clear()
        page.cueResult() // Nothing solved yet.
        compare(heard(), ["reject"])
        events.clear()
        page.randomRack()
        compare(events.count, 1)
    }

    function test_aFullRackRejectsAnotherLetter() {
        const page = make(lettersComponent)
        for (let i = 0; i < solver.rackSize(); ++i)
            page.addLetter("A")
        events.clear()
        page.addLetter("A")
        compare(heard(), ["reject"])
    }

    function test_solvingAConundrum() {
        const page = make(conundrumComponent)
        page.randomConundrum()
        compare(heard(), ["exact"])
        events.clear()
        page.clearAll()
        page.addLetter("A")
        compare(heard(), ["pick"])
    }

    function test_theTimerTicksThroughTheLastTenSeconds() {
        const timer = make(timerComponent)
        for (let second = 29; second >= 0; --second)
            timer.remaining = second
        compare(heard(), ["tick:10", "tick:9", "tick:8", "tick:7", "tick:6",
                          "tick:5", "tick:4", "tick:3", "tick:2", "tick:1", "timeUp"])
    }

    function test_aTimerSetStraightToAValueIsSilent() {
        const timer = make(timerComponent)
        timer.remaining = 5
        timer.remaining = 30
        timer.remaining = 0
        compare(heard(), [])
    }

    function test_theSwitchesInSettings() {
        Feedback.hapticsAvailable = true
        const page = make(settingsComponent)
        const sound = findChild(page, "soundSwitch")
        const haptics = findChild(page, "hapticsSwitch")
        verify(sound !== null)
        verify(haptics !== null)
        compare(sound.checked, false)
        compare(haptics.checked, true)

        // What a click does: flips the switch, then emits toggled().
        sound.toggle()
        sound.toggled()
        compare(preferences.soundEnabled, true)
        compare(heard(), ["pick"])

        haptics.toggle()
        haptics.toggled()
        compare(preferences.hapticsEnabled, false)

        // Still bound after being toggled.
        Feedback.sound = false
        compare(sound.checked, false)
    }

    function test_theHapticsSwitchNeedsSomethingToVibrate() {
        Feedback.hapticsAvailable = false
        const page = make(settingsComponent)
        verify(findChild(page, "soundSwitch") !== null)
        compare(findChild(page, "hapticsSwitch"), null)
        Feedback.hapticsAvailable = true
        tryVerify(function () { return findChild(page, "hapticsSwitch") !== null })
    }
}
