// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Where a player builds a numbers answer while the clock runs: tap a number, an
// operator and a number (or type them), and the result joins the numbers still
// available. The answer is the number marked, or else the last result made.
//
// Nothing here says whether the working will score. A step that cannot be made
// (not positive, not whole) is refused with a plain reason, because that is the
// arithmetic itself; whether the answer is close, or valid for the round, is
// left to the reveal.
Item {
    id: root

    // The round map: { type: "numbers", tiles: [..], target, ... }.
    property var round: null
    // Accepts input only while true; becoming true takes keyboard focus.
    property bool active: true
    // The tiles are hidden (the app is in the background, or the round is paused).
    property bool concealed: false

    readonly property bool hasAnswer: answerValue > 0

    signal changed()
    signal doneRequested()
    signal answerReady(var answer)

    // ---- state ---------------------------------------------------------------------------------

    // The working so far: [[lhs, op, rhs], ..] with op one of "+", "-", "*", "/".
    property var steps: []
    // Every number there has been: the round's tiles, then one made tile per step.
    // [{ value, made, used }, ..]
    property var items: []
    // Index into `items` of the number marked as the answer, or -1.
    property int markedIndex: -1
    // The first number of the step being built (touch or keyboard), its tile, and its operator.
    property int lhsValue: 0
    property int lhsIndex: -1
    property string op: ""
    // Digits typed on the keyboard and not yet part of the step.
    property string buffer: ""
    // The reason the last step was refused, in plain words.
    property string notice: ""
    // finish() has been called: input has ended.
    property bool finished: false

    readonly property bool inputEnabled: active && !concealed && !finished
    readonly property int targetValue: round && round.target ? Number(round.target) : 0
    readonly property int answerValue: markedIndex >= 0 && markedIndex < items.length
                                       ? items[markedIndex].value
                                       : (steps.length > 0 && items.length > 0
                                          ? items[items.length - 1].value : 0)
    readonly property var closest: computeClosest(items, targetValue)
    readonly property bool pendingStarted: lhsValue > 0 || buffer !== ""
    // The first number of the step is chosen, with no operator yet: marking is possible.
    readonly property bool lhsOnly: lhsIndex >= 0 && op === ""
    readonly property bool markShowsUnmark: lhsOnly ? lhsIndex === markedIndex : markedIndex >= 0
    readonly property bool canUndo: steps.length > 0 || pendingStarted
    readonly property int inset: Math.max(Theme.focusRingOutset, Theme.shadowPanel)

    Accessible.role: Accessible.Grouping
    Accessible.name: qsTr("Numbers answer")

    onActiveChanged: if (active) forceActiveFocus()
    onRoundChanged: reset()
    Component.onCompleted: {
        reset()
        if (active) {
            forceActiveFocus()
        }
    }

    // ---- arithmetic helpers -------------------------------------------------------------------

    function normalizeOp(text) {
        switch (String(text)) {
        case "+": return "+"
        case "-": case "−": case "–": return "-"
        case "*": case "x": case "X": case "×": case "·": return "*"
        case "/": case "÷": return "/"
        }
        return ""
    }

    function opSymbol(o) {
        return o === "-" ? "−" : o === "*" ? "×" : o === "/" ? "÷" : o
    }

    // The first number in `list` not yet used with this value, other than at `skip`; -1 if none.
    function firstFree(list, value, skip) {
        for (let i = 0; i < list.length; ++i) {
            if (i !== skip && !list[i].used && list[i].value === value) {
                return i
            }
        }
        return -1
    }

    // Replays `stepList` over the round's tiles. { ok, items, steps } or { ok: false, fault } where
    // fault is the arithmetic reason ("" when a number was simply not there).
    function derive(stepList) {
        const list = []
        const tiles = round && round.tiles ? round.tiles : []
        for (let i = 0; i < tiles.length; ++i) {
            list.push({ value: Number(tiles[i]), made: false, used: false })
        }
        const kept = []
        for (let s = 0; s < stepList.length; ++s) {
            const lhs = Number(stepList[s][0])
            const o = normalizeOp(stepList[s][1])
            const rhs = Number(stepList[s][2])
            const a = firstFree(list, lhs, -1)
            if (a < 0 || o === "") {
                return { ok: false, fault: "" }
            }
            list[a].used = true
            const b = firstFree(list, rhs, -1)
            if (b < 0) {
                return { ok: false, fault: "" }
            }
            const made = game.numbersStep(lhs, o, rhs)
            if (!made.ok) {
                return { ok: false, fault: made.fault }
            }
            list[b].used = true
            list.push({ value: Number(made.result), made: true, used: false })
            kept.push([lhs, o, rhs])
        }
        return { ok: true, items: list, steps: kept }
    }

    function computeClosest(list, target) {
        if (target <= 0) {
            return null
        }
        let best = null
        for (let i = 0; i < list.length; ++i) {
            if (list[i].used) {
                continue
            }
            const distance = Math.abs(list[i].value - target)
            if (best === null || distance < best.distance) {
                best = { value: list[i].value, distance: distance }
            }
        }
        return best
    }

    function reasonFor(fault) {
        switch (fault) {
        case "notPositive": return qsTr("The result must be a positive number.")
        case "notWhole": return qsTr("The result is not a whole number.")
        case "tooLarge": return qsTr("That number is too large.")
        }
        return ""
    }

    function say(text) {
        notice = text
        // Qt 6.8 and later.
        if (text !== "" && typeof root.Accessible.announce === "function") {
            root.Accessible.announce(text)
        }
    }

    // ---- state changes ------------------------------------------------------------------------

    function clearPending() {
        lhsValue = 0
        lhsIndex = -1
        op = ""
        buffer = ""
    }

    function reset() {
        clearPending()
        notice = ""
        markedIndex = -1
        finished = false
        const d = derive([])
        steps = []
        items = d.ok ? d.items : []
    }

    // Sets the working. False (and nothing changed) when it cannot be replayed.
    function commitSteps(list) {
        const d = derive(list)
        if (!d.ok) {
            return d
        }
        steps = d.steps
        items = d.items
        if (markedIndex >= items.length || (markedIndex >= 0 && items[markedIndex].used)) {
            markedIndex = -1
        }
        return d
    }

    function makeStep(lhs, o, rhs) {
        const d = commitSteps(steps.concat([[lhs, o, rhs]]))
        if (!d.ok) {
            Feedback.play("reject")
            const reason = reasonFor(d.fault)
            if (reason !== "") {
                say(reason)
            }
            return false
        }
        clearPending()
        notice = ""
        Feedback.play("combine")
        changed()
        return true
    }

    function toggleMark(index) {
        markedIndex = markedIndex === index ? -1 : index
        Feedback.play("pick")
        changed()
    }

    function tapTile(index) {
        if (!inputEnabled) {
            return
        }
        const tile = items[index]
        if (!tile || tile.used) {
            Feedback.play("reject")
            return
        }
        notice = ""
        if (lhsValue === 0 || op === "") {
            if (lhsIndex === index) {
                // A second tap on the first number marks it as the answer.
                toggleMark(index)
                clearPending()
            } else if (lhsValue === 0 && markedIndex === index) {
                toggleMark(index)
            } else {
                buffer = ""
                lhsValue = tile.value
                lhsIndex = index
                Feedback.play("pick")
            }
        } else if (index === lhsIndex) {
            Feedback.play("reject")
        } else {
            makeStep(lhsValue, op, tile.value)
        }
    }

    function tapOperator(o) {
        if (!inputEnabled) {
            return
        }
        if (lhsValue === 0) {
            Feedback.play("reject")
            return
        }
        op = o
        buffer = ""
        notice = ""
        Feedback.play("pick")
    }

    function markPressed() {
        if (!inputEnabled) {
            return
        }
        if (lhsOnly) {
            toggleMark(lhsIndex)
            clearPending()
        } else if (markedIndex >= 0) {
            toggleMark(markedIndex)
        }
    }

    // Takes back what is half made, and otherwise one step.
    function undo() {
        if (!inputEnabled) {
            return
        }
        if (buffer !== "") {
            buffer = buffer.slice(0, -1)
        } else if (op !== "") {
            op = ""
        } else if (lhsValue > 0) {
            lhsValue = 0
            lhsIndex = -1
        } else if (steps.length > 0) {
            commitSteps(steps.slice(0, -1))
            Feedback.play("pick")
            changed()
        } else {
            return
        }
        notice = ""
    }

    // Takes back everything. True when there was something to take back.
    function clearAll() {
        if (!inputEnabled) {
            return false
        }
        if (steps.length === 0 && markedIndex < 0 && !pendingStarted) {
            return false
        }
        const edited = steps.length > 0 || markedIndex >= 0
        clearPending()
        notice = ""
        markedIndex = -1
        commitSteps([])
        Feedback.play("pick")
        if (edited) {
            changed()
        }
        return true
    }

    // ---- keyboard -----------------------------------------------------------------------------

    function hasPrefix(prefix) {
        const skip = op !== "" ? lhsIndex : -1
        for (let i = 0; i < items.length; ++i) {
            if (i !== skip && !items[i].used && String(items[i].value).indexOf(prefix) === 0) {
                return true
            }
        }
        return false
    }

    function typeDigit(digit) {
        if (op === "") {
            // Typing again replaces a first number picked by touch.
            lhsValue = 0
            lhsIndex = -1
        }
        const candidate = buffer + digit
        if (!hasPrefix(candidate)) {
            Feedback.play("reject")
            return
        }
        buffer = candidate
        notice = ""
        Feedback.play("pick")
    }

    function typeOperator(o) {
        if (buffer !== "") {
            if (op !== "") {
                Feedback.play("reject")
                return
            }
            const value = parseInt(buffer)
            const index = firstFree(items, value, -1)
            if (index < 0) {
                Feedback.play("reject")
                return
            }
            lhsValue = value
            lhsIndex = index
            buffer = ""
        }
        tapOperator(o)
    }

    function typeEnter() {
        if (buffer !== "") {
            const value = parseInt(buffer)
            if (op === "") {
                // A number typed on its own and entered is marked as the answer.
                const index = firstFree(items, value, -1)
                if (index < 0) {
                    Feedback.play("reject")
                    return
                }
                const marked = markedIndex >= 0 && items[markedIndex].value === value
                clearPending()
                toggleMark(marked ? markedIndex : index)
            } else if (firstFree(items, value, lhsIndex) < 0) {
                Feedback.play("reject")
            } else {
                makeStep(lhsValue, op, value)
            }
        } else if (lhsValue > 0) {
            if (op === "") {
                const index = lhsIndex
                clearPending()
                toggleMark(index)
            } else {
                Feedback.play("reject")
            }
        } else {
            doneRequested()
        }
    }

    function opFromEvent(event) {
        const fromText = normalizeOp(event.text)
        if (fromText !== "") {
            return fromText
        }
        switch (event.key) {
        case Qt.Key_Plus: return "+"
        case Qt.Key_Minus: return "-"
        case Qt.Key_Asterisk: return "*"
        case Qt.Key_X: return "*"
        case Qt.Key_Slash: return "/"
        }
        return ""
    }

    Keys.onPressed: function (event) {
        if (!inputEnabled
                || (event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) {
            event.accepted = false
            return
        }
        if (/^[0-9]$/.test(event.text)) {
            typeDigit(event.text)
            event.accepted = true
        } else if (event.key === Qt.Key_Backspace) {
            undo()
            event.accepted = true
        } else if (event.key === Qt.Key_Escape) {
            event.accepted = clearAll()
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            typeEnter()
            event.accepted = true
        } else {
            const o = opFromEvent(event)
            if (o !== "") {
                typeOperator(o)
                event.accepted = true
            } else {
                event.accepted = false
            }
        }
    }

    // ---- the answer ---------------------------------------------------------------------------

    function copySteps() {
        return steps.map(function (s) { return [s[0], s[1], s[2]] })
    }

    function currentAnswer() {
        return { steps: copySteps(), answer: answerValue }
    }

    // The round is over: input ends, and the answer goes out once.
    function finish() {
        if (finished) {
            return
        }
        clearPending()
        notice = ""
        finished = true
        answerReady(currentAnswer())
    }

    function snapshot() {
        return {
            steps: copySteps(),
            marked: markedIndex >= 0 && markedIndex < items.length ? items[markedIndex].value : 0
        }
    }

    function restore(saved) {
        clearPending()
        notice = ""
        markedIndex = -1
        finished = false
        const list = saved && saved.steps ? saved.steps : []
        if (!commitSteps(list).ok) {
            commitSteps([])
        }
        const marked = saved && saved.marked ? Number(saved.marked) : 0
        if (marked > 0) {
            // The latest unused number with that value (a result before a tile).
            for (let i = items.length - 1; i >= 0; --i) {
                if (!items[i].used && items[i].value === marked) {
                    markedIndex = i
                    break
                }
            }
        }
    }

    // ---- look ---------------------------------------------------------------------------------

    readonly property real tileHeight: Metrics.pick([66, 54, 46], 64)
    readonly property int tileFont: Metrics.pick([34, 30, 26], 34)
    readonly property int gap: Metrics.pick([14, 10, 8], 14)
    readonly property int rowHeight: Metrics.pick([46, 40, 34], 44)

    component WorkingRow: ArcadeSurface {
        id: row
        property int number: 1
        property string expression: ""
        property bool dashed_: false
        Layout.fillWidth: true
        implicitHeight: root.rowHeight
        fill: dashed_ ? "transparent" : Theme.bg
        dashed: dashed_
        shadowOffset: dashed_ ? 0 : Theme.shadowSmall

        // Arithmetic reads left to right in every language.
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            spacing: 12
            LayoutMirroring.enabled: false
            LayoutMirroring.childrenInherit: true
            Rectangle {
                visible: !row.dashed_
                implicitWidth: 24
                implicitHeight: 24
                color: Theme.ink
                Text {
                    anchors.centerIn: parent
                    text: row.number
                    color: Theme.bg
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
                // The mark keeps a right-to-left paragraph from reordering it.
                text: "‎" + row.expression
                horizontalAlignment: Text.AlignLeft
                color: row.dashed_ ? Theme.muted : Theme.ink
                font.family: Theme.display
                font.pixelSize: row.dashed_ ? 22 : 26
                font.weight: Font.Bold
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: 12
                Accessible.ignored: true
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 10

        Flickable {
            id: flick
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 0
            clip: true
            contentHeight: column.implicitHeight + 2 * root.inset
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: column
                width: Math.min(560, flick.width - 2 * root.inset)
                x: Math.max(root.inset, (flick.width - width) / 2)
                y: root.inset
                spacing: root.gap

                // The violet target field: huge numerals with an ink drop shadow.
                ArcadeSurface {
                    id: targetField
                    objectName: "targetField"
                    Layout.fillWidth: true
                    Layout.preferredHeight: Metrics.pick([112, 76, 44], Theme.rtlScript ? 68 : 84)
                    fill: Theme.violet
                    Accessible.role: Accessible.StaticText
                    Accessible.name: root.concealed || root.targetValue <= 0
                                     ? qsTr("Target hidden") : qsTr("Target %1").arg(root.targetValue)

                    SectionLabel {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.leftMargin: 12
                        anchors.topMargin: Metrics.compactIndex === 2 ? 4 : 8
                        width: Math.min(implicitWidth, parent.width * 0.3)
                        elide: Text.ElideRight
                        text: qsTr("Target")
                        color: Theme.violetInk
                        Accessible.ignored: true
                    }
                    Text {
                        id: targetText
                        objectName: "targetText"
                        anchors.centerIn: parent
                        text: root.concealed || root.targetValue <= 0 ? "" : String(root.targetValue)
                        color: Theme.violetInk
                        font.family: Theme.display
                        font.pixelSize: Metrics.pick([104, 70, 42], Theme.rtlScript ? 66 : 80)
                        font.weight: Font.Bold
                        font.italic: true
                        font.letterSpacing: Metrics.pick(Metrics.targetDisplay.letterSpacing, 3)
                        Accessible.ignored: true

                        Text {
                            z: -1
                            x: Theme.mirrored ? -Theme.shadowControl : Theme.shadowControl
                            y: Theme.shadowControl
                            text: targetText.text
                            font: targetText.font
                            color: Theme.brightInk
                            Accessible.ignored: true
                        }
                    }
                }

                // The player's own arithmetic: the nearest number they have, and how far it is.
                Text {
                    id: closestText
                    objectName: "closestText"
                    Layout.fillWidth: true
                    visible: !root.concealed && root.closest !== null
                    text: !root.closest ? ""
                          : "‎" + qsTr("Your closest: %1").arg(root.closest.value) + " · "
                            + (root.closest.distance === 0
                               ? qsTr("on the target")
                               : qsTr("%n away", "", root.closest.distance))
                    horizontalAlignment: Text.AlignLeft
                    color: Theme.ink
                    font.family: Theme.sans
                    font.pixelSize: Theme.sizeBody
                    font.weight: Font.Bold
                    wrapMode: Text.WordWrap
                    Accessible.role: Accessible.StaticText
                    Accessible.name: text
                }

                // The six numbers, then the results made from them.
                GridLayout {
                    id: tileGrid
                    objectName: "tileGrid"
                    Layout.fillWidth: true
                    // Six across where they fit at a touchable size, else three rows of two.
                    columns: Math.max(3, Math.min(6, Math.floor((width + columnSpacing)
                                                               / (Theme.touchTarget + columnSpacing))))
                    columnSpacing: Metrics.pick([10, 8, 8], 12)
                    rowSpacing: Metrics.pick([12, 10, 8], 12)
                    uniformCellWidths: true
                    // Room beside and below the tiles for their hard shadows.
                    Layout.rightMargin: Theme.mirrored ? 0 : 2
                    Layout.leftMargin: Theme.mirrored ? 2 : 0

                    Repeater {
                        model: root.items.length
                        delegate: Tile {
                            id: numberTile
                            readonly property var entry: root.items[index]
                            objectName: "numberTile" + index
                            Layout.fillWidth: true
                            Layout.minimumWidth: Theme.touchTarget
                            Layout.preferredHeight: root.tileHeight
                            fontSize: root.tileFont
                            kind: entry && entry.made ? "made" : "number"
                            interactive: root.inputEnabled
                            label: root.concealed || !entry ? "" : String(entry.value)
                            placed: !!entry && entry.used && !root.concealed
                            selected: index === root.markedIndex && !root.concealed
                            pending: index === root.lhsIndex && !root.concealed
                            Accessible.name: root.concealed || !entry ? qsTr("Hidden") : String(entry.value)
                            Accessible.description: root.concealed || !entry ? ""
                                : [entry.made ? qsTr("Result") : "",
                                   entry.used ? qsTr("Used") : "",
                                   selected ? qsTr("Marked as your answer") : "",
                                   pending ? qsTr("First number of the step") : ""]
                                  .filter(function (part) { return part !== "" }).join(", ")
                            onClicked: root.tapTile(index)
                        }
                    }

                    // Digits typed and not yet part of the step.
                    Tile {
                        objectName: "bufferTile"
                        visible: root.buffer !== "" && !root.concealed
                        Layout.fillWidth: true
                        Layout.minimumWidth: Theme.touchTarget
                        Layout.preferredHeight: root.tileHeight
                        fontSize: root.tileFont
                        label: root.buffer
                        pending: true
                        Accessible.name: qsTr("Typing %1").arg(root.buffer)
                    }
                }

                // + − × ÷, left to right in every language.
                RowLayout {
                    id: operatorRow
                    Layout.fillWidth: true
                    spacing: 8
                    LayoutMirroring.enabled: false
                    LayoutMirroring.childrenInherit: true
                    Repeater {
                        model: [
                            { op: "+", name: qsTr("Add"), key: "opAdd" },
                            { op: "-", name: qsTr("Subtract"), key: "opSubtract" },
                            { op: "*", name: qsTr("Multiply"), key: "opMultiply" },
                            { op: "/", name: qsTr("Divide"), key: "opDivide" }
                        ]
                        delegate: PadButton {
                            objectName: modelData.key
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            Layout.minimumWidth: Theme.touchTarget
                            implicitHeight: Metrics.touchSize(Metrics.pick([60, 52, 44], 56))
                            fontSize: Metrics.pick([34, 30, 26], 34)
                            accent: root.op === modelData.op
                            text: root.opSymbol(modelData.op)
                            enabled: root.inputEnabled && root.lhsValue > 0
                            Accessible.name: modelData.name
                            Accessible.checkable: true
                            Accessible.checked: root.op === modelData.op
                            onClicked: root.tapOperator(modelData.op)
                        }
                    }
                }

                // The reason a step was refused, announced as it appears.
                Text {
                    id: noticeText
                    objectName: "noticeText"
                    Layout.fillWidth: true
                    Layout.minimumHeight: Theme.sizeSmall * 1.5
                    text: root.notice
                    horizontalAlignment: Text.AlignLeft
                    color: Theme.ink
                    font.family: Theme.sans
                    font.pixelSize: Theme.sizeSmall
                    font.weight: Font.Bold
                    wrapMode: Text.WordWrap
                    Accessible.role: Accessible.StaticText
                    Accessible.name: text
                    Accessible.ignored: text === ""
                }

                // The working: numbered steps, then the one being made.
                SectionLabel {
                    visible: !root.concealed
                    text: qsTr("Working")
                }
                ColumnLayout {
                    id: workingList
                    objectName: "workingList"
                    visible: !root.concealed
                    Layout.fillWidth: true
                    spacing: 8
                    Repeater {
                        model: root.concealed ? 0 : root.steps.length
                        delegate: WorkingRow {
                            readonly property var step: root.steps[index]
                            objectName: "workingRow" + index
                            number: index + 1
                            readonly property var made: root.items[root.items.length - root.steps.length + index]
                            expression: step && made
                                        ? step[0] + " " + root.opSymbol(step[1]) + " " + step[2]
                                          + " = " + made.value
                                        : ""
                            Accessible.role: Accessible.StaticText
                            Accessible.name: qsTr("Step %1: %2").arg(index + 1).arg(expression)
                        }
                    }
                    WorkingRow {
                        id: pendingRow
                        objectName: "pendingRow"
                        visible: root.pendingStarted
                        number: root.steps.length + 1
                        dashed_: true
                        expression: {
                            const left = root.lhsValue > 0 ? String(root.lhsValue)
                                         : (root.op === "" ? root.buffer : "")
                            if (left === "") {
                                return ""
                            }
                            return root.op === ""
                                   ? left + " ?"
                                   : left + " " + root.opSymbol(root.op) + " "
                                     + (root.buffer !== "" ? root.buffer : "?")
                        }
                        Accessible.role: Accessible.StaticText
                        Accessible.name: qsTr("Current step: %1").arg(expression)
                    }
                    WorkingRow {
                        objectName: "emptyRow"
                        visible: root.steps.length === 0 && !root.pendingStarted
                        dashed_: true
                        expression: qsTr("Select a number, an operator, then a second number")
                        Accessible.role: Accessible.StaticText
                        Accessible.name: expression
                    }
                }
            }
        }

        // Always on screen, whatever the height.
        ColumnLayout {
            Layout.fillWidth: true
            Layout.maximumWidth: 560
            Layout.alignment: Qt.AlignHCenter
            Layout.leftMargin: root.inset
            Layout.rightMargin: root.inset
            Layout.bottomMargin: root.inset
            spacing: 8

            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                FlatButton {
                    objectName: "undoButton"
                    Layout.fillWidth: true
                    implicitHeight: Metrics.touchSize(Metrics.pick(Metrics.actionButton.size, 44))
                    fontSize: 20
                    text: qsTr("Undo")
                    enabled: root.inputEnabled && root.canUndo
                    onClicked: root.undo()
                }
                FlatButton {
                    objectName: "clearButton"
                    Layout.fillWidth: true
                    implicitHeight: Metrics.touchSize(Metrics.pick(Metrics.actionButton.size, 44))
                    fontSize: 20
                    text: qsTr("Clear")
                    enabled: root.inputEnabled && (root.steps.length > 0 || root.markedIndex >= 0
                                                   || root.pendingStarted)
                    onClicked: root.clearAll()
                }
                FlatButton {
                    objectName: "markButton"
                    Layout.fillWidth: true
                    implicitHeight: Metrics.touchSize(Metrics.pick(Metrics.actionButton.size, 44))
                    fontSize: 20
                    text: root.markShowsUnmark ? qsTr("Unmark") : qsTr("Mark answer")
                    Accessible.name: root.markShowsUnmark ? qsTr("Unmark the answer")
                                                          : qsTr("Mark the selected number as your answer")
                    enabled: root.inputEnabled && (root.lhsOnly || root.markedIndex >= 0)
                    onClicked: root.markPressed()
                }
            }
            FlatButton {
                objectName: "doneButton"
                Layout.fillWidth: true
                implicitHeight: Metrics.touchSize(Metrics.pick([68, 60, 44], 56))
                fontSize: Metrics.pick([34, 30, 26], 30)
                primary: true
                text: qsTr("Enter answer")
                enabled: root.inputEnabled
                onClicked: root.doneRequested()
            }
        }
    }
}
