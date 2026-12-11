// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick

// Small uppercase mono label used for section headers.
Text {
    color: Theme.faint
    font.family: Theme.sans
    font.pixelSize: Theme.sizeLabel
    font.weight: Font.Bold
    font.letterSpacing: Theme.labelTracking
    font.capitalization: Font.AllUppercase
    lineHeight: Theme.tightLine
}
