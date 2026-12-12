// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Shapes

// A drawn icon, in the Arcade manner: solid, square-cut shapes on a 24x24 grid.
// Drawn rather than typed because the bundled fonts have no arrows or symbols,
// and Android does not reliably fall back to a system font for them.
//
// Decorative: the control that carries the icon supplies the accessible name.
//
// Names: "back", "forward", "backspace", "shuffle", "close", "check",
// "external", "numbers", "letters", "conundrum", "settings", "play", "daily",
// "host", "solve", "home", "pause".
Item {
    id: icon

    property string name: ""
    property color color: Theme.ink
    property int size: 22
    // Flip in right-to-left languages: for icons that point along the reading
    // direction.
    readonly property bool directional: name === "back" || name === "forward" || name === "backspace"

    implicitWidth: size
    implicitHeight: size

    readonly property var paths: ({
        "back": "M12 3 L3 12 L12 21 L12 15 L21 15 L21 9 L12 9 Z",
        "forward": "M12 3 L21 12 L12 21 L12 15 L3 15 L3 9 L12 9 Z",
        "backspace": "M8 4 L23 4 L23 20 L8 20 L1 12 Z M10.4 9.2 L13.2 12 L10.4 14.8 L12.2 16.6 L15 13.8 L17.8 16.6 L19.6 14.8 L16.8 12 L19.6 9.2 L17.8 7.4 L15 10.2 L12.2 7.4 Z",
        "shuffle": "M16 2 L22 7 L16 12 L16 9 L13.5 9 L9 17 L2 17 L2 14 L7 14 L11.5 6 L16 6 Z M16 12 L22 17 L16 22 L16 19 L11.5 19 L10.2 16.6 L11.9 13.6 L13.5 16 L16 16 Z M2 6 L9 6 L10.4 8.4 L8.7 11.4 L7 9 L2 9 Z",
        "close": "M5.6 2.8 L12 9.2 L18.4 2.8 L21.2 5.6 L14.8 12 L21.2 18.4 L18.4 21.2 L12 14.8 L5.6 21.2 L2.8 18.4 L9.2 12 L2.8 5.6 Z",
        "check": "M2 12.5 L5.5 9 L10 13.5 L18.5 5 L22 8.5 L10 20.5 Z",
        "external": "M9 4 L20 4 L20 15 L17 15 L17 9.1 L6.1 20 L4 17.9 L14.9 7 L9 7 Z",
        "numbers": "M3 3 L11 3 L11 11 L3 11 Z M13 3 L21 3 L21 11 L13 11 Z M3 13 L11 13 L11 21 L3 21 Z M13 13 L21 13 L21 21 L13 21 Z",
        "letters": "M9.5 3 L14.5 3 L21 21 L16.8 21 L15.6 17 L8.4 17 L7.2 21 L3 21 Z M9.4 13.6 L14.6 13.6 L12 7.5 Z",
        "conundrum": "M5 8 C5 0 19 0 19 8 C19 12.500 14 12.500 14 16 L10 16 C10 10.500 15 10.500 15 8 C15 5 9 5 9 8 Z M10 18 L14 18 L14 22 L10 22 Z",
        "settings": "M2 4 L13 4 L13 2 L18 2 L18 4 L22 4 L22 7 L18 7 L18 9 L13 9 L13 7 L2 7 Z M2 17 L6 17 L6 15 L11 15 L11 17 L22 17 L22 20 L11 20 L11 22 L6 22 L6 20 L2 20 Z",
        "pause": "M5 3 L10 3 L10 21 L5 21 Z M14 3 L19 3 L19 21 L14 21 Z",
        "home": "M12 2 L22 11 L19 11 L19 21 L14 21 L14 14 L10 14 L10 21 L5 21 L5 11 L2 11 Z",
        "play": "M5 3 L21 12 L5 21 Z",
        "daily": "M3 5 L7 5 L7 2 L10 2 L10 5 L14 5 L14 2 L17 2 L17 5 L21 5 L21 22 L3 22 Z M6 11 L6 19 L18 19 L18 11 Z",
        "host": "M3 3 L11 3 L11 11 L3 11 Z M13 3 L21 3 L21 11 L13 11 Z M3 14 L21 14 L21 21 L3 21 Z",
        "solve": "M3 3 L16 3 L16 12.5 L22 18.500 L18.500 22 L12.500 16 L3 16 Z M7 7 L7 12 L12 12 L12 7 Z"
    })

    Shape {
        width: 24
        height: 24
        anchors.centerIn: parent
        scale: icon.size / 24
        preferredRendererType: Shape.CurveRenderer
        transform: Scale { origin.x: 12; xScale: icon.directional && Theme.mirrored ? -1 : 1 }

        ShapePath {
            strokeWidth: -1
            fillColor: icon.color
            fillRule: ShapePath.OddEvenFill
            PathSvg { path: icon.paths[icon.name] || "" }
        }
    }
}
