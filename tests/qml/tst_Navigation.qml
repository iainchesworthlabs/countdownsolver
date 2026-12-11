// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtTest
import Countdown

// The Arcade navigation: SideRail, BottomTabBar and NavItem.
TestCase {
    id: testCase
    name: "Navigation"
    when: windowShown
    visible: true
    width: 700
    height: 600

    Component { id: navComponent; NavItem { width: 190; text: "Letters"; glyph: "Aa" } }
    Component {
        id: railComponent
        SideRail {
            height: 560
            tabs: [["Numbers", "12", "numbers"], ["Letters", "Aa"], ["Settings", "≡", "settings"]]
            currentIndex: 1
            brandTop: "Countdown"
            brandBottom: "Solver"
            Text { objectName: "version"; text: "v1.0" }
        }
    }
    Component {
        id: barComponent
        BottomTabBar {
            width: 400
            height: implicitHeight
            tabs: [["Numbers", "12", "numbers"], ["Letters", "Aa"], ["Settings", "≡", "settings"]]
            currentIndex: 1
        }
    }
    SignalSpy { id: clicks; signalName: "clicked" }
    SignalSpy { id: activations; signalName: "tabActivated" }

    function cleanup() {
        Theme.mode = "system"
        Metrics.formFactor = FormFactor.desktop
        languageManager.setLanguage("en")
        clicks.target = null
        clicks.clear()
        activations.target = null
        activations.clear()
    }

    function typeName(item) {
        return item.toString().split("(")[0].split("_QMLTYPE")[0]
    }

    function descendants(item, out) {
        out = out || []
        for (let i = 0; i < item.children.length; ++i) {
            out.push(item.children[i])
            descendants(item.children[i], out)
        }
        return out
    }

    function ofType(root, name) {
        return descendants(root).filter(function (item) { return typeName(item) === name })
    }

    function ringOf(item) {
        const rings = item.children.filter(function (child) { return typeName(child) === "FocusRing" })
        return rings.length > 0 ? rings[0] : null
    }

    function make(component, properties) {
        const item = createTemporaryObject(component, testCase, properties || {})
        verify(item !== null)
        // Let the layouts place their children before anything is clicked.
        wait(30)
        // So that the next Tab starts from the top of the test's items.
        testCase.forceActiveFocus()
        return item
    }

    // ---- NavItem ---------------------------------------------------------

    function test_navItemIsATabThatShowsWhichIsCurrent() {
        const nav = make(navComponent)
        compare(a11y.info(nav).role, "PageTab")
        compare(a11y.info(nav).name, "Letters")
        compare(a11y.info(nav).selected, false)
        verify(nav.height >= 48)
        // The current page has a shape of its own, not only a colour.
        const bar = findChild(nav, "navBar")
        verify(!bar.visible)
        nav.active = true
        compare(a11y.info(nav).selected, true)
        verify(bar.visible)
    }

    function test_navItemColoursFollowTheTheme() {
        const nav = make(navComponent, { active: true })
        Theme.mode = "light"
        compare(nav.blockColor, Theme.brightInk)
        compare(nav.contentColor, Theme.lime)
        Theme.mode = "dark"
        compare(nav.blockColor, Theme.lime)
        compare(nav.contentColor, Theme.brightInk)
    }

    function test_navItemDrawsAnIconInPlaceOfTheGlyph() {
        const nav = make(navComponent)
        const icon = ofType(nav, "Icon")[0]
        verify(icon !== undefined)
        verify(!icon.visible)
        nav.iconName = "letters"
        verify(icon.visible)
        compare(icon.name, "letters")
    }

    function test_navItemActivatesWithTheKeyboard() {
        const nav = make(navComponent)
        clicks.target = nav
        keyClick(Qt.Key_Tab)
        verify(nav.activeFocus)
        verify(ringOf(nav).visible)
        keyClick(Qt.Key_Space)
        keyClick(Qt.Key_Return)
        keyClick(Qt.Key_Enter)
        compare(clicks.count, 3)
    }

    // ---- SideRail --------------------------------------------------------

    function test_railHasATabForEachEntry() {
        const rail = make(railComponent)
        compare(rail.implicitWidth, 214)
        const tabs = ofType(rail, "NavItem")
        compare(tabs.map(function (t) { return a11y.info(t).name }), ["Numbers", "Letters", "Settings"])
        compare(tabs.map(function (t) { return a11y.info(t).selected }), [false, true, false])
        compare(tabs.map(function (t) { return t.iconName }), ["numbers", "", "settings"])
        rail.currentIndex = 2
        compare(tabs.map(function (t) { return a11y.info(t).selected }), [false, false, true])
    }

    function test_railReportsTheTabThatWasActivated() {
        const rail = make(railComponent)
        activations.target = rail
        const tabs = ofType(rail, "NavItem")
        mouseClick(tabs[2])
        compare(activations.count, 1)
        compare(activations.signalArguments[0][0], 2)

        keyClick(Qt.Key_Tab)
        verify(tabs[0].activeFocus)
        keyClick(Qt.Key_Return)
        compare(activations.count, 2)
        compare(activations.signalArguments[1][0], 0)
    }

    function test_railPinsItsFooterToTheBottom() {
        const rail = make(railComponent)
        const version = findChild(rail, "version")
        verify(version !== null)
        const bottom = version.mapToItem(rail, 0, version.height).y
        verify(bottom > rail.height - 24 && bottom <= rail.height)
    }

    function test_railSecondBrandLineFollowsTheTheme() {
        const rail = make(railComponent)
        const second = findChild(rail, "brandBottom")
        compare(second.text, "Solver")
        Theme.mode = "light"
        compare(second.color, Theme.violet)
        Theme.mode = "dark"
        compare(second.color, Theme.lime)
    }

    function test_railEdgeMovesToTheOtherSideInRightToLeft() {
        const rail = make(railComponent)
        const edge = findChild(rail, "railEdge")
        tryCompare(edge, "x", rail.width - Theme.outline)
        rail.LayoutMirroring.childrenInherit = true
        rail.LayoutMirroring.enabled = true
        tryCompare(edge, "x", 0)
    }

    // ---- BottomTabBar ----------------------------------------------------

    function test_barPassesTheOptionalIconName() {
        Metrics.formFactor = FormFactor.phonePortrait
        const bar = make(barComponent)
        const tabs = ofType(bar, "BottomTabButton")
        compare(tabs.length, 3)
        compare(tabs.map(function (t) { return t.iconName }), ["numbers", "", "settings"])
        compare(tabs.map(function (t) { return t.glyph }), ["12", "Aa", "≡"])
    }

    function test_barFillsTheCurrentTab() {
        Metrics.formFactor = FormFactor.phonePortrait
        const bar = make(barComponent)
        const tabs = ofType(bar, "BottomTabButton")
        compare(tabs.map(function (t) { return findChild(t, "tabBlock").visible }), [false, true, false])
        compare(tabs.map(function (t) { return a11y.info(t).selected }), [false, true, false])
    }

    function test_barTabsAreBigEnoughToTouch_data() {
        return [
            { tag: "tabletPortrait", form: FormFactor.tabletPortrait },
            { tag: "phonePortrait",  form: FormFactor.phonePortrait },
            { tag: "phoneLandscape", form: FormFactor.phoneLandscape }
        ]
    }

    function test_barTabsAreBigEnoughToTouch(data) {
        Metrics.formFactor = data.form
        const bar = make(barComponent)
        for (const tab of ofType(bar, "BottomTabButton")) {
            verify(tab.width >= Theme.touchTarget)
            verify(tab.height >= Theme.touchTarget)
        }
    }

    function test_barReportsTheTabThatWasActivated() {
        Metrics.formFactor = FormFactor.phonePortrait
        const bar = make(barComponent)
        activations.target = bar
        const tabs = ofType(bar, "BottomTabButton")
        mouseClick(tabs[2])
        compare(activations.count, 1)
        compare(activations.signalArguments[0][0], 2)

        keyClick(Qt.Key_Tab)
        verify(tabs[0].activeFocus)
        verify(ringOf(tabs[0]).visible)
        keyClick(Qt.Key_Space)
        compare(activations.count, 2)
        compare(activations.signalArguments[1][0], 0)
    }
}
