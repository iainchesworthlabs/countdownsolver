// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtTest
import Countdown

// The Arcade containers: Card, ModeCard, ResultBanner and Sheet.
TestCase {
    id: testCase
    name: "Containers"
    when: windowShown
    visible: true
    width: 900
    height: 700

    Component {
        id: cardComponent
        Card {
            width: 200
            height: 100
            ColumnLayout {
                objectName: "inner"
                anchors.fill: parent
                anchors.margins: 10
            }
        }
    }
    Component {
        id: modeComponent
        ModeCard {
            width: 260
            height: 200
            heading: "Daily"
            summary: "Same tiles for everyone."
            tone: "daily"
            iconName: "daily"
            badgeText: "11 Dec"
            Text { objectName: "extra"; text: "12 day streak" }
        }
    }
    Component {
        id: bannerComponent
        ResultBanner {
            width: 360
            kicker: "So close!"
            value: "5"
            unit: "away"
            detail: "7 points"
            tone: "close"
            Text { objectName: "below"; text: "More" }
        }
    }
    Component { id: hostComponent; Item {} }
    Component {
        id: sheetComponent
        Sheet {
            heading: "How to play"
            subheading: "Numbers"
            LinkButton { objectName: "bodyLink"; text: "Read more" }
        }
    }
    SignalSpy { id: clicks; signalName: "clicked" }

    function cleanup() {
        Motion.reduceSetting = false
        Theme.mode = "system"
        languageManager.setLanguage("en")
        clicks.target = null
        clicks.clear()
    }

    function typeName(item) {
        return item.toString().split("(")[0].split("_QMLTYPE")[0]
    }

    function ringOf(item) {
        const rings = item.children.filter(function (child) { return typeName(child) === "FocusRing" })
        return rings.length > 0 ? rings[0] : null
    }

    function make(component, properties) {
        const item = createTemporaryObject(component, testCase, properties || {})
        verify(item !== null)
        // So that the next Tab starts from the top of the test's items.
        testCase.forceActiveFocus()
        return item
    }

    function openSheet(w, h) {
        const host = make(hostComponent, { width: w, height: h })
        const sheet = createTemporaryObject(sheetComponent, host, { parent: host })
        verify(sheet !== null)
        sheet.open()
        tryVerify(function () { return sheet.opened }, 2000)
        return sheet
    }

    // ---- Card ------------------------------------------------------------

    function test_cardKeepsItsGeometryAndCastsAShadow() {
        const card = make(cardComponent)
        compare(card.width, 200)
        compare(card.height, 100)
        compare(card.border.width, Theme.outline)
        compare(card.color, Theme.panel)

        const inner = findChild(card, "inner")
        compare(inner.x, 10)
        compare(inner.width, 180)

        const shadow = findChild(card, "cardShadow")
        verify(shadow.z < 0)
        compare(shadow.x, Theme.shadowControl)
        compare(shadow.y, Theme.shadowControl)
        compare(shadow.width, card.width)
        compare(shadow.height, card.height)
    }

    function test_cardShadowFlipsInRightToLeft() {
        const card = make(cardComponent)
        verify(languageManager.setLanguage("ar"))
        tryCompare(findChild(card, "cardShadow"), "x", -Theme.shadowControl)
    }

    // ---- ModeCard --------------------------------------------------------

    function test_modeCardIsAButtonNamedForItsHeading() {
        const card = make(modeComponent)
        const info = a11y.info(card)
        compare(info.role, "Button")
        compare(info.name, "Daily")
        compare(info.description, "Same tiles for everyone.")
        verify(findChild(card, "extra") !== null)
        verify(card.height >= Theme.touchTarget)
    }

    function test_modeCardTones_data() {
        return [
            { tag: "play",  fill: Theme.coral,  ink: Theme.brightInk },
            { tag: "daily", fill: Theme.violet, ink: Theme.violetInk },
            { tag: "host",  fill: Theme.lime,   ink: Theme.brightInk },
            { tag: "solve", fill: Theme.pink,   ink: Theme.brightInk }
        ]
    }

    function test_modeCardTones(data) {
        const card = make(modeComponent, { tone: data.tag })
        compare(card.fill, data.fill)
        compare(card.inkColor, data.ink)
    }

    function test_modeCardActivatesWithTheKeyboard() {
        const card = make(modeComponent)
        clicks.target = card
        keyClick(Qt.Key_Tab)
        verify(card.activeFocus)
        verify(ringOf(card).visible)
        keyClick(Qt.Key_Space)
        keyClick(Qt.Key_Return)
        keyClick(Qt.Key_Enter)
        compare(clicks.count, 3)
    }

    function test_modeCardSinksIntoItsShadowWhenPressed() {
        Motion.reduceSetting = true
        const card = make(modeComponent)
        compare(card.background.faceY, 0)
        mousePress(card, 20, 20)
        tryCompare(card.background, "faceY", Theme.shadowPanel)
        mouseRelease(card, 20, 20)
        tryCompare(card.background, "faceY", 0)
        verify(!card.activeFocus)
    }

    function test_modeCardHeadingShrinksToFit() {
        const card = make(modeComponent, { heading: "An extraordinarily long heading" })
        const heading = findChild(card, "modeHeading")
        tryVerify(function () { return heading.width > 0 && heading.contentWidth <= heading.width + 1 }, 2000)
    }

    // ---- ResultBanner ----------------------------------------------------

    function test_bannerReadsAsOneSentence() {
        const banner = make(bannerComponent)
        const info = a11y.info(banner)
        compare(info.role, "StaticText")
        compare(info.name, "So close! 5 away 7 points")
        verify(findChild(banner, "below") !== null)
        verify(banner.implicitHeight > 0)

        banner.unit = ""
        banner.detail = ""
        compare(a11y.info(banner).name, "So close! 5")
    }

    function test_bannerTones() {
        const banner = make(bannerComponent, { tone: "success" })
        compare(banner.fill, Theme.lime)
        compare(banner.inkColor, Theme.brightInk)
        banner.tone = "close"
        compare(banner.fill, Theme.coral)
        compare(banner.inkColor, Theme.brightInk)
        banner.tone = "neutral"
        compare(banner.fill, Theme.violet)
        compare(banner.inkColor, Theme.violetInk)
    }

    function test_bannerKeepsDigitsLeftToRight() {
        const banner = make(bannerComponent, { value: "75 × 9" })
        compare(banner.shownValue, "‎75 × 9‎")
        banner.value = "Exact"
        compare(banner.shownValue, "Exact")
    }

    function test_bannerShrinksALongWordToFit() {
        const banner = make(bannerComponent, { value: "STREAMING", unit: "" })
        const value = findChild(banner, "bannerValue")
        tryVerify(function () { return value.width > 0 && value.width <= banner.width }, 1000)
        verify(value.paintedWidth <= banner.width)
    }

    function test_bannerSlamsInOnlyWhenMotionIsAllowed() {
        const banner = make(bannerComponent)
        Motion.reduceSetting = false
        banner.land()
        compare(banner.landing, Motion.enabled)

        Motion.reduceSetting = true
        banner.land()
        compare(banner.landing, false)
    }

    // ---- Sheet -----------------------------------------------------------

    function test_sheetIsAttachedToTheBottomOfANarrowParent() {
        Motion.reduceSetting = true
        const sheet = openSheet(400, 600)
        compare(sheet.narrow, true)
        compare(sheet.width, 400)
        compare(sheet.x, 0)
        tryVerify(function () { return Math.abs(sheet.y + sheet.height - 600) < 1 }, 2000)
        sheet.close()
    }

    function test_sheetIsCentredInAWideParent() {
        Motion.reduceSetting = true
        const sheet = openSheet(900, 700)
        compare(sheet.narrow, false)
        compare(sheet.width, 560)
        compare(sheet.x, 170)
        tryVerify(function () { return Math.abs(sheet.y - (700 - sheet.height) / 2) <= 1 }, 2000)
        verify(sheet.modal)
        sheet.close()
    }

    function test_sheetTabsToCloseFirstThenTheBodyAndEscapeCloses() {
        Motion.reduceSetting = true
        const sheet = openSheet(900, 700)

        keyClick(Qt.Key_Tab)
        const first = a11y.info(testCase.Window.activeFocusItem)
        compare(first.name, "Close")
        compare(first.role, "Button")
        verify(ringOf(testCase.Window.activeFocusItem).visible)
        keyClick(Qt.Key_Tab)
        compare(a11y.info(testCase.Window.activeFocusItem).name, "Read more")

        keyClick(Qt.Key_Escape)
        tryVerify(function () { return !sheet.visible }, 2000)
    }

    function test_sheetCloseButtonClosesWithKeyAndMouse() {
        Motion.reduceSetting = true
        const sheet = openSheet(900, 700)
        keyClick(Qt.Key_Tab)
        keyClick(Qt.Key_Return)
        tryVerify(function () { return !sheet.visible }, 2000)

        sheet.open()
        tryVerify(function () { return sheet.opened }, 2000)
        const close = findChild(sheet.contentItem, "sheetClose")
        verify(close !== null)
        verify(close.height >= Theme.touchTarget)
        mouseClick(close)
        tryVerify(function () { return !sheet.visible }, 2000)
    }
}
