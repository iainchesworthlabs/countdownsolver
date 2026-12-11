// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtTest
import Countdown

// The controls: ArcadeButton (and FlatButton, which is one), PadButton,
// LinkButton and SegControl.
TestCase {
    id: testCase
    name: "Buttons"
    when: windowShown
    // Items only take focus while visible, and a TestCase is hidden by default.
    visible: true
    width: 600
    height: 400

    Component { id: buttonComponent; ArcadeButton { text: "Solve" } }
    Component { id: flatComponent; FlatButton { text: "Clear" } }
    Component { id: padComponent; PadButton { text: "7" } }
    Component { id: linkComponent; LinkButton { text: "Licences" } }
    Component {
        id: segComponent
        SegControl { options: ["One", "Two", "Three"]; accessibleName: "Pick" }
    }
    Component { id: spyComponent; SignalSpy {} }

    function cleanup() {
        Motion.reduceSetting = false
        Theme.mode = "system"
        languageManager.setLanguage("en")
    }

    // ---- helpers ---------------------------------------------------------

    function make(component, props) {
        const item = createTemporaryObject(component, testCase, props || {})
        verify(item !== null)
        return item
    }

    function spyOn(target, signalName) {
        return createTemporaryObject(spyComponent, testCase, { target: target, signalName: signalName })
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

    function ringOf(item) {
        return item.children.filter(function (child) { return typeName(child) === "FocusRing" })[0]
    }

    function iconOf(button) {
        return descendants(button).filter(function (item) { return typeName(item) === "Icon" })[0]
    }

    function radiosOf(seg) {
        return descendants(seg).filter(function (item) { return a11y.info(item).role === "RadioButton" })
    }

    // Space, Return and Enter each press the focused control once.
    function verifyKeysActivate(control) {
        const spy = spyOn(control, "clicked")
        control.forceActiveFocus(Qt.TabFocusReason)
        verify(control.activeFocus)
        keyClick(Qt.Key_Space)
        compare(spy.count, 1)
        keyClick(Qt.Key_Return)
        compare(spy.count, 2)
        keyClick(Qt.Key_Enter)
        compare(spy.count, 3)
    }

    // ---- ArcadeButton ----------------------------------------------------

    function test_buttonIsAButtonNamedForItsText() {
        const button = make(buttonComponent)
        const info = a11y.info(button)
        compare(info.role, "Button")
        compare(info.name, "Solve")
        compare(button.focusPolicy, Qt.TabFocus)
        verify(button.implicitHeight >= 52)
        verify(button.implicitWidth >= Theme.touchTarget)
        verify(ringOf(button) !== undefined)
    }

    function test_buttonActivatesWithTheKeyboard() {
        const button = make(buttonComponent)
        verifyKeysActivate(button)
        verify(ringOf(button).visible)
    }

    function test_primaryIsCoralAndSecondaryIsPanel() {
        const button = make(buttonComponent)
        compare(button.background.fill, Theme.panel)
        compare(button.labelColor, Theme.ink)
        button.primary = true
        compare(button.background.fill, Theme.coral)
        compare(button.labelColor, Theme.brightInk)
    }

    function test_pressSinksIntoTheShadow() {
        const button = make(buttonComponent)
        compare(button.background.faceY, 0)
        mousePress(button)
        verify(button.down)
        tryCompare(button.background, "faceY", Theme.shadowControl)
        mouseRelease(button)
        tryCompare(button.background, "faceY", 0)
    }

    function test_pressDoesNotAnimateWhenMotionIsReduced() {
        Motion.reduceSetting = true
        const button = make(buttonComponent)
        mousePress(button)
        compare(button.background.faceY, Theme.shadowControl)
        mouseRelease(button)
        compare(button.background.faceY, 0)
    }

    function test_disabledButtonIsDimAndFlat() {
        const button = make(buttonComponent, { enabled: false })
        compare(button.opacity, 0.45)
        compare(button.background.shadowOffset, 0)
        compare(a11y.info(button).disabled, true)
    }

    function test_iconOnlyIsSquareAndStillNamed() {
        const button = make(buttonComponent, { iconName: "close", iconOnly: true, text: "Close" })
        compare(button.width, button.height)
        verify(button.width >= 46)
        compare(button.shadowOffset, 3)
        compare(a11y.info(button).name, "Close")
        verify(iconOf(button).visible)
    }

    function test_shadowFlipsInRightToLeft() {
        verify(languageManager.setLanguage("ar"))
        const button = make(buttonComponent)
        compare(button.background.shadowX, -Theme.shadowControl)
    }

    // ---- FlatButton ------------------------------------------------------

    function test_flatButtonDefaultsToSecondary() {
        const button = make(flatComponent)
        compare(button.primary, false)
        compare(button.iconName, "")
        compare(button.label, "Clear")
        compare(a11y.info(button).name, "Clear")
        verifyKeysActivate(button)
    }

    function test_flatButtonDrawsTheBackspaceIcon() {
        const button = make(flatComponent, { text: "←" })
        compare(button.text, "←")
        compare(button.iconName, "backspace")
        compare(button.iconOnly, true)
        verify(iconOf(button).visible)
    }

    function test_flatButtonDrawsTheShuffleIconBeforeTheLabel() {
        const button = make(flatComponent, { text: "↻ Random game" })
        compare(button.text, "↻ Random game")
        compare(button.iconName, "shuffle")
        compare(button.label, "Random game")
        compare(button.iconOnly, false)
        verify(iconOf(button).visible)
    }

    // ---- PadButton -------------------------------------------------------

    function test_padKeepsItsSizeAndRole() {
        const pad = make(padComponent)
        compare(pad.implicitWidth, 40)
        compare(pad.implicitHeight, 44)
        compare(a11y.info(pad).role, "Button")
        compare(a11y.info(pad).name, "7")
        verifyKeysActivate(pad)
    }

    function test_accentPadIsTinted() {
        // Away from where earlier tests left the mouse: a hovered pad is shaded.
        const pad = make(padComponent, { x: 400, y: 300 })
        const accent = make(padComponent, { accent: true, x: 500, y: 300 })
        compare(pad.background.fill, Theme.panel)
        compare(accent.background.fill, Theme.accentSoft)
    }

    function test_padSinksAndADisabledOneIsFlat() {
        const pad = make(padComponent)
        const depth = pad.background.shadowOffset
        verify(depth >= 2 && depth <= 3)
        mousePress(pad)
        tryCompare(pad.background, "faceY", depth)
        mouseRelease(pad)

        pad.enabled = false
        compare(pad.background.shadowOffset, 0)
        verify(pad.opacity < 1)
    }

    // ---- LinkButton ------------------------------------------------------

    function test_linkIsALinkThatActivatesWithTheKeyboard() {
        const link = make(linkComponent)
        compare(a11y.info(link).role, "Link")
        compare(a11y.info(link).name, "Licences")
        compare(link.contentItem.color, Theme.accent)
        verifyKeysActivate(link)
    }

    // ---- SegControl ------------------------------------------------------

    function test_segmentsAreRadioButtonsInANamedGroup() {
        const seg = make(segComponent, { currentIndex: 1 })
        compare(a11y.info(seg).role, "Grouping")
        compare(a11y.info(seg).name, "Pick")

        const radios = radiosOf(seg)
        compare(radios.length, 3)
        compare(radios.map(function (r) { return a11y.info(r).name }), ["One", "Two", "Three"])
        compare(radios.map(function (r) { return a11y.info(r).checked }), [false, true, false])

        seg.currentIndex = 2
        compare(radios.map(function (r) { return a11y.info(r).checked }), [false, false, true])
    }

    function test_segmentsAreBigEnoughToHit_data() {
        return [
            { tag: "content sized", stretch: false },
            { tag: "stretched",     stretch: true }
        ]
    }

    function test_segmentsAreBigEnoughToHit(data) {
        // A caller asking for short segments still gets 40px ones.
        const seg = make(segComponent, { segHeight: 32, stretch: data.stretch })
        if (data.stretch) seg.width = 360
        wait(50)
        verify(seg.height >= Theme.touchTarget)
        for (const radio of radiosOf(seg)) {
            verify(radio.height >= 40, "segment is " + radio.height + " high")
        }
    }

    function test_onlyTheCurrentSegmentHasTheMarker() {
        const seg = make(segComponent, { currentIndex: 1 })
        const markers = descendants(seg).filter(function (item) { return item.objectName === "segMarker" })
        compare(markers.length, 3)
        compare(markers.map(function (m) { return m.visible }), [false, true, false])
    }

    function test_segmentActivatesWithoutMovingTheSelectionItself() {
        const seg = make(segComponent)
        wait(50)
        const spy = spyOn(seg, "activated")
        const radios = radiosOf(seg)

        mouseClick(radios[2])
        compare(spy.count, 1)
        compare(spy.signalArguments[0][0], 2)
        // The caller owns currentIndex.
        compare(seg.currentIndex, 0)

        radios[0].forceActiveFocus(Qt.TabFocusReason)
        keyClick(Qt.Key_Tab)
        keyClick(Qt.Key_Space)
        compare(spy.count, 2)
        compare(spy.signalArguments[1][0], 1)
        keyClick(Qt.Key_Return)
        compare(spy.count, 3)
        compare(spy.signalArguments[2][0], 1)
    }
}
