// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtTest
import Countdown

TestCase {
    id: testCase
    name: "NumbersPage"

    Component { id: pageComponent; NumbersPage {} }

    function cleanup() {
        Metrics.formFactor = FormFactor.desktop
    }

    // The page area left under the header, the Input/Results toggle and the
    // tab bar is short on a phone. Solve must stay inside it, with the cards
    // scrolling above it, rather than rolling off the bottom.
    function test_solveStaysInViewOnShortPortraitWindows_data() {
        return [
            { tag: "iPhone 17",      form: FormFactor.phonePortrait,  w: 402, h: 560 },
            { tag: "iPhone SE",      form: FormFactor.phonePortrait,  w: 375, h: 440 },
            { tag: "smallest phone", form: FormFactor.phonePortrait,  w: 320, h: 330 },
            { tag: "iPad mini",      form: FormFactor.tabletPortrait, w: 744, h: 700 },
            { tag: "short tablet",   form: FormFactor.tabletPortrait, w: 744, h: 400 }
        ]
    }

    function test_solveStaysInViewOnShortPortraitWindows(data) {
        Metrics.formFactor = data.form
        const page = createTemporaryObject(pageComponent, testCase, { width: data.w, height: data.h })
        verify(page !== null)

        const solve = findChild(page, "solveButton")
        verify(solve !== null)
        const topLeft = solve.mapToItem(page, 0, 0)
        verify(topLeft.x >= 0, "Solve starts left of the page")
        verify(topLeft.y >= 0, "Solve starts above the page")
        verify(topLeft.x + solve.width <= page.width, "Solve runs past the right edge")
        verify(topLeft.y + solve.height <= page.height, "Solve runs past the bottom edge")

        // Gone before cleanup() puts the metrics back, which would otherwise
        // re-evaluate this layout's per-form-factor bindings with no form factor.
        page.destroy()
        wait(10)
    }

    // What a 6.3-inch iPhone leaves under the title and the two switches.
    function test_theTargetAndItsKeysAreNotCutOffOnAPhone() {
        Metrics.formFactor = FormFactor.phonePortrait
        const page = createTemporaryObject(pageComponent, testCase, { width: 402, height: 524 })
        verify(page !== null)
        const keys = findChild(page, "targetKeys")
        const solve = findChild(page, "solveButton")
        // The row of Random game, Backspace and Clear is above Solve.
        const actionsTop = solve.parent.mapToItem(page, 0, 0).y
        tryVerify(function () { return keys.mapToItem(page, 0, keys.height).y + Theme.shadowControl <= actionsTop }, 2000,
                  "the keys end at " + keys.mapToItem(page, 0, keys.height).y + ", the buttons start at " + actionsTop)
        page.destroy()
        wait(10)
    }

    function test_initialState() {
        const page = createTemporaryObject(pageComponent, testCase)
        verify(page !== null)
        compare(page.numbers.length, 0)
        compare(page.target, "")
        compare(page.result, null)
    }

    function test_solveExactMatch() {
        const page = createTemporaryObject(pageComponent, testCase)
        verify(page !== null)

        // The real board supplies only one tile each of 25/50/75/100, so
        // 25 + 75 (each used once) is the exact-solve combination here,
        // padded with four small numbers (each also used at most once) to
        // reach the required six.
        page.addNumber(25)
        page.addNumber(75)
        page.addNumber(1)
        page.addNumber(2)
        page.addNumber(3)
        page.addNumber(4)
        compare(page.numbers.length, 6)

        page.targetDigit("1")
        page.targetDigit("0")
        page.targetDigit("0")
        compare(page.target, "100")

        page.recalc()
        // Solving now runs on a worker thread (Solver::solveNumbersAsync);
        // the result arrives via a signal once the event loop processes it.
        tryVerify(function () { return page.result !== null }, 5000)
        compare(page.result.exact, true)
        compare(page.result.value, 100)
        compare(page.result.diff, 0)
        verify(page.result.steps.length > 0)
    }

    function test_clearAllResetsState() {
        const page = createTemporaryObject(pageComponent, testCase)
        page.addNumber(50)
        page.addNumber(75)
        page.targetDigit("5")
        page.clearAll()

        compare(page.numbers.length, 0)
        compare(page.target, "")
        compare(page.result, null)
    }

    function test_randomGameProducesAPlayableRound() {
        const page = createTemporaryObject(pageComponent, testCase)
        page.randomGame()

        compare(page.numbers.length, 6)
        verify(page.targetIsValid())
        // randomGame() draws a genuinely random round, which - unlike the
        // fixed round below - may have no exact solution. search() (see
        // numbers_game.cpp) only stops early on an exact match; lacking one,
        // it exhaustively walks the whole combination tree. Measured against
        // this repo's actual solveNumbers(), that non-exact path is ~50x
        // slower under the ASan+UBSan instrumentation every CI job builds
        // with (10-25s observed vs a few hundred ms unsanitized), so a short
        // fixed tryVerify() timeout here previously made this test flake.
        //
        // verify(page.busy) confirms recalc() actually kicked off a solve
        // synchronously (recalc() sets busy before returning). The generous
        // tryVerify() below then drains that solve before this function
        // returns and `page` is destroyed - it must run to completion here,
        // not just start, or the still-running background solve finishes
        // later and delivers its result through the shared `solver`
        // singleton's Connections to whichever *other* test's page happens
        // to be alive and listening at that moment. That isn't hypothetical:
        // dropping this wait once let this round's stale result land on
        // test_solveExactMatch's page instead (QtQuickTest doesn't run
        // test functions in source order), failing it with an unrelated
        // value. The timeout is generous rather than tight on purpose - it
        // only needs to bound worst-case runtime, not catch a real failure,
        // since solveNumbers() always resolves for a board-legal round.
        verify(page.busy)
        tryVerify(function () { return !page.busy }, 60000)
    }
}
