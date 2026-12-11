// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// A modal sheet: attached to the bottom and full width where its parent is
// narrow (a phone), centred otherwise. Children are the body, and scroll if
// there is not room for them.
//
//     Sheet { id: help; heading: qsTr("How to play"); Text { ... } }
Dialog {
    id: root

    property string heading: ""
    property string subheading: ""
    property string closeText: qsTr("Close")

    default property alias body: bodyColumn.data

    readonly property bool narrow: !!parent && parent.width < 600
    // How far below its resting place the sheet is, while it slides.
    property real slide: 0

    modal: true
    focus: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    // The rest of the 20px margin is inside the content, so that the scrolling
    // body does not clip focus rings.
    padding: 20 - Theme.focusRingOutset

    width: !parent ? 560 : (narrow ? parent.width : Math.min(560, parent.width - 80))
    // A bottom sheet always leaves a strip above it to tap away on.
    height: parent ? Math.min(implicitHeight, parent.height - (narrow ? Theme.touchTarget : 80))
                   : implicitHeight
    x: parent ? Math.round((parent.width - width) / 2) : 0
    y: (!parent ? 0 : (narrow ? parent.height - height : Math.round((parent.height - height) / 2))) + slide

    // A bottom sheet slides up; a centred one pops.
    enter: Transition {
        NumberAnimation {
            target: root; property: "slide"
            from: root.narrow ? root.height : 0; to: 0
            duration: Motion.slam; easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: root; property: "scale"
            from: root.narrow ? 1 : 0.8; to: 1
            duration: Motion.pop; easing.type: Easing.OutBack; easing.overshoot: Motion.overshoot
        }
    }
    exit: Transition {
        NumberAnimation {
            target: root; property: "slide"
            to: root.narrow ? root.height : 0
            duration: Motion.slam; easing.type: Easing.InCubic
        }
    }

    Overlay.modal: Rectangle { color: Qt.alpha(Theme.shadow, 0.65) }

    background: ArcadeSurface {
        fill: Theme.panel
        shadowOffset: Theme.shadowHero
    }

    // The heading is part of the content, not the Dialog's `header`, so that
    // the close button is certain to come before the body in the Tab chain.
    contentItem: ColumnLayout {
        spacing: 6
        // A popup is not under the page, so it asks for mirroring itself.
        LayoutMirroring.enabled: Theme.mirrored
        LayoutMirroring.childrenInherit: true

        RowLayout {
            Layout.fillWidth: true
            Layout.margins: Theme.focusRingOutset
            spacing: Theme.gap

            ColumnLayout {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                spacing: 2
                Text {
                    visible: root.heading !== ""
                    Layout.fillWidth: true
                    text: root.heading
                    color: Theme.ink
                    font.family: Theme.heading
                    font.pixelSize: Theme.sizeTitle
                    font.weight: Theme.headingWeight
                    font.italic: Theme.leanHeadings
                    font.capitalization: Font.AllUppercase
                    wrapMode: Text.WordWrap
                    horizontalAlignment: Text.AlignLeft
                }
                Text {
                    visible: root.subheading !== ""
                    Layout.fillWidth: true
                    text: root.subheading
                    color: Theme.muted
                    font.family: Theme.sans
                    font.pixelSize: Theme.sizeSmall
                    wrapMode: Text.WordWrap
                    horizontalAlignment: Text.AlignLeft
                }
            }

            Button {
                id: closeButton
                objectName: "sheetClose"
                readonly property real travel: down ? Theme.shadowSmall : 0

                Layout.alignment: Qt.AlignTop
                implicitHeight: Theme.touchTarget
                implicitWidth: Math.max(Theme.touchTarget, implicitContentWidth + leftPadding + rightPadding)
                leftPadding: 14
                rightPadding: 14
                topPadding: 0
                bottomPadding: 0
                text: root.closeText

                focusPolicy: Qt.TabFocus
                Accessible.role: Accessible.Button
                Accessible.name: closeButton.text
                Keys.onReturnPressed: closeButton.clicked()
                Keys.onEnterPressed: closeButton.clicked()
                onClicked: root.close()

                background: ArcadeSurface {
                    fill: Theme.panel
                    shadowOffset: Theme.shadowSmall
                    sunk: closeButton.down
                }
                contentItem: Text {
                    text: closeButton.text
                    color: Theme.ink
                    font.family: Theme.heading
                    font.pixelSize: 18
                    font.weight: Theme.headingWeight
                    font.capitalization: Font.AllUppercase
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    transform: Translate {
                        x: Theme.mirrored ? -closeButton.travel : closeButton.travel
                        y: closeButton.travel
                    }
                }

                FocusRing { controlRadius: Theme.radiusControl }
            }
        }

        Flickable {
            id: scroller
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 0
            implicitHeight: bodyColumn.implicitHeight + 2 * Theme.focusRingOutset
            contentWidth: width
            contentHeight: bodyColumn.implicitHeight + 2 * Theme.focusRingOutset
            boundsBehavior: Flickable.StopAtBounds
            interactive: contentHeight > height
            clip: true
            ScrollBar.vertical: ScrollBar {}

            ColumnLayout {
                id: bodyColumn
                x: Theme.focusRingOutset
                y: Theme.focusRingOutset
                width: scroller.width - 2 * Theme.focusRingOutset
                spacing: Theme.gap
            }
        }
    }
}
