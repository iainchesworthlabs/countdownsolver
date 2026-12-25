// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window

// Application shell: sidebar navigation + page stack. The OS provides the
// window frame (no faux titlebar), matching a native desktop look.
ApplicationWindow {
    id: win
    visible: true

    // Mobile builds (tablet, landscape-only - see AndroidManifest.xml/Info.plist.in)
    // get a fullscreen window sized to the device instead of the fixed desktop
    // size below; the layout itself is unchanged; RowLayout/ColumnLayout fill
    // bindings throughout already adapt to whatever size the window ends up.
    // The browser counts too: the page is the screen, whatever size it is.
    // A plain property so that a test or a preview can show the mobile layouts
    // on a desktop.
    property bool isMobile: Qt.platform.os === "android" || Qt.platform.os === "ios"
                            || Qt.platform.os === "wasm"

    // Drives the responsive shell (sidebar+two-pane vs bottom-tabs+stacked)
    // from actual window size/orientation rather than Qt.platform.os, so a
    // resized/rotated window re-flows live instead of being locked to
    // whatever chrome the OS started with.
    readonly property int formFactor:
          !isMobile                          ? FormFactor.desktop
        : width >= 900 && width > height     ? FormFactor.tabletLandscape
        : width >= 600 && height >= width    ? FormFactor.tabletPortrait
        : height > width                     ? FormFactor.phonePortrait
        :                                       FormFactor.phoneLandscape
    Binding { target: Metrics; property: "formFactor"; value: win.formFactor }

    // On mobile, width/height are intentionally left unset rather than bound
    // to Screen.width/Screen.height: with visibility already FullScreen, the
    // platform owns the window's actual geometry, and Screen.width/height
    // don't reliably track live rotation on iOS (observed on a real device:
    // width/height stuck at a stale pre-rotation size, leaving the surface
    // letterboxed - black bars on two edges, content clipped on the other
    // two, the exact bars/edges swapping with orientation). Forcing width/
    // height here just fights FullScreen instead of matching it.
    Binding { target: win; property: "width";  value: 1140; when: !win.isMobile }
    Binding { target: win; property: "height"; value: 740;  when: !win.isMobile }
    visibility: isMobile ? ApplicationWindow.FullScreen : ApplicationWindow.Windowed

    // Since Qt 6.9 a phone window is kept inside the safe area unless it asks
    // otherwise, which left the tab bar stopping above the home indicator with
    // a bare strip beneath it, and SafeArea.margins reading zero. The hint
    // lets the window run under the status bar and the home indicator; the
    // layout below keeps its content clear of them with those margins.
    flags: isMobile ? (Qt.Window | Qt.ExpandedClientAreaHint) : Qt.Window

    // Bindings that only apply when !isMobile - a ternary can't "leave a
    // property unset", but an inactive Binding never assigns at all, leaving
    // these at Qt's own default (0 / effectively unbounded) on mobile.
    Binding { target: win; property: "minimumWidth";  value: 1140; when: !win.isMobile }
    Binding { target: win; property: "minimumHeight"; value: 740;  when: !win.isMobile }
    Binding { target: win; property: "maximumWidth";  value: 1140; when: !win.isMobile }
    Binding { target: win; property: "maximumHeight"; value: 740;  when: !win.isMobile }

    title: qsTr("Countdown Solver")
    color: Theme.bg

    // Mirrors every anchor/Row/ColumnLayout in the window (and, via
    // childrenInherit, every descendant item) for right-to-left languages
    // (Arabic, Hebrew, Yiddish). Qt.application.layoutDirection follows the
    // application's layout direction, which LanguageManager sets from the
    // active language on every switch (see language_manager.cpp).
    LayoutMirroring.enabled: Qt.application.layoutDirection === Qt.RightToLeft
    LayoutMirroring.childrenInherit: true

    property int currentIndex: 0

    // The component gallery (gallery/ComponentGallery.qml) exists only where
    // main() says this is a debug build.
    readonly property bool galleryAvailable: typeof debugBuild !== "undefined" && debugBuild
    property bool galleryOpen: false
    Shortcut {
        sequence: "Ctrl+Shift+G"
        enabled: win.galleryAvailable
        onActivated: win.galleryOpen = !win.galleryOpen
    }
    Loader {
        anchors.fill: parent
        anchors.topMargin: win.safeTop
        anchors.bottomMargin: win.safeBottom
        z: 100
        active: win.galleryAvailable && win.galleryOpen
        sourceComponent: ComponentGallery { onCloseRequested: win.galleryOpen = false }
    }
    // The places the navigation leads to. Home has its own heading; the rest get the title and
    // subtitle below.
    readonly property int homeIndex: 0
    readonly property int playIndex: 1
    readonly property int dailyIndex: 2
    readonly property int hostIndex: 3
    readonly property int solveIndex: 4
    readonly property int settingsIndex: 5
    readonly property var pages: [
        { title: qsTr("Countdown Solver"), sub: qsTr("A word and number puzzle game that includes a solver.") },
        { title: qsTr("Play"),     sub: qsTr("Short rounds. Then the solver helps you.") },
        { title: qsTr("Daily"),    sub: qsTr("The same tiles for all players, each day.") },
        { title: qsTr("Host"),     sub: qsTr("A game for 2 to 8 players.") },
        { title: qsTr("Solve"),    sub: qsTr("All the answers, step by step.") },
        { title: qsTr("Settings"), sub: qsTr("Change the game, its appearance and its sounds.") }
    ]
    // Shared by the sidebar's NavItem repeater and the mobile BottomTabBar,
    // so the two navigation UIs can never drift out of sync.
    readonly property var navTabs: [
        [qsTr("Home"), "⌂", "home"], [qsTr("Play"), "▶", "play"], [qsTr("Daily"), "D", "daily"],
        [qsTr("Host"), "H", "host"], [qsTr("Solve"), "S", "solve"], [qsTr("Settings"), "≡", "settings"]
    ]

    // The insets of the screen's unsafe areas: the status bar and the notch or
    // Dynamic Island, the home indicator, and a camera cut-out or rounded corner
    // at the side of a landscape screen. Qt reports them as SafeArea.margins,
    // read from the layout below, which fills the window whatever is inside it;
    // desktop has none. Plain properties so that a test or a preview can set them.
    property real safeTop: shell.SafeArea.margins.top
    property real safeLeft: shell.SafeArea.margins.left
    property real safeRight: shell.SafeArea.margins.right
    property real safeBottom: shell.SafeArea.margins.bottom

    readonly property bool showBottomTabs: formFactor !== FormFactor.desktop && formFactor !== FormFactor.tabletLandscape && !immersive
    // Only Solve has an Input/Results split.
    readonly property bool showViewToggle: showBottomTabs && currentIndex === solveIndex
    readonly property var activePage: currentIndex === solveIndex ? solvePageItem.current : null

    // The Solve screens, for the tests.
    property alias solvePage: solvePageItem
    property alias playPage: playPageItem
    property alias dailyPage: dailyPageItem
    property alias hostPage: hostPageItem
    function activateTab(index) {
        currentIndex = index
        if (index === solveIndex) solvePageItem.current.view = "input"
    }

    // The shell's navigation is hidden while a game is under way, so that nothing is left by accident.
    readonly property bool immersive: (currentIndex === playIndex && playPageItem.inGame)
                                      || (currentIndex === dailyIndex && dailyPageItem.inRound)
                                      || (currentIndex === hostIndex && hostPageItem.inGame)

    // A reveal asked for its round in Solve: { type, tiles, target, text }.
    function openInSolve(request) {
        const kind = ["numbers", "letters", "conundrum"].indexOf(request.type)
        solvePageItem.show(kind)
        solvePageItem.load(request)
        currentIndex = solveIndex
    }

    // A card on the home screen was chosen.
    function openMode(mode, kind) {
        const index = { play: playIndex, daily: dailyIndex, host: hostIndex, solve: solveIndex }[mode]
        if (index === undefined) return
        if (mode === "solve" && kind !== "") solvePageItem.show(["numbers", "letters", "conundrum"].indexOf(kind))
        currentIndex = index
        if (mode === "play" && kind !== "") playPageItem.start([kind], false)
    }

    ColumnLayout {
        id: shell
        anchors.fill: parent
        spacing: 0

        RowLayout {
            objectName: "shellContent"
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.topMargin: win.safeTop
            Layout.leftMargin: win.safeLeft
            Layout.rightMargin: win.safeRight
            // With the bottom tabs, the tab bar takes the inset itself.
            Layout.bottomMargin: win.showBottomTabs ? 0 : win.safeBottom
            spacing: 0

            // ---------- sidebar ----------
            SideRail {
                visible: (formFactor === FormFactor.desktop || formFactor === FormFactor.tabletLandscape) && !win.immersive
                Layout.preferredWidth: 214
                Layout.fillHeight: true
                tabs: win.navTabs
                currentIndex: win.currentIndex
                onTabActivated: index => win.activateTab(index)
                brandTop: qsTr("Countdown")
                brandBottom: qsTr("SOLVER")

                Rectangle { Layout.fillWidth: true; implicitHeight: Theme.outline; color: Theme.line }
                Text {
                    Layout.topMargin: 6
                    Layout.fillWidth: true
                    // Reading solver.dictionariesReady (a real NOTIFYing
                    // property) in this binding is what makes it re-evaluate
                    // once the deferred load finishes - dictionaryWordCount()
                    // alone is a plain invokable call QML can't track.
                    text: solver.dictionariesReady
                          ? qsTr("%1 words loaded").arg(Number(solver.dictionaryWordCount()).toLocaleString(Qt.locale(), "f", 0))
                          : qsTr("Loading…")
                    color: Theme.faint; font.family: Theme.sans; font.pixelSize: 12; font.weight: Font.DemiBold
                    wrapMode: Text.WordWrap
                    horizontalAlignment: Text.AlignLeft
                }
                RowLayout {
                    spacing: 6
                    Text {
                        text: "v" + solver.shortVersion()
                        color: Theme.faint; font.family: Theme.sans; font.pixelSize: 12; font.weight: Font.DemiBold
                    }
                    Rectangle {
                        visible: solver.isDirty()
                        implicitHeight: 16; implicitWidth: dirtyLabel.implicitWidth + 12
                        color: Theme.warnBg
                        border.width: 1
                        border.color: Theme.brightInk
                        Text {
                            id: dirtyLabel
                            anchors.centerIn: parent
                            text: qsTr("dirty")
                            color: Theme.warnInk; font.family: Theme.sans
                            font.pixelSize: 10; font.weight: Font.Bold
                        }
                    }
                }
            }

            // ---------- main ----------
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 0

                // Compact combined title+toggle bar (phone-landscape only) -
                // replaces the header+toggle blocks below, since there's no room
                // for both as separate rows in ~390px of window height.
                PageHeader {
                    Layout.fillWidth: true
                    visible: formFactor === FormFactor.phoneLandscape && !win.immersive
                    title: win.pages[win.currentIndex].title
                    subtitle: win.pages[win.currentIndex].sub
                    showToggle: win.showViewToggle
                    currentView: win.activePage ? win.activePage.view : "input"
                    hasResult: win.activePage ? win.activePage.hasResult : false
                    onViewActivated: view => { if (win.activePage) win.activePage.view = view }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    visible: formFactor !== FormFactor.phoneLandscape && win.currentIndex !== win.homeIndex && !win.immersive
                    Layout.topMargin: Metrics.compactIndex < 0 ? (Theme.rtlScript ? 12 : 24)
                                                                 : Metrics.headerPadding.top[Metrics.compactIndex]
                    Layout.leftMargin: Metrics.compactIndex < 0 ? 24 : Metrics.headerPadding.side[Metrics.compactIndex]
                    Layout.rightMargin: Metrics.compactIndex < 0 ? 24 : Metrics.headerPadding.side[Metrics.compactIndex]
                    Layout.bottomMargin: Metrics.compactIndex < 0 ? 8 : Metrics.headerPadding.bottom[Metrics.compactIndex]
                    spacing: 0
                    Text {
                        Layout.fillWidth: true
                        text: win.pages[win.currentIndex].title; color: Theme.ink; font.family: Theme.heading
                        font.pixelSize: Metrics.compactIndex < 0 ? Theme.sizeTitleWide : Metrics.headerTitle.font[Metrics.compactIndex]
                        font.weight: Theme.headingWeight
                        font.italic: Theme.leanHeadings
                        font.capitalization: Font.AllUppercase
                        lineHeight: Theme.tightLine
                        horizontalAlignment: Text.AlignLeft
                        elide: Text.ElideRight
                    }
                    Text {
                        Layout.fillWidth: true
                        // Solve needs the height on a phone held upright.
                        visible: !(formFactor === FormFactor.phonePortrait && win.showViewToggle)
                        text: win.pages[win.currentIndex].sub; color: Theme.muted; font.family: Theme.sans
                        font.pixelSize: Metrics.compactIndex < 0 ? 14 : Metrics.headerSubtitle.font[Metrics.compactIndex]
                        lineHeight: Theme.rtlScript ? 0.85 : 1.0
                        horizontalAlignment: Text.AlignLeft
                        wrapMode: Text.WordWrap
                    }
                }

                // Own bar under the header (tablet-portrait/phone-portrait only -
                // phone-landscape's toggle lives inline in PageHeader above, and
                // desktop/tablet-landscape show input/results side by side).
                ViewToggle {
                    Layout.fillWidth: true
                    Layout.leftMargin: Metrics.compactIndex < 0 ? 0 : Metrics.headerPadding.side[Metrics.compactIndex]
                    Layout.rightMargin: Metrics.compactIndex < 0 ? 0 : Metrics.headerPadding.side[Metrics.compactIndex]
                    Layout.bottomMargin: 12
                    visible: win.showViewToggle && formFactor !== FormFactor.phoneLandscape
                    currentView: win.activePage ? win.activePage.view : "input"
                    hasResult: win.activePage ? win.activePage.hasResult : false
                    onViewActivated: view => { if (win.activePage) win.activePage.view = view }
                }

                StackLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    currentIndex: win.currentIndex
                    HomePage { onModeRequested: (mode, kind) => win.openMode(mode, kind) }
                    PlayPage {
                        id: playPageItem
                        onGoHome: win.currentIndex = win.homeIndex
                        onOpenInSolve: request => win.openInSolve(request)
                    }
                    DailyPage {
                        id: dailyPageItem
                        onGoHome: win.currentIndex = win.homeIndex
                        onOpenInSolve: request => win.openInSolve(request)
                    }
                    HostPage {
                        id: hostPageItem
                        onGoHome: win.currentIndex = win.homeIndex
                        onOpenInSolve: request => win.openInSolve(request)
                    }
                    SolvePage { id: solvePageItem }
                    SettingsPage {
                        galleryAvailable: win.galleryAvailable
                        onGalleryRequested: win.galleryOpen = true
                    }
                }
            }
        }

        BottomTabBar {
            Layout.fillWidth: true
            visible: win.showBottomTabs
            safeLeft: win.safeLeft
            safeRight: win.safeRight
            safeBottom: win.safeBottom
            tabs: win.navTabs
            currentIndex: win.currentIndex
            onTabActivated: index => win.activateTab(index)
        }
    }
}
