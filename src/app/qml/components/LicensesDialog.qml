// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Third-party licence attributions, opened from the About card in Settings.
// Add an entry to `entries` for each library or data set bundled in the shipped
// app. An entry may carry a `copyright` line, shown as written, and a `notice`,
// the licence text itself, which the reader can unfold.
//
// Everything a person reads here is translated (qsTr), except what is a
// proper name or legal text rather than prose: library and font names, copyright
// lines, licence texts, and the licences' own titles ("SIL Open Font License,
// Version 1.1" is the title of a legal text, and is cited in English whatever
// the UI language).
Dialog {
    id: root
    modal: true
    focus: true
    padding: 0
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    anchors.centerIn: parent
    width: Math.min(560, (parent ? parent.width : 560) - 80)
    height: Math.min(460, (parent ? parent.height : 460) - 80)

    readonly property var entries: [
        {
            name: "Qt 6",
            version: solver.qtVersion(),
            summary: qsTr("Application framework and GUI toolkit (Core, Gui, Quick, QuickControls2, Concurrent)."),
            licenseName: "GNU Lesser General Public License v3.0",
            licenseUrl: "https://www.gnu.org/licenses/lgpl-3.0.html"
        },
        {
            name: "Barlow",
            version: "",
            summary: qsTr("Bundled font used for the app's text in Latin script."),
            licenseName: "SIL Open Font License, Version 1.1",
            licenseUrl: "https://scripts.sil.org/OFL"
        },
        {
            name: "Barlow Condensed",
            version: "",
            summary: qsTr("Bundled font used for headings, numbers and tiles."),
            licenseName: "SIL Open Font License, Version 1.1",
            licenseUrl: "https://scripts.sil.org/OFL"
        },
        {
            name: "Cairo",
            version: "",
            summary: qsTr("Bundled font providing Arabic script coverage for the Arabic display language."),
            licenseName: "SIL Open Font License, Version 1.1",
            licenseUrl: "https://scripts.sil.org/OFL"
        },
        {
            name: "Noto Sans Hebrew",
            version: "",
            summary: qsTr("Bundled font providing Hebrew script coverage for the Hebrew and Yiddish display languages."),
            licenseName: "SIL Open Font License, Version 1.1",
            licenseUrl: "https://scripts.sil.org/OFL"
        },
        {
            name: "SCOWL",
            version: "2020.12.07",
            summary: qsTr("The English word list, including words from the UK Advanced Cryptics Dictionary."),
            copyright: "Copyright 2000-2018 by Kevin Atkinson\nUK Advanced Cryptics Dictionary Copyright (c) J Ross Beresford 1993-2000. All Rights Reserved.",
            licenseName: "SCOWL and UKACD licences",
            licenseUrl: "http://wordlist.aspell.net/scowl-readme/",
            notice: solver.wordListNotice()
        }
    ]

    Overlay.modal: Rectangle { color: Qt.alpha(Theme.shadow, 0.65) }

    background: ArcadeSurface {
        fill: Theme.panel
        shadowOffset: Theme.shadowHero
    }

    header: Item {
        implicitHeight: headerCol.implicitHeight + 32
        ColumnLayout {
            id: headerCol
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
            anchors.margins: 20
            spacing: 4
            Text { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: qsTr("Third-party licences"); color: Theme.ink; font.family: Theme.heading; font.pixelSize: Theme.sizeTitle; font.weight: Theme.headingWeight; font.italic: Theme.leanHeadings; font.capitalization: Font.AllUppercase }
            Text { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: qsTr("Libraries bundled with Countdown Solver."); color: Theme.muted; font.family: Theme.sans; font.pixelSize: Theme.sizeSmall }
        }
        Rectangle { anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom; height: Theme.outline; color: Theme.line }
    }

    contentItem: ListView {
        id: list
        clip: true
        model: root.entries
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar {}

        delegate: Item {
            id: entry
            property bool noticeShown: false
            width: list.width
            implicitHeight: entryCol.implicitHeight + 24

            ColumnLayout {
                id: entryCol
                x: 20; y: 12
                width: parent.width - 40
                spacing: 4

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Text { text: modelData.name; color: Theme.ink; font.family: Theme.sans; font.pixelSize: 15; font.weight: Font.DemiBold }
                    Text { text: modelData.version ? ("v" + modelData.version) : ""; color: Theme.faint; font.family: Theme.mono; font.pixelSize: 12 }
                }
                Text {
                    Layout.fillWidth: true
                    text: modelData.summary
                    color: Theme.muted; font.family: Theme.sans; font.pixelSize: 13
                    wrapMode: Text.WordWrap
                }
                Text {
                    Layout.fillWidth: true
                    visible: text.length > 0
                    text: modelData.copyright || ""
                    textFormat: Text.PlainText
                    color: Theme.muted; font.family: Theme.sans; font.pixelSize: 13
                    wrapMode: Text.WordWrap
                }
                LinkButton {
                    text: modelData.licenseName + " ↗"
                    onClicked: Qt.openUrlExternally(modelData.licenseUrl)
                }
                LinkButton {
                    visible: !!modelData.notice
                    text: entry.noticeShown ? qsTr("Hide licence text") : qsTr("Show licence text")
                    onClicked: entry.noticeShown = !entry.noticeShown
                }
                Text {
                    Layout.fillWidth: true
                    visible: entry.noticeShown
                    text: entry.noticeShown ? modelData.notice : ""
                    textFormat: Text.PlainText
                    // The text is English whatever the display language.
                    horizontalAlignment: Text.AlignLeft
                    LayoutMirroring.enabled: false
                    color: Theme.muted; font.family: Theme.sans; font.pixelSize: 12
                    wrapMode: Text.WordWrap
                }
            }

            Rectangle {
                visible: index < list.count - 1
                anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
                anchors.leftMargin: 20; anchors.rightMargin: 20
                height: Theme.outlineThin
                color: Theme.ghost
            }
        }
    }

    footer: Item {
        implicitHeight: 76
        Rectangle { anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top; height: Theme.outline; color: Theme.line }
        FlatButton {
            anchors.right: parent.right; anchors.rightMargin: 20
            anchors.verticalCenter: parent.verticalCenter
            text: qsTr("Close")
            onClicked: root.close()
        }
    }
}
