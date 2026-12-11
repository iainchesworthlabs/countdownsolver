// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Shapes

// A game tile: a number (lime), a letter (coral), or a number the player made
// (pink, with an ink corner notch). An empty slot is a dashed ghost outline.
//
// Display only unless `interactive` is set. State is never colour alone: a
// selected tile sinks into its shadow, inverts and gains a ring; a placed one
// becomes a dashed outline.
AbstractButton {
    id: tile

    property string label: ""
    // True for a number, false for a letter.
    property bool   mono: true
    property int    fontSize: 24
    // True while `label` is a not-yet-committed value being typed on the
    // physical keyboard (e.g. the Numbers buffer before Enter/Space commits it).
    property bool   pending: false
    readonly property bool filled: label.length > 0

    // "number" | "letter" | "made"
    property string kind: mono ? "number" : "letter"
    // Whether the tile can be picked: a button with a Tab stop, rather than
    // text to be read.
    property bool interactive: false
    property bool selected: false
    // Already used in the working.
    property bool placed: false
    // The answer has landed.
    property bool revealed: false

    // The first of these that applies: "empty" (no label), "placed" (used up,
    // so nothing else about it matters), "pressed" (held down right now),
    // "revealed", otherwise "idle". `selected` and `pending` are separate: they
    // outlast any one of these.
    readonly property string tileState: !filled ? "empty"
                                      : placed ? "placed"
                                      : (interactive && down) ? "pressed"
                                      : revealed ? "revealed"
                                      : "idle"

    // Empty, used up and not-yet-committed tiles are outlines, not solid pieces.
    readonly property bool outlined: !filled || placed || (pending && !selected)
    readonly property bool inverted: filled && !placed && selected

    // The one-off "landing" when the tile is revealed.
    property real popScale: 1
    readonly property bool popping: popAnimation.running

    function land() {
        if (revealed && Motion.enabled) {
            popAnimation.restart()
        } else {
            popAnimation.stop()
            popScale = 1
        }
    }

    onRevealedChanged: land()
    Component.onCompleted: {
        if (revealed) {
            land()
        }
    }

    // Constant, so that "100" asks a layout for no more room than "7".
    implicitWidth: Theme.touchTarget
    implicitHeight: 56
    padding: 0
    leftPadding: 4
    rightPadding: 4
    topPadding: 2
    bottomPadding: 2

    hoverEnabled: interactive
    // As for every button: reachable with Tab, but a click leaves keyboard
    // focus on the page, which turns typed keys into game input.
    focusPolicy: interactive ? Qt.TabFocus : Qt.NoFocus
    activeFocusOnTab: interactive

    // A display tile is still announced: a screen reader reads the rack or the
    // six numbers tile by tile, and an empty slot as "Empty" rather than as
    // nothing at all.
    Accessible.role: interactive ? Accessible.Button : Accessible.StaticText
    Accessible.name: filled ? label : qsTr("Empty")
    Accessible.description: filled && placed ? qsTr("Used") : ""
    Accessible.focusable: interactive
    Accessible.checkable: interactive
    Accessible.checked: selected

    Keys.onReturnPressed: event => {
        if (tile.interactive) {
            tile.clicked()
        } else {
            event.accepted = false
        }
    }
    Keys.onEnterPressed: event => {
        if (tile.interactive) {
            tile.clicked()
        } else {
            event.accepted = false
        }
    }

    transform: Scale {
        origin.x: tile.width / 2
        origin.y: tile.height / 2
        xScale: tile.popScale
        yScale: tile.popScale
    }

    NumberAnimation {
        id: popAnimation
        target: tile
        property: "popScale"
        from: 0.4
        to: 1
        duration: Motion.pop
        easing.type: Easing.OutBack
        easing.overshoot: Motion.overshoot
    }

    background: ArcadeSurface {
        id: surface
        objectName: "surface"

        fill: !tile.filled || tile.placed ? "transparent"
            : tile.inverted ? Theme.brightInk
            : tile.pending ? Theme.panel
            : tile.revealed ? Theme.lime
            : tile.kind === "made" ? Theme.pink
            : tile.kind === "letter" ? Theme.coral
            : Theme.lime
        outlineColor: tile.pending && !tile.placed ? Theme.accent
                    : !tile.filled ? Theme.ghost
                    : tile.placed ? Theme.muted
                    : Theme.line
        dashed: tile.outlined
        sunk: tile.inverted || tile.tileState === "pressed"

        // The corner notch that marks a made tile, on the end side.
        Loader {
            id: notch
            objectName: "notch"
            readonly property real size: Math.min(18, surface.height * 0.28)

            active: tile.kind === "made" && !tile.outlined && !tile.inverted
            // x, not anchors: the triangle itself has to turn with the side.
            x: Theme.mirrored ? 0 : surface.width - size
            width: size
            height: size
            sourceComponent: Shape {
                ShapePath {
                    strokeWidth: -1
                    fillColor: Theme.brightInk
                    PathSvg {
                        path: "M0 0 L" + notch.size + " 0 L"
                              + (Theme.mirrored ? "0 " : notch.size + " ") + notch.size + " Z"
                    }
                }
            }
        }

        // The selection ring, just outside the face and travelling with it.
        Rectangle {
            objectName: "selectionRing"
            anchors.fill: parent
            anchors.margins: -border.width
            color: "transparent"
            border.width: Theme.outline + 1
            border.color: Theme.coral
            visible: tile.inverted
        }
    }

    contentItem: Text {
        objectName: "labelText"
        Accessible.ignored: true
        text: tile.label
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        color: tile.placed ? Theme.muted
             : tile.inverted ? Theme.lime
             : tile.pending ? Theme.ink
             : Theme.brightInk
        // Barlow Condensed has no Arabic or Hebrew letters; digits are the same
        // in every language.
        font.family: tile.mono || !Theme.rtlScript ? Theme.display : Theme.sans
        font.pixelSize: tile.fontSize
        font.weight: Font.Bold
        font.italic: tile.mono || !Theme.rtlScript
        font.capitalization: tile.mono ? Font.MixedCase : Font.AllUppercase
        // Three and four digits shrink to fit a narrow tile.
        fontSizeMode: Text.Fit
        minimumPixelSize: 8
        transform: Translate { x: surface.faceX; y: surface.faceY }
    }

    HoverHandler {
        enabled: tile.interactive
        cursorShape: Qt.PointingHandCursor
    }

    FocusRing { controlRadius: Theme.radiusControl }
}
