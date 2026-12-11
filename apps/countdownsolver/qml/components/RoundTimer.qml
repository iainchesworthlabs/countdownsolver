// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Shapes

// "The Stack", the round timer: a column of leaning slabs, one per second,
// under a number box. The top slab left juts out; each one that goes tumbles
// away and leaves a dashed ghost. The last `urgentFrom` seconds are coral and
// striped, so the danger does not rely on colour.
//
// It only shows time: whoever owns the round sets `remaining`.
Item {
    id: root

    property int duration: 30
    // Seconds, fractions allowed.
    property real remaining: duration
    property int urgentFrom: 10
    property int criticalFrom: 5
    // The number box above the stack.
    property bool showCount: true

    readonly property int secondsLeft: Math.max(0, Math.min(duration, Math.ceil(remaining)))
    // "ready" | "running" | "urgent" | "finished"
    readonly property string phase: secondsLeft === 0 ? "finished"
                                  : secondsLeft >= duration ? "ready"
                                  : secondsLeft <= urgentFrom ? "urgent"
                                  : "running"

    signal finished()

    // The stack thumps sideways in the urgent phase, twice as often at the end.
    readonly property bool thumping: phase === "urgent" && Motion.enabled
    readonly property int thumpPeriod: secondsLeft <= criticalFrom ? Motion.thumpFast
                                                                   : Motion.thumpSlow
    // A spent slab is on its way off the stack.
    readonly property bool departing: flight.running
    // How far the slabs lean: up toward the end side.
    readonly property real shear: (Theme.mirrored ? 1 : -1) * Math.tan(5 * Math.PI / 180)
    // What was last announced to a screen reader.
    property string announcement: ""

    readonly property string spokenTime: describe(secondsLeft)

    // Which second the flying slab was, and how far through its fall it is.
    property int departedSecond: 0
    property real flightProgress: 0

    property int previousSeconds: 0
    property bool completed: false

    implicitWidth: 52
    implicitHeight: 360

    Accessible.role: Accessible.StaticText
    Accessible.name: spokenTime

    function zoneOf(second) {
        if (second <= urgentFrom) {
            return "coral"
        }
        return second > duration * 2 / 3 ? "violet" : "lime"
    }

    function describe(seconds) {
        return seconds === 0 ? qsTr("Time is up") : qsTr("%1 seconds left").arg(seconds)
    }

    function announce() {
        // From secondsLeft, not spokenTime: this runs while secondsLeft is
        // changing, before bindings that depend on it have caught up.
        announcement = describe(secondsLeft)
        // Qt 6.8 and later.
        if (typeof root.Accessible.announce === "function") {
            root.Accessible.announce(announcement)
        }
    }

    onPhaseChanged: {
        if (completed && phase === "finished") {
            root.finished()
        }
    }

    onSecondsLeftChanged: {
        const before = previousSeconds
        previousSeconds = secondsLeft
        if (!completed) {
            return
        }
        if (secondsLeft > before) {
            // A new round: nothing is falling.
            flight.stop()
            return
        }
        if (Motion.enabled) {
            departedSecond = before
            flight.restart()
        }
        // Only as the clock runs down, a second at a time: a timer set
        // straight to a value makes no sound.
        if (secondsLeft === before - 1) {
            if (secondsLeft === 0) {
                Feedback.play("timeUp")
            } else if (secondsLeft <= urgentFrom) {
                Feedback.play("tick", secondsLeft)
            }
        }
        if (secondsLeft === urgentFrom || secondsLeft === criticalFrom || secondsLeft === 0) {
            announce()
        }
    }

    Component.onCompleted: {
        previousSeconds = secondsLeft
        completed = true
    }

    NumberAnimation {
        id: flight
        target: root
        property: "flightProgress"
        from: 0
        to: 1
        duration: Motion.pop + Motion.shake
    }

    component Slab: Rectangle {
        id: slab

        // "violet" | "lime" | "coral"
        property string zone: "violet"
        property bool raised: false

        // Slanted bars, kept inside the border so nothing needs clipping.
        readonly property string stripes: {
            if (zone !== "coral") {
                return ""
            }
            const edge = border.width
            const bottom = height - edge
            const slant = Math.max(0, bottom - edge) * 0.47
            let path = ""
            for (let x = edge + 3; x + 4 + slant <= width - edge; x += 11) {
                path += "M" + (x + slant) + " " + edge + " L" + (x + slant + 4) + " " + edge
                      + " L" + (x + 4) + " " + bottom + " L" + x + " " + bottom + " Z "
            }
            return path
        }

        color: zone === "coral" ? Theme.coral : zone === "lime" ? Theme.lime : Theme.violet
        border.color: Theme.line
        // Thinner outlines on thin slabs, so the colour still shows.
        border.width: height >= 12 ? (raised ? Theme.outline : Theme.outlineThin)
                                   : (raised ? Theme.outlineThin : 1)
        antialiasing: true

        Loader {
            active: slab.zone === "coral"
            sourceComponent: Shape {
                ShapePath {
                    strokeWidth: -1
                    fillColor: Theme.cream
                    PathSvg { path: slab.stripes }
                }
            }
        }
    }

    component Thump: SequentialAnimation {
        id: beat
        property Item stackItem
        property int period

        loops: Animation.Infinite

        NumberAnimation {
            target: beat.stackItem; property: "thumpScale"
            from: 1; to: 1.16; duration: beat.period * 0.12
        }
        NumberAnimation {
            target: beat.stackItem; property: "thumpScale"
            to: 1; duration: beat.period * 0.23
        }
        PauseAnimation { duration: beat.period * 0.65 }
    }

    // ---- the number box ----------------------------------------------------

    ArcadeSurface {
        id: countBox
        objectName: "countBox"

        readonly property bool hot: root.phase === "urgent" || root.phase === "finished"

        width: root.width
        height: 60
        visible: root.showCount
        fill: hot ? Theme.coral : Theme.brightInk
        shadowColor: hot ? Theme.shadow : Theme.coral

        Text {
            objectName: "countText"
            Accessible.ignored: true
            x: Theme.outline + 1
            y: root.phase === "finished" ? 0 : 4
            width: parent.width - 2 * x
            height: root.phase === "finished" ? parent.height : 36
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: root.phase === "finished" ? qsTr("Time!") : String(root.secondsLeft)
            color: countBox.hot ? Theme.brightInk : Theme.lime
            font.family: root.phase === "finished" ? Theme.heading : Theme.display
            font.pixelSize: 34
            font.weight: Font.Bold
            font.italic: root.phase !== "finished" || Theme.leanHeadings
            fontSizeMode: Text.Fit
            minimumPixelSize: 9
        }

        Text {
            Accessible.ignored: true
            x: Theme.outline + 1
            y: 40
            width: parent.width - 2 * x
            visible: root.phase !== "finished"
            horizontalAlignment: Text.AlignHCenter
            text: qsTr("sec")
            color: countBox.hot ? Theme.brightInk : Theme.cream
            font.family: Theme.sans
            font.pixelSize: 10
            font.weight: Font.Bold
            font.letterSpacing: Theme.labelTracking
            font.capitalization: Font.AllUppercase
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: 7
        }
    }

    // ---- the stack ---------------------------------------------------------

    Item {
        id: stack
        objectName: "stack"

        // One second's share of the height, and the slab drawn in it.
        readonly property real pitch: height / Math.max(1, root.duration)
        readonly property real slabHeight: Math.max(1, pitch - Math.min(3, pitch * 0.3))
        property real thumpScale: 1

        // The margins leave room for the lean.
        y: (root.showCount ? countBox.height + Theme.gap : 0) + 4
        width: root.width
        height: Math.max(0, root.height - y - 4)

        transform: [
            // y' = y + shear * (x - width / 2): the whole stack leans at once,
            // about its middle.
            Matrix4x4 {
                matrix: Qt.matrix4x4(1, 0, 0, 0,
                                     root.shear, 1, 0, -root.shear * stack.width / 2,
                                     0, 0, 1, 0,
                                     0, 0, 0, 1)
            },
            Scale {
                origin.x: stack.width / 2
                xScale: root.thumping ? stack.thumpScale : 1
            }
        ]

        // One Shape for every spent second, rather than one each.
        Shape {
            ShapePath {
                strokeColor: Theme.ghost
                strokeWidth: 1
                strokeStyle: ShapePath.DashLine
                dashPattern: [3, 2]
                fillColor: "transparent"
                PathSvg {
                    path: {
                        const right = stack.width - 0.5
                        let d = ""
                        for (let n = root.secondsLeft + 1; n <= root.duration; ++n) {
                            const top = (root.duration - n) * stack.pitch + 0.5
                            const bottom = top + Math.max(0, stack.slabHeight - 1)
                            d += "M0.5 " + top + " L" + right + " " + top + " L" + right + " " + bottom
                               + " L0.5 " + bottom + " Z "
                        }
                        return d
                    }
                }
            }
        }

        // Top to bottom: the last second is at the bottom. The delegates last as
        // long as the duration does; only their look follows the time.
        Repeater {
            id: slabRepeater
            objectName: "slabRepeater"
            model: root.duration

            delegate: Slab {
                readonly property int second: root.duration - index
                readonly property bool gone: second > root.secondsLeft

                zone: root.zoneOf(second)
                raised: second === root.secondsLeft
                visible: !gone
                // The top slab juts out toward the start side: "you are here".
                width: raised ? stack.width * 1.06 : stack.width
                x: raised ? (stack.width - width) / 2 + (Theme.mirrored ? 5 : -5) : 0
                y: index * stack.pitch
                height: stack.slabHeight
            }
        }

        // The one slab that tumbles away.
        Slab {
            objectName: "departingSlab"
            readonly property int side: Theme.mirrored ? -1 : 1
            readonly property real p: root.flightProgress

            visible: root.departing && Motion.enabled
            zone: root.zoneOf(root.departedSecond)
            width: stack.width
            height: stack.slabHeight
            // Kicked up and to the side, then falls.
            x: side * 90 * p
            y: (root.duration - root.departedSecond) * stack.pitch + 220 * p * p - 100 * p
            rotation: side * 80 * p
            opacity: p < 0.35 ? 1 : (1 - p) / 0.65
        }
    }

    // Two beats rather than one with a changing period: a running animation
    // does not pick up a new duration.
    Thump {
        stackItem: stack
        period: Motion.thumpSlow
        running: root.thumping && root.thumpPeriod === Motion.thumpSlow
    }
    Thump {
        stackItem: stack
        period: Motion.thumpFast
        running: root.thumping && root.thumpPeriod === Motion.thumpFast
    }
}
