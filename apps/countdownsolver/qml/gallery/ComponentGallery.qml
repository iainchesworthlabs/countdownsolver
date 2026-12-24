// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Every Arcade component in every state, for looking at in both themes. A
// developer page: only a debug build offers a way in (Ctrl+Shift+G, or the link
// at the bottom of Settings), so its labels are not translated.
Rectangle {
    id: gallery

    signal closeRequested()

    // Drives the live timer example.
    property real seconds: 17

    color: Theme.bg

    // Swallow anything that misses a control, so the page underneath can't be
    // operated through the gallery.
    MouseArea { anchors.fill: parent; onWheel: wheel => wheel.accepted = false }

    component Heading: Text {
        color: Theme.ink
        font.family: Theme.heading
        font.pixelSize: Theme.sizeTitle
        font.weight: Theme.headingWeight
        font.italic: Theme.leanHeadings
        font.capitalization: Font.AllUppercase
        Layout.topMargin: 14
    }

    component Row_: Flow {
        Layout.fillWidth: true
        spacing: Theme.gap + 4
    }

    Flickable {
        id: scroller
        objectName: "scroller"
        anchors.fill: parent
        contentWidth: width
        contentHeight: column.implicitHeight + 48
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar {}

        ColumnLayout {
            id: column
            x: 20
            y: 20
            width: scroller.width - 40
            spacing: Theme.gap

            Row_ {
                SegControl {
                    options: ["Light", "Dark", "System"]
                    accessibleName: "Theme"
                    currentIndex: ["light", "dark", "system"].indexOf(Theme.mode)
                    onActivated: index => Theme.mode = ["light", "dark", "system"][index]
                }
                SegControl {
                    options: ["Motion", "Reduced"]
                    accessibleName: "Motion"
                    currentIndex: Motion.reduceSetting ? 1 : 0
                    onActivated: index => Motion.reduceSetting = index === 1
                }
                ArcadeButton { text: "Close"; iconName: "close"; onClicked: gallery.closeRequested() }
            }

            Heading { text: "Buttons" }
            Row_ {
                ArcadeButton { primary: true; text: "Enter answer"; iconName: "forward" }
                ArcadeButton { text: "Replay"; iconName: "shuffle" }
                ArcadeButton { text: "Undo"; iconName: "back"; iconOnly: true }
                ArcadeButton { primary: true; text: "Disabled"; enabled: false }
                LinkButton { text: "A text link" }
            }
            Row_ {
                PadButton { text: "75"; accent: true; implicitWidth: 64 }
                PadButton { text: "7"; implicitWidth: 48 }
                PadButton { text: "Q"; mono: false; implicitWidth: 40 }
                PadButton { text: "3"; implicitWidth: 48; enabled: false }
            }

            Heading { text: "Tiles" }
            Row_ {
                Tile { width: 88; height: 88; label: "75"; fontSize: 48; interactive: true }
                Tile { width: 88; height: 88; label: "675"; fontSize: 48; kind: "made"; interactive: true }
                Tile { width: 88; height: 88; label: "50"; fontSize: 48; interactive: true; selected: true }
                Tile { width: 88; height: 88; label: "9"; fontSize: 48; placed: true }
                Tile { width: 88; height: 88; label: "737"; fontSize: 48; revealed: true }
                Tile { width: 88; height: 88; label: "" }
                Tile { width: 72; height: 88; label: "A"; mono: false; fontSize: 52; interactive: true }
                Tile { width: 72; height: 88; label: "S"; mono: false; fontSize: 52; placed: true }
                Tile { width: 72; height: 88; label: "T"; mono: false; fontSize: 52; pending: true }
            }

            Heading { text: "Round timer" }
            RoundTimer { width: 360; horizontal: true; remaining: gallery.seconds }
            RoundTimer { width: 360; horizontal: true; duration: 60; remaining: gallery.seconds }
            Row_ {
                RoundTimer { height: 360; remaining: 30 }
                RoundTimer { height: 360; remaining: gallery.seconds }
                RoundTimer { height: 360; remaining: 7 }
                RoundTimer { height: 360; remaining: 0 }
                Column {
                    spacing: Theme.gap
                    ArcadeButton { text: "One second less"; onClicked: gallery.seconds = Math.max(0, gallery.seconds - 1) }
                    ArcadeButton { text: "Restart"; onClicked: gallery.seconds = 30 }
                }
            }

            Heading { text: "Chips, scores, streaks" }
            Row_ {
                Chip { text: "STREAM"; detail: "6" }
                Chip { text: "STREAMING"; detail: "9"; tone: "best" }
                Chip { text: "COACH"; tone: "accent" }
                Chip { text: "TAP ME"; interactive: true }
            }
            Row_ {
                ScoreBadge { score: 7; outOf: 10 }
                StreakBadge { days: 12; milestone: 14 }
            }

            Heading { text: "Segmented control" }
            Row_ {
                SegControl {
                    property int picked: 1
                    options: ["3+", "4+", "5+"]
                    currentIndex: picked
                    onActivated: index => picked = index
                }
            }

            Heading { text: "Mode cards" }
            Row_ {
                ModeCard { width: 300; height: 220; tone: "play"; heading: "Play"; summary: "30 blocks. 30 seconds."; iconName: "play" }
                ModeCard { width: 300; height: 220; tone: "daily"; heading: "Daily"; summary: "Same tiles for everyone."; iconName: "daily"; badgeText: "11 Dec" }
                ModeCard { width: 180; height: 160; tone: "host"; heading: "Host"; summary: "Game night for 2 to 8"; iconName: "host" }
                ModeCard { width: 180; height: 160; tone: "solve"; heading: "Solve"; summary: "Every answer, step by step"; iconName: "solve" }
            }

            Heading { text: "Result banners" }
            Row_ {
                ResultBanner { width: 340; tone: "close"; kicker: "So close!"; value: "5"; unit: "away"; detail: "You made 732." }
                ResultBanner { width: 340; tone: "success"; kicker: "Bang on!"; value: "737"; detail: "Exactly the target." }
                ResultBanner { width: 340; tone: "neutral"; kicker: "Longest word"; value: "STREAMING"; detail: "9 letters" }
            }

            Heading { text: "Sheet" }
            Row_ {
                ArcadeButton { text: "Open the sheet"; onClicked: sheet.open() }
            }

            Heading { text: "Navigation" }
            Row_ {
                SideRail {
                    height: 360
                    brandTop: "Countdown"
                    brandBottom: "Solver"
                    tabs: gallery.exampleTabs
                    currentIndex: gallery.exampleTab
                    onTabActivated: index => gallery.exampleTab = index
                }
                BottomTabBar {
                    width: 390
                    tabs: gallery.exampleTabs
                    currentIndex: gallery.exampleTab
                    onTabActivated: index => gallery.exampleTab = index
                }
            }

            Heading { text: "Icons" }
            Row_ {
                Repeater {
                    model: ["back", "forward", "backspace", "shuffle", "close", "check", "external", "numbers",
                            "letters", "conundrum", "settings", "play", "daily", "host", "solve"]
                    delegate: Icon { name: modelData; size: 32 }
                }
            }
        }
    }

    property int exampleTab: 0
    readonly property var exampleTabs: [
        ["Numbers", "12", "numbers"], ["Letters", "Aa", "letters"],
        ["Conundrum", "?", "conundrum"], ["Settings", "≡", "settings"]
    ]

    Sheet {
        id: sheet
        parent: gallery
        heading: "A sheet"
        subheading: "It rises from the bottom on a narrow window."
        Text {
            Layout.fillWidth: true
            text: "Anything can go here."
            color: Theme.ink
            font.family: Theme.sans
            font.pixelSize: Theme.sizeBody
            wrapMode: Text.WordWrap
        }
    }
}
