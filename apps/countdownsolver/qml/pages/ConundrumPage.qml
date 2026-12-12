// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Conundrum. Delegates solving to the C++ `solver`. See Solver.h.
// Solving only happens when the user presses Solve (or Enter) - typing
// letters never solves implicitly.
Item {
    id: root
    focus: StackLayout.isCurrentItem
    property var letters: []
    property var result: null   // { found, answers[] }
    // The scramble the result is for, lower-case: what was entered when Solve was pressed.
    property string solvedScramble: ""
    // The answer stays hidden until it is asked for, including for a random conundrum. Anything
    // that changes the letters or the result hides it again.
    property bool answerShown: false

    property string view: "input"
    readonly property bool hasResult: result !== null
    // See NumbersPage.qml's identical helper - only invalidates on the three
    // new form factors, so desktop/tablet-landscape's existing "stale result
    // stays until Solve/Clear" behaviour is untouched.
    function invalidateIfStale() {
        if (result !== null && Metrics.compactIndex >= 0) result = null
    }

    function recalc() {
        if (typeof solver === "undefined" || !solver) { result = null; return }
        answerShown = false
        solvedScramble = letters.join("").toLowerCase()
        result = solver.solveConundrum(letters.join(""))
    }
    function showAnswer() {
        if (result === null || !result.found || answerShown) return
        answerShown = true
        Feedback.play("exact")
    }
    function hideAnswer() { answerShown = false }
    function addLetter(ch) {
        if (letters.length < (solver.dictionariesReady, solver.rackSize())) {
            letters = letters.concat([ch])
            answerShown = false
            invalidateIfStale()
            Feedback.play("pick")
        } else {
            Feedback.play("reject")
        }
    }
    // What a solve the person asked for sounds like. Not part of recalc(),
    // which also runs when a setting changes.
    // The answer is not given away by the sound: "exact" is for when it is shown.
    function cueResult() {
        Feedback.play(result && result.found ? "step" : "reject")
    }
    function backspace() { letters = letters.slice(0, -1); answerShown = false; invalidateIfStale() }
    function clearAll()  { letters = []; result = null; answerShown = false }
    function randomConundrum() {
        if (typeof solver !== "undefined" && solver && solver.randomConundrum)
            letters = solver.randomConundrum().split("")
        recalc()
        cueResult()
        root.view = "results"
    }
    Connections {
        target: AppState
        function onUseFullDictionaryChanged() { if (root.result !== null) root.recalc() }
    }
    // See LettersPage.qml's identical Connections - the rack's length
    // constraint can change on a language switch (French draws 10, not 9).
    Connections {
        target: languageManager
        function onCurrentLanguageChanged() { root.clearAll() }
    }

    Keys.onPressed: function (event) {
        if (event.key >= Qt.Key_A && event.key <= Qt.Key_Z) {
            root.addLetter(String.fromCharCode(event.key))
            event.accepted = true
        } else if (event.key === Qt.Key_Backspace) {
            root.backspace()
            event.accepted = true
        } else if (event.key === Qt.Key_Enter || event.key === Qt.Key_Return) {
            root.recalc()
            root.cueResult()
            root.view = "results"
            event.accepted = true
        } else if (event.key === Qt.Key_Escape) {
            root.clearAll()
            event.accepted = true
        }
    }

    // ---- shared building blocks (used across all form-factor layouts) ----

    component RackTileCard: Card {
        Layout.fillWidth: true
        cornerRadius: Metrics.compactIndex < 0 ? Theme.radiusCard : Metrics.cardRadius.value[Metrics.compactIndex]
        implicitHeight: cc.implicitHeight + (Metrics.compactIndex < 0 ? 18 : Metrics.cardPadding.value[Metrics.compactIndex]) * 2
        ColumnLayout {
            id: cc
            anchors.fill: parent
            anchors.margins: Metrics.compactIndex < 0 ? 18 : Metrics.cardPadding.value[Metrics.compactIndex]
            // Nine tiles and their shadows share a phone's width, so the
            // sides are tighter there than the top and bottom.
            anchors.leftMargin: Metrics.compactIndex > 0 ? 12 : anchors.margins
            anchors.rightMargin: Metrics.compactIndex > 0 ? 12 : anchors.margins
            spacing: 12
            SectionLabel {
                text: qsTr("Scrambled %1").arg((solver.dictionariesReady, solver.rackSize()))
            }
            RowLayout {
                Layout.fillWidth: true
                // Wider than the tiles' shadow, so each one stands apart.
                spacing: Theme.shadowControl + 2
                Repeater {
                    model: (solver.dictionariesReady, solver.rackSize())
                    delegate: Tile {
                        Layout.fillWidth: true
                        Layout.preferredHeight: Metrics.compactIndex < 0 ? 58 : Metrics.rackTile.size[Metrics.compactIndex]
                        fontSize: Metrics.compactIndex < 0 ? 36 : Metrics.rackTile.font[Metrics.compactIndex]
                        mono: false
                        leftPadding: 2
                        rightPadding: 2
                        label: index < root.letters.length ? root.letters[index] : ""
                    }
                }
            }
        }
    }

    component ActionButtons: ColumnLayout {
        id: actions
        // Phone landscape has no height to spare for a taller Solve.
        readonly property bool roomy: Metrics.formFactor !== FormFactor.phoneLandscape
        spacing: roomy ? 12 : 9
        RowLayout {
            Layout.fillWidth: true; spacing: 10
            FlatButton {
                Layout.fillWidth: true
                implicitHeight: Metrics.touchSize(Metrics.pick(Metrics.actionButton.size, 42))
                text: "↻ " + qsTr("Random conundrum"); Accessible.name: qsTr("Random conundrum"); onClicked: root.randomConundrum()
            }
            FlatButton {
                implicitHeight: Metrics.touchSize(Metrics.pick(Metrics.actionButton.size, 42))
                text: "←"; Accessible.name: qsTr("Backspace"); onClicked: root.backspace()
            }
            FlatButton {
                implicitHeight: Metrics.touchSize(Metrics.pick(Metrics.actionButton.size, 42))
                text: qsTr("Clear"); onClicked: root.clearAll()
            }
        }
        FlatButton {
            objectName: "solveButton"
            Layout.fillWidth: true
            implicitHeight: Metrics.touchSize(Metrics.pick(Metrics.solveButton.size, 42))
                            + (actions.roomy ? 10 : 0)
            fontSize: actions.roomy ? 28 : Theme.sizeButton
            primary: true
            text: qsTr("Solve")
            enabled: root.letters.length === (solver.dictionariesReady, solver.rackSize())
            onClicked: { root.recalc(); root.cueResult(); root.view = "results" }
        }
    }

    // The scrolling area of a results card: its content is centred when it is short and scrolls
    // when it is not. It reaches past `padding` by the room a shadow needs and insets its content
    // by as much, so the shadows are not clipped.
    component ResultsScroller: Flickable {
        id: scroller
        property int padding: 22
        default property alias rows: holder.data
        anchors.fill: parent
        anchors.margins: padding - Theme.shadowPanel
        clip: true
        contentHeight: holder.implicitHeight + 2 * Theme.shadowPanel
        boundsBehavior: Flickable.StopAtBounds
        ColumnLayout {
            id: holder
            x: Theme.shadowPanel
            y: Math.max(Theme.shadowPanel, (scroller.height - implicitHeight) / 2)
            width: scroller.width - 2 * Theme.shadowPanel
            spacing: Metrics.compactIndex < 0 ? 20 : 14
        }
    }

    // The scrambled letters, how hard it is, and a button for the answer; then, once asked for,
    // the answer and any others. The same shape at every form factor, resized via Metrics.
    component SolutionContent: ColumnLayout {
        id: solution
        spacing: Metrics.compactIndex < 0 ? 20 : 14
        visible: root.result && root.result.found

        readonly property var answerLetters: (root.result && root.result.found)
            ? root.result.answers[0].toUpperCase().split("") : []
        readonly property int tileWidth: Metrics.compactIndex < 0 ? 54 : Metrics.conundrumTile.w[Metrics.compactIndex]
        readonly property int tileHeight: Metrics.compactIndex < 0 ? 66 : Metrics.conundrumTile.h[Metrics.compactIndex]
        readonly property int tileGap: 9
        readonly property int fieldPadding: Metrics.compactIndex < 0 ? 18 : 12
        // One row where the word fits; otherwise broken into even rows.
        readonly property int perRow: {
            const fit = Math.max(1, Math.floor((width - 2 * fieldPadding + tileGap) / (tileWidth + tileGap)))
            const count = Math.max(1, answerLetters.length)
            return count <= fit ? count : Math.min(fit, Math.ceil(count / 2))
        }

        Connections {
            target: root
            function onAnswerShownChanged() {
                if (root.answerShown && root.result && root.result.found)
                    live.say(qsTr("The answer is %1").arg(root.result.answers.join(", ").toUpperCase()))
            }
        }

        // What was asked: the letters as they were entered.
        ArcadeSurface {
            Layout.fillWidth: true
            implicitHeight: scramble.implicitHeight + 2 * solution.fieldPadding
            fill: Theme.bg
            shadowOffset: Theme.shadowPanel

            LiveRegion { id: live }
            ColumnLayout {
                id: scramble
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: solution.fieldPadding
                spacing: 12
                SectionLabel {
                    Layout.alignment: Qt.AlignHCenter
                    text: qsTr("Scrambled letters")
                }
                GridLayout {
                    objectName: "scrambledLetters"
                    Layout.alignment: Qt.AlignHCenter
                    columns: solution.perRow
                    columnSpacing: solution.tileGap
                    rowSpacing: solution.tileGap + 2
                    Repeater {
                        model: root.letters
                        delegate: Tile {
                            Layout.preferredWidth: solution.tileWidth
                            Layout.preferredHeight: solution.tileHeight
                            mono: false
                            fontSize: Metrics.compactIndex < 0 ? 44 : Metrics.conundrumTile.font[Metrics.compactIndex]
                            leftPadding: 2
                            rightPadding: 2
                            label: modelData
                        }
                    }
                }
            }
        }

        RatingChip {
            objectName: "ratingChip"
            Layout.alignment: Qt.AlignHCenter
            kind: "conundrum"
            subject: root.solvedScramble
            active: root.result !== null && root.result.found
        }

        FlatButton {
            objectName: "showAnswerButton"
            Layout.fillWidth: true
            implicitHeight: Metrics.touchSize(Metrics.pick(Metrics.actionButton.size, 44))
            primary: !root.answerShown
            fontSize: 20
            text: root.answerShown ? qsTr("Hide the answer") : qsTr("Show the answer")
            onClicked: root.answerShown ? root.hideAnswer() : root.showAnswer()
        }

        ArcadeSurface {
            objectName: "answerField"
            Layout.fillWidth: true
            visible: root.answerShown
            implicitHeight: field.implicitHeight + 2 * solution.fieldPadding
            fill: Theme.violet
            shadowOffset: Theme.shadowPanel

            ColumnLayout {
                id: field
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: solution.fieldPadding
                spacing: 12
                SectionLabel {
                    Layout.alignment: Qt.AlignHCenter
                    text: qsTr("Solution")
                    color: Theme.violetInk
                }
                GridLayout {
                    Layout.alignment: Qt.AlignHCenter
                    columns: solution.perRow
                    columnSpacing: solution.tileGap
                    rowSpacing: solution.tileGap + 2
                    Repeater {
                        model: root.answerShown ? solution.answerLetters : []
                        delegate: Tile {
                            Layout.preferredWidth: solution.tileWidth
                            Layout.preferredHeight: solution.tileHeight
                            mono: false
                            revealed: true
                            fontSize: Metrics.compactIndex < 0 ? 44 : Metrics.conundrumTile.font[Metrics.compactIndex]
                            leftPadding: 2
                            rightPadding: 2
                            label: modelData
                        }
                    }
                }
            }
        }
        Text {
            objectName: "alsoValid"
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            visible: root.answerShown && root.result && root.result.answers && root.result.answers.length > 1
            text: qsTr("Also valid: %1").arg(root.result && root.result.answers ? root.result.answers.slice(1).join(", ").toUpperCase() : "")
            color: Theme.ink; font.family: Theme.sans
            font.pixelSize: Theme.sizeBody; font.weight: Font.Bold
        }
    }

    component ResultsEmptyState: ColumnLayout {
        spacing: 16
        visible: !root.result || !root.result.found
        ArcadeSurface {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: 64; implicitHeight: 64
            fill: Theme.accentSoft
            Icon { anchors.centerIn: parent; name: "conundrum"; size: 34 }
        }
        Text {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: 260
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: (root.letters.length < (solver.dictionariesReady, solver.rackSize()))
                  ? qsTr("Enter all %1 letters, then press Solve.").arg(solver.rackSize())
                  : (root.result === null
                     ? qsTr("Press Solve to reveal the solution.")
                     : qsTr("No single word in the list uses these letters."))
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

    // Desktop/tablet-landscape - byte-for-byte the original side-by-side layout.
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

                RackTileCard {}
                OnScreenKeyboard {
                    Layout.fillWidth: true
                    onKeyPressed: ch => root.addLetter(ch)
                }
                ActionButtons { Layout.fillWidth: true }
                Item { Layout.fillHeight: true }
            }

            Card {
                Layout.fillWidth: true
                Layout.fillHeight: true
                ResultsScroller {
                    padding: 22
                    SolutionContent { Layout.fillWidth: true }
                }
                ResultsEmptyState { anchors.centerIn: parent }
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
                        RackTileCard {}
                        OnScreenKeyboard {
                            Layout.fillWidth: true
                            onKeyPressed: ch => root.addLetter(ch)
                        }
                    }
                }

                ActionButtons {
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
                ResultsScroller {
                    padding: Metrics.cardPadding.value[Metrics.compactIndex]
                    SolutionContent { Layout.fillWidth: true }
                }
                ResultsEmptyState { anchors.centerIn: parent }
            }
        }
    }

    // Phone-landscape - fixed-width tile/keyboard pane split; results stay
    // the same centered content, just resized.
    Component {
        id: phoneLandscapeLayout
        Item {
            RowLayout {
                anchors.fill: parent
                anchors.margins: Metrics.headerPadding.side[Metrics.compactIndex]
                spacing: 12
                visible: root.view === "input"

                // Wrapped in a Flickable, not just a fixed-width ColumnLayout -
                // ~390px of window height in landscape doesn't always fit the
                // tile card + action row, so it scrolls instead of clipping
                // under the bottom tab bar.
                // The Flickable is wrapped in a plain Item, which is what the
                // RowLayout sizes, and extends past it by the focus ring's
                // outset with its content inset by the same amount - so the
                // ring on the full-width buttons isn't clipped, and nothing
                // moves.
                Item {
                    Layout.preferredWidth: 320
                    Layout.fillWidth: false
                    Layout.fillHeight: true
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
                            spacing: 12
                            RackTileCard {}
                            ActionButtons { Layout.fillWidth: true }
                        }
                    }
                }
                OnScreenKeyboard {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.alignment: Qt.AlignVCenter
                    onKeyPressed: ch => root.addLetter(ch)
                }
            }

            Card {
                anchors.fill: parent
                anchors.margins: Metrics.headerPadding.side[Metrics.compactIndex]
                cornerRadius: Metrics.cardRadius.value[Metrics.compactIndex]
                visible: root.view === "results"
                ResultsScroller {
                    padding: Metrics.cardPadding.value[Metrics.compactIndex]
                    SolutionContent { Layout.fillWidth: true }
                }
                ResultsEmptyState { anchors.centerIn: parent }
            }
        }
    }
}
