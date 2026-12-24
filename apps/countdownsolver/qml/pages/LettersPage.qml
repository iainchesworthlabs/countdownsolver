// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Letters game. Delegates solving to the C++ `solver`. See Solver.h.
// Solving only happens when the user presses Solve (or Enter) - typing
// letters never solves implicitly.
Item {
    id: root
    focus: StackLayout.isCurrentItem
    property var letters: []
    property var result: null   // { total, shown, maxLen, longest[], groups[{len,words[]}] }

    // The rack the result is for, lower-case: what was entered when Solve was pressed. The rating
    // and the word check use it.
    property string solvedRack: ""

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
        solvedRack = letters.join("").toLowerCase()
        result = solver.solveLetters(letters.join(""), AppState.minLen, AppState.maxResults)
    }
    function addLetter(ch) {
        if (letters.length < (solver.dictionariesReady, solver.rackSize())) {
            letters = letters.concat([ch])
            invalidateIfStale()
            Feedback.play("pick")
        } else {
            Feedback.play("reject")
        }
    }
    // What a solve the person asked for sounds like. Not part of recalc(),
    // which also runs when a setting changes.
    function cueResult() {
        Feedback.play(result && result.total > 0 ? "step" : "reject")
    }
    function backspace() { letters = letters.slice(0, -1); invalidateIfStale() }
    function clearAll()  { letters = []; result = null }
    function randomRack() {
        if (typeof solver !== "undefined" && solver && solver.randomRack)
            letters = solver.randomRack().split("")
        recalc()
        cueResult()
        root.view = "results"
    }
    Connections {
        target: AppState
        function onMinLenChanged()            { if (root.result !== null) root.recalc() }
        function onMaxResultsChanged()        { if (root.result !== null) root.recalc() }
        function onUseFullDictionaryChanged() { if (root.result !== null) root.recalc() }
    }
    // The rack's own length constraint (solver.rackSize()) can change on a
    // language switch (French draws 10, not 9) - a rack built for the old
    // language may no longer be a valid length, so clear rather than leave
    // stale state.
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
        implicitHeight: lc.implicitHeight + (Metrics.compactIndex < 0 ? 18 : Metrics.cardPadding.value[Metrics.compactIndex]) * 2
        ColumnLayout {
            id: lc
            anchors.fill: parent
            anchors.margins: Metrics.compactIndex < 0 ? 18 : Metrics.cardPadding.value[Metrics.compactIndex]
            // Nine tiles and their shadows share a phone's width, so the
            // sides are tighter there than the top and bottom.
            anchors.leftMargin: Metrics.compactIndex > 0 ? 12 : anchors.margins
            anchors.rightMargin: Metrics.compactIndex > 0 ? 12 : anchors.margins
            spacing: 12
            SectionLabel {
                text: qsTr("%1 letters").arg((solver.dictionariesReady, solver.rackSize()))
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
                text: "↻ " + qsTr("Random rack"); Accessible.name: qsTr("Random rack"); onClicked: root.randomRack()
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
            enabled: root.letters.length > 0
            onClicked: { root.recalc(); root.cueResult(); root.view = "results" }
        }
    }

    component LongestWordsLabel: Text {
        text: (root.result && root.result.longest && root.result.longest.length > 1
               ? qsTr("Longest words")
               : qsTr("Longest word"))
              + " · " + qsTr("%n letter(s)", "", root.result ? root.result.maxLen : 0)
        color: Theme.violetInk
        font.family: Theme.heading
        font.pixelSize: 22
        font.weight: Theme.headingWeight
        font.italic: Theme.leanHeadings
        font.capitalization: Font.AllUppercase
        horizontalAlignment: Text.AlignLeft
        wrapMode: Text.WordWrap
    }

    // Stacked: label above a wrapping row of chips, on the violet results
    // field (desktop/tablet-landscape/tablet-portrait/phone-portrait).
    component LongestWordsStacked: ArcadeSurface {
        Layout.fillWidth: true
        implicitHeight: stackedCol.implicitHeight + 2 * 14
        fill: Theme.violet
        ColumnLayout {
            id: stackedCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 14
            spacing: 12
            LongestWordsLabel { Layout.fillWidth: true }
            Flow {
                Layout.fillWidth: true; spacing: 8
                Repeater {
                    model: root.result ? root.result.longest : []
                    delegate: AccentChip {}
                }
            }
        }
    }

    // Packed into one row (phone-landscape only) - label and wrapping chips
    // side by side to save vertical space.
    component LongestWordsRow: ArcadeSurface {
        Layout.fillWidth: true
        implicitHeight: packedRow.implicitHeight + 2 * 10
        fill: Theme.violet
        RowLayout {
            id: packedRow
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 10
            spacing: 14
            LongestWordsLabel { Layout.maximumWidth: 220; font.pixelSize: 18 }
            Flow {
                Layout.fillWidth: true; spacing: 8
                Repeater {
                    model: root.result ? root.result.longest : []
                    delegate: AccentChip {}
                }
            }
        }
    }

    // The rack's difficulty, and a way to check a word against it.
    component LettersExtras: ColumnLayout {
        Layout.fillWidth: true
        spacing: 14
        RatingChip {
            objectName: "ratingChip"
            kind: "letters"
            subject: root.solvedRack
            active: root.result !== null
        }
        WordCheck {
            objectName: "wordCheck"
            Layout.fillWidth: true
            rack: root.solvedRack
        }
    }

    component AllWordsHeader: RowLayout {
        Layout.fillWidth: true
        spacing: 10
        SectionLabel {
            Layout.fillWidth: true
            text: qsTr("All the correct words")
            horizontalAlignment: Text.AlignLeft
            wrapMode: Text.WordWrap
        }
        Text {
            text: root.result ? (root.result.shown < root.result.total
                  ? qsTr("showing %1 of %2").arg(root.result.shown).arg(root.result.total)
                  : qsTr("%n found", "", root.result.total)) : ""
            color: Theme.muted; font.family: Theme.sans
            font.pixelSize: Theme.sizeSmall; font.weight: Font.Bold
        }
    }

    component WordGroups: ColumnLayout {
        Layout.fillWidth: true; spacing: 18
        Repeater {
            model: root.result ? root.result.groups : []
            delegate: ColumnLayout {
                id: group
                Layout.fillWidth: true; spacing: 10
                property var grp: modelData
                // The group's label: an ink block on a rule.
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    Rectangle {
                        Layout.preferredWidth: groupName.implicitWidth + 20
                        Layout.maximumWidth: group.width
                        implicitHeight: groupName.height + 8
                        color: Theme.ink
                        Text {
                            id: groupName
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            text: qsTr("%n letter(s) (%1)", "", group.grp.len).arg(group.grp.count)
                                  + (group.grp.count > group.grp.words.length
                                     ? " · " + qsTr("showing %1").arg(group.grp.words.length) : "")
                            color: Theme.panel
                            font.family: Theme.heading
                            font.pixelSize: Theme.sizeBody
                            font.weight: Theme.headingWeight
                            font.capitalization: Font.AllUppercase
                            horizontalAlignment: Text.AlignLeft
                            elide: Text.ElideRight
                        }
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignBottom
                        implicitHeight: Theme.outlineThin
                        color: Theme.ink
                    }
                }
                Flow {
                    Layout.fillWidth: true; spacing: 8
                    Repeater {
                        model: group.grp.words
                        delegate: Chip {
                            text: modelData
                            implicitHeight: 34
                        }
                    }
                }
            }
        }
    }

    // The scrolling results inside a results card. It reaches past `padding`
    // by the room a shadow needs, and insets its content by as much, so the
    // shadows are not clipped.
    component ResultsList: Flickable {
        id: scroller
        property int padding: 22
        property int rowSpacing: 16
        default property alias rows: listColumn.data
        anchors.fill: parent
        anchors.margins: padding - Theme.shadowPanel
        contentHeight: listColumn.implicitHeight + 2 * Theme.shadowPanel
        clip: true
        visible: root.result && root.result.total > 0
        boundsBehavior: Flickable.StopAtBounds
        ColumnLayout {
            id: listColumn
            x: Theme.shadowPanel
            y: Theme.shadowPanel
            width: scroller.width - 2 * Theme.shadowPanel
            spacing: scroller.rowSpacing
        }
    }

    component ResultsEmptyState: ColumnLayout {
        spacing: 16
        ArcadeSurface {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: 64; implicitHeight: 64
            fill: Theme.accentSoft
            Icon { anchors.centerIn: parent; name: "letters"; size: 34 }
        }
        Text {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: 240
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: (root.result && root.result.total === 0)
                  ? qsTr("No words %1+ letters long. Try a random rack.").arg(AppState.minLen)
                  : (root.letters.length > 0
                     ? qsTr("Press Solve to find words.")
                     : qsTr("Type or tap %1 letters, then press Solve.").arg(
                         (solver.dictionariesReady, solver.rackSize())))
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

                ResultsList {
                    padding: 22
                    rowSpacing: 18
                    LongestWordsStacked {}
                    LettersExtras {}
                    AllWordsHeader {}
                    WordGroups {}
                }
                ResultsEmptyState { anchors.centerIn: parent; visible: !root.result || root.result.total === 0 }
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

                ResultsList {
                    padding: Metrics.cardPadding.value[Metrics.compactIndex]
                    LongestWordsStacked {}
                    LettersExtras {}
                    AllWordsHeader {}
                    WordGroups {}
                }
                ResultsEmptyState { anchors.centerIn: parent; visible: !root.result || root.result.total === 0 }
            }
        }
    }

    // Phone-landscape - fixed-width tile/keyboard pane split, results card
    // with the "longest" block packed into one row.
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

                ResultsList {
                    padding: Metrics.cardPadding.value[Metrics.compactIndex]
                    rowSpacing: 14
                    LongestWordsRow {}
                    LettersExtras {}
                    AllWordsHeader {}
                    WordGroups {}
                }
                ResultsEmptyState { anchors.centerIn: parent; visible: !root.result || root.result.total === 0 }
            }
        }
    }
}
