// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Settings. Writes straight into the Theme (visual) and AppState (solver) singletons.
Item {
    id: root

    // The page lines up with the header above it: the same side margins, and
    // card padding that follows the other pages on a phone or a small tablet.
    readonly property real sideMargin: Metrics.pick(Metrics.headerPadding.side, 24)
    readonly property real cardPad: Metrics.pick(Metrics.cardPadding.value, 20)
    // A setting's control goes under its label where the card is narrow: on a
    // phone held upright, and in the half-width cards of a phone held sideways.
    readonly property bool stackedRows: Metrics.formFactor === FormFactor.phonePortrait
    readonly property bool stackedHalfRows: stackedRows || Metrics.formFactor === FormFactor.phoneLandscape

    // Where "View on GitHub" goes: the repository's home since it moved to the
    // iainchesworthlabs organisation.
    readonly property url repositoryUrl: "https://github.com/iainchesworthlabs/countdownsolver"

    // Popup/Dialog isn't a QQuickItem, so it never shows up in another
    // Item's `children` list - TestCase.findChild (a `.children` walk) can't
    // reach it. Expose it as a property alias instead, for
    // apps/countdownsolver/ui-tests/tst_SettingsPage.qml.
    property alias licensesDialog: licensesDialogInstance
    // Set by Main.qml in a debug build: shows the way into the component gallery.
    property bool galleryAvailable: false
    signal galleryRequested()

    Flickable {
        anchors.fill: parent
        anchors.leftMargin: root.sideMargin; anchors.rightMargin: root.sideMargin
        anchors.bottomMargin: Metrics.pick(Metrics.headerPadding.bottom, 24)
        contentHeight: col.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        // GridLayout degrades to the original single-column card stack at
        // columns:1 (every form factor except phone-landscape, where the
        // cards arrange into a 2-column grid instead - see Metrics.qml).
        GridLayout {
            id: col
            width: parent.width
            columns: Metrics.formFactor === FormFactor.phoneLandscape ? 2 : 1
            columnSpacing: 16; rowSpacing: 16

            // ---- Appearance ----
            Card {
                Layout.fillWidth: true
                implicitHeight: ap.implicitHeight + 2 * root.cardPad
                ColumnLayout {
                    id: ap
                    anchors.fill: parent; anchors.margins: root.cardPad
                    spacing: 16
                    SectionLabel { text: qsTr("Appearance") }
                    Item {
                        Layout.fillWidth: true
                        implicitHeight: themeRow.implicitHeight
                        // GridLayout degrades to the original label-left/
                        // control-right RowLayout at columns:2 (every form
                        // factor except phone-portrait, where it stacks the
                        // control below the label instead - see Metrics.qml).
                        GridLayout {
                            id: themeRow
                            anchors.fill: parent
                            columns: root.stackedHalfRows ? 1 : 2
                            rowSpacing: 8; columnSpacing: 16
                            ColumnLayout {
                                Layout.fillWidth: true; spacing: 2
                                Text { id: themeLabel; Layout.fillWidth: true; wrapMode: Text.WordWrap; text: qsTr("Theme"); color: Theme.ink; font.family: Theme.sans; font.pixelSize: 15; font.weight: Font.DemiBold }
                                Text { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: qsTr("Applies across the whole window."); color: Theme.muted; font.family: Theme.sans; font.pixelSize: 13 }
                            }
                            SegControl {
                                id: themeSeg
                                objectName: "themeSeg"
                                accessibleName: themeLabel.text
                                Layout.fillWidth: root.stackedHalfRows
                                options: [qsTr("Light"), qsTr("Dark"), qsTr("System")]
                                currentIndex: Theme.mode === "dark" ? 1 : (Theme.mode === "system" ? 2 : 0)
                                onActivated: Theme.mode = index === 0 ? "light" : (index === 1 ? "dark" : "system")
                            }
                        }
                    }
                }
            }

            // ---- Language ----
            Card {
                Layout.fillWidth: true
                implicitHeight: lang.implicitHeight + 2 * root.cardPad
                ColumnLayout {
                    id: lang
                    anchors.fill: parent; anchors.margins: root.cardPad
                    spacing: 16
                    SectionLabel { text: qsTr("Language") }
                    Item {
                        Layout.fillWidth: true
                        implicitHeight: langRow.implicitHeight
                        GridLayout {
                            id: langRow
                            anchors.fill: parent
                            columns: root.stackedHalfRows ? 1 : 2
                            rowSpacing: 8; columnSpacing: 16
                            ColumnLayout {
                                Layout.fillWidth: true; spacing: 2
                                Text { id: langLabel; Layout.fillWidth: true; wrapMode: Text.WordWrap; text: qsTr("Display language"); color: Theme.ink; font.family: Theme.sans; font.pixelSize: 15; font.weight: Font.DemiBold }
                                Text { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: qsTr("Changes menus, labels and messages across the app."); color: Theme.muted; font.family: Theme.sans; font.pixelSize: 13 }
                            }
                            ComboBox {
                                id: langCombo
                                // For apps/countdownsolver/ui-tests/tst_LanguageSwitching.qml,
                                // same pattern as themeSeg/dictSeg below.
                                objectName: "langCombo"
                                // Fixed min/max, not just preferredWidth: this
                                // Control's own implicit-size calculation
                                // (from its heavily-customized background/
                                // contentItem/indicator) can otherwise win an
                                // initial-layout race against RowLayout's
                                // fillWidth allocation and leave the control
                                // stuck off the row's trailing edge - the same
                                // class of bug fixed in NavItem's badge.
                                Layout.fillWidth: false
                                Layout.minimumWidth: 160
                                Layout.preferredWidth: 160
                                Layout.maximumWidth: 160
                                textRole: "name"
                                valueRole: "code"
                                // Named for the visible label beside it; the
                                // control itself only shows the current value.
                                Accessible.role: Accessible.ComboBox
                                Accessible.name: langLabel.text
                                // Guarded against a null languageManager -
                                // see Theme.qml's `sans` for why.
                                model: languageManager ? languageManager.availableLanguages() : []
                                onActivated: {
                                    if (languageManager) languageManager.setLanguage(currentValue)
                                }

                                // Set once the model above is guaranteed to be
                                // populated, rather than as a property binding:
                                // indexOfValue() depends on the model but isn't
                                // itself tracked as a binding dependency, so a
                                // `currentIndex: indexOfValue(...)` binding can
                                // evaluate to -1 if it runs before `model` is
                                // applied, leaving the box permanently blank.
                                Component.onCompleted: {
                                    currentIndex = languageManager ? indexOfValue(languageManager.currentLanguage) : -1
                                }
                                Connections {
                                    target: languageManager
                                    function onCurrentLanguageChanged() {
                                        if (languageManager)
                                            langCombo.currentIndex = langCombo.indexOfValue(languageManager.currentLanguage)
                                    }
                                }

                                font.family: Theme.sans
                                font.pixelSize: 14

                                background: Rectangle {
                                    implicitHeight: 40
                                    radius: Theme.radiusControl
                                    color: Theme.bg
                                    border.width: 1
                                    border.color: langCombo.activeFocus || langCombo.popup.visible ? Theme.accent : Theme.border
                                }
                                FocusRing { controlRadius: Theme.radiusControl }
                                contentItem: Text {
                                    // Anchors (not manual x/padding) so this
                                    // flips correctly under LayoutMirroring
                                    // for RTL languages - the indicator ends
                                    // up on the visual left, text anchored
                                    // from the right, matching every other
                                    // mirrored control in the app.
                                    anchors.left: parent.left
                                    anchors.leftMargin: 12
                                    anchors.right: langCombo.indicator.left
                                    anchors.rightMargin: 8
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: langCombo.displayText
                                    font: langCombo.font
                                    color: Theme.ink
                                    verticalAlignment: Text.AlignVCenter
                                    elide: Text.ElideRight
                                }
                                // Drawn as two rotated bars rather than a
                                // Unicode chevron glyph ("⌄") - the bundled
                                // fonts don't carry that glyph, and
                                // unlike desktop Qt, Android's font engine
                                // doesn't fall back to a system font for it,
                                // so it rendered as a tofu box on Android.
                                indicator: Item {
                                    width: 10; height: 6
                                    anchors.right: parent.right
                                    anchors.rightMargin: 12
                                    anchors.verticalCenter: parent.verticalCenter

                                    // Fixed x/y (not anchors) for the bars
                                    // themselves: LayoutMirroring flips
                                    // anchors.left/right under RTL but leaves
                                    // `rotation` untouched, which turned this
                                    // V into an X. The chevron is left-right
                                    // symmetric anyway, so only the indicator
                                    // Item's own anchors.right above - which
                                    // moves the whole indicator to the
                                    // correct visual side - needs to mirror.
                                    Rectangle {
                                        width: 7; height: 2; radius: 1
                                        color: Theme.muted
                                        x: 0; y: 0
                                        transformOrigin: Item.TopLeft
                                        rotation: 45
                                    }
                                    Rectangle {
                                        width: 7; height: 2; radius: 1
                                        color: Theme.muted
                                        x: 3; y: 0
                                        transformOrigin: Item.TopRight
                                        rotation: -45
                                    }
                                }
                                popup: Popup {
                                    y: langCombo.height + 4
                                    width: langCombo.width
                                    implicitHeight: contentItem.implicitHeight
                                    padding: 4

                                    contentItem: ListView {
                                        clip: true
                                        implicitHeight: contentHeight
                                        model: langCombo.popup.visible ? langCombo.delegateModel : null
                                        currentIndex: langCombo.highlightedIndex
                                        ScrollIndicator.vertical: ScrollIndicator {}
                                    }
                                    background: Rectangle {
                                        color: Theme.panel
                                        radius: Theme.radiusControl
                                        border.width: 1
                                        border.color: Theme.border
                                    }
                                }
                                delegate: ItemDelegate {
                                    width: langCombo.width
                                    highlighted: langCombo.highlightedIndex === index

                                    contentItem: Text {
                                        leftPadding: 12
                                        text: modelData.name
                                        color: Theme.ink
                                        font.family: Theme.sans
                                        font.pixelSize: 14
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                    background: Rectangle {
                                        color: highlighted ? Theme.accentSoft : "transparent"
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // ---- Solver ----
            Card {
                Layout.fillWidth: true
                Layout.columnSpan: Metrics.formFactor === FormFactor.phoneLandscape ? 2 : 1
                implicitHeight: so.implicitHeight + 2 * root.cardPad
                ColumnLayout {
                    id: so
                    anchors.fill: parent; anchors.margins: root.cardPad
                    spacing: 20
                    SectionLabel { text: qsTr("Solver") }

                    Item {
                        Layout.fillWidth: true
                        implicitHeight: minLenRow.implicitHeight
                        GridLayout {
                            id: minLenRow
                            anchors.fill: parent
                            columns: Metrics.formFactor === FormFactor.phonePortrait ? 1 : 2
                            rowSpacing: 8; columnSpacing: 16
                            ColumnLayout {
                                Layout.fillWidth: true; spacing: 2
                                Text { id: minLenLabel; Layout.fillWidth: true; wrapMode: Text.WordWrap; text: qsTr("Minimum word length"); color: Theme.ink; font.family: Theme.sans; font.pixelSize: 15; font.weight: Font.DemiBold }
                                Text { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: qsTr("Shortest words shown in the letters game."); color: Theme.muted; font.family: Theme.sans; font.pixelSize: 13 }
                            }
                            SegControl {
                                objectName: "minLenSeg"
                                accessibleName: minLenLabel.text
                                Layout.fillWidth: Metrics.formFactor === FormFactor.phonePortrait
                                options: [qsTr("3+"), qsTr("4+"), qsTr("5+")]
                                currentIndex: AppState.minLen - 3
                                onActivated: AppState.minLen = index + 3
                            }
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                        implicitHeight: flagRow.implicitHeight
                        GridLayout {
                            id: flagRow
                            anchors.fill: parent
                            columns: Metrics.formFactor === FormFactor.phonePortrait ? 1 : 2
                            rowSpacing: 8; columnSpacing: 16
                            ColumnLayout {
                                Layout.fillWidth: true; spacing: 2
                                Text { id: flagLabel; Layout.fillWidth: true; wrapMode: Text.WordWrap; text: qsTr("Flag when no exact answer"); color: Theme.ink; font.family: Theme.sans; font.pixelSize: 15; font.weight: Font.DemiBold }
                                Text { id: flagHint; Layout.fillWidth: true; wrapMode: Text.WordWrap; text: qsTr("Highlight the closest result in the numbers game."); color: Theme.muted; font.family: Theme.sans; font.pixelSize: 13 }
                            }
                            Switch {
                                id: flagSwitch
                                objectName: "flagSwitch"
                                Layout.fillWidth: false
                                // The switch draws no text of its own, so it
                                // takes the label and hint printed beside it.
                                Accessible.role: Accessible.CheckBox
                                Accessible.name: flagLabel.text
                                Accessible.description: flagHint.text
                                Accessible.checked: flagSwitch.checked
                                // Space is Switch's own; Enter/Return flip it
                                // too. Written through AppState (which
                                // `checked` is bound to) because toggle()
                                // alone doesn't emit toggled().
                                Keys.onReturnPressed: AppState.flagInexact = !AppState.flagInexact
                                Keys.onEnterPressed: AppState.flagInexact = !AppState.flagInexact
                                // Switch's built-in implicitWidth is computed from
                                // background/content/padding and knows nothing about
                                // a custom indicator, so it doesn't shrink to fit ours
                                // (40x22) - it stays at its own padded default and
                                // leaves the indicator pinned at x:0, short of the
                                // control's true right edge. Pinning the control's own
                                // box to the indicator size and zeroing padding makes
                                // the two coincide, so it lines up flush with the
                                // other controls above/below it.
                                implicitWidth: 40; implicitHeight: 22
                                padding: 0
                                checked: AppState.flagInexact
                                onToggled: AppState.flagInexact = checked
                                background: Item {}
                                indicator: Rectangle {
                                    anchors.fill: parent
                                    radius: 11
                                    color: flagSwitch.checked ? Theme.accent : Theme.bg
                                    border.width: flagSwitch.checked ? 0 : 1
                                    border.color: Theme.tileBorder
                                    Rectangle {
                                        width: 16; height: 16; radius: 8
                                        anchors.verticalCenter: parent.verticalCenter
                                        x: flagSwitch.checked ? parent.width - width - 3 : 3
                                        color: flagSwitch.checked ? Theme.accentInk : Theme.faint
                                        Behavior on x { NumberAnimation { duration: 120; easing.type: Easing.InOutQuad } }
                                    }
                                }
                                FocusRing { controlRadius: 11 }
                            }
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true; spacing: 12
                        Item {
                            Layout.fillWidth: true
                            implicitHeight: maxWordsRow.implicitHeight
                            GridLayout {
                                id: maxWordsRow
                                anchors.fill: parent
                                columns: Metrics.formFactor === FormFactor.phonePortrait ? 1 : 2
                                rowSpacing: 8; columnSpacing: 16
                                ColumnLayout {
                                    Layout.fillWidth: true; spacing: 2
                                    Text { id: maxWordsLabel; Layout.fillWidth: true; wrapMode: Text.WordWrap; text: qsTr("Max words shown"); color: Theme.ink; font.family: Theme.sans; font.pixelSize: 15; font.weight: Font.DemiBold }
                                    Text { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: qsTr("Cap the letters-game result list."); color: Theme.muted; font.family: Theme.sans; font.pixelSize: 13 }
                                }
                                Rectangle {
                                    radius: Theme.radiusControl
                                    color: Theme.accentSoft
                                    implicitWidth: maxWordsValue.implicitWidth + 20
                                    implicitHeight: 28
                                    Text {
                                        id: maxWordsValue
                                        anchors.centerIn: parent
                                        text: AppState.maxResults
                                        color: Theme.accent; font.family: Theme.mono
                                        font.pixelSize: 15; font.weight: Font.DemiBold
                                    }
                                }
                            }
                        }
                        Slider {
                            id: wordsSlider
                            objectName: "wordsSlider"
                            Layout.fillWidth: true
                            Accessible.role: Accessible.Slider
                            Accessible.name: maxWordsLabel.text
                            from: 20; to: 150; stepSize: 10
                            value: AppState.maxResults
                            onMoved: AppState.maxResults = value
                            background: Rectangle {
                                x: wordsSlider.leftPadding
                                y: wordsSlider.topPadding + wordsSlider.availableHeight / 2 - height / 2
                                width: wordsSlider.availableWidth; height: 4; radius: 2
                                color: Theme.border
                                Rectangle {
                                    width: wordsSlider.visualPosition * parent.width
                                    height: parent.height; radius: 2
                                    color: Theme.accent
                                }
                            }
                            handle: Rectangle {
                                x: wordsSlider.leftPadding + wordsSlider.visualPosition * (wordsSlider.availableWidth - width)
                                y: wordsSlider.topPadding + wordsSlider.availableHeight / 2 - height / 2
                                width: 14; height: 14; radius: 3
                                color: Theme.accent
                                // Around the handle, not the whole (full
                                // width) control; still driven by the
                                // slider's own keyboard focus.
                                FocusRing { control: wordsSlider; controlRadius: 3 }
                            }
                        }
                    }
                }
            }

            // ---- Dictionary ----
            Card {
                Layout.fillWidth: true
                implicitHeight: di.implicitHeight + 2 * root.cardPad
                ColumnLayout {
                    id: di
                    anchors.fill: parent; anchors.margins: root.cardPad
                    spacing: 16
                    SectionLabel { text: qsTr("Dictionary") }
                    GridLayout {
                        Layout.fillWidth: true
                        columns: root.stackedHalfRows ? 1 : 2
                        rowSpacing: 8; columnSpacing: 16
                        ColumnLayout {
                            Layout.fillWidth: true; spacing: 2
                            Text { id: wordListLabel; Layout.fillWidth: true; wrapMode: Text.WordWrap; text: qsTr("Word list"); color: Theme.ink; font.family: Theme.sans; font.pixelSize: 15; font.weight: Font.DemiBold }
                            Text {
                                Layout.fillWidth: true
                                wrapMode: Text.WordWrap
                                // solver.dictionariesReady is read here (and
                                // below) purely so this binding re-evaluates
                                // once the deferred dictionary load
                                // completes - fullDictionaryAvailable() alone
                                // is a plain invokable QML can't track.
                                // languageManager.currentLanguage is read for
                                // the same reason on a language switch:
                                // fullDictionaryStatus()'s text is translated
                                // in C++, and engine.retranslate() only
                                // re-evaluates qsTr() calls written directly
                                // in QML, not the return value of a plain
                                // invokable - without this read, the status
                                // text would keep showing whatever language
                                // was active when this binding last ran.
                                // Guarded against a null languageManager -
                                // see Theme.qml's `sans` for why.
                                text: (solver.dictionariesReady && solver.fullDictionaryAvailable())
                                      ? qsTr("Swap the built-in dictionary for your custom words.txt list.")
                                      : (languageManager && languageManager.currentLanguage, solver.fullDictionaryStatus())
                                color: Theme.muted; font.family: Theme.sans; font.pixelSize: 13
                            }
                        }
                        SegControl {
                            id: dictSeg
                            objectName: "dictSeg"
                            accessibleName: wordListLabel.text
                            Layout.fillWidth: root.stackedHalfRows
                            options: [qsTr("Default"), qsTr("Custom")]
                            enabled: solver.dictionariesReady && solver.fullDictionaryAvailable()
                            opacity: enabled ? 1 : 0.5
                            currentIndex: AppState.useFullDictionary ? 1 : 0
                            onActivated: {
                                const wantFull = index === 1
                                if (solver.setUseFullDictionary(wantFull)) {
                                    AppState.useFullDictionary = wantFull
                                } else {
                                    dictSeg.currentIndex = AppState.useFullDictionary ? 1 : 0
                                }
                            }
                        }
                    }
                }
            }

            // ---- About ----
            Card {
                Layout.fillWidth: true
                implicitHeight: ab.implicitHeight + 2 * root.cardPad
                ColumnLayout {
                    id: ab
                    anchors.fill: parent; anchors.margins: root.cardPad
                    spacing: 12
                    SectionLabel { text: qsTr("About") }
                    ColumnLayout {
                        id: aboutText
                        objectName: "aboutText"
                        Layout.fillWidth: true
                        spacing: 4
                        readonly property var versionLines: solver.versionDetails().split("\n")
                        Text {
                            Layout.fillWidth: true
                            text: aboutText.versionLines[0] || ""
                            color: Theme.ink; font.family: Theme.sans
                            font.pixelSize: 15; font.weight: Font.DemiBold
                            wrapMode: Text.WordWrap
                        }
                        Text {
                            Layout.fillWidth: true
                            visible: text.length > 0
                            text: aboutText.versionLines.slice(1).join("\n")
                            color: Theme.muted; font.family: Theme.mono
                            font.pixelSize: 12
                            // A build name such as "v0.3.0-beta.4-44-g1edcc6d" has no
                            // place to break, so it wraps wherever it must.
                            wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                        }
                    }
                    // Word count/version/dirty badge - the sidebar footer
                    // (Main.qml) that shows this on desktop/tablet-landscape
                    // has no home in a bottom-tab shell, so mobile form
                    // factors get it here instead.
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: 4
                        spacing: 6
                        visible: Metrics.formFactor !== FormFactor.desktop && Metrics.formFactor !== FormFactor.tabletLandscape
                        Text {
                            objectName: "wordCount"
                            text: solver.dictionariesReady
                                  ? qsTr("%1 words loaded").arg(Number(solver.dictionaryWordCount()).toLocaleString(Qt.locale(), "f", 0))
                                  : qsTr("Loading…")
                            color: Theme.faint; font.family: Theme.mono; font.pixelSize: 11
                        }
                        RowLayout {
                            spacing: 6
                            Text {
                                text: "v" + solver.shortVersion()
                                color: Theme.faint; font.family: Theme.mono; font.pixelSize: 11
                            }
                            Rectangle {
                                visible: solver.isDirty()
                                radius: 7
                                implicitHeight: 15; implicitWidth: dirtyLabel.implicitWidth + 12
                                color: Theme.warnBg
                                Text {
                                    id: dirtyLabel
                                    anchors.centerIn: parent
                                    text: qsTr("dirty")
                                    color: Theme.warnInk; font.family: Theme.mono
                                    font.pixelSize: 9; font.weight: Font.DemiBold
                                }
                            }
                        }
                    }
                    LinkButton {
                        id: repoLink
                        objectName: "repoLink"
                        Layout.topMargin: 4
                        text: qsTr("View on GitHub ↗")
                        onClicked: Qt.openUrlExternally(root.repositoryUrl)
                    }
                    LinkButton {
                        id: licensesLink
                        objectName: "licensesLink"
                        text: qsTr("Third-party licences")
                        onClicked: licensesDialog.open()
                    }
                    LinkButton {
                        visible: root.galleryAvailable
                        // A developer's tool, so not translated.
                        text: "Component gallery"
                        onClicked: root.galleryRequested()
                    }
                }
            }

            LicensesDialog { id: licensesDialogInstance }

            Item { Layout.preferredHeight: 4; Layout.columnSpan: Metrics.formFactor === FormFactor.phoneLandscape ? 2 : 1 }
        }
    }
}
