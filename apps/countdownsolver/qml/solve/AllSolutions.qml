// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Every distinct solution to a numbers round (or every closest one), shortest first. Nothing is
// worked out until the person asks ("Show all the solutions"). Each solution is a row that opens to
// its working, one step at a time ("Next step") or all at once ("Show all"). One is open at a
// time. The list is cleared whenever the tiles or the target change, or `active` goes false.
ColumnLayout {
    id: root

    property var tiles: []
    property int target: 0
    // False while there is no solved round; clears everything.
    property bool active: true
    property int limit: 300

    property bool requested: false
    property bool busy: false
    property bool failed: false
    // { ok, solutions, total, distance, exact }, once loaded.
    property var found: null
    property int requestId: -1
    // The row that is open (-1 for none) and how many of its steps are on show.
    property int openIndex: -1
    property int shown: 0

    readonly property var solutions: found && found.solutions ? found.solutions : []
    readonly property bool exact: found ? !!found.exact : true
    readonly property int total: found ? Number(found.total) : 0
    readonly property string inputKey: JSON.stringify(tiles) + "|" + target + "|" + active

    Layout.fillWidth: true
    spacing: 10
    visible: active && tiles.length > 0

    function reset() {
        requestId = -1
        requested = false
        busy = false
        failed = false
        found = null
        openIndex = -1
        shown = 0
    }

    onInputKeyChanged: reset()

    function load() {
        if (busy || typeof game === "undefined" || !game) {
            return
        }
        requested = true
        busy = true
        failed = false
        found = null
        openIndex = -1
        shown = 0
        requestId = game.solveAllNumbers(tiles, target, limit)
    }

    function toggle(index) {
        shown = 0
        openIndex = openIndex === index ? -1 : index
    }

    function stepCount(index) {
        return index >= 0 && index < solutions.length ? solutions[index].length : 0
    }

    function showNext() {
        const count = stepCount(openIndex)
        if (openIndex < 0 || shown >= count) {
            return
        }
        shown += 1
        Feedback.play("step", shown - 1)
        if (shown === count && exact) {
            Feedback.play("exact")
        }
    }

    function showAll() {
        const count = stepCount(openIndex)
        if (openIndex < 0 || shown >= count) {
            return
        }
        shown = count
        Feedback.reveal(count, exact)
    }

    Connections {
        target: game
        function onFinished(id, result) {
            if (id !== root.requestId) {
                return
            }
            root.busy = false
            if (result.ok) {
                root.found = result
                live.say(root.summaryText)
            } else {
                root.failed = true
            }
        }
    }

    readonly property string summaryText: !found ? ""
        : (found.distance === 0
           ? qsTr("%n different solution(s)", "", total)
           : qsTr("%n different solution(s) for the closest value", "", total))

    // ---- look ---------------------------------------------------------------------------------

    component StepRow: ArcadeSurface {
        id: stepRow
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
                color: stepRow.highlight ? Theme.brightInk : Theme.ink
                Text {
                    anchors.centerIn: parent
                    text: stepRow.number
                    color: stepRow.highlight ? Theme.cream : Theme.bg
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
                text: "‎" + stepRow.expression
                horizontalAlignment: Text.AlignLeft
                color: stepRow.highlight ? Theme.brightInk : Theme.ink
                font.family: Theme.display
                font.pixelSize: stepRow.highlight ? 32 : 26
                font.weight: Font.Bold
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: 12
                Accessible.ignored: true
            }
        }
    }

    // The row that opens a solution.
    component SolutionHeader: AbstractButton {
        id: head
        property int number: 1
        property int stepTotal: 0
        property bool expanded: false

        Layout.fillWidth: true
        implicitHeight: Math.max(Theme.touchTarget, 48)
        focusPolicy: Qt.TabFocus
        hoverEnabled: true
        Accessible.role: Accessible.Button
        Accessible.name: qsTr("Solution %1, %n step(s)", "", stepTotal).arg(number)
        Accessible.description: expanded ? qsTr("Open") : qsTr("Closed")
        Accessible.focusable: true
        Keys.onReturnPressed: head.clicked()
        Keys.onEnterPressed: head.clicked()

        contentItem: RowLayout {
            spacing: 12
            transform: Translate { x: surface.faceX; y: surface.faceY }
            Text {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                text: qsTr("Solution %1").arg(head.number)
                horizontalAlignment: Text.AlignLeft
                elide: Text.ElideRight
                color: head.expanded ? Theme.brightInk : Theme.ink
                font.family: Theme.heading
                font.pixelSize: Theme.sizeBody
                font.weight: Theme.headingWeight
                font.capitalization: Font.AllUppercase
                Accessible.ignored: true
            }
            Text {
                text: qsTr("%n step(s)", "", head.stepTotal)
                color: head.expanded ? Theme.brightInk : Theme.muted
                font.family: Theme.sans
                font.pixelSize: Theme.sizeSmall
                font.weight: Font.Bold
                Accessible.ignored: true
            }
        }
        leftPadding: 14
        rightPadding: 14
        background: ArcadeSurface {
            id: surface
            fill: head.expanded ? Theme.lime : Theme.panel
            outlineWidth: head.expanded ? Theme.outline : Theme.outlineThin
            shadowOffset: head.enabled ? Theme.shadowSmall : 0
            sunk: head.down
        }
        FocusRing { controlRadius: Theme.radiusControl }
    }

    // ---- content ------------------------------------------------------------------------------

    SectionLabel {
        objectName: "allSolutionsTitle"
        Layout.fillWidth: true
        text: root.found && root.found.distance !== 0 ? qsTr("All the closest solutions")
                                                       : qsTr("All the solutions")
        horizontalAlignment: Text.AlignLeft
        wrapMode: Text.WordWrap
        Accessible.role: Accessible.Heading
        Accessible.name: text
    }

    FlatButton {
        objectName: "showAllSolutionsButton"
        Layout.fillWidth: true
        implicitHeight: Metrics.touchSize(Metrics.pick(Metrics.actionButton.size, 44))
        fontSize: 20
        visible: !root.requested || root.failed
        text: root.failed ? qsTr("Try again") : qsTr("Show all the solutions")
        onClicked: root.load()
    }

    BusyIndicator {
        objectName: "allSolutionsBusy"
        Layout.alignment: Qt.AlignHCenter
        visible: root.busy
        running: visible
        Accessible.name: qsTr("The solver finds all the solutions")
    }

    Text {
        objectName: "allSolutionsFailed"
        Layout.fillWidth: true
        visible: root.failed
        text: qsTr("The solver cannot find the solutions.")
        horizontalAlignment: Text.AlignLeft
        color: Theme.ink
        font.family: Theme.sans
        font.pixelSize: Theme.sizeBody
        wrapMode: Text.WordWrap
    }

    Text {
        objectName: "solutionCount"
        Layout.fillWidth: true
        visible: root.found !== null
        text: "‎" + root.summaryText
        horizontalAlignment: Text.AlignLeft
        color: Theme.ink
        font.family: Theme.sans
        font.pixelSize: Theme.sizeBody
        font.weight: Font.Bold
        wrapMode: Text.WordWrap
        LiveRegion { id: live }
    }

    Text {
        objectName: "solutionsShown"
        Layout.fillWidth: true
        visible: root.found !== null
        text: root.found === null ? ""
              : root.solutions.length < root.total
                ? qsTr("showing %1 of %2").arg(root.solutions.length).arg(root.total)
                : qsTr("showing all %n solution(s)", "", root.solutions.length)
        horizontalAlignment: Text.AlignLeft
        color: Theme.muted
        font.family: Theme.sans
        font.pixelSize: Theme.sizeSmall
        font.weight: Font.Bold
        wrapMode: Text.WordWrap
    }

    Text {
        objectName: "solutionsDistance"
        Layout.fillWidth: true
        visible: root.found !== null && root.found.distance !== 0
        text: root.found ? qsTr("%1 away").arg(root.found.distance) : ""
        horizontalAlignment: Text.AlignLeft
        color: Theme.muted
        font.family: Theme.sans
        font.pixelSize: Theme.sizeSmall
        font.weight: Font.Bold
    }

    ColumnLayout {
        objectName: "solutionList"
        Layout.fillWidth: true
        spacing: 8
        visible: root.found !== null

        Repeater {
            model: root.solutions
            delegate: ColumnLayout {
                id: entry
                // The working of this solution: ["75 × 9 = 675", ..].
                readonly property var steps: modelData
                readonly property int number: index + 1
                readonly property bool expanded: root.openIndex === index

                Layout.fillWidth: true
                spacing: 8

                SolutionHeader {
                    objectName: "solutionHeader" + index
                    number: entry.number
                    stepTotal: entry.steps.length
                    expanded: entry.expanded
                    onClicked: root.toggle(index)
                }

                Loader {
                    Layout.fillWidth: true
                    active: entry.expanded
                    visible: active
                    sourceComponent: ColumnLayout {
                        spacing: 8
                        Repeater {
                            model: root.shown
                            delegate: StepRow {
                                objectName: "solutionStep" + index
                                number: index + 1
                                highlight: index === entry.steps.length - 1
                                expression: entry.steps[index]
                            }
                        }
                        Text {
                            Layout.fillWidth: true
                            visible: entry.steps.length === 0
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
                            visible: root.shown < entry.steps.length
                            FlatButton {
                                objectName: "solutionNextButton"
                                Layout.fillWidth: true
                                implicitHeight: Metrics.touchSize(Metrics.pick(Metrics.actionButton.size, 44))
                                fontSize: 20
                                text: root.shown === 0 ? qsTr("Show the first step") : qsTr("Next step")
                                onClicked: root.showNext()
                            }
                            FlatButton {
                                objectName: "solutionShowAllButton"
                                Layout.fillWidth: true
                                implicitHeight: Metrics.touchSize(Metrics.pick(Metrics.actionButton.size, 44))
                                fontSize: 20
                                text: qsTr("Show all")
                                onClicked: root.showAll()
                            }
                        }
                    }
                }
            }
        }
    }
}
