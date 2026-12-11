// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
pragma Singleton
import QtQuick

// Arcade motion tokens (../DESIGN_SPEC.md). Every animation in the app takes its
// duration from here, so one flag turns all of them off.
//
// Motion is reduced when either the user asked for it in the app
// (appearance/reduceMotion, off by default) or the operating system says so
// (Qt 6.12's QAccessibilityHints::motionPreference; older Qt reports nothing,
// and only the setting applies).
QtObject {
    // The app's own setting. Seeded from the saved preference and written back,
    // like Theme.mode.
    property bool reduceSetting: preferences ? preferences.reduceMotion : false
    onReduceSettingChanged: {
        if (preferences && preferences.reduceMotion !== reduceSetting) {
            preferences.reduceMotion = reduceSetting
        }
    }

    readonly property bool systemPrefersReduced: {
        const hints = Qt.styleHints.accessibility
        return !!hints && Qt.MotionPreference !== undefined
            && hints.motionPreference === Qt.MotionPreference.ReducedMotion
    }

    readonly property bool reduced: reduceSetting || systemPrefersReduced
    // Gate for anything that moves without carrying information: bursts,
    // shakes, thumps, flying blocks.
    readonly property bool enabled: !reduced

    // A duration in milliseconds, or 0 when motion is reduced.
    function ms(duration) {
        return reduced ? 0 : duration
    }

    // Presses are physical: the control travels into its shadow.
    readonly property int press: ms(60)
    // Things land, they do not fade: use these with Easing.OutBack.
    readonly property int pop: ms(450)
    readonly property int slam: ms(380)
    // Delay between items that arrive one after another.
    readonly property int stagger: ms(70)
    // Delay between the steps of a reveal.
    readonly property int revealStep: ms(550)
    // The short shake for time up, an exact hit and a rejected move.
    readonly property int shake: ms(260)
    readonly property int shakeDistance: 5
    // OutBack overshoot, close to the mock's cubic-bezier(.2, 1.5, .4, 1).
    readonly property real overshoot: 1.7
    // One thump of the timer in its last ten and its last five seconds. Both
    // stay under 3 Hz.
    readonly property int thumpSlow: 1000
    readonly property int thumpFast: 500
}
