// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtTest
import Countdown

// Solve, letters: the difficulty rating and "Check a word". Real calls to `game`.
TestCase {
    id: testCase
    name: "SolveLetters"
    when: windowShown
    visible: true
    width: 1000
    height: 760

    Component { id: pageComponent; LettersPage {} }

    // A letter-rich nine-letter rack: its longest words are real words on it.
    readonly property string rack: "creations"

    function cleanup() { Metrics.formFactor = FormFactor.desktop }

    function solved(text, form, w, h) {
        if (form !== undefined) {
            Metrics.formFactor = form
        }
        const page = createTemporaryObject(pageComponent, testCase,
                                           { width: w || 1000, height: h || 700 })
        verify(page !== null, "the page was not created")
        for (let i = 0; i < text.length; ++i) {
            page.addLetter(text.charAt(i).toUpperCase())
        }
        page.recalc()
        verify(page.result !== null, "no result")
        page.view = "results"
        return page
    }

    // Types `word` into the field and presses Check.
    function check(page, word) {
        const field = findChild(page, "wordField")
        verify(field !== null, "no word field")
        field.text = word
        findChild(page, "checkWordButton").clicked()
        return findChild(page, "wordCheck")
    }

    // ---- the rating --------------------------------------------------------------------------

    function test_aRatingChipNamesTheDifficultyOfTheRack() {
        const page = solved(rack)
        const chip = findChild(page, "ratingChip")
        verify(chip !== null, "no rating chip")
        tryVerify(function () { return chip.settled }, 30000, "the rating did not arrive")
        verify(chip.visible, "the rating is not shown")
        verify(["easy", "normal", "hard"].indexOf(chip.difficulty) >= 0,
               "difficulty was '" + chip.difficulty + "'")
        verify(["Easy", "Normal", "Hard"].indexOf(chip.label) >= 0, "label was '" + chip.label + "'")
        compare(a11y.info(findChild(chip, "ratingBadge")).name, "Difficulty: " + chip.label)
    }

    function test_theRackIsRatedInLowerCase() {
        const page = solved(rack)
        compare(page.solvedRack, rack)
        compare(findChild(page, "ratingChip").subject, rack)
        compare(findChild(page, "wordCheck").rack, rack)
    }

    // ---- check a word -------------------------------------------------------------------------

    function test_aWordOnTheRackThatIsInTheListCounts() {
        const page = solved(rack)
        verify(page.result.longest.length > 0, "the rack has no longest word")
        const word = page.result.longest[0]
        const wc = check(page, word)

        verify(wc.check !== null, "nothing was checked")
        compare(wc.check.valid, true, "'" + word + "' does not count: " + JSON.stringify(wc.check))
        compare(wc.check.length, word.length)
        verify(wc.check.points > 0)
        compare(wc.check.fault, "")

        const verdict = findChild(page, "wordVerdict")
        verify(verdict.visible, "no verdict is shown")
        verify(verdict.text.indexOf(word.toUpperCase()) >= 0, "verdict: " + verdict.text)
        verify(verdict.text.indexOf(" is correct.") >= 0, "verdict: " + verdict.text)
        verify(verdict.text.indexOf("does not count") < 0, "verdict: " + verdict.text)
    }

    function test_upperCaseAndSpacesDoNotMatter() {
        const page = solved(rack)
        const word = page.result.longest[0]
        const wc = check(page, "  " + word.toUpperCase() + " ")
        compare(wc.check.valid, true, JSON.stringify(wc.check))
    }

    function test_aWordWithALetterNotOnTheRackSaysWhy() {
        const page = solved(rack)
        const wc = check(page, "creationz")
        compare(wc.check.valid, false)
        compare(wc.check.fault, "notOnRack")
        const text = findChild(page, "wordVerdict").text
        verify(text.indexOf("is not correct") >= 0, "verdict: " + text)
        verify(text.indexOf("not on the rack") >= 0, "verdict: " + text)
        verify(text.indexOf("CREATIONZ") >= 0, "verdict: " + text)
    }

    function test_aWordThatIsTooShortSaysWhy() {
        const page = solved(rack)
        const wc = check(page, "at")
        compare(wc.check.fault, "tooShort")
        verify(findChild(page, "wordVerdict").text.indexOf("Too short") >= 0,
               "verdict: " + findChild(page, "wordVerdict").text)
    }

    function test_lettersThatMakeNoWordSaySoInPlainWords() {
        const page = solved(rack)
        // t, n and r are each on the rack once; "tnr" is not a word.
        const wc = check(page, "tnr")
        compare(wc.check.valid, false)
        compare(wc.check.fault, "notInWordList")
        verify(findChild(page, "wordVerdict").text.indexOf("not in the word list") >= 0,
               "verdict: " + findChild(page, "wordVerdict").text)
    }

    function test_aCharacterTheLanguageDoesNotUseSaysWhy() {
        const page = solved(rack)
        const wc = check(page, "cr4ne")
        compare(wc.check.valid, false)
        compare(wc.check.fault, "unrecognised")
        verify(findChild(page, "wordVerdict").text.indexOf("character") >= 0,
               "verdict: " + findChild(page, "wordVerdict").text)
    }

    function test_checkingNothingAsksForAWord() {
        const page = solved(rack)
        const wc = check(page, "")
        verify(findChild(page, "wordVerdict").visible)
        verify(findChild(page, "wordVerdict").text.indexOf("Type a word") >= 0,
               "verdict: " + findChild(page, "wordVerdict").text)
        compare(wc.counts, false)
    }

    function test_editingTheWordClearsTheVerdict() {
        const page = solved(rack)
        check(page, "tnr")
        verify(findChild(page, "wordVerdict").visible)
        findChild(page, "wordField").text = "tnrs"
        compare(findChild(page, "wordVerdict").visible, false, "a stale verdict stayed on screen")
    }

    function test_enterInTheFieldChecksTheWordAndDoesNotSolveAgain() {
        const page = solved(rack)
        const field = findChild(page, "wordField")
        field.forceActiveFocus()
        verify(field.activeFocus, "the field cannot take focus")
        const before = page.result
        keyClick("t")
        keyClick("n")
        keyClick("r")
        compare(field.text, "tnr")
        keyClick(Qt.Key_Return)
        verify(findChild(page, "wordCheck").check !== null, "Enter did not check the word")
        verify(page.result === before, "Enter in the field solved the rack again")
        compare(page.letters.length, rack.length, "typing in the field changed the rack")
    }

    // ---- accessibility, sizes, form factors ---------------------------------------------------

    function test_namesRolesAndSizes() {
        const page = solved(rack)
        const field = findChild(page, "wordField")
        const button = findChild(page, "checkWordButton")
        compare(a11y.info(field).name, "Word to check")
        compare(a11y.info(field).role, "EditableText")
        compare(a11y.info(button).role, "Button")
        compare(a11y.info(button).name, "Check the word")
        verify(field.height >= 44, "the field is " + field.height + " high")
        verify(button.height >= 44, "the button is " + button.height + " high")
        verify(button.width >= 44, "the button is " + button.width + " wide")
    }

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
        const page = solved(rack, data.form, data.w, data.h)
        const chip = findChild(page, "ratingChip")
        verify(chip !== null, "no rating chip")
        tryVerify(function () { return chip.settled }, 30000, "the rating did not arrive")
        for (const name of ["wordField", "checkWordButton"]) {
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
