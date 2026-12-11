// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtTest
import Countdown

TestCase {
    name: "Motion"

    function cleanup() {
        Motion.reduceSetting = false
    }

    function test_settingTurnsEveryDurationOff() {
        Motion.reduceSetting = true
        compare(Motion.reduced, true)
        compare(Motion.enabled, false)
        compare(Motion.press, 0)
        compare(Motion.pop, 0)
        compare(Motion.slam, 0)
        compare(Motion.stagger, 0)
        compare(Motion.revealStep, 0)
        compare(Motion.shake, 0)
        compare(Motion.ms(1234), 0)
    }

    function test_withoutTheSettingTheOperatingSystemDecides() {
        Motion.reduceSetting = false
        // Compared against live Qt state, so this passes whatever the machine
        // running it prefers.
        compare(Motion.reduced, Motion.systemPrefersReduced)
        compare(Motion.press, Motion.systemPrefersReduced ? 0 : 60)
        compare(Motion.ms(1234), Motion.systemPrefersReduced ? 0 : 1234)
    }

    function test_theSettingIsSaved() {
        Motion.reduceSetting = true
        compare(preferences.reduceMotion, true)
        compare(appRestart.afterRestart("Motion.reduceSetting"), true)

        Motion.reduceSetting = false
        compare(appRestart.afterRestart("Motion.reduceSetting"), false)
    }

    // The timer's last-seconds thump is the only thing that loops, and it stays
    // under three beats a second.
    function test_thumpStaysUnderThreeHertz() {
        verify(Motion.thumpFast > 1000 / 3)
        verify(Motion.thumpSlow > Motion.thumpFast)
    }
}
