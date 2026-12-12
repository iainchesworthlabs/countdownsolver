// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtTest
import Countdown

// Solve: the three solver screens behind one switch.
TestCase {
    id: testCase
    name: "SolvePage"
    when: windowShown
    visible: true
    width: 1000
    height: 760

    Component { id: solveComponent; SolvePage {} }

    function cleanup() { Metrics.formFactor = FormFactor.desktop }

    function open() {
        const page = createTemporaryObject(solveComponent, testCase, { width: 1000, height: 700 })
        verify(page !== null)
        wait(30)
        return page
    }

    function test_startsOnNumbersAndSwitchesBetweenTheThreeScreens() {
        const page = open()
        compare(page.kind, 0)
        const names = ["NumbersPage", "LettersPage", "ConundrumPage"]
        function typeOf(item) { return item.toString().split("_")[0].split("(")[0] }
        compare(typeOf(page.current), names[0])
        page.show(1)
        compare(typeOf(page.current), names[1])
        page.show(2)
        compare(typeOf(page.current), names[2])
    }

    function test_theSwitchIsNamedAndFollowsTheKind() {
        const page = open()
        const kind = findChild(page, "solveKind")
        compare(a11y.info(kind).name, "Kind of round")
        compare(kind.options, ["Numbers", "Letters", "Conundrum"])
        kind.activated(2)
        compare(page.kind, 2)
        compare(kind.currentIndex, 2)
    }

    function test_showingAScreenReturnsItToItsInputView() {
        const page = open()
        page.current.view = "results"
        page.show(0)
        compare(page.current.view, "input")
    }
}
