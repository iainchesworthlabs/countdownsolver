// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// What a numbers round came to: the verdict and points, the player's working, then the coaching
// (the best that could be reached, a step at a time or all at once, and how many ways there are).
// It never changes a score.
Item {
    id: root

    // The round map, and what the entry gave: { steps: [[lhs, op, rhs], ..], answer: int (0 = none) }.
    property var round: null
    property var answer: null

    // { type, points, maxPoints, wordLength, exact }, once the score is known.
    signal scored(var summary)
    // The owner routes this to Solve.
    signal openInSolve(var tiles, int target)

    // The backend's { valid, hasAnswer, value, distance, points, fault, step }.
    property var score: null
    readonly property int points: score ? score.points : 0
    // True once the coaching has arrived (or failed).
    readonly property bool settled: ready && score !== null && bestDone && countDone

    property bool ready: false
    property bool bestDone: false
    property bool countDone: false
    property int bestId: -1
    property int countId: -1
    // { value, distance, exact, steps: [..] }, or null.
    property var best: null
    property var counted: null
    property bool coachingFailed: false
    // How many of the best answer's steps are on show.
    property int shown: 0
    property bool emitted: false

    readonly property var answerSteps: answer && answer.steps ? answer.steps : []
    readonly property int answerNumber: answer && answer.answer ? Number(answer.answer) : 0
    readonly property int targetValue: round && round.target ? Number(round.target) : 0
    readonly property bool hasAnswer: score !== null && score.hasAnswer
    readonly property bool valid: score !== null && score.valid
    readonly property int distance: score ? score.distance : 0
    readonly property bool exact: valid && hasAnswer && distance === 0
    readonly property string tone: exact ? "success"
                                 : (valid && points > 0 ? "close" : "neutral")
    readonly property bool compact: true
    readonly property int inset: Theme.shadowPanel

    Accessible.role: Accessible.Grouping
    Accessible.name: qsTr("Numbers result")

    onRoundChanged: evaluate()
    onAnswerChanged: evaluate()
    Component.onCompleted: {
        ready = true
        evaluate()
    }
    Component.onDestruction: Feedback.cancelReveal()

    function opSymbol(o) {
        const text = String(o)
        return text === "-" || text === "−" ? "−"
             : text === "*" || text === "x" || text === "×" ? "×"
             : text === "/" || text === "÷" ? "÷" : text
    }

    function stepText(step) {
        const made = game.numbersStep(step[0], String(step[1]), step[2])
        return step[0] + " " + opSymbol(step[1]) + " " + step[2] + " = " + (made.ok ? made.result : "?")
    }

    function faultText(fault) {
        switch (fault) {
        case "numberNotAvailable": return qsTr("A step used a number that you did not have.")
        case "notPositive": return qsTr("A step gave a result that was not positive.")
        case "notWhole": return qsTr("The result of a step was not a whole number.")
        case "tooLarge": return qsTr("A step gave a number that was too large.")
        case "declaredNotAvailable": return qsTr("The answer was not one of the numbers you had.")
        }
        return qsTr("The working was not correct.")
    }

    // Scores the answer and asks for the coaching. Run again when the round or the answer changes.
    function evaluate() {
        if (!ready || !round || !round.tiles || !answer) {
            return
        }
        emitted = false
        bestDone = false
        countDone = false
        coachingFailed = false
        best = null
        counted = null
        shown = 0
        Feedback.cancelReveal()
        // Read straight from the round and the answer: the derived properties above may not have
        // been re-evaluated yet when this runs from onAnswerChanged.
        const target = round.target ? Number(round.target) : 0
        score = game.scoreNumbers(round.tiles, target, answer.steps ? answer.steps : [],
                                  answer.answer ? Number(answer.answer) : 0)
        bestId = game.revealNumbers(round.tiles, target)
        countId = game.countSolutions(round.tiles, target)
        banner.land()
        emitScored()
    }

    function emitScored() {
        if (emitted || score === null) {
            return
        }
        emitted = true
        scored({
            type: "numbers",
            points: score.points,
            maxPoints: game.maxPoints("numbers"),
            wordLength: 0,
            exact: score.valid && score.hasAnswer && score.distance === 0
        })
    }

    // The next step of the best answer.
    function showNext() {
        if (!best || shown >= best.steps.length) {
            return
        }
        shown += 1
        Feedback.play("step", shown - 1)
        if (shown === best.steps.length && best.exact) {
            Feedback.play("exact")
        }
    }

    function showAll() {
        if (!best || shown >= best.steps.length) {
            return
        }
        shown = best.steps.length
        Feedback.reveal(best.steps.length, best.exact)
    }

    Connections {
        target: game
        function onFinished(id, result) {
            if (id === root.bestId) {
                if (result.ok) {
                    root.best = result
                } else {
                    root.coachingFailed = true
                }
                root.bestDone = true
            } else if (id === root.countId) {
                if (result.ok) {
                    root.counted = result
                } else {
                    root.coachingFailed = true
                }
                root.countDone = true
            }
        }
    }

    // ---- look ---------------------------------------------------------------------------------

    component StepRow: ArcadeSurface {
        id: row
        property int number: 1
        property string expression: ""
        property bool highlight: false
        Layout.fillWidth: true
        implicitHeight: highlight ? 54 : 44
        fill: highlight ? Theme.lime : Theme.bg
        shadowOffset: Theme.shadowSmall
        Accessible.role: Accessible.StaticText
        Accessible.name: qsTr("Step %1: %2").arg(number).arg(expression)

        // Arithmetic reads left to right in every language.
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            spacing: 12
            LayoutMirroring.enabled: false
            LayoutMirroring.childrenInherit: true
            Rectangle {
                implicitWidth: 24
                implicitHeight: 24
                color: row.highlight ? Theme.brightInk : Theme.ink
                Text {
                    anchors.centerIn: parent
                    text: row.number
                    color: row.highlight ? Theme.cream : Theme.bg
                    font.family: Theme.display
                    font.pixelSize: 15
                    font.weight: Font.Bold
                    font.italic: true
                    Accessible.ignored: true
                }
            }
            Text {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                text: "‎" + row.expression
                horizontalAlignment: Text.AlignLeft
                color: row.highlight ? Theme.brightInk : Theme.ink
                font.family: Theme.display
                font.pixelSize: row.highlight ? 32 : 26
                font.weight: Font.Bold
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: 12
                Accessible.ignored: true
            }
        }
    }

    Flickable {
        id: flick
        anchors.fill: parent
        clip: true
        contentHeight: column.implicitHeight + 2 * root.inset
        boundsBehavior: Flickable.StopAtBounds

        ColumnLayout {
            id: column
            width: Math.min(640, flick.width - 2 * root.inset)
            x: Math.max(root.inset, (flick.width - width) / 2)
            y: root.inset
            spacing: 16

            // The verdict.
            ResultBanner {
                id: banner
                objectName: "verdict"
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                compact: root.compact
                tone: root.tone
                kicker: !root.score ? ""
                        : !root.hasAnswer ? qsTr("No answer")
                        : root.exact ? qsTr("Spot on!")
                        : !root.valid ? qsTr("Working not correct")
                        : root.distance <= 5 ? qsTr("Very close")
                        : root.distance <= 10 ? qsTr("Close")
                        : qsTr("Not this time")
                // The answer for an exact or an unusable one, otherwise how far off it was.
                value: !root.score ? ""
                       : !root.hasAnswer ? "—"
                       : (root.exact || !root.valid) ? String(root.score.value)
                       : String(root.distance)
                unit: root.score && root.hasAnswer && root.valid && !root.exact ? qsTr("away") : ""
                detail: {
                    if (!root.score) {
                        return ""
                    }
                    const parts = []
                    if (root.hasAnswer) {
                        parts.push(qsTr("Your answer %1, the target %2.")
                                   .arg(root.score.value).arg(root.targetValue))
                    } else {
                        parts.push(qsTr("You did not give an answer. The target was %1.")
                                   .arg(root.targetValue))
                    }
                    parts.push(qsTr("%n point(s)", "", root.points))
                    return parts.join("\n")
                }
            }

            // Your working.
            SectionLabel { text: qsTr("Your working") }
            Text {
                objectName: "faultText"
                Layout.fillWidth: true
                visible: root.score !== null && root.hasAnswer && !root.valid
                text: root.score ? root.faultText(root.score.fault) + " "
                                   + qsTr("If the numbers cannot make an answer, it scores 0 points.")
                                 : ""
                horizontalAlignment: Text.AlignLeft
                color: Theme.ink
                font.family: Theme.sans
                font.pixelSize: Theme.sizeBody
                font.weight: Font.Bold
                wrapMode: Text.WordWrap
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 8
                Repeater {
                    model: root.answerSteps.length
                    delegate: StepRow {
                        objectName: "yourStep" + index
                        number: index + 1
                        expression: root.stepText(root.answerSteps[index])
                    }
                }
                Text {
                    objectName: "noWorking"
                    Layout.fillWidth: true
                    visible: root.answerSteps.length === 0
                    text: root.hasAnswer ? qsTr("You used one of the numbers as it was.")
                                         : qsTr("There was no working.")
                    horizontalAlignment: Text.AlignLeft
                    color: Theme.muted
                    font.family: Theme.sans
                    font.pixelSize: Theme.sizeBody
                    wrapMode: Text.WordWrap
                }
            }

            // The coaching.
            SectionLabel { text: qsTr("The best possible answer") }
            BusyIndicator {
                objectName: "coachingBusy"
                Layout.alignment: Qt.AlignHCenter
                visible: !root.settled && !root.coachingFailed
                running: visible
                Accessible.name: qsTr("The solver finds the best answer")
            }
            Text {
                objectName: "coachingFailedText"
                Layout.fillWidth: true
                visible: root.coachingFailed
                text: qsTr("The solver cannot find the best answer.")
                horizontalAlignment: Text.AlignLeft
                color: Theme.ink
                font.family: Theme.sans
                font.pixelSize: Theme.sizeBody
                wrapMode: Text.WordWrap
            }

            Text {
                objectName: "bestText"
                Layout.fillWidth: true
                visible: root.best !== null
                text: !root.best ? ""
                      : "‎" + (root.best.exact
                               ? qsTr("The numbers can make the target.")
                               : qsTr("The closest that can be made is %1, which is %n away.", "",
                                      root.best.distance).arg(root.best.value))
                horizontalAlignment: Text.AlignLeft
                color: Theme.ink
                font.family: Theme.sans
                font.pixelSize: Theme.sizeBody
                font.weight: Font.Bold
                wrapMode: Text.WordWrap
            }
            ColumnLayout {
                objectName: "bestSteps"
                Layout.fillWidth: true
                visible: root.best !== null
                spacing: 8
                Repeater {
                    model: root.shown
                    delegate: StepRow {
                        objectName: "bestStep" + index
                        number: index + 1
                        highlight: !!root.best && index === root.best.steps.length - 1
                        expression: root.best ? root.best.steps[index] : ""
                    }
                }
                Text {
                    Layout.fillWidth: true
                    visible: !!root.best && root.best.steps.length === 0
                    text: qsTr("One of the numbers is the closest value. No working is necessary.")
                    horizontalAlignment: Text.AlignLeft
                    color: Theme.muted
                    font.family: Theme.sans
                    font.pixelSize: Theme.sizeBody
                    wrapMode: Text.WordWrap
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    visible: !!root.best && root.shown < root.best.steps.length
                    FlatButton {
                        objectName: "nextStepButton"
                        Layout.fillWidth: true
                        implicitHeight: Metrics.touchSize(Metrics.pick(Metrics.actionButton.size, 44))
                        fontSize: 20
                        text: root.shown === 0 ? qsTr("Show the first step") : qsTr("Next step")
                        onClicked: root.showNext()
                    }
                    FlatButton {
                        objectName: "showAllButton"
                        Layout.fillWidth: true
                        implicitHeight: Metrics.touchSize(Metrics.pick(Metrics.actionButton.size, 44))
                        fontSize: 20
                        text: qsTr("Show all")
                        onClicked: root.showAll()
                    }
                }
            }

            Text {
                objectName: "solutionsText"
                Layout.fillWidth: true
                visible: root.counted !== null
                text: !root.counted ? ""
                      : root.counted.distance === 0
                        ? qsTr("%n different solution(s)", "", root.counted.total)
                        : qsTr("%n different solution(s) for the closest value", "", root.counted.total)
                horizontalAlignment: Text.AlignLeft
                color: Theme.ink
                font.family: Theme.sans
                font.pixelSize: Theme.sizeBody
                font.weight: Font.Bold
                wrapMode: Text.WordWrap
            }
            FlatButton {
                objectName: "openInSolveButton"
                Layout.fillWidth: true
                implicitHeight: Metrics.touchSize(Metrics.pick(Metrics.actionButton.size, 44))
                fontSize: 20
                text: qsTr("Open in Solve")
                enabled: !!root.round && !!root.round.tiles
                onClicked: root.openInSolve(root.round.tiles, root.targetValue)
            }
        }
    }
}
