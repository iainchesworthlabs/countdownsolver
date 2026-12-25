// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Third-party licence attributions, opened from the About card in Settings.
// Add an entry to `entries` for each library or data set bundled in the shipped
// app; the non-English word lists add their own, from their words_<code>.json files. An entry may carry a `copyright` line, shown as written, and a `notice`,
// the licence text itself, which the reader can unfold and scroll.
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

    // Where the source of the Qt release in use is kept: .../qt/6.12/6.12.1/single/
    readonly property string qtSourceUrl: "https://download.qt.io/official_releases/qt/"
        + solver.qtVersion().split(".").slice(0, 2).join(".") + "/" + solver.qtVersion() + "/single/"

    readonly property var entries: [
        {
            name: "Countdown Solver",
            version: "",
            summary: qsTr("The code and material that we made for this app: the sounds, the icon, the word list builders and the translations. Its source code is at the link below."),
            copyright: "Copyright 2026 Iain Chesworth",
            licenseName: "GNU General Public License, version 3 or later",
            licenseUrl: "https://www.gnu.org/licenses/gpl-3.0.html",
            notice: solver.licenceText("GPL-3.0-or-later.txt"),
            sourceUrl: "https://github.com/iainchesworthlabs/countdownsolver"
        },
        {
            name: "Qt 6",
            version: solver.qtVersion(),
            summary: qsTr("Application framework and GUI toolkit (Core, Gui, Quick, QuickControls2, Concurrent)."),
            copyright: "Copyright (C) The Qt Company Ltd. and other contributors.",
            licenseName: "GNU Lesser General Public License v3.0",
            licenseUrl: "https://www.gnu.org/licenses/lgpl-3.0.html",
            notice: solver.licenceText("LGPL-3.0-only.txt"),
            sourceNote: qsTr("The source code of the Qt libraries in this app is at the link below. The third-party components that Qt includes have their own licences, which Qt lists on its website."),
            sourceUrl: root.qtSourceUrl
        },
        {
            name: "Barlow",
            version: "",
            copyright: "Copyright 2017 The Barlow Project Authors (https://github.com/jpt/barlow)",
            notice: solver.licenceText("Barlow-OFL.txt"),
            summary: qsTr("Bundled font used for the app's text in Latin script."),
            licenseName: "SIL Open Font License, Version 1.1",
            licenseUrl: "https://scripts.sil.org/OFL"
        },
        {
            name: "Barlow Condensed",
            version: "",
            copyright: "Copyright 2017 The Barlow Project Authors (https://github.com/jpt/barlow)",
            notice: solver.licenceText("BarlowCondensed-OFL.txt"),
            summary: qsTr("Bundled font used for headings, numbers and tiles."),
            licenseName: "SIL Open Font License, Version 1.1",
            licenseUrl: "https://scripts.sil.org/OFL"
        },
        {
            name: "Cairo",
            version: "",
            copyright: "Copyright 2009 The Cairo Project Authors (https://github.com/Gue3bara/Cairo)",
            notice: solver.licenceText("Cairo-OFL.txt"),
            summary: qsTr("The font for Arabic text, included in the app."),
            licenseName: "SIL Open Font License, Version 1.1",
            licenseUrl: "https://scripts.sil.org/OFL"
        },
        {
            name: "Noto Sans Hebrew",
            version: "",
            copyright: "Copyright 2022 The Noto Project Authors (https://github.com/notofonts/hebrew)",
            notice: solver.licenceText("NotoSansHebrew-OFL.txt"),
            summary: qsTr("The font for Hebrew and Yiddish text, included in the app."),
            licenseName: "SIL Open Font License, Version 1.1",
            licenseUrl: "https://scripts.sil.org/OFL"
        },
        {
            name: "SCOWL",
            version: "2020.12.07",
            summary: qsTr("The English word list, with words from the UK Advanced Cryptics Dictionary."),
            copyright: "Copyright 2000-2018 by Kevin Atkinson\nUK Advanced Cryptics Dictionary Copyright (c) J Ross Beresford 1993-2000. All Rights Reserved.",
            licenseName: "SCOWL and UKACD licences",
            licenseUrl: "http://wordlist.aspell.net/scowl-readme/",
            notice: solver.wordListNotice()
        }
    ].concat(profiler, fallbackFonts, solver.wordListLicences())

    // The profiler client, in the builds that have it (docs/profiling.md).
    readonly property var profiler: solver.hasLicenceText("Tracy.txt") ? [{
        name: "Tracy",
        version: "0.14.1",
        summary: "",
        copyright: "Copyright (c) 2017-2026, Bartosz Taudul",
        notice: solver.licenceText("Tracy.txt"),
        licenseName: "BSD 3-Clause License",
        licenseUrl: "https://github.com/wolfpld/tracy/blob/v0.14.1/LICENSE"
    }] : []

    // The web version's fonts for Japanese and Chinese (tools/build_cjk_fonts.py). The other versions
    // use the system's and have no licence file for them.
    readonly property var fallbackFonts: [["Noto Sans JP", "NotoSansJP-OFL.txt"], ["Noto Sans SC", "NotoSansSC-OFL.txt"]]
        .filter(font => solver.hasLicenceText(font[1]))
        .map(font => ({
            name: font[0],
            version: "",
            summary: "",
            copyright: "Copyright 2014-2021 Adobe (http://www.adobe.com/), with Reserved Font Name 'Source'",
            notice: solver.licenceText(font[1]),
            licenseName: "SIL Open Font License, Version 1.1",
            licenseUrl: "https://scripts.sil.org/OFL"
        }))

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
            Text { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: qsTr("Libraries, fonts and data bundled with Countdown Solver."); color: Theme.muted; font.family: Theme.sans; font.pixelSize: Theme.sizeSmall }
        }
        Rectangle { anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom; height: Theme.outline; color: Theme.line }
    }

    // Every entry is created at once, not as it scrolls into view as in a
    // ListView: Tab can only reach a link that exists.
    contentItem: Flickable {
        id: list
        clip: true
        contentWidth: width
        contentHeight: entryList.height
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar {}

        Column {
            id: entryList
            width: list.width

            Repeater {
                model: root.entries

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
                        visible: text.length > 0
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
                    Text {
                        Layout.fillWidth: true
                        visible: !!modelData.sourceNote
                        text: modelData.sourceNote || ""
                        color: Theme.muted; font.family: Theme.sans; font.pixelSize: 13
                        wrapMode: Text.WordWrap
                    }
                    LinkButton {
                        visible: !!modelData.sourceUrl
                        text: qsTr("Source code ↗")
                        onClicked: Qt.openUrlExternally(modelData.sourceUrl)
                    }
                    LinkButton {
                        visible: !!modelData.notice
                        text: entry.noticeShown ? qsTr("Hide licence text") : qsTr("Show licence text")
                        onClicked: entry.noticeShown = !entry.noticeShown
                    }
                    // The licence text scrolls in a box of its own, so that a
                    // keyboard can reach it with Tab and read it to the end.
                    Control {
                        id: noticeBox
                        Layout.fillWidth: true
                        // No taller than the list, so the focus ring is all in view.
                        Layout.preferredHeight: Math.min(noticeText.implicitHeight,
                                                         list.height - 4 * Theme.focusRingOutset)
                        visible: entry.noticeShown
                        padding: 0
                        focusPolicy: Qt.TabFocus

                        Accessible.role: Accessible.Pane
                        Accessible.name: qsTr("%1 licence text").arg(modelData.name)
                        Accessible.focusable: true

                        function scrollTo(y) {
                            const end = Math.max(0, noticeView.contentHeight - noticeView.height)
                            noticeView.contentY = Math.max(0, Math.min(end, y))
                        }

                        Keys.onUpPressed: scrollTo(noticeView.contentY - 40)
                        Keys.onDownPressed: scrollTo(noticeView.contentY + 40)
                        Keys.onPressed: function (event) {
                            if (event.key === Qt.Key_PageUp)
                                scrollTo(noticeView.contentY - noticeView.height)
                            else if (event.key === Qt.Key_PageDown)
                                scrollTo(noticeView.contentY + noticeView.height)
                            else if (event.key === Qt.Key_Home)
                                scrollTo(0)
                            else if (event.key === Qt.Key_End)
                                scrollTo(noticeView.contentHeight)
                            else
                                return
                            event.accepted = true
                        }

                        contentItem: Flickable {
                            id: noticeView
                            clip: true
                            contentWidth: width
                            contentHeight: noticeText.implicitHeight
                            boundsBehavior: Flickable.StopAtBounds
                            ScrollBar.vertical: ScrollBar {}

                            Text {
                                id: noticeText
                                width: noticeView.width
                                text: entry.noticeShown ? modelData.notice : ""
                                textFormat: Text.PlainText
                                // The text is English whatever the display language.
                                horizontalAlignment: Text.AlignLeft
                                LayoutMirroring.enabled: false
                                color: Theme.muted; font.family: Theme.sans; font.pixelSize: 12
                                wrapMode: Text.WordWrap
                            }
                        }

                        FocusRing { controlRadius: Theme.radiusControl }
                    }
                }

                Rectangle {
                    visible: index < root.entries.length - 1
                    anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
                    anchors.leftMargin: 20; anchors.rightMargin: 20
                    height: Theme.outlineThin
                    color: Theme.ghost
                }
            }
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
