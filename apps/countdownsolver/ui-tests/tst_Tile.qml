// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtTest
import Countdown

TestCase {
    id: testCase
    name: "Tile"
    when: windowShown
    // Items only take focus while visible, and a TestCase is hidden by default.
    visible: true
    width: 400
    height: 300

    Component { id: tileComponent; Tile { width: 80; height: 80 } }
    SignalSpy { id: clicks; signalName: "clicked" }

    function cleanup() {
        clicks.target = null
        clicks.clear()
        Motion.reduceSetting = false
        Theme.mode = "system"
        languageManager.setLanguage("en")
    }

    function make(properties) {
        const tile = createTemporaryObject(tileComponent, testCase, properties || {})
        verify(tile !== null)
        clicks.target = tile
        clicks.clear()
        return tile
    }

    function test_kindFollowsMonoAndSetsTheColour() {
        const number = make({ label: "25" })
        compare(number.kind, "number")
        compare(findChild(number, "surface").fill, Theme.lime)

        const letter = make({ label: "A", mono: false })
        compare(letter.kind, "letter")
        compare(findChild(letter, "surface").fill, Theme.coral)

        const made = make({ label: "675", kind: "made" })
        compare(findChild(made, "surface").fill, Theme.pink)
        verify(findChild(made, "notch").active)
        verify(!findChild(number, "notch").active)
    }

    function test_emptyIsADashedSlotAnnouncedAsEmpty() {
        const tile = make()
        compare(tile.filled, false)
        compare(tile.tileState, "empty")
        verify(findChild(tile, "surface").dashed)
        compare(a11y.info(tile).name, "Empty")
        compare(a11y.info(tile).role, "StaticText")
    }

    function test_displayTileIsTextAndNotATabStop() {
        const tile = make({ label: "7" })
        compare(tile.interactive, false)
        compare(tile.tileState, "idle")
        compare(a11y.info(tile).role, "StaticText")
        compare(a11y.info(tile).name, "7")
        compare(tile.activeFocusOnTab, false)
        compare(tile.focusPolicy, Qt.NoFocus)
    }

    function test_interactiveTileIsAButtonThatSpaceAndEnterPress() {
        const tile = make({ label: "50", interactive: true })
        compare(a11y.info(tile).role, "Button")
        compare(a11y.info(tile).name, "50")
        verify(tile.activeFocusOnTab)

        tile.forceActiveFocus(Qt.TabFocusReason)
        verify(tile.visualFocus)
        keyClick(Qt.Key_Space)
        compare(clicks.count, 1)
        keyClick(Qt.Key_Return)
        compare(clicks.count, 2)
        keyClick(Qt.Key_Enter)
        compare(clicks.count, 3)
    }

    function test_clickDoesNotTakeFocus() {
        const tile = make({ label: "50", interactive: true })
        mouseClick(tile)
        compare(clicks.count, 1)
        verify(!tile.activeFocus)
    }

    function test_pressingSinksTheTile() {
        const tile = make({ label: "5", interactive: true })
        mousePress(tile)
        compare(tile.tileState, "pressed")
        verify(findChild(tile, "surface").sunk)
        mouseRelease(tile)
        compare(tile.tileState, "idle")
        verify(!findChild(tile, "surface").sunk)
    }

    function test_selectedSinksInvertsGainsARingAndIsChecked() {
        const tile = make({ label: "675", interactive: true })
        compare(a11y.info(tile).checked, false)

        tile.selected = true
        const surface = findChild(tile, "surface")
        verify(surface.sunk)
        compare(surface.fill, Theme.brightInk)
        compare(findChild(tile, "labelText").color, Theme.lime)
        verify(findChild(tile, "selectionRing").visible)
        compare(a11y.info(tile).checked, true)
    }

    function test_placedIsADashedOutline() {
        const tile = make({ label: "E", mono: false, placed: true })
        compare(tile.tileState, "placed")
        const surface = findChild(tile, "surface")
        verify(surface.dashed)
        compare(surface.outlineColor, Theme.muted)
        compare(findChild(tile, "labelText").color, Theme.muted)
    }

    function test_pendingIsOutlinedInTheAccent() {
        const tile = make({ label: "10", pending: true })
        const surface = findChild(tile, "surface")
        verify(surface.dashed)
        compare(surface.outlineColor, Theme.accent)
    }

    function test_statePrecedence() {
        const tile = make({ revealed: true, placed: true })
        compare(tile.tileState, "empty")
        tile.label = "A"
        compare(tile.tileState, "placed")
        tile.placed = false
        compare(tile.tileState, "revealed")
    }

    function test_revealedTurnsLimeAndPops() {
        const tile = make({ label: "A", mono: false })
        tile.revealed = true
        compare(findChild(tile, "surface").fill, Theme.lime)
        compare(tile.popping, Motion.enabled)
        tryCompare(tile, "popScale", 1)
    }

    function test_reducedMotionRevealsWithoutPopping() {
        Motion.reduceSetting = true
        const tile = make({ label: "A", mono: false })
        tile.revealed = true
        compare(tile.popping, false)
        compare(tile.popScale, 1)
        compare(tile.tileState, "revealed")
    }

    function test_longNumbersShrinkToFit() {
        const tile = make({ label: "1000", fontSize: 56, width: 50 })
        const text = findChild(tile, "labelText")
        tryVerify(function () { return text.contentWidth <= text.width + 0.5 })
    }

    function test_notchMovesToTheEndSideWhenMirrored() {
        const tile = make({ label: "12", kind: "made" })
        const notch = findChild(tile, "notch")
        verify(notch.x > 0)

        verify(languageManager.setLanguage("ar"))
        tryCompare(Theme, "mirrored", true)
        compare(notch.x, 0)
    }
}
