// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtTest
import Countdown

// LettersEntry and LettersReveal, on fixed racks rather than dealt ones.
TestCase {
    id: testCase
    name: "LettersRound"
    when: windowShown
    // Items only take focus while visible, and a TestCase is hidden by default.
    visible: true
    width: 640
    height: 960

    // Rack: T R O N K E A S D. "tread" and "roads" can both be made from it.
    readonly property var rack: ({
        type: "letters", rack: "tronkeasd", rackSize: 9, difficulty: "normal",
        tiles: ["T", "R", "O", "N", "K", "E", "A", "S", "D"]
    })

    Component { id: entryComponent; LettersEntry { width: 600; height: 900 } }
    Component {
        id: revealComponent
        LettersReveal {
            width: 600
            height: 900
            property var got: null
            property int gotCount: 0
            onScored: summary => { got = summary; gotCount += 1 }
        }
    }

    SignalSpy { id: readySpy; signalName: "answerReady" }
    SignalSpy { id: doneSpy; signalName: "doneRequested" }
    SignalSpy { id: changedSpy; signalName: "changed" }
    SignalSpy { id: solveSpy; signalName: "openInSolve" }

    function cleanup() {
        Metrics.formFactor = FormFactor.desktop
        Motion.reduceSetting = false
        for (const spy of [readySpy, doneSpy, changedSpy, solveSpy]) {
            spy.target = null
            spy.clear()
        }
    }

    function makeEntry(properties) {
        const props = Object.assign({ round: rack }, properties || {})
        const entry = createTemporaryObject(entryComponent, testCase, props)
        verify(entry !== null, "LettersEntry was not created")
        readySpy.target = entry
        doneSpy.target = entry
        changedSpy.target = entry
        for (const spy of [readySpy, doneSpy, changedSpy]) spy.clear()
        return entry
    }

    function rackTile(entry, index) {
        const tile = findChild(entry, "rackTile" + index)
        verify(tile !== null, "no rack tile " + index)
        return tile
    }

    function lineTile(entry, index) {
        const tile = findChild(entry, "lineTile" + index)
        verify(tile !== null, "no line tile " + index)
        return tile
    }

    // Taps the rack tiles that spell `word`, the first unused tile of each letter.
    function tapWord(entry, word) {
        for (const ch of word.toUpperCase()) {
            let hit = null
            for (let i = 0; i < entry.rackSize; ++i) {
                const tile = rackTile(entry, i)
                if (tile.label === ch && !tile.placed) {
                    hit = tile
                    break
                }
            }
            verify(hit !== null, "no free tile for " + ch)
            mouseClick(hit)
        }
    }

    function visibleTexts(item, out) {
        if (!item.visible) {
            return out
        }
        if (typeof item.text === "string" && item.text !== "") {
            out.push(item.text)
        }
        for (let i = 0; i < item.children.length; ++i) {
            visibleTexts(item.children[i], out)
        }
        return out
    }

    // ---- entry: touch ---------------------------------------------------------------------

    function test_tappingARackTileAddsItToTheLine() {
        const entry = makeEntry()
        compare(entry.hasAnswer, false)
        mouseClick(rackTile(entry, 0))
        compare(entry.line, [0], "the tapped tile joins the line")
        compare(entry.lineWord, "t")
        compare(lineTile(entry, 0).label, "T")
        compare(rackTile(entry, 0).placed, true, "a used rack tile shows as placed")
        compare(entry.hasAnswer, true)
        verify(changedSpy.count >= 1, "changed() was not emitted")
    }

    function test_aUsedRackTileCannotBeAddedTwice() {
        const entry = makeEntry()
        mouseClick(rackTile(entry, 0))
        mouseClick(rackTile(entry, 0))
        compare(entry.line, [0])
    }

    function test_tappingALetterInTheLineRemovesIt() {
        const entry = makeEntry()
        tapWord(entry, "tread")
        compare(entry.lineWord, "tread")
        mouseClick(lineTile(entry, 1))   // the R
        compare(entry.lineWord, "tead", "the tapped letter went, the rest closed up")
        compare(rackTile(entry, 1).placed, false, "its rack tile is free again")
    }

    function test_clearAndBackspaceButtons() {
        const entry = makeEntry()
        tapWord(entry, "tread")
        mouseClick(findChild(entry, "backspaceButton"))
        compare(entry.lineWord, "trea")
        mouseClick(findChild(entry, "clearButton"))
        compare(entry.line, [])
        compare(entry.hasAnswer, false)
    }

    function test_doneButtonRequestsDoneButDoesNotAnswer() {
        const entry = makeEntry()
        tapWord(entry, "tread")
        mouseClick(findChild(entry, "doneButton"))
        compare(doneSpy.count, 1)
        compare(readySpy.count, 0, "the owner decides when the round ends")
    }

    // ---- entry: keyboard ------------------------------------------------------------------

    function test_typingLettersThatAreOnTheRack() {
        const entry = makeEntry()
        tryVerify(function () { return entry.activeFocus }, 2000, "the entry did not take keyboard focus")
        keyClick("t")
        keyClick("r")
        keyClick("e")
        keyClick("a")
        keyClick("d")
        compare(entry.lineWord, "tread")
        compare(rackTile(entry, 0).placed, true)
    }

    function test_typedLettersNotOnTheRackOrAlreadyUsedAreIgnored() {
        const entry = makeEntry()
        tryVerify(function () { return entry.activeFocus }, 2000)
        keyClick("z")
        compare(entry.line, [], "z is not on the rack")
        keyClick("t")
        keyClick("t")
        compare(entry.lineWord, "t", "there is only one T")
    }

    function test_backspaceEscapeAndEnter() {
        const entry = makeEntry()
        tryVerify(function () { return entry.activeFocus }, 2000)
        keyClick("r")
        keyClick("o")
        keyClick("a")
        keyClick(Qt.Key_Backspace)
        compare(entry.lineWord, "ro", "Backspace removes the last letter")
        keyClick(Qt.Key_Escape)
        compare(entry.line, [], "Esc clears")
        keyClick(Qt.Key_Return)
        compare(doneSpy.count, 1, "Enter asks to finish")
        compare(readySpy.count, 0)
    }

    // ---- entry: keep and finish -----------------------------------------------------------

    function test_finishEmitsTheWordOnceInLowerCase() {
        const entry = makeEntry()
        tapWord(entry, "tread")
        entry.finish()
        entry.finish()
        compare(readySpy.count, 1, "answerReady must fire exactly once")
        compare(readySpy.signalArguments[0][0].word, "tread")
        compare(entry.editable, false, "input ends at finish()")
    }

    function test_finishWithNothingGivesNoWord() {
        const entry = makeEntry()
        entry.finish()
        compare(readySpy.count, 1)
        compare(readySpy.signalArguments[0][0].word, "")
    }

    function test_keepSetsTheWordAsideAndClearsTheLine() {
        const entry = makeEntry()
        tapWord(entry, "tread")
        mouseClick(findChild(entry, "keepButton"))
        compare(entry.kept, "tread")
        compare(entry.line, [])
        const chip = findChild(entry, "keptWord")
        verify(chip !== null && chip.visible, "the kept word is shown")
        compare(chip.text, "tread")
        compare(rackTile(entry, 0).placed, false, "the rack is free to use again")
        compare(entry.hasAnswer, true)
    }

    function test_finishWithOnlyAKeptWordSubmitsIt() {
        const entry = makeEntry()
        tapWord(entry, "tread")
        entry.keepWord()
        entry.finish()
        compare(readySpy.count, 1)
        compare(readySpy.signalArguments[0][0].word, "tread")
    }

    function test_finishWithTheSameWordKeptAndOnTheLineDoesNotAsk() {
        const entry = makeEntry()
        tapWord(entry, "tread")
        entry.keepWord()
        tapWord(entry, "tread")
        entry.finish()
        compare(entry.choosing, false)
        compare(readySpy.count, 1)
        compare(readySpy.signalArguments[0][0].word, "tread")
    }

    function test_finishWithTwoDifferentWordsAsksWhichAndMarksNeither() {
        const entry = makeEntry()
        tapWord(entry, "tread")
        entry.keepWord()
        tapWord(entry, "roads")
        entry.finish()
        compare(entry.choosing, true)
        compare(readySpy.count, 0, "nothing is submitted until the player picks")
        const kept = findChild(entry, "chooseKept")
        const line = findChild(entry, "chooseLine")
        verify(kept.visible && line.visible, "both words are offered")
        compare(kept.text, "TREAD")
        compare(line.text, "ROADS")
        mouseClick(line)
        compare(readySpy.count, 1)
        compare(readySpy.signalArguments[0][0].word, "roads")
        compare(readySpy.signalArguments[0][0].kept, "tread")
    }

    function test_nothingSaysWhetherTheWordIsAnyGood() {
        const entry = makeEntry()
        tapWord(entry, "dok")
        const texts = visibleTexts(entry, []).join(" | ")
        verify(!/valid|invalid|word list|not a word|too short|correct/i.test(texts),
               "entry text hints at validity: " + texts)
    }

    // ---- entry: concealed, inactive, snapshot ---------------------------------------------

    function test_concealedDrawsBlankTilesAndIgnoresInput() {
        const entry = makeEntry({ concealed: true })
        compare(rackTile(entry, 0).label, "", "a concealed tile is blank")
        mouseClick(rackTile(entry, 0))
        keyClick("t")
        compare(entry.line, [], "a concealed entry takes no input")
        entry.concealed = false
        compare(rackTile(entry, 0).label, "T", "the tiles come back")
        mouseClick(rackTile(entry, 0))
        compare(entry.line, [0])
    }

    function test_inactiveIgnoresInputAndTakesFocusWhenActivated() {
        const entry = makeEntry({ active: false })
        mouseClick(rackTile(entry, 0))
        compare(entry.line, [], "an inactive entry takes no input")
        entry.active = true
        tryVerify(function () { return entry.activeFocus }, 2000, "no keyboard focus once active")
        keyClick("t")
        compare(entry.lineWord, "t")
    }

    function test_snapshotRoundTripsThroughJson() {
        const entry = makeEntry()
        tapWord(entry, "tread")
        entry.keepWord()
        tapWord(entry, "ro")
        const saved = JSON.parse(JSON.stringify(entry.snapshot()))
        compare(saved, { line: [1, 2], kept: "tread" })

        const other = makeEntry()
        other.restore(saved)
        compare(other.line, [1, 2])
        compare(other.kept, "tread")
        compare(other.lineWord, "ro")
        compare(rackTile(other, 1).placed, true)
        compare(JSON.parse(JSON.stringify(other.snapshot())), saved)
    }

    function test_restoreDropsIndicesThatAreNotOnTheRack() {
        const entry = makeEntry()
        entry.restore({ line: [0, 0, 42, -1, 3], kept: "" })
        compare(entry.line, [0, 3])
    }

    // ---- entry: accessibility and size ----------------------------------------------------

    function test_tilesAreNamedByTheirLetterAndUsedOnesSaySo() {
        const entry = makeEntry()
        let info = a11y.info(rackTile(entry, 0))
        compare(info.role, "Button")
        compare(info.name, "T")
        compare(info.description, "")
        mouseClick(rackTile(entry, 0))
        info = a11y.info(rackTile(entry, 0))
        compare(info.name, "T")
        compare(info.description, "Used")
        info = a11y.info(lineTile(entry, 0))
        compare(info.name, "T", "a letter in the answer is named by its letter")
        compare(info.role, "Button")
    }

    function test_controlsAreNamedButtons() {
        const entry = makeEntry()
        compare(a11y.info(findChild(entry, "backspaceButton")).name, "Backspace")
        compare(a11y.info(findChild(entry, "doneButton")).name, "Done")
        compare(a11y.info(findChild(entry, "clearButton")).name, "Clear")
        compare(a11y.info(findChild(entry, "keepButton")).name, "Keep")
    }

    function test_touchTargetsAreAtLeast44OnAPhone() {
        Metrics.formFactor = FormFactor.phonePortrait
        const entry = makeEntry({ width: 360, height: 900 })
        for (let i = 0; i < entry.rackSize; ++i) {
            const tile = rackTile(entry, i)
            verify(tile.width >= 44 && tile.height >= 44,
                   "rack tile " + i + " is " + tile.width + " x " + tile.height)
        }
        for (const name of ["keepButton", "backspaceButton", "clearButton", "doneButton"]) {
            const button = findChild(entry, name)
            verify(button.width >= 44 && button.height >= 44,
                   name + " is " + button.width + " x " + button.height)
        }
        const last = rackTile(entry, entry.rackSize - 1)
        const spot = last.mapToItem(entry, last.width, 0)
        verify(spot.x <= entry.width, "the rack runs past the right edge of a 360 px screen")
        entry.destroy()
        wait(10)
    }

    function test_frenchRackOfTenFits() {
        const entry = makeEntry({
            round: { type: "letters", rack: "abcdefghij", rackSize: 10, difficulty: "normal",
                     tiles: ["A", "B", "C", "D", "E", "F", "G", "H", "I", "J"] }
        })
        compare(entry.rackSize, 10)
        verify(findChild(entry, "rackTile9") !== null)
        verify(findChild(entry, "rackTile10") === null)
    }

    // ---- reveal ---------------------------------------------------------------------------

    function makeReveal(word) {
        const reveal = createTemporaryObject(revealComponent, testCase,
                                             { round: rack, answer: { word: word } })
        verify(reveal !== null, "LettersReveal was not created")
        solveSpy.target = reveal
        solveSpy.clear()
        return reveal
    }

    function test_revealScoresTheWordOnceThroughScored() {
        const reveal = makeReveal("tread")
        const checked = game.checkWord(rack.rack, "tread")
        compare(reveal.gotCount, 1, "scored fires once")
        compare(reveal.got.type, "letters")
        compare(reveal.got.points, checked.points)
        compare(reveal.got.wordLength, checked.valid ? checked.length : 0)
        compare(reveal.got.maxPoints, game.maxPoints("letters"))
        compare(reveal.got.exact, false)
        compare(reveal.points, checked.points)
        tryVerify(function () { return reveal.settled }, 30000, "the coaching never arrived")
        compare(reveal.gotCount, 1, "coaching does not score again")
        compare(reveal.points, checked.points, "coaching never changes the score")
    }

    function test_revealOfAWordThatDoesNotCountSaysWhy() {
        const reveal = makeReveal("zzz")
        compare(reveal.got.points, 0)
        compare(reveal.got.wordLength, 0)
        compare(reveal.counts, false)
        const verdict = findChild(reveal, "verdict")
        compare(verdict.tone, "neutral")
        const name = a11y.info(verdict).name
        verify(name.indexOf("ZZZ") >= 0, "the verdict names the word: " + name)
        verify(reveal.check.fault !== "", "the backend gave no fault for ZZZ")
        verify(name.indexOf(reveal.faultText(reveal.check.fault)) >= 0, "the verdict says why: " + name)
    }

    function test_revealWithNoWord() {
        const reveal = makeReveal("")
        compare(reveal.got.points, 0)
        compare(reveal.got.wordLength, 0)
        verify(a11y.info(findChild(reveal, "verdict")).name.indexOf("No word") >= 0)
    }

    function test_revealCoachingListsTheLongestWordsAndLengths() {
        const reveal = makeReveal("tread")
        tryVerify(function () { return reveal.settled }, 30000, "the coaching never arrived")
        verify(reveal.coaching !== null, "the word list gave no coaching")
        verify(reveal.coaching.longest.length > 0, "no longest word on a rack that has words")
        verify(findChild(reveal, "longestWords").visible)
        const groups = reveal.coaching.groups
        verify(groups.length > 0)
        const first = findChild(reveal, "group" + groups[0].len)
        verify(first !== null, "no row for length " + groups[0].len)
        compare(first.detail, String(groups[0].count))
        verify(first.height >= 44, "a length row is under 44 px tall")
        compare(findChild(reveal, "groupWords").visible, false)
        first.clicked()  // the row may be scrolled out of the test window
        compare(reveal.openLength, groups[0].len)
        compare(findChild(reveal, "groupWords").visible, true, "tapping a length opens its words")
        first.clicked()  // the row may be scrolled out of the test window
        compare(reveal.openLength, -1, "tapping again closes it")
    }

    function test_revealOfTheLongestWordIsBestPossible() {
        const probe = makeReveal("")
        tryVerify(function () { return probe.settled }, 30000, "the coaching never arrived")
        verify(probe.coaching !== null && probe.coaching.longest.length > 0)
        const best = probe.coaching.longest[0]
        const reveal = makeReveal(best)
        tryVerify(function () { return reveal.settled }, 30000)
        const verdict = findChild(reveal, "verdict")
        compare(reveal.counts, true, "the longest word should count")
        compare(verdict.tone, "success")
        verify(a11y.info(verdict).name.indexOf("Best possible") >= 0)
    }

    function test_revealOfAShorterValidWordIsClose() {
        const reveal = makeReveal("tread")
        tryVerify(function () { return reveal.settled }, 30000)
        verify(reveal.coaching !== null)
        const checked = game.checkWord(rack.rack, "tread")
        const verdict = findChild(reveal, "verdict")
        if (!checked.valid) {
            compare(verdict.tone, "neutral")
        } else {
            compare(verdict.tone, checked.length >= reveal.coaching.maxLen ? "success" : "close")
        }
    }

    function test_revealOpenInSolveSendsTheRack() {
        const reveal = makeReveal("tread")
        const button = findChild(reveal, "openInSolve")
        verify(button !== null)
        verify(button.height >= 44, "Open in Solve is under 44 px tall")
        compare(a11y.info(button).name, "Open in Solve")
        mouseClick(button)
        compare(solveSpy.count, 1)
        compare(solveSpy.signalArguments[0][0], "tronkeasd")
    }
}
