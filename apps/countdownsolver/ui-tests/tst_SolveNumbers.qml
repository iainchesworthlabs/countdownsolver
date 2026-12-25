// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtTest
import Countdown

// Solve, numbers: the difficulty rating, "All the solutions" (loaded on request, shortest first) and
// the working of one solution a step at a time. Real calls to `game`, which are asynchronous.
TestCase {
    id: testCase
    name: "SolveNumbers"
    when: windowShown
    visible: true
    width: 1000
    height: 760

    Component { id: pageComponent; NumbersPage {} }

    // 100 + 6 makes 106 at once; there are several longer ways too.
    readonly property var tiles: [25, 50, 75, 100, 3, 6]
    // Six small numbers cannot reach 999 (they make a few hundred at most).
    readonly property var smallTiles: [1, 1, 1, 1, 1, 1]

    function cleanup() { Metrics.formFactor = FormFactor.desktop }

    // A page that has solved `numbers` for `target`, once the solve has finished.
    function solved(numbers, target, form, w, h) {
        if (form !== undefined) {
            Metrics.formFactor = form
        }
        const page = createTemporaryObject(pageComponent, testCase,
                                           { width: w || 1000, height: h || 700 })
        verify(page !== null, "the page was not created")
        page.numbers = numbers
        page.target = String(target)
        page.recalc()
        tryVerify(function () { return page.result !== null && !page.busy }, 30000,
                  "the solve did not finish")
        page.view = "results"
        return page
    }

    // A page showing a finished solve of a target that cannot be reached, without running the page's
    // own exhaustive search (a debug build takes over a minute to prove a target unreachable).
    function solvedUnreachable(numbers, target) {
        const page = createTemporaryObject(pageComponent, testCase, { width: 1000, height: 700 })
        verify(page !== null, "the page was not created")
        page.numbers = numbers
        page.target = String(target)
        page.result = { value: 9, diff: target - 9, exact: false, steps: [] }
        page.solvedNumbers = numbers.slice()
        page.solvedTarget = target
        page.view = "results"
        return page
    }

    function loadAll(page) {
        const all = findChild(page, "allSolutions")
        verify(all !== null, "no allSolutions component")
        const button = findChild(page, "showAllSolutionsButton")
        verify(button !== null, "no Show all the solutions button")
        button.clicked()
        tryVerify(function () { return all.found !== null }, 30000, "the solutions did not arrive")
        return all
    }

    // ---- the rating --------------------------------------------------------------------------

    function test_aRatingChipNamesTheDifficultyOfTheSolvedRound() {
        const page = solved(tiles, 106)
        const chip = findChild(page, "ratingChip")
        verify(chip !== null, "no rating chip")
        tryVerify(function () { return chip.settled }, 30000, "the rating did not arrive")
        verify(chip.visible, "the rating is not shown")
        verify(["easy", "normal", "hard"].indexOf(chip.difficulty) >= 0,
               "difficulty was '" + chip.difficulty + "'")
        verify(["Easy", "Normal", "Hard"].indexOf(chip.label) >= 0, "label was '" + chip.label + "'")

        const badge = findChild(chip, "ratingBadge")
        verify(badge !== null)
        compare(badge.text, chip.label)
        compare(a11y.info(badge).name, "Difficulty: " + chip.label)
    }

    function test_theRatingBelongsToTheRoundThatWasSolved() {
        const page = solved(tiles, 106)
        const chip = findChild(page, "ratingChip")
        tryVerify(function () { return chip.settled }, 30000, "the rating did not arrive")
        const before = chip.difficulty

        // Typing since the solve (desktop keeps the old result) does not re-rate it.
        page.target = "999"
        wait(50)
        compare(chip.difficulty, before, "typing a new target changed the rating of the old result")
        compare(page.solvedTarget, 106)
    }

    function test_noExactSolutionSaysSoInsteadOfARating() {
        const page = solvedUnreachable(smallTiles, 999)
        const chip = findChild(page, "ratingChip")
        verify(chip !== null)
        tryVerify(function () { return chip.settled }, 30000, "the rating did not arrive")
        compare(chip.difficulty, "")
        compare(chip.label, "No exact solution")
        verify(chip.visible)
        compare(a11y.info(findChild(chip, "ratingBadge")).name, "No exact solution")
    }

    // ---- every solution -----------------------------------------------------------------------

    function test_everySolutionIsNotWorkedOutUntilAsked() {
        const page = solved(tiles, 106)
        const all = findChild(page, "allSolutions")
        verify(all !== null)
        compare(all.requested, false)
        compare(all.found, null)
        compare(findChild(page, "solutionList").visible, false, "the list shows before it is asked for")
        compare(findChild(page, "showAllSolutionsButton").visible, true)
        compare(findChild(page, "allSolutionsTitle").text, "All the solutions")
    }

    function test_everySolutionLoadsShortestFirstAndCountsThem() {
        const page = solved(tiles, 106)
        const all = loadAll(page)

        compare(all.exact, true)
        verify(all.solutions.length > 0, "no solutions came back")
        verify(all.solutions.length <= 300, "more than the limit of 300: " + all.solutions.length)
        verify(all.total >= all.solutions.length, "total " + all.total + " is below the number shown")
        for (let i = 1; i < all.solutions.length; ++i) {
            verify(all.solutions[i - 1].length <= all.solutions[i].length,
                   "solution " + i + " is shorter than the one before it")
        }
        for (let i = 0; i < all.solutions.length; ++i) {
            const steps = all.solutions[i]
            verify(steps.length > 0 && steps[steps.length - 1].endsWith("= 106"),
                   "solution " + i + " does not end at 106: " + steps.join(" | "))
        }

        const count = findChild(page, "solutionCount")
        verify(count.visible, "the count is not shown")
        verify(count.text.indexOf(String(all.total)) >= 0,
               "the count '" + count.text + "' does not say " + all.total)
        verify(count.text.indexOf("solution") >= 0, "count text: " + count.text)
        const shown = findChild(page, "solutionsShown")
        verify(shown.visible)
        verify(shown.text.indexOf(String(all.solutions.length)) >= 0,
               "shown text '" + shown.text + "' does not say " + all.solutions.length)

        compare(findChild(page, "showAllSolutionsButton").visible, false, "the button stays after loading")
        compare(findChild(page, "solutionList").visible, true)
        verify(findChild(page, "solutionHeader0") !== null, "no row for the first solution")
        // The shortest solution is the one-step 100 + 6 = 106.
        compare(all.solutions[0].length, 1)
        compare(all.solutions[0][0], "100 + 6 = 106")
    }

    function test_closestSolutionsAreOfferedWhenTheTargetCannotBeReached() {
        const page = solvedUnreachable(smallTiles, 999)
        const all = loadAll(page)
        compare(all.exact, false)
        verify(all.found.distance > 0, "distance was " + all.found.distance)
        verify(all.solutions.length > 0)
        compare(findChild(page, "allSolutionsTitle").text, "All the closest solutions")
        verify(findChild(page, "solutionsDistance").visible, "the distance is not shown")
        verify(findChild(page, "solutionCount").text.indexOf("close") >= 0,
               "count text: " + findChild(page, "solutionCount").text)
    }

    function test_theListIsClearedWhenTheRoundIsSolvedAgain() {
        const page = solved(tiles, 106)
        const all = loadAll(page)
        verify(all.solutions.length > 0)

        page.target = "107"
        page.recalc()
        tryVerify(function () { return page.result !== null && !page.busy }, 30000,
                  "the second solve did not finish")
        const again = findChild(page, "allSolutions")
        compare(again.found, null, "the old list stayed")
        compare(again.requested, false)
        compare(findChild(page, "showAllSolutionsButton").visible, true)
    }

    // ---- the working, a step at a time -------------------------------------------------------

    function test_aSolutionOpensToItsWorkingOneStepAtATime() {
        const page = solved(tiles, 106)
        const all = loadAll(page)

        let index = -1
        for (let i = 0; i < all.solutions.length; ++i) {
            if (all.solutions[i].length >= 3) {
                index = i
                break
            }
        }
        verify(index >= 0, "no solution of three or more steps among " + all.solutions.length)
        const steps = all.solutions[index]

        const header = findChild(page, "solutionHeader" + index)
        verify(header !== null, "no header for solution " + index)
        compare(all.openIndex, -1)
        header.clicked()
        compare(all.openIndex, index)
        compare(all.shown, 0, "steps show before they are asked for")
        compare(findChild(page, "solutionStep0"), null)

        let next = findChild(page, "solutionNextButton")
        verify(next !== null, "no Next step button")
        compare(next.text, "Show the first step")
        next.clicked()
        compare(all.shown, 1)
        const first = findChild(page, "solutionStep0")
        verify(first !== null, "the first step is not shown")
        compare(a11y.info(first).name, "Step 1: " + steps[0])
        compare(findChild(page, "solutionStep1"), null, "the second step showed too early")

        next = findChild(page, "solutionNextButton")
        compare(next.text, "Next step")
        next.clicked()
        compare(all.shown, 2)
        compare(a11y.info(findChild(page, "solutionStep1")).name, "Step 2: " + steps[1])

        findChild(page, "solutionShowAllButton").clicked()
        compare(all.shown, steps.length)
        for (let i = 0; i < steps.length; ++i) {
            const row = findChild(page, "solutionStep" + i)
            verify(row !== null, "step " + (i + 1) + " is not shown")
            compare(a11y.info(row).name, "Step " + (i + 1) + ": " + steps[i])
        }
        verify(!findChild(page, "solutionNextButton").visible, "Next step stays when all steps are shown")
    }

    function test_oneSolutionIsOpenAtATimeAndItsHeaderClosesIt() {
        const page = solved(tiles, 106)
        const all = loadAll(page)
        verify(all.solutions.length >= 2, "need two solutions, got " + all.solutions.length)

        findChild(page, "solutionHeader0").clicked()
        compare(all.openIndex, 0)
        compare(findChild(page, "solutionNextButton").visible, all.solutions[0].length > 0)
        if (all.solutions[0].length > 0) {
            findChild(page, "solutionNextButton").clicked()
            compare(all.shown, 1)
        }

        findChild(page, "solutionHeader1").clicked()
        compare(all.openIndex, 1, "opening the second left the first open")
        compare(all.shown, 0, "the second opened with steps already shown")

        findChild(page, "solutionHeader1").clicked()
        compare(all.openIndex, -1, "the header did not close its solution")
    }

    // ---- accessibility, keyboard, sizes ------------------------------------------------------

    function test_namesRolesAndSizes() {
        const page = solved(tiles, 106)
        const button = findChild(page, "showAllSolutionsButton")
        compare(a11y.info(button).name, "Show all the solutions")
        compare(a11y.info(button).role, "Button")
        verify(button.height >= 44, "Show all the solutions is " + button.height + " high")

        const all = loadAll(page)
        const header = findChild(page, "solutionHeader0")
        const info = a11y.info(header)
        compare(info.role, "Button")
        verify(info.name.indexOf("Solution 1,") === 0, "header name was '" + info.name + "'")
        verify(info.name.indexOf(String(all.solutions[0].length)) > 0, "name lacks the step count: " + info.name)
        verify(header.height >= 44, "a solution row is " + header.height + " high")
        verify(header.width >= 44)

        header.clicked()
        const next = findChild(page, "solutionNextButton")
        compare(a11y.info(next).name, "Show the first step")
        verify(next.height >= 44, "Next step is " + next.height + " high")
        verify(findChild(page, "solutionShowAllButton").height >= 44)
    }

    function test_theSolutionsAreOperableFromTheKeyboard() {
        const page = solved(tiles, 106)
        const button = findChild(page, "showAllSolutionsButton")
        const all = findChild(page, "allSolutions")
        button.forceActiveFocus()
        verify(button.activeFocus, "the button cannot take focus")
        keyClick(Qt.Key_Return)
        tryVerify(function () { return all.found !== null }, 30000, "Enter did not load the solutions")

        const header = findChild(page, "solutionHeader0")
        header.forceActiveFocus()
        verify(header.activeFocus, "a solution row cannot take focus")
        keyClick(Qt.Key_Return)
        compare(all.openIndex, 0, "Enter did not open the solution")
        keyClick(Qt.Key_Space)
        compare(all.openIndex, -1, "Space did not close the solution")
    }

    // ---- where it sits ------------------------------------------------------------------------

    function test_theNewPiecesFitEachFormFactor_data() {
        return [
            { tag: "desktop",         form: FormFactor.desktop,        w: 926, h: 700 },
            { tag: "iPhone 17",       form: FormFactor.phonePortrait,  w: 402,  h: 700 },
            { tag: "smallest phone",  form: FormFactor.phonePortrait,  w: 360,  h: 640 },
            { tag: "iPad mini",       form: FormFactor.tabletPortrait, w: 744,  h: 900 },
            { tag: "phone landscape", form: FormFactor.phoneLandscape, w: 760,  h: 360 }
        ]
    }

    function test_theNewPiecesFitEachFormFactor(data) {
        const page = solved(tiles, 106, data.form, data.w, data.h)
        const chip = findChild(page, "ratingChip")
        verify(chip !== null, "no rating chip")
        tryVerify(function () { return chip.settled }, 30000, "the rating did not arrive")
        const button = findChild(page, "showAllSolutionsButton")
        verify(button !== null, "no Show all the solutions button")

        for (const item of [chip, button]) {
            const at = item.mapToItem(page, 0, 0)
            verify(at.x >= 0, item.objectName + " starts left of the page")
            verify(at.x + item.width <= page.width, item.objectName + " runs past the right edge")
        }
        page.destroy()
        wait(10)
    }
}
