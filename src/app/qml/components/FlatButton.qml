// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick

// The pages' action button: ArcadeButton, secondary unless primary=true.
//
// Some pages put a symbol in `text`: "←" for Backspace, and "↻ " before the
// "Random" labels. The bundled fonts have no such glyphs, so those are drawn as
// icons here; `text` itself is left as the caller set it.
ArcadeButton {
    readonly property bool isBackspace: text === "←"
    readonly property bool isShuffle: text.startsWith("↻ ")

    iconName: isBackspace ? "backspace" : (isShuffle ? "shuffle" : "")
    iconOnly: isBackspace
    label: isShuffle ? text.substring(2) : text
    // The same depth as its neighbours in a row of actions, square or not.
    shadowOffset: Theme.shadowControl
}
