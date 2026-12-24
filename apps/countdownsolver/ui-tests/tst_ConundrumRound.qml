// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtTest
import Countdown

// ConundrumEntry and ConundrumReveal, on a fixed scramble of ADVENTURE.
TestCase {
    id: testCase
    name: "ConundrumRound"
    when: windowShown
    visible: true
    width: 640
    height: 960

    readonly property var round: ({
        type: "conundrum", scramble: "tuneadver", difficulty: "normal",
        tiles: ["T", "U", "N", "E", "A", "D", "V", "E", "R"]
    })

    Component { id: entryComponent; ConundrumEntry { width: 600; height: 900 } }
    Component {
        id: revealComponent
        ConundrumReveal {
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
        languageManager.setLanguage("en")
        for (const spy of [readySpy, doneSpy, changedSpy, solveSpy]) {
            spy.target = null
            spy.clear()
        }
    }

    function makeEntry(properties) {
        const props = Object.assign({ round: round }, properties || {})
        const entry = createTemporaryObject(entryComponent, testCase, props)
        verify(entry !== null, "ConundrumEntry was not created")
        readySpy.target = entry
        doneSpy.target = entry
        changedSpy.target = entry
        for (const spy of [readySpy, doneSpy, changedSpy]) spy.clear()
        return entry
    }

    function scrambleTile(entry, index) {
        const tile = findChild(entry, "scrambleTile" + index)
        verify(tile !== null, "no scramble tile " + index)
        return tile
    }

    function lineTile(entry, index) {
        const tile = findChild(entry, "lineTile" + index)
        verify(tile !== null, "no line tile " + index)
        return tile
    }

    function tapWord(entry, word) {
        for (const ch of word.toUpperCase()) {
            let hit = null
            for (let i = 0; i < entry.tileCount; ++i) {
                const tile = scrambleTile(entry, i)
                if (tile.label === ch && !tile.placed) {
                    hit = tile
                    break
                }
            }
            verify(hit !== null, "no free tile for " + ch)
            mouseClick(hit)
        }
    }

    function findAlert(item) {
        if (item.message !== undefined && item.flip !== undefined) {
            return item
        }
        for (let i = 0; i < item.children.length; ++i) {
            const found = findAlert(item.children[i])
            if (found !== null) {
                return found
            }
        }
        return null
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

    function answerIsInTheWordList() {
        return game.checkConundrum(round.scramble, "adventure").correct
    }

    // ---- an English Daily round in another language -----------------------------------------

    function test_anEnglishRoundIsCheckedInEnglishWhateverTheLanguage() {
        if (!answerIsInTheWordList()) skip("ADVENTURE is not in the word list")
        verify(languageManager.setLanguage("ar"))
        const english = Object.assign({ language: "en" }, round)
        const entry = makeEntry({ round: english })
        entry.LayoutMirroring.enabled = true
        entry.LayoutMirroring.childrenInherit = true
        waitForRendering(entry)
        verify(scrambleTile(entry, 0).x < scrambleTile(entry, 1).x, "English letters read left to right")
        verify(lineTile(entry, 0).x < lineTile(entry, 1).x, "and so does the answer")
        keyClick("a")
        compare(entry.lineWord, "a", "a typed letter finds its tile")
        entry.clearLine()
        tapWord(entry, "adventure")
        entry.tryIt()
        compare(readySpy.count, 1)
        compare(readySpy.signalArguments[0][0].solved, true)

        const reveal = createTemporaryObject(revealComponent, testCase,
                                             { round: english, answer: { solved: true, words: ["adventure"] } })
        tryVerify(function () { return reveal.settled }, 10000)
        verify(Array.from(reveal.answers).indexOf("adventure") >= 0)
        verify(!findChild(reveal, "openInSolve").visible, "Solve has no English letters here")
    }

    // ---- entry: spelling ------------------------------------------------------------------

    function test_tappingScrambledTilesSpellsAndTappingTheLineRemoves() {
        const entry = makeEntry()
        compare(entry.hasAnswer, false)
        tapWord(entry, "adv")
        compare(entry.lineWord, "adv")
        compare(lineTile(entry, 0).label, "A")
        compare(scrambleTile(entry, 4).placed, true, "a used tile shows as placed")
        verify(changedSpy.count >= 3, "changed() was not emitted per edit")
        mouseClick(lineTile(entry, 1))
        compare(entry.lineWord, "av")
        compare(entry.hasAnswer, true)
    }

    function test_backspaceAndClearButtons() {
        const entry = makeEntry()
        tapWord(entry, "adven")
        mouseClick(findChild(entry, "backspaceButton"))
        compare(entry.lineWord, "adve")
        mouseClick(findChild(entry, "clearButton"))
        compare(entry.line, [])
    }

    function test_typingAndTheKeys() {
        const entry = makeEntry()
        tryVerify(function () { return entry.activeFocus }, 2000, "the entry did not take keyboard focus")
        keyClick("a")
        keyClick("d")
        keyClick("q")
        compare(entry.lineWord, "ad", "q is not a tile")
        keyClick("e")
        keyClick("e")
        keyClick("e")
        compare(entry.lineWord, "adee", "there are only two Es")
        keyClick(Qt.Key_Backspace)
        compare(entry.lineWord, "ade")
        keyClick(Qt.Key_Escape)
        compare(entry.line, [])
    }

    // ---- entry: tries ---------------------------------------------------------------------

    function test_aWrongTryIsRejectedAnnouncedAndListed() {
        const entry = makeEntry()
        tapWord(entry, "tuneadver")   // the scramble itself is not a word
        mouseClick(findChild(entry, "tryButton"))
        compare(readySpy.count, 0, "a wrong try does not end the round")
        compare(entry.tries, ["tuneadver"])
        compare(entry.line, [], "the line is cleared for the next try")
        compare(entry.message, "Not it")
        compare(findChild(entry, "tryMessage").visible, true)
        const alert = findAlert(entry)
        verify(alert !== null, "no live region")
        const info = a11y.info(alert)
        compare(info.role, "AlertMessage")
        verify(info.name.indexOf("Not it") === 0, "the alert says: " + info.name)
        compare(findChild(entry, "try0").text, "tuneadver")
    }

    function test_anyNumberOfTries() {
        const entry = makeEntry()
        for (let n = 0; n < 4; ++n) {
            tapWord(entry, "tuneadver")
            keyClick(Qt.Key_Return)
        }
        compare(entry.tries.length, 4)
        compare(readySpy.count, 0)
    }

    function test_aTryThatLeavesLettersOutAsksForEveryLetter() {
        const entry = makeEntry()
        tapWord(entry, "tun")
        mouseClick(findChild(entry, "tryButton"))
        compare(entry.message, "Use all the letters")
        compare(entry.tries, [], "a short line is not counted as a try")
        compare(entry.lineWord, "tun", "the line stays so the player can finish it")
        compare(a11y.info(findAlert(entry)).name.indexOf("Use all the letters"), 0)
    }

    function test_enterTriesTheLine() {
        const entry = makeEntry()
        tryVerify(function () { return entry.activeFocus }, 2000)
        keyClick(Qt.Key_Return)
        compare(entry.tries, [], "Enter on an empty line does nothing")
        tapWord(entry, "tuneadver")
        keyClick(Qt.Key_Return)
        compare(entry.tries, ["tuneadver"])
        compare(doneSpy.count, 0)
    }

    function test_aCorrectTryAnswersAtOnce() {
        if (!answerIsInTheWordList()) {
            skip("the word list in this build does not have ADVENTURE")
        }
        const entry = makeEntry()
        tapWord(entry, "tuneadver")
        keyClick(Qt.Key_Return)
        compare(entry.tries.length, 1)
        tapWord(entry, "adventure")
        mouseClick(findChild(entry, "tryButton"))
        compare(readySpy.count, 1, "a correct try ends the round without finish()")
        compare(readySpy.signalArguments[0][0], { solved: true, words: ["tuneadver", "adventure"] })
        entry.finish()
        compare(readySpy.count, 1, "finish() after a solve does not answer again")
        compare(entry.editable, false)
    }

    function test_finishGivesTheTriesAsUnsolved() {
        const entry = makeEntry()
        tapWord(entry, "tuneadver")
        keyClick(Qt.Key_Return)
        entry.finish()
        entry.finish()
        compare(readySpy.count, 1)
        compare(readySpy.signalArguments[0][0], { solved: false, words: ["tuneadver"] })
    }

    function test_finishWithNoTries() {
        const entry = makeEntry()
        entry.finish()
        compare(readySpy.signalArguments[0][0], { solved: false, words: [] })
    }

    function test_doneButtonRequestsDone() {
        const entry = makeEntry()
        mouseClick(findChild(entry, "doneButton"))
        compare(doneSpy.count, 1)
        compare(readySpy.count, 0)
    }

    function test_nothingElseSaysWhetherALetterLineIsAnyGood() {
        const entry = makeEntry()
        tapWord(entry, "adven")
        const texts = visibleTexts(entry, []).join(" | ")
        verify(!/valid|invalid|word list|not a word|not it|correct/i.test(texts),
               "text shown before a try: " + texts)
    }

    // ---- entry: concealed, snapshot, accessibility ----------------------------------------

    function test_concealedDrawsBlankTilesAndIgnoresInput() {
        const entry = makeEntry({ concealed: true })
        compare(scrambleTile(entry, 0).label, "")
        mouseClick(scrambleTile(entry, 0))
        keyClick("t")
        compare(entry.line, [])
        entry.concealed = false
        compare(scrambleTile(entry, 0).label, "T")
    }

    function test_snapshotRoundTripsThroughJson() {
        const entry = makeEntry()
        tapWord(entry, "tuneadver")
        keyClick(Qt.Key_Return)
        tapWord(entry, "ad")
        const saved = JSON.parse(JSON.stringify(entry.snapshot()))
        compare(saved, { line: [4, 5], tries: ["tuneadver"] })

        const other = makeEntry()
        other.restore(saved)
        compare(other.line, [4, 5])
        compare(other.tries, ["tuneadver"])
        compare(scrambleTile(other, 4).placed, true)
        compare(JSON.parse(JSON.stringify(other.snapshot())), saved)
    }

    function test_tilesAreNamedByLetter() {
        const entry = makeEntry()
        let info = a11y.info(scrambleTile(entry, 0))
        compare(info.role, "Button")
        compare(info.name, "T")
        mouseClick(scrambleTile(entry, 0))
        compare(a11y.info(scrambleTile(entry, 0)).description, "Used")
        compare(a11y.info(lineTile(entry, 0)).name, "T")
        compare(a11y.info(findChild(entry, "tryButton")).name, "Try it")
        compare(a11y.info(findChild(entry, "backspaceButton")).name, "Backspace")
    }

    function test_touchTargetsAreAtLeast44OnAPhone() {
        Metrics.formFactor = FormFactor.phonePortrait
        const entry = makeEntry({ width: 360, height: 900 })
        for (let i = 0; i < entry.tileCount; ++i) {
            const tile = scrambleTile(entry, i)
            verify(tile.width >= 44 && tile.height >= 44,
                   "tile " + i + " is " + tile.width + " x " + tile.height)
        }
        for (const name of ["tryButton", "backspaceButton", "clearButton", "doneButton"]) {
            const button = findChild(entry, name)
            verify(button.width >= 44 && button.height >= 44,
                   name + " is " + button.width + " x " + button.height)
        }
        entry.destroy()
        wait(10)
    }

    // ---- reveal ---------------------------------------------------------------------------

    // findChild that also looks inside scrolling areas.
    function deep(item, name) {
        if (item.objectName === name) return item
        const kids = Array.from(item.children || [])
        if (item.contentItem) kids.push(item.contentItem)
        for (const kid of kids) {
            const found = deep(kid, name)
            if (found) return found
        }
        return null
    }

    function makeReveal(answer) {
        const reveal = createTemporaryObject(revealComponent, testCase, { round: round, answer: answer })
        verify(reveal !== null, "ConundrumReveal was not created")
        solveSpy.target = reveal
        solveSpy.clear()
        return reveal
    }

    function test_revealOfASolve() {
        const reveal = makeReveal({ solved: true, words: ["tuneadver", "adventure"] })
        compare(reveal.gotCount, 1, "scored fires once")
        compare(reveal.got, { type: "conundrum", points: 10, maxPoints: 10, wordLength: 0, exact: false })
        compare(reveal.points, 10)
        compare(game.maxPoints("conundrum"), 10)
        const name = a11y.info(findChild(reveal, "verdict")).name
        verify(name.indexOf("Got it!") >= 0, "the verdict says: " + name)
        compare(findChild(reveal, "verdict").tone, "success")
        // Only the final, correct try is marked.
        tryVerify(function () { return reveal.triesRepeater.count > 1 }, 3000, "the tries are listed")
        compare(reveal.triesRepeater.itemAt(0).detail, "")
        compare(reveal.triesRepeater.itemAt(1).detail, "Correct")
        tryVerify(function () { return reveal.settled }, 30000, "the answers never arrived")
        compare(reveal.gotCount, 1)
    }

    function test_revealOfAMiss() {
        const reveal = makeReveal({ solved: false, words: ["tuneadver"] })
        compare(reveal.got.points, 0)
        compare(reveal.got.maxPoints, 10)
        compare(reveal.points, 0)
        const name = a11y.info(findChild(reveal, "verdict")).name
        verify(name.indexOf("Not this time") >= 0, "the verdict says: " + name)
        compare(findChild(reveal, "verdict").tone, "neutral")
        tryVerify(function () { return reveal.triesRepeater.count > 0 }, 3000, "the tries are listed")
        compare(reveal.triesRepeater.itemAt(0).detail, "", "a wrong try carries no mark")
    }

    function test_revealShowsEveryAnswer() {
        const reveal = makeReveal({ solved: false, words: [] })
        tryVerify(function () { return reveal.settled }, 30000, "the answers never arrived")
        verify(reveal.answers !== null, "the word list gave no answers")
        verify(reveal.answers.length > 0, "a conundrum has an answer")
        verify(findChild(reveal, "answers").visible)
        compare(findChild(reveal, "triesList").visible, false, "no tries, no list")
    }

    function test_revealOpenInSolveSendsTheScramble() {
        const reveal = makeReveal({ solved: false, words: [] })
        const button = findChild(reveal, "openInSolve")
        verify(button !== null)
        verify(button.height >= 44, "Open in Solve is under 44 px tall")
        compare(a11y.info(button).name, "Open in Solve")
        mouseClick(button)
        compare(solveSpy.count, 1)
        compare(solveSpy.signalArguments[0][0], "tuneadver")
    }
}
