// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick

// Something for a screen reader to announce without taking focus: the tiles when they are dealt,
// ten seconds left, time up, the result. Draws nothing. Call say(text); the same text said twice
// in a row is still announced.
Item {
    id: region

    property string message: ""
    // Alternates so that an identical message is still a change.
    property bool flip: false

    width: 1
    height: 1

    function say(text) {
        flip = !flip
        message = text
    }

    Accessible.role: Accessible.AlertMessage
    Accessible.name: message + (flip ? "​" : "")
    Accessible.ignored: message === ""
}
