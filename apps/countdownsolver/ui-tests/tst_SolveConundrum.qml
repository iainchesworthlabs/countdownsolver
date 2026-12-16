// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtTest
import Countdown

// Solve, conundrum: the answer stays hidden until it is asked for (a random one too), and the
// difficulty rating. Real calls to `game`.
TestCase {
    id: testCase
    name: "SolveConundrum"
    when: windowShown
    visible: true
    width: 1000
    height: 760

    Component { id: pageComponent; ConundrumPage {} }

    // "adventure", scrambled.
    readonly property string scramble: "veradnetu"

    function cleanup() { Metrics.formFactor = FormFactor.desktop }

    function open(form, w, h) {
        if (form !== undefined) {
            Metrics.formFactor = form
        }
        const page = createTemporaryObject(pageComponent, testCase,
                                           { width: w || 1000, height: h || 700 })
        verify(page !== null, "the page was not created")
        return page
    }

    function solved(text, form, w, h) {
        const page = open(form, w, h)
        for (let i = 0; i < text.length; ++i) {
            page.addLetter(text.charAt(i).toUpperCase())
        }
        page.recalc()
        verify(page.result !== null, "no result")
        page.view = "results"
        return page
    }

    function answerBox(page) { return findChild(page, "answerField") }
    function answerButton(page) { return findChild(page, "showAnswerButton") }

    // ---- hidden until asked for ---------------------------------------------------------------

    function test_theAnswerIsHiddenAfterSolving() {
        const page = solved(scramble)
        compare(page.result.found, true)
        compare(page.answerShown, false)
        verify(answerBox(page) !== null, "no answer field")
        compare(answerBox(page).visible, false, "the answer is on screen before it is asked for")
        verify(answerButton(page).visible, "no Show the answer button")
        compare(answerButton(page).text, "Show the answer")
        compare(findChild(page, "alsoValid").visible, false)
        verify(findChild(page, "scrambledLetters").visible, "the scrambled letters are not shown")
    }

    function test_showTheAnswerRevealsIt() {
        const page = solved(scramble)
        answerButton(page).clicked()
        compare(page.answerShown, true)
        verify(answerBox(page).visible, "the answer did not appear")
        verify(page.result.answers.indexOf("adventure") >= 0, "answers: " + page.result.answers)
        compare(answerButton(page).text, "Hide the answer")

        answerButton(page).clicked()
        compare(page.answerShown, false)
        compare(answerBox(page).visible, false, "Hide the answer left the answer on screen")
    }

    function test_changingTheLettersHidesTheAnswerAgain() {
        const page = solved(scramble)
        answerButton(page).clicked()
        compare(page.answerShown, true)
        page.backspace()
        compare(page.answerShown, false, "Backspace left the answer showing")

        // A fresh solve starts hidden too.
        page.recalc()
        compare(page.answerShown, false, "a new solve left the answer showing")
        answerButton(page).clicked()
        compare(page.answerShown, true)
        page.clearAll()
        compare(page.answerShown, false, "Clear left the answer showing")
    }

    function test_solvingAgainHidesTheAnswer() {
        const page = solved(scramble)
        answerButton(page).clicked()
        compare(page.answerShown, true)
        page.recalc()
        compare(page.answerShown, false, "solving again kept the answer showing")
        compare(answerBox(page).visible, false)
    }

    function test_aRandomConundrumKeepsItsAnswerHidden() {
        const page = open()
        page.randomConundrum()
        compare(page.letters.length, 9)
        compare(page.result.found, true)
        compare(page.answerShown, false, "a random conundrum showed its answer")
        compare(answerBox(page).visible, false)
        verify(answerButton(page).visible, "no Show the answer button for a random conundrum")

        answerButton(page).clicked()
        verify(answerBox(page).visible, "the random answer did not appear when asked for")
        page.randomConundrum()
        compare(page.answerShown, false, "the next random conundrum kept the answer showing")
    }

    function test_noWordMeansNothingToAskFor() {
        const page = solved("XYZXYZXYZ")
        compare(page.result.found, false)
        compare(answerButton(page).visible, false, "a button offers an answer that does not exist")
    }

    // ---- the rating ---------------------------------------------------------------------------

    function test_aRatingChipNamesTheDifficulty() {
        const page = solved(scramble)
        const chip = findChild(page, "ratingChip")
        verify(chip !== null, "no rating chip")
        tryVerify(function () { return chip.settled }, 30000, "the rating did not arrive")
        verify(chip.visible, "the rating is not shown")
        verify(["easy", "normal", "hard"].indexOf(chip.difficulty) >= 0,
               "difficulty was '" + chip.difficulty + "'")
        verify(["Easy", "Normal", "Hard"].indexOf(chip.label) >= 0, "label was '" + chip.label + "'")
        compare(a11y.info(findChild(chip, "ratingBadge")).name, "Difficulty: " + chip.label)
        compare(chip.subject, scramble)
    }

    function test_theRatingDoesNotGiveTheAnswerAway() {
        const page = solved(scramble)
        const chip = findChild(page, "ratingChip")
        tryVerify(function () { return chip.settled }, 30000, "the rating did not arrive")
        compare(answerBox(page).visible, false, "rating the conundrum showed its answer")
    }

    // ---- accessibility, keyboard, sizes -------------------------------------------------------

    function test_theButtonIsNamedKeyboardOperableAndBigEnough() {
        const page = solved(scramble)
        const button = answerButton(page)
        compare(a11y.info(button).role, "Button")
        compare(a11y.info(button).name, "Show the answer")
        verify(button.height >= 44, "the button is " + button.height + " high")

        button.forceActiveFocus()
        verify(button.activeFocus, "the button cannot take focus")
        keyClick(Qt.Key_Return)
        compare(page.answerShown, true, "Enter did not show the answer")
        compare(a11y.info(button).name, "Hide the answer")
        keyClick(Qt.Key_Space)
        compare(page.answerShown, false, "Space did not hide the answer")
    }

    function test_theScrambledLettersAreShownAsEntered() {
        const page = solved(scramble)
        const grid = findChild(page, "scrambledLetters")
        verify(grid !== null)
        let letters = ""
        for (let i = 0; i < grid.children.length; ++i) {
            const child = grid.children[i]
            if (child.label !== undefined && child.label !== "") {
                letters += child.label
            }
        }
        compare(letters, scramble.toUpperCase())
    }

    function test_thePiecesFitEachFormFactor_data() {
        return [
            { tag: "desktop",         form: FormFactor.desktop,        w: 926, h: 700 },
            { tag: "iPhone 17",       form: FormFactor.phonePortrait,  w: 402,  h: 700 },
            { tag: "smallest phone",  form: FormFactor.phonePortrait,  w: 360,  h: 640 },
            { tag: "iPad mini",       form: FormFactor.tabletPortrait, w: 744,  h: 900 },
            { tag: "phone landscape", form: FormFactor.phoneLandscape, w: 760,  h: 360 }
        ]
    }

    function test_thePiecesFitEachFormFactor(data) {
        const page = solved(scramble, data.form, data.w, data.h)
        const chip = findChild(page, "ratingChip")
        tryVerify(function () { return chip.settled }, 30000, "the rating did not arrive")
        answerButton(page).clicked()
        for (const name of ["showAnswerButton", "ratingChip", "scrambledLetters", "answerField"]) {
            const item = findChild(page, name)
            verify(item !== null, "no " + name)
            const at = item.mapToItem(page, 0, 0)
            verify(at.x >= 0, name + " starts left of the page")
            // (Fit inside the right edge is checked on screenshots: the page is laid out for the shell's width, not the test window's.)
        }
        page.destroy()
        wait(10)
    }
}
