// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Single segment of SegControl. A standalone file (not an inline `component`
// block inside SegControl.qml), and deliberately NOT using a `required
// property` fed from the Repeater's `index`/`modelData` at instantiation -
// see git history/PR discussion for the two bugs this works around:
// (1) an inline `component` used as a Repeater delegate with a `required
// property` rendered every instance with the same value; (2) even as a real
// file, a `required property` used to *index into an array* (`options[idx]`)
// silently returned the same (first-instance) element for every delegate,
// while a plain scalar comparison using the same required property (e.g.
// `idx === currentIndex`) worked correctly - something in this project's AOT
// QML compilation specifically miscompiles the array-subscript case. Fix:
// don't declare `chipIndex`/the label as `required property` at all - read
// the Repeater's *implicit* `index`/`modelData` context properties directly,
// the same proven-safe pattern Tile/PadButton delegates already use
// throughout this codebase (SegControl passes `model: seg.options` - the
// array itself - so `modelData` here already *is* the label, no indexing).
Rectangle {
    id: chip
    property var owner
    readonly property bool active: index === owner.currentIndex
    Layout.fillWidth: owner.stretch
    Layout.fillHeight: owner.stretch
    // A ternary can't "leave a property unset" (assigning `undefined` to a
    // numeric property logs "Unable to assign [undefined] to double") - an
    // inactive Binding never assigns at all, same idiom Main.qml already
    // uses for its desktop-only min/max window size Bindings.
    Binding on implicitWidth {
        value: Math.max(Theme.touchTarget, Math.ceil(measure.implicitWidth) + chip.owner.hPadding * 2)
        when: !chip.owner.stretch
    }
    implicitHeight: owner.chipHeight
    radius: owner.segRadius
    // The current segment is the loudest block on the bar: ink with lime text
    // in the light theme, lime with ink text in the dark one.
    color: chip.active ? (Theme.dark ? Theme.lime : Theme.brightInk)
                       : (hit.hovered ? Theme.accentSoft : "transparent")

    // The label's natural width, apart from the drawn Text, which has only the
    // room the segment gives it.
    Text {
        id: measure
        visible: false
        text: modelData
        font: label.font
        Accessible.ignored: true
    }

    Text {
        id: label
        anchors.fill: parent
        anchors.leftMargin: 4
        anchors.rightMargin: 4
        anchors.bottomMargin: marker.height
        anchors.topMargin: marker.height
        text: modelData
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        fontSizeMode: Text.Fit
        minimumPixelSize: 10
        elide: Text.ElideRight
        font.family: Theme.heading
        // The condensed face reads a size smaller than the body face.
        font.pixelSize: chip.owner.pixelSize + 2
        font.weight: Theme.headingWeight
        font.capitalization: Font.AllUppercase
        color: chip.active ? (Theme.dark ? Theme.brightInk : Theme.lime) : Theme.ink
    }

    // A bar under the current segment, so the choice is not shown by colour
    // alone.
    Rectangle {
        id: marker
        objectName: "segMarker"
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 4
        color: Theme.coral
        visible: chip.active
    }

    // The segment's interactive surface: a flat, chrome-less Button laid over
    // the whole chip (the chip itself stays a plain Rectangle, for the reasons
    // in the header comment). It is what makes a segment reachable with Tab,
    // activatable with Space/Enter, announced as a radio button, and able to
    // show a focus ring - none of which the MouseArea it replaced could do.
    Button {
        id: hit
        anchors.fill: parent
        flat: true
        padding: 0
        hoverEnabled: true
        background: Item {}
        contentItem: Item {}

        // Tab reaches it; a click doesn't take keyboard focus (so the page
        // keeps receiving typed keys, as before) and never draws the ring.
        focusPolicy: Qt.TabFocus

        // The segments are one choice among several: radio buttons, with the
        // current one checked, named by their visible label.
        Accessible.role: Accessible.RadioButton
        Accessible.name: label.text
        Accessible.checked: chip.active

        HoverHandler { cursorShape: Qt.PointingHandCursor }

        // Only emit activated() - never assign owner.currentIndex directly.
        // currentIndex is always caller-bound to external state (Theme.mode,
        // AppState.*, a page's view); an imperative write here would
        // permanently sever that binding (QML replaces a property's binding
        // with a static value on any imperative assignment), so currentIndex
        // would stop tracking external state changed by anything other than
        // this control from then on.
        onClicked: chip.owner.activated(index)
        Keys.onReturnPressed: hit.clicked()
        Keys.onEnterPressed: hit.clicked()

        FocusRing { controlRadius: chip.owner.segRadius }
    }
}
