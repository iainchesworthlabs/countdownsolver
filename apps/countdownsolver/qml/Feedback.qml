// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
pragma Singleton
import QtQuick

// Sound and haptics (../DESIGN_SPEC.md, section 6). Screens say what happened,
// Feedback.play("pick"); the C++ `feedbackPlayer` decides what that sounds and
// feels like and honours the two settings.
QtObject {
    id: feedback

    // Seeded from the saved preferences and written back, like Theme.mode.
    property bool sound: preferences ? preferences.soundEnabled : false
    property bool haptics: preferences ? preferences.hapticsEnabled : true
    onSoundChanged: {
        if (preferences && preferences.soundEnabled !== sound) {
            preferences.soundEnabled = sound
        }
    }
    onHapticsChanged: {
        if (preferences && preferences.hapticsEnabled !== haptics) {
            preferences.hapticsEnabled = haptics
        }
    }

    // False on a device with nothing to vibrate. Not readonly, so that a test
    // can stand in for a phone.
    property bool hapticsAvailable: typeof feedbackPlayer !== "undefined" && feedbackPlayer
                                    ? feedbackPlayer.hapticsAvailable : false

    // Every event asked for, whatever the settings say.
    signal played(string event, int level)

    // `event` is one of pick, combine, reject, tick, timeUp, step or exact.
    // `level` is the seconds left for tick, and the zero-based step for step.
    function play(event, level) {
        const value = level === undefined ? 0 : level
        played(event, value)
        if (typeof feedbackPlayer !== "undefined" && feedbackPlayer) {
            feedbackPlayer.play(event, value)
        }
    }

    // A reveal: a step for each line of working, one after another, then
    // "exact" if the answer hit the target.
    function reveal(steps, exact) {
        revealTimer.stop()
        revealTimer.next = 0
        revealTimer.steps = steps
        revealTimer.exact = exact
        revealTimer.advance()
    }

    // The answer being revealed has gone.
    function cancelReveal() {
        revealTimer.stop()
    }

    // The gap between the steps: the stagger the rows arrive with. Written out
    // because Motion.stagger is 0 under reduced motion, and the sounds still
    // need to be told apart.
    readonly property int revealInterval: 70

    property Timer revealTimer: Timer {
        property int next: 0
        property int steps: 0
        property bool exact: false

        interval: feedback.revealInterval
        repeat: true
        onTriggered: advance()

        function advance() {
            if (next < steps) {
                feedback.play("step", next)
                next += 1
            } else if (exact) {
                exact = false
                feedback.play("exact")
            }
            if (next < steps || exact) {
                if (!running) {
                    start()
                }
            } else {
                stop()
            }
        }
    }
}
