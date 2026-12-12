// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts

// Solve: the three solver screens (Numbers, Letters, Conundrum) behind a switch. `current` is the
// screen showing, which the shell reads for its Input/Results toggle.
Item {
    id: root

    // So that the screen inside gets the keyboard when Solve comes up (typed digits and letters).
    StackLayout.onIsCurrentItemChanged: if (StackLayout.isCurrentItem) current.forceActiveFocus()

    // 0 Numbers, 1 Letters, 2 Conundrum.
    property int kind: 0
    readonly property var current: [numbersPage, lettersPage, conundrumPage][kind]

    function show(index) {
        kind = index
        current.view = "input"
        if (visible) current.forceActiveFocus()
    }

    // Fills the screen for a round from Play or Daily: { type, tiles, target, text }.
    function load(request) {
        if (request.type === "numbers") {
            numbersPage.clearAll()
            numbersPage.numbers = request.tiles.slice()
            numbersPage.target = String(request.target)
        } else if (request.type === "letters" && request.text !== "") {
            lettersPage.clearAll()
            lettersPage.letters = request.text.toUpperCase().split("")
        } else if (request.type === "conundrum" && request.text !== "") {
            conundrumPage.clearAll()
            conundrumPage.letters = request.text.toUpperCase().split("")
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Metrics.pick(Metrics.cardSpacing.inner, 12)

        SegControl {
            objectName: "solveKind"
            Layout.fillWidth: Metrics.compactIndex >= 0
            Layout.alignment: Qt.AlignLeft
            Layout.leftMargin: Metrics.pick(Metrics.headerPadding.side, 24)
            Layout.rightMargin: Metrics.pick(Metrics.headerPadding.side, 24)
            stretch: Metrics.compactIndex >= 0
            accessibleName: qsTr("Kind of round")
            options: [qsTr("Numbers"), qsTr("Letters"), qsTr("Conundrum")]
            currentIndex: root.kind
            onActivated: index => root.show(index)
        }

        StackLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            currentIndex: root.kind
            NumbersPage   { id: numbersPage }
            LettersPage   { id: lettersPage }
            ConundrumPage { id: conundrumPage }
        }
    }
}
