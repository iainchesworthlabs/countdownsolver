// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Layouts

// The Developer card in Settings (docs/profiling.md): the switch that starts Tracy's profiler, what
// the profiler is doing, and the switch that makes the next start of the app wait for Tracy. Five
// taps on the version show it. Its words are not translated: they are for whoever works on the app.
Card {
    id: root

    property real pad: 20
    // The DeveloperModel, or null.
    property var model: null
    // The on/off switch of the Settings page.
    property Component switchComponent: null
    readonly property bool available: root.model !== null && root.model.profilingAvailable
    readonly property string status: root.model ? root.model.profilingStatus : "off"

    implicitHeight: column.implicitHeight + 2 * root.pad

    Timer {
        interval: 1000
        repeat: true
        triggeredOnStart: true
        running: root.visible && root.available
        onTriggered: root.model.refresh()
    }

    component Note: Text {
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        color: Theme.muted
        font.family: Theme.sans
        font.pixelSize: Theme.sizeSmall
        horizontalAlignment: Text.AlignLeft
    }

    component SwitchRow: RowLayout {
        id: row
        property string label: ""
        property string hint: ""
        property bool checked: false
        property string switchName: ""
        signal toggled()

        Layout.fillWidth: true
        spacing: 16
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            Text {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: row.label
                color: Theme.ink
                font.family: Theme.sans
                font.pixelSize: Theme.sizeBody
                font.weight: Font.Bold
                horizontalAlignment: Text.AlignLeft
            }
            Note { text: row.hint }
        }
        Loader {
            id: loader
            sourceComponent: root.switchComponent
            onLoaded: {
                item.objectName = row.switchName
                item.Accessible.name = row.label
                item.Accessible.description = row.hint
                item.checked = Qt.binding(() => row.checked)
            }
            Connections {
                target: loader.item
                // The click has just broken the binding on `checked`.
                function onClicked() {
                    row.toggled()
                    loader.item.checked = Qt.binding(() => row.checked)
                }
            }
        }
    }

    ColumnLayout {
        id: column
        anchors.fill: parent
        anchors.margins: root.pad
        spacing: 16

        SectionLabel { text: "Developer" }
        Note {
            objectName: "noProfiler"
            visible: !root.available
            text: "This version has no profiler."
        }
        SwitchRow {
            visible: root.available
            label: "Profiling"
            hint: "Tracy on a computer on this network can read timings and data about this device. Nothing goes to the internet."
            switchName: "profilingSwitch"
            checked: root.model !== null && root.model.profilingOn
            onToggled: root.model.profilingOn = !root.model.profilingOn
        }
        Note {
            objectName: "profilingStatus"
            visible: root.available
            color: Theme.ink
            text: root.status === "connected" ? "Connected to Tracy."
                : root.status === "listening"
                  ? (root.model.addresses.length > 0 ? "On. In Tracy, connect to " + root.model.addresses.join(" or ") + "."
                                                     : "On, but this device is not on a network.")
                : root.status === "stopping" ? "Tracy stops when you close the app."
                : "Off."
        }
        SwitchRow {
            visible: root.available
            label: "Wait for Tracy"
            hint: root.available ? "The next time the app starts, it waits up to " + root.model.launchWaitSeconds
                                   + " seconds for Tracy to connect. Use this to record the start. One time only." : ""
            switchName: "launchWaitSwitch"
            checked: root.model !== null && root.model.waitNextLaunch
            onToggled: root.model.waitNextLaunch = !root.model.waitNextLaunch
        }
    }
}
