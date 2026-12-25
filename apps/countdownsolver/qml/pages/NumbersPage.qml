// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Numbers game. Local UI state (selection + target); solving is delegated to
// the C++ `solver` context property. See Solver.h for the return contract.
// Solving only happens when the user presses Solve (or Enter) - entering
// numbers/target never solves implicitly.
Item {
    id: root
    focus: StackLayout.isCurrentItem
    property var    numbers: []
    property string target: ""
    property var    result: null   // { value, diff, exact, steps[] }
    // True while a solveNumbersAsync() request is in flight - solving runs on
    // a worker thread (see Solver::solveNumbersAsync), so this guards against
    // starting a second overlapping request before the first one resolves.
    property bool   busy: false
    // The tiles and target the result (and its rating and every-solution list) are for: what was
    // entered when Solve was pressed, whatever has been typed since.
    property var    solvedNumbers: []
    property int    solvedTarget: 0
    // Digits typed on the physical keyboard, buffered until Enter/Space
    // commits them as one of the six numbers (values can be 1-3 digits, so a
    // single keypress can't be committed unambiguously on its own).
    property string numberBuffer: ""
    readonly property var legalNumbers: [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 25, 50, 75, 100]
    // The real board: one tile each of 25/50/75/100, two tiles each of 1-10.
    readonly property var poolSupply: ({
        "25": 1, "50": 1, "75": 1, "100": 1,
        "1": 2, "2": 2, "3": 2, "4": 2, "5": 2, "6": 2, "7": 2, "8": 2, "9": 2, "10": 2
    })
    function remainingOf(v) {
        const used = numbers.filter(function (n) { return n === v }).length
        return poolSupply[String(v)] - used
    }
    // The real target generator only ever produces a 3-digit number from 100-999.
    readonly property var validTargetRegex: /^[1-9][0-9]{2}$/
    function targetIsValid() { return validTargetRegex.test(target) }

    // Input/Results toggle state for tablet-portrait/phone-portrait/
    // phone-landscape (desktop/tablet-landscape show both panes at once and
    // never read this). See Metrics.qml for why compactIndex guards it.
    property string view: "input"
    readonly property bool hasResult: result !== null
    // Editing the puzzle after a result exists invalidates it immediately
    // (the Results toggle's "•" dot disappears) rather than leaving a stale
    // answer on screen for a rack that no longer matches the input. Desktop/
    // tablet-landscape's side-by-side layout keeps its existing behaviour
    // (a stale result stays until Solve/Clear) - this only applies where the
    // Results toggle exists.
    function invalidateIfStale() {
        if (result !== null && Metrics.compactIndex >= 0) result = null
    }
    // A reveal still sounding stops when its answer goes.
    onResultChanged: if (result === null) Feedback.cancelReveal()

    function recalc() {
        if (typeof solver === "undefined" || !solver) { result = null; return }
        if (root.busy) return
        if (numbers.length === 6 && targetIsValid()) {
            root.busy = true
            root.solvedNumbers = numbers.slice()
            root.solvedTarget = parseInt(target)
            solver.solveNumbersAsync(numbers, parseInt(target))
        } else {
            result = null
        }
    }
    Connections {
        target: solver
        function onNumbersSolved(res) {
            root.result = res
            root.busy = false
            Feedback.reveal(res.steps.length, res.exact)
        }
    }
    function addNumber(v) {
        if (numbers.length < 6 && remainingOf(v) > 0) {
            numbers = numbers.concat([v])
            invalidateIfStale()
            Feedback.play("pick")
        } else {
            Feedback.play("reject")
        }
    }
    function targetDigit(d) {
        if (target.length < 3) {
            target = target + d
            invalidateIfStale()
            Feedback.play("pick")
        } else {
            Feedback.play("reject")
        }
    }
    function commitBuffer() {
        if (numberBuffer.length === 0 || numbers.length >= 6) return
        const v = parseInt(numberBuffer)
        if (legalNumbers.indexOf(v) !== -1 && remainingOf(v) > 0) {
            numbers = numbers.concat([v])
            invalidateIfStale()
            Feedback.play("pick")
        } else {
            Feedback.play("reject")
        }
        numberBuffer = ""
    }
    // Routes a typed digit to the number buffer while numbers are still being
    // chosen, then to the target once all six are in.
    function typeDigit(d) {
        if (numbers.length < 6) { if (numberBuffer.length < 3) numberBuffer = numberBuffer + d }
        else targetDigit(d)
    }
    // Context-aware backspace: clears a pending typed digit first, then the
    // last committed number, then falls back to editing the target once all
    // six numbers are set.
    function backspaceKey() {
        if (numbers.length < 6) {
            if (numberBuffer.length > 0) numberBuffer = numberBuffer.slice(0, -1)
            else { numbers = numbers.slice(0, -1); invalidateIfStale() }
        } else if (target.length > 0) {
            target = target.slice(0, -1)
            invalidateIfStale()
        } else {
            numbers = numbers.slice(0, -1)
            invalidateIfStale()
        }
    }
    function clearAll()     { numbers = []; target = ""; numberBuffer = ""; result = null }
    function randomGame() {
        var large = [25, 50, 75, 100]
        var big = Math.floor(Math.random() * 5)
        var pool = large.slice().sort(function () { return Math.random() - 0.5 }).slice(0, big)
        var smalls = []
        for (var n = 1; n <= 10; n++) { smalls.push(n); smalls.push(n) }
        smalls.sort(function () { return Math.random() - 0.5 })
        while (pool.length < 6) pool.push(smalls.pop())
        pool.sort(function () { return Math.random() - 0.5 })
        numbers = pool
        target = String(101 + Math.floor(Math.random() * 899))
        numberBuffer = ""
        recalc()
        root.view = "results"
    }

    Keys.onPressed: function (event) {
        if (event.key >= Qt.Key_0 && event.key <= Qt.Key_9) {
            root.typeDigit(String.fromCharCode(event.key))
            event.accepted = true
        } else if (event.key === Qt.Key_Backspace) {
            root.backspaceKey()
            event.accepted = true
        } else if (event.key === Qt.Key_Space && numbers.length < 6) {
            root.commitBuffer()
            event.accepted = true
        } else if (event.key === Qt.Key_Enter || event.key === Qt.Key_Return) {
            if (numbers.length < 6) {
                root.commitBuffer()
            } else {
                if (!root.targetIsValid()) Feedback.play("reject")
                root.recalc()
                root.view = "results"
            }
            event.accepted = true
        } else if (event.key === Qt.Key_Escape) {
            root.clearAll()
            event.accepted = true
        }
    }

    // ---- shared building blocks (used across all form-factor layouts) ----

    component NumbersTileCard: Card {
        Layout.fillWidth: true
        cornerRadius: Metrics.compactIndex < 0 ? Theme.radiusCard : Metrics.cardRadius.value[Metrics.compactIndex]
        // A phone held upright has no room for the box around the tiles.
        readonly property bool bare: Metrics.formFactor === FormFactor.phonePortrait
        readonly property int inset: bare ? 0 : Metrics.compactIndex < 0 ? 18 : Metrics.cardPadding.value[Metrics.compactIndex]
        framed: !bare
        implicitHeight: selCol.implicitHeight + inset * 2
        ColumnLayout {
            id: selCol
            anchors.fill: parent
            anchors.margins: parent.inset
            spacing: Metrics.pick(Metrics.cardSpacing.inner, 12)
            SectionLabel { text: qsTr("Your six numbers") }
            RowLayout {
                // Room between and below the tiles for their hard shadows.
                Layout.fillWidth: true; spacing: 10
                Layout.rightMargin: Theme.mirrored ? 0 : 2
                Layout.leftMargin: Theme.mirrored ? 2 : 0
                Repeater {
                    model: 6
                    delegate: Tile {
                        Layout.fillWidth: true
                        Layout.preferredHeight: Metrics.pick([80, 60, 46], 66)
                        fontSize: Metrics.pick([52, 40, 34], 44)
                        label: index < root.numbers.length ? String(root.numbers[index])
                               : (index === root.numbers.length ? root.numberBuffer : "")
                        pending: index === root.numbers.length && root.numberBuffer.length > 0
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true; spacing: 8
                Repeater {
                    model: [25, 50, 75, 100]
                    delegate: PadButton {
                        Layout.fillWidth: true
                        implicitHeight: Metrics.touchSize(Metrics.pick(Metrics.largePad.size, 46))
                        fontSize: Metrics.pick([30, 26, 23], 24)
                        accent: true; text: String(modelData)
                        enabled: root.remainingOf(modelData) > 0 && root.numbers.length < 6
                        onClicked: root.addNumber(modelData)
                    }
                }
            }
            GridLayout {
                Layout.fillWidth: true
                columns: 5; rowSpacing: 8; columnSpacing: 8
                Repeater {
                    model: [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
                    delegate: PadButton {
                        Layout.fillWidth: true
                        implicitHeight: Metrics.touchSize(Metrics.pick(Metrics.smallPad.size, 42))
                        fontSize: Metrics.pick([28, 24, 21], 22)
                        text: String(modelData)
                        enabled: root.remainingOf(modelData) > 0 && root.numbers.length < 6
                        onClicked: root.addNumber(modelData)
                    }
                }
            }
        }
    }

    component TargetCard: ColumnLayout {
        id: targetCard
        // The most the target field and its keys can use; the field gives way first.
        property real room: Infinity
        readonly property real usualFieldHeight: Metrics.pick([112, 76, 44], Theme.rtlScript ? 68 : 84)
        Layout.fillWidth: true
        spacing: root.shortWindow ? 8 : Metrics.pick(Metrics.cardSpacing.inner, 14)
        // The violet target field: huge numerals with an ink drop shadow.
        ArcadeSurface {
            id: targetField
            Layout.fillWidth: true
            Layout.preferredHeight: Math.max(Math.min(44, targetCard.usualFieldHeight),
                                             Math.min(targetCard.usualFieldHeight,
                                                      targetCard.room - targetCard.spacing - targetKeys.implicitHeight))
            fill: Theme.violet

            SectionLabel {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.leftMargin: 12
                anchors.topMargin: root.shortWindow ? 4 : 8
                width: Math.min(implicitWidth, parent.width * 0.3)
                elide: Text.ElideRight
                text: qsTr("Target")
                color: Theme.violetInk
            }
            Text {
                id: targetText
                anchors.centerIn: parent
                text: root.target
                color: Theme.violetInk
                font.family: Theme.display
                font.pixelSize: Math.min(Metrics.pick([104, 70, 42], Theme.rtlScript ? 66 : 80),
                                         targetField.height * 0.95)
                font.weight: Font.Bold
                font.italic: true
                font.letterSpacing: Metrics.pick(Metrics.targetDisplay.letterSpacing, 3)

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
        GridLayout {
            id: targetKeys
            objectName: "targetKeys"
            Layout.fillWidth: true
            columns: 10; columnSpacing: 6; rowSpacing: 6
            Repeater {
                model: [1, 2, 3, 4, 5, 6, 7, 8, 9, 0]
                delegate: PadButton {
                    Layout.fillWidth: true
                    implicitHeight: Metrics.touchSize(Metrics.pick(Metrics.targetKey.size, 38))
                    fontSize: Metrics.pick([28, 22, 20], 20)
                    text: String(modelData)
                    onClicked: root.targetDigit(String(modelData))
                }
            }
        }
    }

    // Phone landscape has about 250px for the target, its keys and both rows of
    // buttons, so everything closes up there.
    readonly property bool shortWindow: Metrics.formFactor === FormFactor.phoneLandscape

    component ActionButtons: ColumnLayout {
        spacing: root.shortWindow ? 8 : 12
        RowLayout {
            Layout.fillWidth: true; spacing: 12
            FlatButton {
                Layout.fillWidth: true
                implicitHeight: Metrics.touchSize(Metrics.pick(Metrics.actionButton.size, 44))
                fontSize: 20
                text: "↻ " + qsTr("Random game"); Accessible.name: qsTr("Random game"); onClicked: root.randomGame()
            }
            FlatButton {
                implicitHeight: Metrics.touchSize(Metrics.pick(Metrics.actionButton.size, 44))
                text: "←"; Accessible.name: qsTr("Backspace"); onClicked: root.backspaceKey()
            }
            FlatButton {
                implicitHeight: Metrics.touchSize(Metrics.pick(Metrics.actionButton.size, 44))
                fontSize: 20
                text: qsTr("Clear"); onClicked: root.clearAll()
            }
        }
        FlatButton {
            objectName: "solveButton"
            Layout.fillWidth: true
            implicitHeight: Metrics.touchSize(Metrics.pick([68, 60, 44], 56))
            fontSize: Metrics.pick([34, 30, 26], 30)
            primary: true
            iconName: "forward"
            text: root.busy ? qsTr("Solving…") : qsTr("Solve")
            enabled: root.numbers.length === 6 && root.targetIsValid() && !root.busy
            onClicked: { root.recalc(); root.view = "results" }
        }
    }

    // A scrolling column, inset so the hard shadows of what it holds are not
    // clipped.
    component InsetFlickable: Flickable {
        id: flick
        default property alias items: column.data
        clip: true
        contentHeight: column.implicitHeight + 2 * Theme.shadowPanel
        boundsBehavior: Flickable.StopAtBounds
        ColumnLayout {
            id: column
            x: Theme.shadowPanel
            y: Theme.shadowPanel
            width: flick.width - 2 * Theme.shadowPanel
            spacing: 16
        }
    }

    component ResultSummary: ColumnLayout {
        id: summary
        // The banner's short form, so that a phone or a short pane still has
        // room for the working below it.
        property bool compact: Metrics.compactIndex >= 1
        spacing: 10
        SectionLabel { text: qsTr("Best result") }
        ResultBanner {
            id: verdict
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            compact: summary.compact
            tone: !root.result ? "neutral"
                  : root.result.exact ? "success"
                  : (AppState.flagInexact ? "close" : "neutral")
            kicker: root.result
                    ? (root.result.exact ? qsTr("Exact") : qsTr("%1 away").arg(root.result.diff))
                    : ""
            value: root.result ? String(root.result.value) : ""
        }
        Connections {
            target: root
            function onResultChanged() {
                if (root.result !== null) verdict.land()
            }
        }
    }

    // How hard the round that was solved is.
    component NumbersRating: RatingChip {
        objectName: "ratingChip"
        kind: "numbers"
        tiles: root.solvedNumbers
        target: root.solvedTarget
        active: root.result !== null && !root.busy
    }

    // Every solution, loaded when asked for.
    component NumbersAllSolutions: AllSolutions {
        objectName: "allSolutions"
        tiles: root.solvedNumbers
        target: root.solvedTarget
        active: root.result !== null && !root.busy
    }

    component WorkingSteps: ColumnLayout {
        spacing: 10
        SectionLabel { text: qsTr("Working") }
        ColumnLayout {
            Layout.fillWidth: true; spacing: 9
            Repeater {
                model: root.result ? root.result.steps : []
                delegate: ArcadeSurface {
                    id: stepRow
                    // The step that makes the answer is lime, and bigger.
                    readonly property bool last: root.result !== null
                                                 && index === root.result.steps.length - 1
                    Layout.fillWidth: true
                    implicitHeight: last ? 58 : 48
                    fill: last ? Theme.lime : Theme.bg
                    shadowOffset: Theme.shadowSmall

                    SequentialAnimation {
                        id: arrive
                        PauseAnimation { duration: index * Motion.stagger }
                        NumberAnimation {
                            target: stepRow; property: "scale"; to: 1
                            duration: Motion.slam
                            easing.type: Easing.OutBack
                            easing.overshoot: Motion.overshoot
                        }
                    }
                    Component.onCompleted: {
                        if (Motion.enabled) {
                            stepRow.scale = 0.85
                            arrive.start()
                        }
                    }

                    // Arithmetic reads left to right in every language.
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14; spacing: 14
                        LayoutMirroring.enabled: false
                        LayoutMirroring.childrenInherit: true
                        Item {
                            implicitWidth: 24; implicitHeight: 24
                            // Only the block is sheared; the digit leans by
                            // being italic.
                            Rectangle {
                                id: numberBlock
                                readonly property real slope: -Math.tan(Theme.lean * Math.PI / 180)
                                anchors.fill: parent
                                color: stepRow.last ? Theme.brightInk : Theme.ink
                                antialiasing: true
                                transform: Matrix4x4 {
                                    matrix: Qt.matrix4x4(1, numberBlock.slope, 0, -numberBlock.slope * numberBlock.height / 2,
                                                         0, 1, 0, 0,
                                                         0, 0, 1, 0,
                                                         0, 0, 0, 1)
                                }
                            }
                            Text {
                                anchors.centerIn: parent; text: index + 1
                                color: stepRow.last ? Theme.cream : Theme.bg
                                font.family: Theme.display; font.pixelSize: 15
                                font.weight: Font.Bold; font.italic: true
                            }
                        }
                        Text {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            // The mark keeps a right-to-left paragraph from reordering it.
                            text: "‎" + modelData
                            horizontalAlignment: Text.AlignLeft
                            color: stepRow.last ? Theme.brightInk : Theme.ink
                            font.family: Theme.display
                            font.pixelSize: stepRow.last ? 34 : 28
                            font.weight: Font.Bold
                            fontSizeMode: Text.HorizontalFit
                            minimumPixelSize: 14
                        }
                    }
                }
            }
        }
    }

    component ResultsBusyState: ColumnLayout {
        spacing: 12
        BusyIndicator { Layout.alignment: Qt.AlignHCenter; running: root.busy }
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: qsTr("Solving…")
            color: Theme.ink; font.family: Theme.heading; font.pixelSize: 24
            font.weight: Theme.headingWeight
            font.italic: Theme.leanHeadings
            font.capitalization: Font.AllUppercase
        }
    }

    component ResultsEmptyState: ColumnLayout {
        spacing: 16
        ArcadeSurface {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: 64; implicitHeight: 64
            fill: Theme.bg
            Icon { anchors.centerIn: parent; name: "solve"; size: 30; color: Theme.ink }
        }
        Text {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: 230
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: root.numbers.length < 6
                  ? qsTr("Select %n more number(s), then set a target.", "", 6 - root.numbers.length)
                  : (root.target.length < 3
                     ? qsTr("Enter a target from 100 to 999, then press Solve.")
                     : (!root.targetIsValid()
                        ? qsTr("Target must be between 100 and 999.")
                        : qsTr("Press Solve to see the best result.")))
            color: Theme.muted; font.family: Theme.sans; font.pixelSize: Theme.sizeBody
        }
    }

    // ---- per-form-factor layout ----

    Loader {
        anchors.fill: parent
        sourceComponent: Metrics.formFactor === FormFactor.phoneLandscape ? phoneLandscapeLayout
                        : (Metrics.formFactor === FormFactor.tabletPortrait
                           || Metrics.formFactor === FormFactor.phonePortrait) ? portraitLayout
                        : desktopLayout
    }

    // Desktop/tablet-landscape - input and results side by side.
    Component {
        id: desktopLayout
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 24; anchors.rightMargin: 24; anchors.bottomMargin: 24
            spacing: 18

            ColumnLayout {
                Layout.preferredWidth: 456
                Layout.fillWidth: false
                Layout.fillHeight: true
                spacing: 16

                NumbersTileCard {}
                TargetCard {}
                ActionButtons { Layout.fillWidth: true }
                Item { Layout.fillHeight: true }
            }

            Card {
                id: resultsCard
                Layout.fillWidth: true
                Layout.fillHeight: true

                InsetFlickable {
                    anchors.fill: parent
                    anchors.margins: 22 - Theme.shadowPanel
                    visible: root.result !== null && !root.busy

                    ResultSummary { Layout.fillWidth: true; compact: resultsCard.height < 760 }
                    NumbersRating {}
                    WorkingSteps { Layout.fillWidth: true }
                    NumbersAllSolutions {}
                }

                ResultsBusyState { anchors.centerIn: parent; visible: root.busy }
                ResultsEmptyState { anchors.centerIn: parent; visible: root.result === null && !root.busy }
            }
        }
    }

    // Tablet-portrait/phone-portrait - single column, Input/Results toggled
    // by `view` (the toggle bar itself is drawn by Main.qml, above this page).
    Component {
        id: portraitLayout
        Item {
            // The cards scroll when they are taller than the window; the action
            // buttons sit below them, not inside, so Solve stays on screen
            // however short the window is. With room to spare they follow the
            // cards.
            ColumnLayout {
                anchors.fill: parent
                id: inputPane
                spacing: 0
                visible: root.view === "input"

                Flickable {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumHeight: 0
                    Layout.preferredHeight: contentHeight
                    Layout.maximumHeight: contentHeight
                    // Grown by the focus ring's outset on every side, with the
                    // content inset by the same amount below - so the ring on a
                    // button flush with the content's edge isn't clipped, and
                    // nothing moves. The Input/Results toggle above already
                    // leaves its own gap, so there is none at the top.
                    Layout.leftMargin: Metrics.headerPadding.side[Metrics.compactIndex] - Theme.focusRingOutset
                    Layout.rightMargin: Metrics.headerPadding.side[Metrics.compactIndex] - Theme.focusRingOutset
                    Layout.topMargin: -Theme.focusRingOutset
                    Layout.bottomMargin: Metrics.headerPadding.bottom[Metrics.compactIndex] - Theme.focusRingOutset
                    clip: true
                    contentHeight: inputCol.implicitHeight + 2 * Theme.focusRingOutset
                    boundsBehavior: Flickable.StopAtBounds
                    ColumnLayout {
                        id: inputCol
                        x: Theme.focusRingOutset
                        y: Theme.focusRingOutset
                        width: parent.width - 2 * Theme.focusRingOutset
                        spacing: Metrics.cardSpacing.outer[Metrics.compactIndex]
                        NumbersTileCard { id: tileCard }
                        TargetCard {
                            room: inputPane.height - actions.implicitHeight
                                  - 2 * Metrics.headerPadding.bottom[Metrics.compactIndex]
                                  - Theme.focusRingOutset - tileCard.implicitHeight - parent.spacing
                        }
                    }
                }

                ActionButtons {
                    id: actions
                    Layout.fillWidth: true
                    Layout.leftMargin: Metrics.headerPadding.side[Metrics.compactIndex]
                    Layout.rightMargin: Metrics.headerPadding.side[Metrics.compactIndex]
                    Layout.bottomMargin: Metrics.headerPadding.bottom[Metrics.compactIndex]
                }

                Item { Layout.fillHeight: true; Layout.minimumHeight: 0 }
            }

            Card {
                anchors.fill: parent
                anchors.margins: Metrics.headerPadding.side[Metrics.compactIndex]
                anchors.topMargin: 0
                anchors.bottomMargin: Metrics.headerPadding.bottom[Metrics.compactIndex]
                cornerRadius: Metrics.cardRadius.value[Metrics.compactIndex]
                visible: root.view === "results"

                InsetFlickable {
                    anchors.fill: parent
                    anchors.margins: Metrics.cardPadding.value[Metrics.compactIndex] - Theme.shadowPanel
                    visible: root.result !== null && !root.busy
                    ResultSummary { Layout.fillWidth: true }
                    NumbersRating {}
                    WorkingSteps { Layout.fillWidth: true }
                    NumbersAllSolutions {}
                }
                ResultsBusyState { anchors.centerIn: parent; visible: root.busy }
                ResultsEmptyState { anchors.centerIn: parent; visible: root.result === null && !root.busy }
            }
        }
    }

    // Phone-landscape - two-pane input, results card split into value|steps.
    Component {
        id: phoneLandscapeLayout
        Item {
            RowLayout {
                anchors.fill: parent
                anchors.margins: Metrics.headerPadding.side[Metrics.compactIndex]
                spacing: 12
                visible: root.view === "input"

                // Both panes are flex:1 (equal split) per spec. Card/Rectangle
                // has no implicit width of its own, so RowLayout has nothing
                // to weight fillWidth by unless both sides get the same
                // explicit Layout.preferredWidth - without it, one pane can
                // collapse to ~0 width instead of splitting 50/50. Each pane
                // is wrapped in its own Flickable, since ~390px of window
                // height in landscape doesn't always fit a pane's content -
                // it scrolls instead of clipping under the bottom tab bar.
                Item {
                    Layout.preferredWidth: 1; Layout.fillWidth: true; Layout.fillHeight: true
                    Flickable {
                        anchors.fill: parent
                        anchors.margins: -Theme.focusRingOutset
                        clip: true
                        contentHeight: leftCol.implicitHeight + 2 * Theme.focusRingOutset
                        boundsBehavior: Flickable.StopAtBounds
                        ColumnLayout {
                            id: leftCol
                            x: Theme.focusRingOutset
                            y: Theme.focusRingOutset
                            width: parent.width - 2 * Theme.focusRingOutset
                            NumbersTileCard {}
                        }
                    }
                }
                // The Flickable is wrapped in a plain Item, which is what the
                // RowLayout sizes, and extends past it by the focus ring's
                // outset with its content inset by the same amount - so the
                // ring on the full-width buttons isn't clipped, and nothing
                // moves.
                Item {
                    Layout.preferredWidth: 1; Layout.fillWidth: true; Layout.fillHeight: true
                    Flickable {
                        anchors.fill: parent
                        anchors.margins: -Theme.focusRingOutset
                        clip: true
                        contentHeight: rightCol.implicitHeight + 2 * Theme.focusRingOutset
                        boundsBehavior: Flickable.StopAtBounds
                        ColumnLayout {
                            id: rightCol
                            x: Theme.focusRingOutset
                            y: Theme.focusRingOutset
                            width: parent.width - 2 * Theme.focusRingOutset
                            spacing: 8
                            TargetCard {}
                            ActionButtons { Layout.fillWidth: true }
                        }
                    }
                }
            }

            Card {
                anchors.fill: parent
                anchors.margins: Metrics.headerPadding.side[Metrics.compactIndex]
                cornerRadius: Metrics.cardRadius.value[Metrics.compactIndex]
                visible: root.view === "results"

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: Metrics.cardPadding.value[Metrics.compactIndex] - Theme.shadowPanel
                    spacing: 6
                    visible: root.result !== null && !root.busy

                    InsetFlickable {
                        Layout.preferredWidth: 220 + 2 * Theme.shadowPanel
                        Layout.fillWidth: false
                        Layout.fillHeight: true
                        ResultSummary { Layout.fillWidth: true; compact: true }
                        NumbersRating {}
                    }
                    Rectangle { Layout.fillHeight: true; implicitWidth: Theme.outline; color: Theme.line }
                    InsetFlickable {
                        Layout.fillWidth: true; Layout.fillHeight: true
                        WorkingSteps { Layout.fillWidth: true }
                        NumbersAllSolutions {}
                    }
                }
                ResultsBusyState { anchors.centerIn: parent; visible: root.busy }
                ResultsEmptyState { anchors.centerIn: parent; visible: root.result === null && !root.busy }
            }
        }
    }
}
