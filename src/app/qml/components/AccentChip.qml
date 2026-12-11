// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick

// A large "best word" chip (LettersPage's "longest word(s)" list).
// Used directly as a Repeater delegate (`model: <array of words>`) reading
// the implicit `modelData` context property - deliberately NOT a `required
// property` assigned at instantiation (`AccentChip { word: modelData }`),
// per the finding in SegChip.qml: a required property fed a value at
// delegate instantiation was found unreliable under this project's AOT QML
// compilation, while the Repeater's own implicit index/modelData context
// properties work correctly everywhere else in this codebase.
Chip {
    tone: "best"
    text: modelData
    implicitHeight: 44
    fontSize: 24
}
