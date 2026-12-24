// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtTest
import Countdown

// NumbersEntry (building the answer) and NumbersReveal (scoring and coaching) on a fixed round:
// tiles 75 9 5 5 2 1, target 680. 75 x 9 = 675, and 675 + 5 = 680.
TestCase {
    id: testCase
    name: "NumbersRound"
    when: windowShown
    // Items only take focus while visible, and a TestCase is hidden by default.
    visible: true
    width: 500
    height: 900

    readonly property var round: ({ type: "numbers", tiles: [75, 9, 5, 5, 2, 1], target: 680,
                                    fewestSteps: 2, difficulty: "normal" })

    Component { id: entryComponent; NumbersEntry { width: 500; height: 900 } }
    Component { id: revealComponent; NumbersReveal { width: 500; height: 900 } }

    SignalSpy { id: answerSpy; signalName: "answerReady" }
    SignalSpy { id: doneSpy; signalName: "doneRequested" }
    SignalSpy { id: changedSpy; signalName: "changed" }
    SignalSpy { id: scoredSpy; signalName: "scored" }
    SignalSpy { id: solveSpy; signalName: "openInSolve" }
    SignalSpy { id: events; target: Feedback; signalName: "played" }

    function cleanup() {
        for (const spy of [answerSpy, doneSpy, changedSpy, scoredSpy, solveSpy]) {
            spy.target = null
            spy.clear()
        }
        events.clear()
        Metrics.formFactor = FormFactor.desktop
    }

    // ---- helpers ------------------------------------------------------------------------------

    function makeEntry(properties) {
        const entry = createTemporaryObject(entryComponent, testCase,
                                            Object.assign({ round: testCase.round }, properties || {}))
        verify(entry !== null, "the entry was not created")
        answerSpy.target = entry
        doneSpy.target = entry
        changedSpy.target = entry
        entry.forceActiveFocus()
        return entry
    }

    function tile(entry, index) {
        const item = findChild(entry, "numberTile" + index)
        verify(item !== null, "no tile " + index)
        return item
    }

    function labels(entry) {
        const out = []
        for (let i = 0; i < entry.items.length; ++i) {
            out.push(tile(entry, i).label)
        }
        return out
    }

    function tap(entry, index) {
        tile(entry, index).clicked()
    }

    function operator(entry, name) {
        const item = findChild(entry, name)
        verify(item !== null, "no operator button " + name)
        return item
    }

    // 75 x 9 = 675 by touch.
    function makeFirstStep(entry) {
        tap(entry, 0)
        operator(entry, "opMultiply").clicked()
        tap(entry, 1)
    }

    function stepsOf(entry) {
        return JSON.stringify(entry.snapshot().steps)
    }

    function played(event) {
        for (let i = 0; i < events.count; ++i) {
            if (events.signalArguments[i][0] === event) {
                return true
            }
        }
        return false
    }

    function makeReveal(round, answer) {
        const reveal = createTemporaryObject(revealComponent, testCase)
        verify(reveal !== null, "the reveal was not created")
        scoredSpy.target = reveal
        solveSpy.target = reveal
        scoredSpy.clear()
        reveal.round = round
        reveal.answer = answer
        return reveal
    }

    // ---- entry: touch -------------------------------------------------------------------------

    function test_entryStartsWithTheSixNumbersAndTheTarget() {
        const entry = makeEntry()
        compare(JSON.stringify(labels(entry)), JSON.stringify(["75", "9", "5", "5", "2", "1"]))
        compare(findChild(entry, "targetText").text, "680")
        compare(entry.hasAnswer, false, "no step and nothing marked is no answer")
        compare(entry.snapshot().steps.length, 0)
        compare(entry.snapshot().marked, 0)
        verify(findChild(entry, "closestText").text.indexOf("605") >= 0,
               "the closest line should show 75, 605 away: " + findChild(entry, "closestText").text)
    }

    function test_touchMakesAStepAndTheResultJoinsTheNumbers() {
        const entry = makeEntry()
        mouseClick(tile(entry, 0))
        compare(entry.lhsValue, 75, "the first tap picks the first number")
        mouseClick(operator(entry, "opMultiply"))
        compare(entry.op, "*")
        mouseClick(tile(entry, 1))

        compare(stepsOf(entry), JSON.stringify([[75, "*", 9]]))
        compare(entry.items.length, 7)
        const made = tile(entry, 6)
        compare(made.label, "675")
        compare(made.kind, "made", "a result is a made tile")
        compare(tile(entry, 0).placed, true, "a used number is placed")
        compare(tile(entry, 1).placed, true)
        compare(tile(entry, 2).placed, false)
        compare(entry.hasAnswer, true, "the last result is the answer")
        compare(entry.answerValue, 675)
        compare(entry.lhsValue, 0, "the step is no longer pending")
        compare(entry.op, "")
        verify(changedSpy.count >= 1, "changed() after an edit")
        verify(played("combine"), "a step plays the combine sound")
        compare(findChild(entry, "workingRow0").expression, "75 × 9 = 675")
        verify(findChild(entry, "closestText").text.indexOf("675") >= 0)
    }

    function test_theUnfinishedStepShowsItsFirstNumberAndOperator() {
        const entry = makeEntry()
        makeFirstStep(entry)
        tap(entry, 6)
        operator(entry, "opAdd").clicked()
        const row = findChild(entry, "pendingRow")
        verify(row.visible)
        compare(row.expression, "675 + ?")
    }

    function test_aRefusedStepChangesNothingAndGivesAPlainReason() {
        const entry = makeEntry()
        tap(entry, 1)                                 // 9
        operator(entry, "opSubtract").clicked()
        changedSpy.clear()
        events.clear()
        tap(entry, 0)                                 // 9 - 75 is not positive
        compare(entry.steps.length, 0, "the refused step was not made")
        compare(entry.items.length, 6)
        compare(entry.lhsValue, 9, "the step stays pending")
        compare(entry.op, "-")
        compare(changedSpy.count, 0, "a refusal is not an edit")
        verify(played("reject"), "a refusal plays the reject sound")
        verify(findChild(entry, "noticeText").text !== "", "a short reason is shown")

        operator(entry, "opDivide").clicked()          // 9 / 2 is not whole
        tap(entry, 4)
        compare(entry.steps.length, 0)
        verify(findChild(entry, "noticeText").text.indexOf("whole number") >= 0,
               "not whole: " + findChild(entry, "noticeText").text)

        tap(entry, 5)                                  // 9 / 1 = 9 is fine
        compare(stepsOf(entry), JSON.stringify([[9, "/", 1]]))
        compare(findChild(entry, "noticeText").text, "", "the reason goes with the next good step")
    }

    function test_aNumberCannotBeUsedTwiceInOneStep() {
        const entry = makeEntry()
        tap(entry, 0)
        operator(entry, "opAdd").clicked()
        tap(entry, 0)
        compare(entry.steps.length, 0)
        compare(entry.lhsValue, 75, "still waiting for the second number")
    }

    function test_tapTwiceMarksAnswerAndTapMarkedUnmarks() {
        const entry = makeEntry()
        makeFirstStep(entry)
        compare(entry.answerValue, 675)

        tap(entry, 2)
        tap(entry, 2)                                  // a second tap marks it
        compare(entry.markedIndex, 2)
        compare(tile(entry, 2).selected, true, "a marked number is selected")
        compare(entry.answerValue, 5, "the marked number beats the last result")
        compare(entry.snapshot().marked, 5)

        tap(entry, 2)                                  // a tap on the marked one unmarks
        compare(entry.markedIndex, -1)
        compare(tile(entry, 2).selected, false)
        compare(entry.answerValue, 675)
    }

    function test_markButtonMarksTheChosenNumber() {
        const entry = makeEntry()
        const mark = findChild(entry, "markButton")
        compare(mark.enabled, false, "nothing to mark yet")
        tap(entry, 4)
        compare(mark.enabled, true)
        mouseClick(mark)
        compare(entry.markedIndex, 4)
        compare(entry.hasAnswer, true, "a marked number is an answer without any step")
        compare(entry.answerValue, 2)
        compare(entry.lhsValue, 0)
    }

    function test_aNumberUsedInAStepIsNoLongerMarked() {
        const entry = makeEntry()
        tap(entry, 0)
        tap(entry, 0)
        compare(entry.markedIndex, 0)
        tap(entry, 1)
        operator(entry, "opAdd").clicked()
        tap(entry, 0)                                  // 9 + 75: the marked 75 is used
        compare(entry.markedIndex, -1)
        compare(entry.answerValue, 84)
    }

    function test_undoTakesBackOneStepAndClearTakesBackAll() {
        const entry = makeEntry()
        makeFirstStep(entry)
        tap(entry, 6)
        operator(entry, "opAdd").clicked()
        tap(entry, 2)                                  // 675 + 5 = 680
        compare(entry.steps.length, 2)
        compare(entry.answerValue, 680)

        mouseClick(findChild(entry, "undoButton"))
        compare(stepsOf(entry), JSON.stringify([[75, "*", 9]]))
        compare(entry.items.length, 7)
        compare(entry.answerValue, 675)
        compare(tile(entry, 6).placed, false, "the result is available again")

        tap(entry, 2)
        tap(entry, 2)                                  // mark a number
        mouseClick(findChild(entry, "clearButton"))
        compare(entry.steps.length, 0)
        compare(entry.items.length, 6)
        compare(entry.markedIndex, -1)
        compare(entry.hasAnswer, false)
        compare(tile(entry, 0).placed, false)
    }

    // ---- entry: keyboard ----------------------------------------------------------------------

    function test_keyboardMakesAStep() {
        const entry = makeEntry()
        verify(entry.activeFocus, "the entry takes keyboard focus")
        keyClick("7")
        compare(entry.buffer, "7")
        keyClick("5")
        compare(entry.buffer, "75")
        const buffer = findChild(entry, "bufferTile")
        verify(buffer.visible)
        compare(buffer.label, "75")
        compare(buffer.pending, true, "typed digits show as a pending tile")
        keyClick("*")
        compare(entry.lhsValue, 75)
        compare(entry.op, "*")
        compare(entry.buffer, "")
        keyClick("9")
        compare(findChild(entry, "pendingRow").expression, "75 × 9")
        keyClick(Qt.Key_Return)
        compare(stepsOf(entry), JSON.stringify([[75, "*", 9]]))
        compare(entry.buffer, "")
        compare(entry.answerValue, 675)
    }

    function test_keyboardOperatorsIncludeXAndSlash() {
        const entry = makeEntry()
        keyClick("7"); keyClick("5"); keyClick("x"); keyClick("9"); keyClick(Qt.Key_Return)
        compare(stepsOf(entry), JSON.stringify([[75, "*", 9]]))
        keyClick("6"); keyClick("7"); keyClick("5"); keyClick("+"); keyClick("5"); keyClick(Qt.Key_Return)
        compare(entry.steps.length, 2)
        compare(entry.answerValue, 680)
        keyClick("2"); keyClick("-"); keyClick("1"); keyClick(Qt.Key_Return)
        compare(entry.steps[2][1], "-")
        keyClick("5"); keyClick("/"); keyClick("1"); keyClick(Qt.Key_Return)
        compare(entry.steps[3][1], "/")
    }

    function test_keyboardIgnoresDigitsOfNumbersThatAreNotAvailable() {
        const entry = makeEntry()
        events.clear()
        keyClick("3")
        compare(entry.buffer, "", "there is no 3 to type")
        verify(played("reject"))
        keyClick("7")
        keyClick("7")
        compare(entry.buffer, "7", "no number starts 77")
    }

    function test_keyboardBackspaceUndoesAndEscapeClears() {
        const entry = makeEntry()
        keyClick("7"); keyClick("5"); keyClick("*"); keyClick("9"); keyClick(Qt.Key_Return)
        compare(entry.steps.length, 1)
        keyClick(Qt.Key_Backspace)
        compare(entry.steps.length, 0, "Backspace takes the step back")
        compare(entry.items.length, 6)

        keyClick("7"); keyClick("5"); keyClick("*"); keyClick("9"); keyClick(Qt.Key_Return)
        keyClick("2"); keyClick("+")
        keyClick(Qt.Key_Backspace)
        compare(entry.op, "", "Backspace first takes back what is half typed")
        compare(entry.steps.length, 1)
        keyClick(Qt.Key_Escape)
        compare(entry.steps.length, 0, "Esc clears it all")
        compare(entry.lhsValue, 0)
    }

    function test_keyboardRefusedStepChangesNothing() {
        const entry = makeEntry()
        keyClick("2"); keyClick("-"); keyClick("9"); keyClick(Qt.Key_Return)
        compare(entry.steps.length, 0)
        compare(entry.lhsValue, 2)
        compare(entry.op, "-")
        compare(entry.buffer, "9", "what was typed stays")
        verify(findChild(entry, "noticeText").text !== "")
    }

    function test_enterOnAnEmptyLineIsDone() {
        const entry = makeEntry()
        keyClick(Qt.Key_Return)
        compare(doneSpy.count, 1)
        compare(answerSpy.count, 0, "the owner decides: nothing is emitted until finish()")
    }

    function test_aTypedNumberAndEnterMarksIt() {
        const entry = makeEntry()
        keyClick("2")
        keyClick(Qt.Key_Return)
        compare(entry.snapshot().marked, 2)
        compare(doneSpy.count, 0)
    }

    function test_doneButtonRequestsDone() {
        const entry = makeEntry()
        const done = findChild(entry, "doneButton")
        compare(done.text, "Enter answer")
        mouseClick(done)
        compare(doneSpy.count, 1)
    }

    // ---- entry: finishing, snapshots ----------------------------------------------------------

    function test_finishEmitsTheAnswerOnce() {
        const entry = makeEntry()
        makeFirstStep(entry)
        tap(entry, 6)
        operator(entry, "opAdd").clicked()
        tap(entry, 2)
        entry.finish()
        compare(answerSpy.count, 1)
        compare(JSON.stringify(answerSpy.signalArguments[0][0]),
                JSON.stringify({ steps: [[75, "*", 9], [675, "+", 5]], answer: 680 }))
        entry.finish()
        compare(answerSpy.count, 1, "only once")

        tap(entry, 3)
        compare(entry.lhsValue, 0, "input has ended")
        keyClick("2")
        compare(entry.buffer, "")
    }

    function test_finishWithAMarkedNumberGivesIt() {
        const entry = makeEntry()
        makeFirstStep(entry)
        tap(entry, 4)
        tap(entry, 4)
        entry.finish()
        compare(answerSpy.signalArguments[0][0].answer, 2)
        compare(answerSpy.signalArguments[0][0].steps.length, 1)
    }

    function test_finishWithNothingIsNoAnswer() {
        const entry = makeEntry()
        compare(entry.hasAnswer, false)
        entry.finish()
        compare(answerSpy.count, 1)
        compare(JSON.stringify(answerSpy.signalArguments[0][0]), JSON.stringify({ steps: [], answer: 0 }))
    }

    function test_aTileOnItsOwnIsNotAnAnswerUntilMarked() {
        const entry = makeEntry()
        tap(entry, 0)
        compare(entry.hasAnswer, false, "picking a number is not marking it")
        entry.finish()
        compare(answerSpy.signalArguments[0][0].answer, 0)
    }

    function test_concealedHidesTheTilesAndIgnoresInput() {
        const entry = makeEntry()
        makeFirstStep(entry)
        entry.concealed = true
        compare(tile(entry, 0).label, "", "tiles are blank")
        compare(tile(entry, 6).label, "")
        compare(findChild(entry, "targetText").text, "")
        tap(entry, 2)
        compare(entry.lhsValue, 0, "a tap does nothing")
        keyClick("5")
        compare(entry.buffer, "", "a key does nothing")
        operator(entry, "opAdd").clicked()
        compare(entry.op, "")
        compare(entry.steps.length, 1, "what was made is kept")
        entry.concealed = false
        compare(tile(entry, 6).label, "675", "and comes back")
    }

    function test_inactiveIgnoresInput() {
        const entry = makeEntry({ active: false })
        tap(entry, 0)
        compare(entry.lhsValue, 0)
        keyClick("7")
        compare(entry.buffer, "")
        entry.active = true
        verify(entry.activeFocus, "becoming active takes keyboard focus")
        keyClick("7")
        compare(entry.buffer, "7")
    }

    function test_snapshotRoundTripsThroughJson() {
        const entry = makeEntry()
        makeFirstStep(entry)
        tap(entry, 6)
        operator(entry, "opAdd").clicked()
        tap(entry, 2)
        tap(entry, 4)
        tap(entry, 4)                                  // mark the 2
        const saved = JSON.parse(JSON.stringify(entry.snapshot()))
        compare(JSON.stringify(saved), JSON.stringify({ steps: [[75, "*", 9], [675, "+", 5]], marked: 2 }))

        const other = makeEntry()
        other.restore(saved)
        compare(JSON.stringify(other.snapshot()), JSON.stringify(saved))
        compare(other.items.length, 8)
        compare(tile(other, 7).label, "680")
        compare(tile(other, 4).selected, true, "the mark comes back")
        compare(other.answerValue, 2)
        compare(other.hasAnswer, true)

        other.restore({ steps: [], marked: 0 })
        compare(other.items.length, 6)
        compare(other.hasAnswer, false)
    }

    function test_restoreOfWorkingThatCannotBeReplayedIsEmpty() {
        const entry = makeEntry()
        entry.restore({ steps: [[99, "+", 1]], marked: 0 })
        compare(entry.steps.length, 0)
        compare(entry.items.length, 6)
    }

    function test_nothingAboutValidityIsShownWhileEntering() {
        const entry = makeEntry()
        tap(entry, 0)
        operator(entry, "opMultiply").clicked()
        tap(entry, 1)
        tap(entry, 6)
        operator(entry, "opSubtract").clicked()
        tap(entry, 2)                                  // 670: ten away, which is not mentioned
        compare(entry.answerValue, 670)
        verify(findChild(entry, "verdict") === null, "no verdict")
        const closest = findChild(entry, "closestText").text
        for (const word of ["valid", "Spot on", "point", "score", "Close!"]) {
            verify(closest.indexOf(word) < 0, "the closest line mentions '" + word + "': " + closest)
        }
        compare(findChild(entry, "noticeText").text, "")
    }

    function test_changingTheRoundStartsAgain() {
        const entry = makeEntry()
        makeFirstStep(entry)
        entry.round = { type: "numbers", tiles: [100, 50, 25, 10, 8, 3], target: 301 }
        compare(entry.steps.length, 0)
        compare(tile(entry, 0).label, "100")
        compare(findChild(entry, "targetText").text, "301")
    }

    // ---- entry: names and sizes ---------------------------------------------------------------

    function test_entryNamesRolesAndTouchTargets() {
        const entry = makeEntry()
        makeFirstStep(entry)

        const first = a11y.info(tile(entry, 0))
        compare(first.name, "75")
        compare(first.role, "Button")
        verify(first.description.indexOf("Used") >= 0, "a used tile says so: " + first.description)
        const made = a11y.info(tile(entry, 6))
        compare(made.name, "675")
        verify(made.description.indexOf("Result") >= 0, "a made tile says so: " + made.description)

        compare(a11y.info(operator(entry, "opAdd")).name, "Add")
        compare(a11y.info(operator(entry, "opSubtract")).name, "Subtract")
        compare(a11y.info(operator(entry, "opMultiply")).name, "Multiply")
        compare(a11y.info(operator(entry, "opDivide")).name, "Divide")
        compare(a11y.info(operator(entry, "opAdd")).role, "Button")
        compare(a11y.info(findChild(entry, "undoButton")).name, "Undo")
        compare(a11y.info(findChild(entry, "clearButton")).name, "Clear")
        compare(a11y.info(findChild(entry, "doneButton")).name, "Enter answer")

        for (const item of [tile(entry, 2), tile(entry, 6), operator(entry, "opAdd"),
                            operator(entry, "opDivide"), findChild(entry, "undoButton"),
                            findChild(entry, "clearButton"), findChild(entry, "markButton"),
                            findChild(entry, "doneButton")]) {
            verify(item.width >= 44, item.objectName + " is " + item.width + " px wide")
            verify(item.height >= 44, item.objectName + " is " + item.height + " px high")
        }
    }

    function test_entryFitsAPhone() {
        Metrics.formFactor = FormFactor.phonePortrait
        const entry = makeEntry({ width: 360, height: 640 })
        for (let i = 0; i < 6; ++i) {
            const item = tile(entry, i)
            const corner = item.mapToItem(entry, item.width, 0)
            verify(item.width >= 44, "tile " + i + " is " + item.width + " px wide")
            verify(corner.x <= entry.width, "tile " + i + " runs past the right edge")
        }
        const done = findChild(entry, "doneButton")
        const bottom = done.mapToItem(entry, 0, done.height).y
        verify(bottom <= entry.height, "Lock it in runs past the bottom edge")
        entry.destroy()
        wait(10)
    }

    // ---- reveal: scoring ----------------------------------------------------------------------

    function test_scoring_data() {
        const exactSteps = [[75, "*", 9], [675, "+", 5]]
        return [
            { tag: "exact", steps: exactSteps, answer: 680, points: 10, exact: true,
              kicker: "Spot on!", tone: "success" },
            { tag: "five away", steps: [[75, "*", 9]], answer: 675, points: 7, exact: false,
              kicker: "Very close", tone: "close" },
            { tag: "ten away", steps: [[75, "*", 9], [675, "-", 5]], answer: 670, points: 5, exact: false,
              kicker: "Close", tone: "close" },
            { tag: "far off", steps: [[9, "+", 5]], answer: 14, points: 0, exact: false,
              kicker: "Not this time", tone: "neutral" },
            { tag: "no answer", steps: [], answer: 0, points: 0, exact: false,
              kicker: "No answer", tone: "neutral" },
            { tag: "unavailable number", steps: [[75, "*", 9], [999, "+", 1]], answer: 1000, points: 0,
              exact: false, kicker: "Working not correct", tone: "neutral" }
        ]
    }

    function test_scoring(data) {
        const reveal = makeReveal(testCase.round, { steps: data.steps, answer: data.answer })
        compare(scoredSpy.count, 1, "scored is emitted once")
        const summary = scoredSpy.signalArguments[0][0]
        compare(summary.type, "numbers")
        compare(summary.points, data.points)
        compare(summary.maxPoints, game.maxPoints("numbers"))
        compare(summary.wordLength, 0)
        compare(summary.exact, data.exact)
        compare(reveal.points, data.points)
        const verdict = findChild(reveal, "verdict")
        compare(verdict.kicker, data.kicker)
        compare(verdict.tone, data.tone)
        verify(verdict.detail.indexOf("point") >= 0, "the points are shown: " + verdict.detail)
    }

    function test_theBannerShowsHowFarOff() {
        const reveal = makeReveal(testCase.round, { steps: [[75, "*", 9]], answer: 675 })
        const verdict = findChild(reveal, "verdict")
        compare(verdict.value, "5")
        compare(verdict.unit, "away")
        const exact = makeReveal(testCase.round,
                                 { steps: [[75, "*", 9], [675, "+", 5]], answer: 680 })
        compare(findChild(exact, "verdict").value, "680")
    }

    function test_yourWorkingIsListedAndAnInvalidOneIsExplained() {
        const good = makeReveal(testCase.round,
                                { steps: [[75, "*", 9], [675, "+", 5]], answer: 680 })
        compare(findChild(good, "yourStep0").expression, "75 × 9 = 675")
        compare(findChild(good, "yourStep1").expression, "675 + 5 = 680")
        compare(findChild(good, "faultText").visible, false, "valid working has no note")

        const bad = makeReveal(testCase.round,
                               { steps: [[75, "*", 9], [999, "+", 1]], answer: 1000 })
        const note = findChild(bad, "faultText")
        verify(note.visible, "an invalid working is explained")
        verify(note.text.indexOf("did not have") >= 0, note.text)
        compare(bad.points, 0)

        const empty = makeReveal(testCase.round, { steps: [], answer: 0 })
        verify(findChild(empty, "noWorking").visible)
    }

    function test_theAnswerIsScoredAgainWhenItChanges() {
        const reveal = makeReveal(testCase.round, { steps: [], answer: 0 })
        compare(reveal.points, 0)
        reveal.answer = { steps: [[75, "*", 9], [675, "+", 5]], answer: 680 }
        compare(reveal.points, 10)
        compare(scoredSpy.count, 2)
    }

    // ---- reveal: coaching ---------------------------------------------------------------------

    function test_coachingShowsTheBestAnswerStepByStep() {
        const reveal = makeReveal(testCase.round, { steps: [], answer: 0 })
        compare(reveal.settled, false, "the coaching is still being worked out")
        tryCompare(reveal, "settled", true, 20000)
        verify(reveal.best !== null)
        compare(reveal.best.exact, true, "this round can be made exactly")
        compare(reveal.best.value, 680)
        verify(reveal.best.steps.length >= 1)
        verify(findChild(reveal, "bestText").text !== "")
        compare(reveal.shown, 0, "no step is shown until asked for")

        const total = reveal.best.steps.length
        const next = findChild(reveal, "nextStepButton")
        verify(next.visible)
        events.clear()
        next.clicked()
        compare(reveal.shown, 1)
        compare(findChild(reveal, "bestStep0").expression, reveal.best.steps[0])
        verify(played("step"), "a step plays the step sound")
        if (total > 1) {
            verify(findChild(reveal, "bestStep1") === null, "only one step so far")
            findChild(reveal, "showAllButton").clicked()
            compare(reveal.shown, total)
            compare(findChild(reveal, "bestStep" + (total - 1)).expression, reveal.best.steps[total - 1])
        }
        compare(findChild(reveal, "nextStepButton").visible, false, "all the steps are shown")
    }

    function test_showAllShowsEveryStepAtOnce() {
        const reveal = makeReveal(testCase.round, { steps: [], answer: 0 })
        tryCompare(reveal, "settled", true, 20000)
        findChild(reveal, "showAllButton").clicked()
        compare(reveal.shown, reveal.best.steps.length)
        compare(findChild(reveal, "bestStep0").expression, reveal.best.steps[0])
    }

    function test_solutionCountAndOpenInSolve() {
        const reveal = makeReveal(testCase.round, { steps: [], answer: 0 })
        tryCompare(reveal, "settled", true, 20000)
        verify(reveal.counted !== null)
        verify(reveal.counted.total >= 1, "there is at least one solution")
        const text = findChild(reveal, "solutionsText")
        verify(text.visible)
        verify(text.text.indexOf("solution") >= 0, text.text)

        findChild(reveal, "openInSolveButton").clicked()
        compare(solveSpy.count, 1)
        compare(JSON.stringify(solveSpy.signalArguments[0][0]), JSON.stringify(testCase.round.tiles))
        compare(solveSpy.signalArguments[0][1], 680)
    }

    function test_coachingNeverChangesTheScore() {
        const reveal = makeReveal(testCase.round, { steps: [[75, "*", 9]], answer: 675 })
        compare(reveal.points, 7)
        tryCompare(reveal, "settled", true, 20000)
        compare(reveal.points, 7)
        compare(scoredSpy.count, 1)
    }

    function test_revealNamesAndTouchTargets() {
        const reveal = makeReveal(testCase.round, { steps: [], answer: 0 })
        tryCompare(reveal, "settled", true, 20000)
        compare(a11y.info(findChild(reveal, "nextStepButton")).name, "Show the first step")
        compare(a11y.info(findChild(reveal, "showAllButton")).name, "Show all")
        compare(a11y.info(findChild(reveal, "openInSolveButton")).name, "Open in Solve")
        compare(a11y.info(findChild(reveal, "openInSolveButton")).role, "Button")
        for (const name of ["nextStepButton", "showAllButton", "openInSolveButton"]) {
            const item = findChild(reveal, name)
            verify(item.height >= 44, name + " is " + item.height + " px high")
            verify(item.width >= 44, name + " is " + item.width + " px wide")
        }
        const verdict = a11y.info(findChild(reveal, "verdict"))
        verify(verdict.name.indexOf("No answer") >= 0, "the verdict is read out: " + verdict.name)
    }
}
