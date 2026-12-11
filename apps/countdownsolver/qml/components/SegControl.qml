// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts

// Segmented control (used in Settings, and as the Input/Results toggle in
// ViewToggle). Set `options` to a list of labels; listen to activated(index).
// Bind currentIndex to your state.
//
// `stretch: true` splits the full width evenly across segments (ViewToggle
// on tablet-portrait/phone-portrait); the default (content-sized segments,
// centered) is what Settings' existing usages keep. `segHeight` is raised to
// 40 where a caller asks for less, so a segment stays easy to hit.
Rectangle {
    id: seg
    property var options: []
    property int currentIndex: 0
    property bool stretch: false
    property int segHeight: 40
    property int segRadius: Theme.radiusControl
    property int pixelSize: 13
    property int hPadding: 14
    property color barColor: Theme.panel
    property color barBorderColor: Theme.line
    property int barRadius: Theme.radiusControl
    // What the group is for, as a screen reader should announce it ("Theme").
    // Left empty where the control has no visible label of its own.
    property string accessibleName: ""
    signal activated(int index)

    // Room between the segments and the outside of the bar: the outline and a
    // hairline of the bar's own colour.
    readonly property int inset: Theme.outline + 1
    readonly property int chipHeight: Math.max(40, segHeight)

    Accessible.role: Accessible.Grouping
    Accessible.name: seg.accessibleName

    implicitHeight: Math.max(Theme.touchTarget, chipHeight + 2 * inset)
    implicitWidth: stretch ? 0 : row.width + 2 * inset
    radius: barRadius
    color: barColor
    border.width: Theme.outline
    border.color: barBorderColor

    Row {
        id: row
        visible: !seg.stretch
        anchors.centerIn: parent
        spacing: 4
        Repeater {
            // The array itself, not options.length - see SegChip.qml for
            // why: modelData/index as implicit Repeater context properties
            // work correctly, but a `required property` fed an array index
            // at delegate instantiation does not, under this project's AOT
            // QML compilation.
            model: seg.stretch ? [] : seg.options
            delegate: SegChip { owner: seg }
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: seg.inset
        spacing: 4
        visible: seg.stretch
        Repeater {
            model: seg.stretch ? seg.options : []
            delegate: SegChip { owner: seg }
        }
    }
}
