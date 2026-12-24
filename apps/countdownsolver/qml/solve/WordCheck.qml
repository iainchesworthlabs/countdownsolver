// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// "Check a word": a field and a button. Says whether the word counts on `rack` and, if not, why
// in a plain sentence. Nothing changes a score.
ColumnLayout {
    id: root

    // The letters of the rack, lower-case.
    property string rack: ""

    // { valid, length, points, fault } for the word checked, or null.
    property var check: null
    property string checkedWord: ""

    readonly property bool counts: check !== null && check.valid
    // The sentence under the field; "" until a word is checked.
    readonly property string verdict: {
        if (check === null) {
            return ""
        }
        if (check.fault === "empty") {
            return qsTr("Type a word to check.")
        }
        const shown = checkedWord.toUpperCase()
        if (check.valid) {
            return qsTr("%1 is correct. It has %n letter(s).", "", check.length).arg(shown) + " "
                   + qsTr("It scores %n point(s).", "", check.points)
        }
        return qsTr("%1 is not correct. %2").arg(shown).arg(faultText(check.fault))
    }

    spacing: 10

    function faultText(fault) {
        switch (fault) {
        case "tooShort":
            return qsTr("Too short: a word must have 3 letters or more.")
        case "notOnRack":
            return qsTr("It uses a letter that is not on the rack, or it uses a letter too many times.")
        case "notInWordList":
            return qsTr("It is not in the word list.")
        case "unrecognised":
            return qsTr("It has a character this language does not use.")
        }
        return qsTr("It is not correct.")
    }

    function submit() {
        const word = field.text.trim().toLowerCase()
        checkedWord = word
        if (word === "") {
            check = { valid: false, length: 0, points: 0, fault: "empty" }
        } else if (typeof game === "undefined" || !game) {
            check = null
        } else {
            check = game.checkWord(root.rack.toLowerCase(), word)
        }
        if (check !== null) {
            Feedback.play(check.valid ? "exact" : "reject")
            live.say(verdict)
        }
    }

    onRackChanged: check = null

    SectionLabel {
        text: qsTr("Check a word")
        Accessible.ignored: true
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 10

        TextField {
            id: field
            objectName: "wordField"
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            implicitHeight: Metrics.touchSize(Metrics.pick(Metrics.actionButton.size, 44))
            font.family: Theme.sans
            font.pixelSize: Theme.sizeButton
            color: Theme.ink
            placeholderText: qsTr("Type a word")
            placeholderTextColor: Theme.faint
            maximumLength: 32
            selectByMouse: true
            leftPadding: 12
            rightPadding: 12
            horizontalAlignment: Text.AlignLeft
            inputMethodHints: Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase | Qt.ImhLatinOnly
            Accessible.role: Accessible.EditableText
            Accessible.name: qsTr("Word to check")
            // The page turns Enter into Solve and Escape into Clear; here they belong to the field.
            Keys.onReturnPressed: event => { root.submit(); event.accepted = true }
            Keys.onEnterPressed: event => { root.submit(); event.accepted = true }
            Keys.onEscapePressed: event => { field.text = ""; event.accepted = true }
            onTextChanged: root.check = null
            background: ArcadeSurface {
                fill: Theme.panel
                shadowOffset: Theme.shadowSmall
            }
            FocusRing { controlRadius: Theme.radiusControl }
        }

        FlatButton {
            objectName: "checkWordButton"
            implicitHeight: Metrics.touchSize(Metrics.pick(Metrics.actionButton.size, 44))
            fontSize: 20
            text: qsTr("Check")
            Accessible.name: qsTr("Check the word")
            onClicked: root.submit()
        }
    }

    ArcadeSurface {
        objectName: "wordVerdictBox"
        Layout.fillWidth: true
        visible: root.verdict !== ""
        implicitHeight: verdictText.implicitHeight + 24
        fill: root.counts ? Theme.lime : Theme.bg
        shadowOffset: Theme.shadowSmall
        LiveRegion { id: live }
        Text {
            id: verdictText
            objectName: "wordVerdict"
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            text: root.verdict
            horizontalAlignment: Text.AlignLeft
            wrapMode: Text.WordWrap
            color: root.counts ? Theme.brightInk : Theme.ink
            font.family: Theme.sans
            font.pixelSize: Theme.sizeBody
            font.weight: Font.Bold
            Accessible.role: Accessible.StaticText
            Accessible.name: text
        }
    }
}
