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
    readonly property url privacyUrl: "https://iainchesworthlabs.com/countdownsolver/privacy/"
    readonly property url supportUrl: "https://iainchesworthlabs.com/countdownsolver/support/"

    // Popup/Dialog isn't a QQuickItem, so it never shows up in another
    // Item's `children` list - TestCase.findChild (a `.children` walk) can't
    // reach it. Expose it as a property alias instead, for
    // apps/countdownsolver/ui-tests/tst_SettingsPage.qml.
    property alias licensesDialog: licensesDialogInstance
    // The confirmation for resetting the statistics and history, for the tests.
    property alias resetSheet: resetSheet
    property alias confirmResetButton: confirmReset
    // Set by Main.qml in a debug build: shows the way into the component gallery.
    property bool galleryAvailable: false
    signal galleryRequested()
    // Five taps on the version show the Developer card, until the page is made again. It stays
    // while the profiler is on.
    property int versionTaps: 0
    readonly property var developerModel: typeof developer !== "undefined" ? developer : null
    readonly property bool developerShown: versionTaps >= 5
        || (developerModel !== null && developerModel.profilingOn)

    // Room inside the scrolling area, which clips, for the cards' hard shadows
    // (on either side: they flip in right-to-left).
    readonly property int shadowRoom: Theme.shadowPanel

    // The on/off switch: a square outlined track with a block thumb. On is a
    // lime track *and* a check mark, so it does not rest on colour alone. The
    // control is Theme.touchTarget tall around the shorter track.
    component ArcadeSwitch: Switch {
        id: control

        // Pinned to the indicator's size: Switch's own implicit size knows
        // nothing about a custom indicator, and would leave it short of the
        // control's true edge.
        implicitWidth: 58
        implicitHeight: Theme.touchTarget
        padding: 0
        opacity: control.enabled ? 1 : 0.45
        // The switch draws no text of its own, so each use names it for the
        // label and hint printed beside it.
        Accessible.role: Accessible.CheckBox
        Accessible.checked: control.checked
        background: Item {}
        indicator: Item {
            anchors.fill: parent
            Rectangle {
                width: parent.width
                height: 32
                anchors.verticalCenter: parent.verticalCenter
                radius: Theme.radiusControl
                color: control.checked ? Theme.lime : Theme.bg
                border.width: Theme.outline
                border.color: Theme.line

                // x, not anchors, here and on the thumb: Theme.mirrored picks
                // the side, and LayoutMirroring must not flip it back.
                Icon {
                    visible: control.checked
                    name: "check"
                    size: 18
                    color: Theme.brightInk
                    x: Theme.mirrored ? parent.width - width - 8 : 8
                    anchors.verticalCenter: parent.verticalCenter
                }
                Rectangle {
                    width: 22; height: 22
                    radius: Theme.radiusControl
                    anchors.verticalCenter: parent.verticalCenter
                    x: control.checked !== Theme.mirrored ? parent.width - width - 5 : 5
                    color: control.checked ? Theme.brightInk : Theme.ink
                    Behavior on x { NumberAnimation { duration: Motion.ms(120); easing.type: Easing.InOutQuad } }
                }
            }
        }
        FocusRing { controlRadius: Theme.radiusControl }
    }

    Flickable {
        id: scroller
        anchors.fill: parent
        // The cards, not the scrolling area, line up with the header.
        anchors.leftMargin: root.sideMargin - root.shadowRoom
        anchors.rightMargin: root.sideMargin - root.shadowRoom
        anchors.bottomMargin: Metrics.pick(Metrics.headerPadding.bottom, 24)
        contentHeight: col.implicitHeight + root.shadowRoom
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        // GridLayout degrades to the original single-column card stack at
        // columns:1 (every form factor except phone-landscape, where the
        // cards arrange into a 2-column grid instead - see Metrics.qml).
        GridLayout {
            id: col
            x: root.shadowRoom
            width: scroller.width - 2 * root.shadowRoom
            columns: Metrics.formFactor === FormFactor.phoneLandscape ? 2 : 1
            columnSpacing: 18; rowSpacing: 18

            // ---- Appearance ----
            Card {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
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
                                Text { id: themeLabel; Layout.fillWidth: true; wrapMode: Text.WordWrap; text: qsTr("Theme"); color: Theme.ink; font.family: Theme.sans; font.pixelSize: Theme.sizeBody; font.weight: Font.Bold }
                                Text { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: qsTr("Applies to the full window."); color: Theme.muted; font.family: Theme.sans; font.pixelSize: Theme.sizeSmall }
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

                    Item {
                        Layout.fillWidth: true
                        implicitHeight: motionRow.implicitHeight
                        GridLayout {
                            id: motionRow
                            anchors.fill: parent
                            columns: root.stackedRows ? 1 : 2
                            rowSpacing: 8; columnSpacing: 16
                            ColumnLayout {
                                Layout.fillWidth: true; spacing: 2
                                Text { id: motionLabel; Layout.fillWidth: true; wrapMode: Text.WordWrap; text: qsTr("Reduce motion"); color: Theme.ink; font.family: Theme.sans; font.pixelSize: Theme.sizeBody; font.weight: Font.Bold }
                                Text { id: motionHint; Layout.fillWidth: true; wrapMode: Text.WordWrap; text: qsTr("Turn off animations and effects."); color: Theme.muted; font.family: Theme.sans; font.pixelSize: Theme.sizeSmall }
                            }
                            ArcadeSwitch {
                                objectName: "reduceMotionSwitch"
                                Layout.fillWidth: false
                                Accessible.name: motionLabel.text
                                Accessible.description: motionHint.text
                                // The operating system's setting wins: the
                                // switch then shows on and cannot be turned off.
                                enabled: !Motion.systemPrefersReduced
                                checked: Motion.reduceSetting || Motion.systemPrefersReduced
                                onToggled: Motion.reduceSetting = checked
                                // As for flagSwitch below.
                                Keys.onReturnPressed: Motion.reduceSetting = !Motion.reduceSetting
                                Keys.onEnterPressed: Motion.reduceSetting = !Motion.reduceSetting
                            }
                        }
                    }
                }
            }

            // ---- Language ----
            Card {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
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
                                Text { id: langLabel; Layout.fillWidth: true; wrapMode: Text.WordWrap; text: qsTr("Display language"); color: Theme.ink; font.family: Theme.sans; font.pixelSize: Theme.sizeBody; font.weight: Font.Bold }
                                Text { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: qsTr("Changes the menus, labels and messages of the app."); color: Theme.muted; font.family: Theme.sans; font.pixelSize: Theme.sizeSmall }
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
                                font.pixelSize: Theme.sizeSmall
                                font.weight: Font.Bold

                                background: ArcadeSurface {
                                    implicitHeight: Theme.touchTarget
                                    fill: Theme.panel
                                    outlineColor: langCombo.activeFocus || langCombo.popup.visible ? Theme.accent : Theme.line
                                    shadowOffset: Theme.shadowSmall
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
                                    width: 14; height: 9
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
                                        width: 11; height: 3
                                        color: Theme.ink
                                        x: 0; y: 0
                                        transformOrigin: Item.TopLeft
                                        rotation: 45
                                    }
                                    Rectangle {
                                        width: 11; height: 3
                                        color: Theme.ink
                                        x: 3; y: 0
                                        transformOrigin: Item.TopRight
                                        rotation: -45
                                    }
                                }
                                popup: Popup {
                                    y: langCombo.height + 6
                                    width: langCombo.width
                                    implicitHeight: contentItem.implicitHeight + 2 * padding
                                    padding: Theme.outline

                                    contentItem: ListView {
                                        clip: true
                                        implicitHeight: contentHeight
                                        model: langCombo.popup.visible ? langCombo.delegateModel : null
                                        currentIndex: langCombo.highlightedIndex
                                        ScrollIndicator.vertical: ScrollIndicator {}
                                    }
                                    background: ArcadeSurface {
                                        fill: Theme.panel
                                    }
                                }
                                delegate: ItemDelegate {
                                    width: langCombo.width - 2 * Theme.outline
                                    height: 40
                                    highlighted: langCombo.highlightedIndex === index

                                    contentItem: Text {
                                        leftPadding: 9
                                        text: modelData.name
                                        color: highlighted ? Theme.accentInk : Theme.ink
                                        font.family: Theme.sans
                                        font.pixelSize: Theme.sizeSmall
                                        font.weight: Font.Bold
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                    background: Rectangle {
                                        color: highlighted ? Theme.accent : "transparent"
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // ---- Sound and haptics ----
            Card {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                Layout.columnSpan: Metrics.formFactor === FormFactor.phoneLandscape ? 2 : 1
                implicitHeight: fb.implicitHeight + 2 * root.cardPad
                ColumnLayout {
                    id: fb
                    anchors.fill: parent; anchors.margins: root.cardPad
                    spacing: 16
                    SectionLabel {
                        // Without haptics the card is only about sound.
                        text: Feedback.hapticsAvailable ? qsTr("Sound and haptics") : qsTr("Sound")
                    }
                    Item {
                        Layout.fillWidth: true
                        implicitHeight: soundRow.implicitHeight
                        GridLayout {
                            id: soundRow
                            anchors.fill: parent
                            columns: root.stackedRows ? 1 : 2
                            rowSpacing: 8; columnSpacing: 16
                            ColumnLayout {
                                Layout.fillWidth: true; spacing: 2
                                Text { id: soundLabel; Layout.fillWidth: true; wrapMode: Text.WordWrap; text: qsTr("Sound effects"); color: Theme.ink; font.family: Theme.sans; font.pixelSize: Theme.sizeBody; font.weight: Font.Bold }
                                Text { id: soundHint; Layout.fillWidth: true; wrapMode: Text.WordWrap; text: qsTr("Short sounds for tiles, results and the timer."); color: Theme.muted; font.family: Theme.sans; font.pixelSize: Theme.sizeSmall }
                            }
                            ArcadeSwitch {
                                objectName: "soundSwitch"
                                Layout.fillWidth: false
                                Accessible.name: soundLabel.text
                                Accessible.description: soundHint.text
                                checked: Feedback.sound
                                onToggled: {
                                    Feedback.sound = checked
                                    // Shows what was just turned on.
                                    if (checked) Feedback.play("pick")
                                }
                                // As for flagSwitch below.
                                Keys.onReturnPressed: Feedback.sound = !Feedback.sound
                                Keys.onEnterPressed: Feedback.sound = !Feedback.sound
                            }
                        }
                    }

                    // Not there at all, rather than hidden, where nothing
                    // can vibrate.
                    Loader {
                        Layout.fillWidth: true
                        active: Feedback.hapticsAvailable
                        visible: active
                        sourceComponent:
                            Item {
                                Layout.fillWidth: true
                                implicitHeight: hapticsRow.implicitHeight
                                GridLayout {
                                    id: hapticsRow
                                    anchors.fill: parent
                                    columns: root.stackedRows ? 1 : 2
                                    rowSpacing: 8; columnSpacing: 16
                                    ColumnLayout {
                                        Layout.fillWidth: true; spacing: 2
                                        Text { id: hapticsLabel; Layout.fillWidth: true; wrapMode: Text.WordWrap; text: qsTr("Haptics"); color: Theme.ink; font.family: Theme.sans; font.pixelSize: Theme.sizeBody; font.weight: Font.Bold }
                                        Text { id: hapticsHint; Layout.fillWidth: true; wrapMode: Text.WordWrap; text: qsTr("Vibration for tiles, results and the timer."); color: Theme.muted; font.family: Theme.sans; font.pixelSize: Theme.sizeSmall }
                                    }
                                    ArcadeSwitch {
                                        objectName: "hapticsSwitch"
                                        Layout.fillWidth: false
                                        Accessible.name: hapticsLabel.text
                                        Accessible.description: hapticsHint.text
                                        checked: Feedback.haptics
                                        onToggled: {
                                            Feedback.haptics = checked
                                            // Shows what was just turned on.
                                            if (checked) Feedback.play("pick")
                                        }
                                        // As for flagSwitch below.
                                        Keys.onReturnPressed: Feedback.haptics = !Feedback.haptics
                                        Keys.onEnterPressed: Feedback.haptics = !Feedback.haptics
                                    }
                                }
                            }
                    }
                }
            }

            // ---- Game ----
            Card {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                implicitHeight: gm.implicitHeight + 2 * root.cardPad
                ColumnLayout {
                    id: gm
                    anchors.fill: parent; anchors.margins: root.cardPad
                    spacing: 16
                    SectionLabel { text: qsTr("Game") }
                    Item {
                        Layout.fillWidth: true
                        implicitHeight: clockRow.implicitHeight
                        GridLayout {
                            id: clockRow
                            anchors.fill: parent
                            columns: root.stackedHalfRows ? 1 : 2
                            rowSpacing: 8; columnSpacing: 16
                            ColumnLayout {
                                Layout.fillWidth: true; spacing: 2
                                Text { id: clockLabel; Layout.fillWidth: true; wrapMode: Text.WordWrap; text: qsTr("Round length"); color: Theme.ink; font.family: Theme.sans; font.pixelSize: Theme.sizeBody; font.weight: Font.Bold }
                                Text { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: qsTr("For Play, Daily and Host. This changes only the clock."); color: Theme.muted; font.family: Theme.sans; font.pixelSize: Theme.sizeSmall }
                            }
                            SegControl {
                                id: clockSeg
                                objectName: "clockSeg"
                                accessibleName: clockLabel.text
                                Layout.fillWidth: root.stackedHalfRows
                                options: [qsTr("30 seconds"), qsTr("60 seconds"), qsTr("No clock")]
                                currentIndex: preferences ? (preferences.clockSeconds === 60 ? 1 : preferences.clockSeconds === 0 ? 2 : 0) : 0
                                onActivated: index => { if (preferences) preferences.clockSeconds = [30, 60, 0][index] }
                            }
                        }
                    }

                    // Statistics and the Daily history are kept on this device; this clears them (and
                    // nothing else: not the settings, words.txt or a Host game in progress).
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Text { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: qsTr("Statistics and history"); color: Theme.ink; font.family: Theme.sans; font.pixelSize: Theme.sizeBody; font.weight: Font.Bold }
                        Text { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: qsTr("The app keeps your rounds, points, streaks and Daily results only on this device."); color: Theme.muted; font.family: Theme.sans; font.pixelSize: Theme.sizeSmall }
                        ArcadeButton {
                            id: resetButton
                            objectName: "resetButton"
                            Layout.fillWidth: root.stackedHalfRows
                            text: qsTr("Reset statistics and history")
                            onClicked: resetSheet.open()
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
                                Text { id: minLenLabel; Layout.fillWidth: true; wrapMode: Text.WordWrap; text: qsTr("Minimum word length"); color: Theme.ink; font.family: Theme.sans; font.pixelSize: Theme.sizeBody; font.weight: Font.Bold }
                                Text { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: qsTr("Shortest words shown in the letters game."); color: Theme.muted; font.family: Theme.sans; font.pixelSize: Theme.sizeSmall }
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
                                Text { id: flagLabel; Layout.fillWidth: true; wrapMode: Text.WordWrap; text: qsTr("Show when there is no exact answer"); color: Theme.ink; font.family: Theme.sans; font.pixelSize: Theme.sizeBody; font.weight: Font.Bold }
                                Text { id: flagHint; Layout.fillWidth: true; wrapMode: Text.WordWrap; text: qsTr("Highlight the closest result in the numbers game."); color: Theme.muted; font.family: Theme.sans; font.pixelSize: Theme.sizeSmall }
                            }
                            ArcadeSwitch {
                                id: flagSwitch
                                objectName: "flagSwitch"
                                Layout.fillWidth: false
                                Accessible.name: flagLabel.text
                                Accessible.description: flagHint.text
                                // Space is Switch's own; Enter/Return flip it
                                // too. Written through AppState (which
                                // `checked` is bound to) because toggle()
                                // alone doesn't emit toggled().
                                Keys.onReturnPressed: AppState.flagInexact = !AppState.flagInexact
                                Keys.onEnterPressed: AppState.flagInexact = !AppState.flagInexact
                                checked: AppState.flagInexact
                                onToggled: AppState.flagInexact = checked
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
                                    Text { id: maxWordsLabel; Layout.fillWidth: true; wrapMode: Text.WordWrap; text: qsTr("Max words shown"); color: Theme.ink; font.family: Theme.sans; font.pixelSize: Theme.sizeBody; font.weight: Font.Bold }
                                    Text { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: qsTr("The maximum number of words that the letters game shows."); color: Theme.muted; font.family: Theme.sans; font.pixelSize: Theme.sizeSmall }
                                }
                                Rectangle {
                                    radius: Theme.radiusControl
                                    color: Theme.violet
                                    border.width: Theme.outline
                                    border.color: Theme.line
                                    implicitWidth: Math.max(56, maxWordsValue.implicitWidth + 24)
                                    implicitHeight: 40
                                    Text {
                                        id: maxWordsValue
                                        anchors.centerIn: parent
                                        text: AppState.maxResults
                                        color: Theme.violetInk; font.family: Theme.display
                                        font.pixelSize: 26; font.weight: Font.Bold; font.italic: true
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
                            implicitHeight: Theme.touchTarget
                            background: Rectangle {
                                x: wordsSlider.leftPadding
                                y: wordsSlider.topPadding + wordsSlider.availableHeight / 2 - height / 2
                                width: wordsSlider.availableWidth; height: 16
                                radius: Theme.radiusControl
                                color: Theme.bg
                                border.width: Theme.outline
                                border.color: Theme.line
                                Rectangle {
                                    x: Theme.outline; y: Theme.outline
                                    width: wordsSlider.visualPosition * (parent.width - 2 * Theme.outline)
                                    height: parent.height - 2 * Theme.outline
                                    color: Theme.accent
                                }
                            }
                            handle: ArcadeSurface {
                                x: wordsSlider.leftPadding + wordsSlider.visualPosition * (wordsSlider.availableWidth - width)
                                y: wordsSlider.topPadding + wordsSlider.availableHeight / 2 - height / 2
                                implicitWidth: 22; implicitHeight: 32
                                fill: Theme.coral
                                shadowOffset: Theme.shadowSmall
                                // Around the handle, not the whole (full
                                // width) control; still driven by the
                                // slider's own keyboard focus.
                                FocusRing { control: wordsSlider; controlRadius: Theme.radiusControl }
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
                            Text { id: wordListLabel; Layout.fillWidth: true; wrapMode: Text.WordWrap; text: qsTr("Word list"); color: Theme.ink; font.family: Theme.sans; font.pixelSize: Theme.sizeBody; font.weight: Font.Bold }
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
                                      ? qsTr("Use your custom words.txt list as the dictionary.")
                                      : (languageManager && languageManager.currentLanguage, solver.fullDictionaryStatus())
                                color: Theme.muted; font.family: Theme.sans; font.pixelSize: Theme.sizeSmall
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
                        TapHandler { onTapped: root.versionTaps += 1 }
                        Text {
                            Layout.fillWidth: true
                            text: aboutText.versionLines[0] || ""
                            color: Theme.ink; font.family: Theme.heading
                            font.pixelSize: 24; font.weight: Theme.headingWeight
                            font.italic: Theme.leanHeadings
                            font.capitalization: Font.AllUppercase
                            wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                        }
                        Text {
                            Layout.fillWidth: true
                            visible: text.length > 0
                            text: aboutText.versionLines.slice(1).join("\n")
                            color: Theme.muted; font.family: Theme.mono
                            font.pixelSize: Theme.sizeSmall
                            // A build name such as "v0.3.0-beta.4-44-g1edcc6d" has no
                            // place to break, so it wraps wherever it must.
                            wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                        }
                    }
                    // The statement the specification and the store listings carry as well.
                    Text {
                        objectName: "unofficialStatement"
                        Layout.fillWidth: true
                        text: qsTr("Countdown Solver is an unofficial app. It is not affiliated with or endorsed by the television programme Countdown, its broadcaster or its producers.")
                        color: Theme.muted; font.family: Theme.sans; font.pixelSize: Theme.sizeSmall
                        wrapMode: Text.WordWrap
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
                            color: Theme.faint; font.family: Theme.mono; font.pixelSize: Theme.sizeSmall
                        }
                        RowLayout {
                            spacing: 6
                            Text {
                                objectName: "shortVersion"
                                TapHandler { onTapped: root.versionTaps += 1 }
                                text: "v" + solver.shortVersion()
                                color: Theme.faint; font.family: Theme.mono; font.pixelSize: Theme.sizeSmall
                            }
                            Rectangle {
                                visible: solver.isDirty()
                                radius: Theme.radiusControl
                                implicitHeight: 20; implicitWidth: dirtyLabel.implicitWidth + 12
                                color: Theme.warnBg
                                border.width: Theme.outlineThin
                                border.color: Theme.line
                                Text {
                                    id: dirtyLabel
                                    anchors.centerIn: parent
                                    text: qsTr("dirty")
                                    color: Theme.warnInk; font.family: Theme.mono
                                    font.pixelSize: 12; font.weight: Font.Bold
                                    font.capitalization: Font.AllUppercase
                                }
                            }
                        }
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.topMargin: 4
                        implicitHeight: Theme.outline
                        color: Theme.ghost
                    }
                    LinkButton {
                        id: privacyLink
                        objectName: "privacyLink"
                        Layout.preferredHeight: 32
                        text: qsTr("Privacy policy ↗")
                        onClicked: Qt.openUrlExternally(root.privacyUrl)
                    }
                    LinkButton {
                        id: supportLink
                        objectName: "supportLink"
                        Layout.preferredHeight: 32
                        text: qsTr("Support ↗")
                        onClicked: Qt.openUrlExternally(root.supportUrl)
                    }
                    LinkButton {
                        id: repoLink
                        objectName: "repoLink"
                        Layout.preferredHeight: 32
                        text: qsTr("View on GitHub ↗")
                        onClicked: Qt.openUrlExternally(root.repositoryUrl)
                    }
                    LinkButton {
                        id: licensesLink
                        objectName: "licensesLink"
                        Layout.preferredHeight: 32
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

            Loader {
                Layout.fillWidth: true
                Layout.columnSpan: Metrics.formFactor === FormFactor.phoneLandscape ? 2 : 1
                visible: active
                active: root.developerShown
                sourceComponent: DeveloperCard {
                    objectName: "developerCard"
                    pad: root.cardPad
                    model: root.developerModel
                    switchComponent: Component { ArcadeSwitch {} }
                }
            }

            LicensesDialog { id: licensesDialogInstance }

            Item { Layout.preferredHeight: 4; Layout.columnSpan: Metrics.formFactor === FormFactor.phoneLandscape ? 2 : 1 }
        }
    }

    Sheet {
        id: resetSheet
        objectName: "resetSheet"
        parent: root
        heading: qsTr("Reset statistics and history?")
        subheading: qsTr("The app will erase your statistics, streaks and Daily results. It will keep your settings. You cannot undo this.")
        closeText: qsTr("Cancel")
        ArcadeButton {
            id: confirmReset
            objectName: "confirmReset"
            Layout.fillWidth: true
            primary: true
            text: qsTr("Reset")
            onClicked: {
                gameStore.resetStatisticsAndHistory()
                resetSheet.close()
            }
        }
    }
}
