// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtTest
import Countdown

TestCase {
    id: testCase
    name: "RoundTimer"
    when: windowShown
    visible: true
    width: 300
    height: 400

    Component { id: timerComponent; RoundTimer {} }
    SignalSpy { id: finishes; signalName: "finished" }

    function cleanup() {
        finishes.target = null
        finishes.clear()
        Motion.reduceSetting = false
        Theme.mode = "system"
        languageManager.setLanguage("en")
    }

    function make(properties) {
        const timer = createTemporaryObject(timerComponent, testCase, properties || {})
        verify(timer !== null)
        finishes.target = timer
        finishes.clear()
        return timer
    }

    function slabs(timer) {
        const repeater = findChild(timer, "slabRepeater")
        const out = []
        for (let i = 0; i < repeater.count; ++i) {
            out.push(repeater.itemAt(i))
        }
        return out
    }

    function test_defaults() {
        const timer = make()
        compare(timer.duration, 30)
        compare(timer.secondsLeft, 30)
        compare(timer.phase, "ready")
        compare(timer.implicitWidth, 52)
        compare(timer.implicitHeight, 360)
        compare(slabs(timer).length, 30)
    }

    function test_secondsAreRoundedUpAndClamped() {
        const timer = make()
        timer.remaining = 16.2
        compare(timer.secondsLeft, 17)
        timer.remaining = -3
        compare(timer.secondsLeft, 0)
        timer.remaining = 99
        compare(timer.secondsLeft, 30)
    }

    function test_phases() {
        const timer = make()
        timer.remaining = 20
        compare(timer.phase, "running")
        timer.remaining = 10
        compare(timer.phase, "urgent")
        timer.remaining = 0.2
        compare(timer.phase, "urgent")
        timer.remaining = 0
        compare(timer.phase, "finished")
    }

    function test_finishedIsSignalledOnce() {
        const timer = make()
        timer.remaining = 1
        compare(finishes.count, 0)
        timer.remaining = 0
        compare(finishes.count, 1)
        timer.remaining = -1
        compare(finishes.count, 1)
    }

    function test_accessibleNameCarriesTheTime() {
        const timer = make()
        timer.remaining = 17
        compare(a11y.info(timer).role, "StaticText")
        compare(a11y.info(timer).name, "17 seconds left")
        timer.remaining = 0
        compare(a11y.info(timer).name, "Time is up")
    }

    function test_announcesAtTenFiveAndZeroOnly() {
        const timer = make()
        timer.remaining = 11
        compare(timer.announcement, "")
        timer.remaining = 10
        compare(timer.announcement, "10 seconds left")
        timer.remaining = 6
        compare(timer.announcement, "10 seconds left")
        timer.remaining = 5
        compare(timer.announcement, "5 seconds left")
        timer.remaining = 0
        compare(timer.announcement, "Time is up")
    }

    function test_numberBoxShowsTheSecondsThenTime() {
        const timer = make()
        const box = findChild(timer, "countBox")
        const text = findChild(timer, "countText")
        timer.remaining = 17
        compare(text.text, "17")
        compare(box.fill, Theme.brightInk)
        timer.remaining = 8
        compare(box.fill, Theme.coral)
        timer.remaining = 0
        compare(text.text, "Time!")
        timer.showCount = false
        verify(!box.visible)
    }

    function test_slabsGoFromTheTopAndKeepTheirZones() {
        const timer = make()
        timer.remaining = 17
        const all = slabs(timer)

        // Top of the column is second 30, bottom is second 1.
        compare(all[0].second, 30)
        compare(all[29].second, 1)
        compare(all.filter(function (s) { return !s.gone }).length, 17)
        compare(all.filter(function (s) { return s.raised }).map(function (s) { return s.second }), [17])
        compare(all[0].zone, "violet")
        compare(all[9].zone, "violet")      // 21
        compare(all[10].zone, "lime")       // 20
        compare(all[19].zone, "lime")       // 11
        compare(all[20].zone, "coral")      // 10
        verify(all[20].stripes.length > 0)  // not colour alone
        compare(all[19].stripes, "")
    }

    function test_fractionsDoNotRebuildTheSlabs() {
        const timer = make()
        timer.remaining = 17
        const before = slabs(timer)
        timer.remaining = 16.75
        timer.remaining = 16.5
        timer.remaining = 12
        const after = slabs(timer)
        for (let i = 0; i < before.length; ++i) {
            verify(before[i] === after[i])
        }
    }

    function test_aSpentSlabTumblesOff() {
        const timer = make()
        timer.remaining = 20
        compare(timer.departing, Motion.enabled)
    }

    function test_thumpsFasterAtTheEnd() {
        const timer = make()
        timer.remaining = 20
        compare(timer.thumping, false)
        timer.remaining = 9
        compare(timer.thumping, Motion.enabled)
        compare(timer.thumpPeriod, Motion.thumpSlow)
        timer.remaining = 5
        compare(timer.thumpPeriod, Motion.thumpFast)
        timer.remaining = 0
        compare(timer.thumping, false)
    }

    // The time still counts down, one slab at a time; nothing moves.
    function test_reducedMotionOnlyRemovesSlabs() {
        Motion.reduceSetting = true
        const timer = make()
        timer.remaining = 9
        compare(timer.thumping, false)
        compare(timer.departing, false)
        compare(slabs(timer).filter(function (s) { return !s.gone }).length, 9)
    }

    function test_lyingDownTheSlabsStandInARowAfterTheNumber() {
        const timer = make({ horizontal: true, width: 300 })
        compare(timer.implicitHeight, 52)
        timer.remaining = 17
        const all = slabs(timer)
        const box = findChild(timer, "countBox")
        const stack = findChild(timer, "stack")

        compare(box.x, 0)
        compare(box.height, timer.height)
        verify(stack.x >= box.width)
        verify(stack.x + stack.width <= timer.width)
        // Second 1 is next to the number, second 30 at the far end, and they go from there.
        compare(all[29].second, 1)
        compare(all[29].x, 0)
        verify(all[0].x > all[29].x)
        verify(all[0].x + all[0].width <= stack.width)
        compare(all.filter(function (s) { return !s.gone }).length, 17)
        // The next to go stands out of the row.
        const next = all[13]
        verify(next.raised)
        verify(next.y < 0 && next.height > stack.height)
        verify(all[20].stripes.length > 0)  // not colour alone
    }

    function test_lyingDownItRunsTheOtherWayWhenMirrored() {
        verify(languageManager.setLanguage("ar"))
        tryCompare(Theme, "mirrored", true)
        const timer = make({ horizontal: true, width: 300 })
        const all = slabs(timer)
        const box = findChild(timer, "countBox")
        const stack = findChild(timer, "stack")
        compare(box.x + box.width, timer.width)
        verify(stack.x + stack.width <= box.x)
        verify(all[29].x > all[0].x, "second 1 is next to the number")
        verify(all[0].x >= 0)
    }

    function test_theLeanFlipsWhenMirrored() {
        const timer = make()
        timer.remaining = 17
        verify(timer.shear < 0)
        const top = slabs(timer)[13]
        verify(top.raised)
        const jut = top.x

        verify(languageManager.setLanguage("ar"))
        tryCompare(Theme, "mirrored", true)
        verify(timer.shear > 0)
        verify(top.x > jut)
    }
}
