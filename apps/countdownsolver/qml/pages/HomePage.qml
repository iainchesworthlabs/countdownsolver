// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// The home screen: one big card for each mode. Phone and tablet held upright stack them; a wide
// window lays Play out beside Daily, Host and Solve (the Arcade mock's home).
//
// A card asks to open its mode through `modeRequested(mode, kind)`: `mode` is "play", "daily",
// "host" or "solve"; `kind` is "numbers", "letters" or "conundrum" when a chip on the Play card was
// chosen, else "".
Item {
    id: root

    signal modeRequested(string mode, string kind)

    readonly property bool wide: Metrics.compactIndex < 0
    readonly property real sideMargin: wide ? 24 : Metrics.headerPadding.side[Metrics.compactIndex]
    // Room for the cards' hard shadows on the side the content scrolls past.
    readonly property int shadowRoom: Theme.shadowPanel

    // Today, and Daily's state, read from the saved data. Refreshed when the data changes and when
    // the screen is shown again (a new day may have arrived).
    // A date to use for today, "YYYY-MM-DD", in place of the device's (for tests).
    property string todayOverride: ""
    property string today: ""
    property bool dailyDone: false
    property int streak: 0
    // The last seven dates, oldest first: { letter, state: "done" | "today" | "missed" }.
    property var week: []

    function parseDate(text) {
        const parts = text.split("-")
        return new Date(Number(parts[0]), Number(parts[1]) - 1, Number(parts[2]))
    }

    function isoOf(date) {
        const pad = n => (n < 10 ? "0" : "") + n
        return date.getFullYear() + "-" + pad(date.getMonth() + 1) + "-" + pad(date.getDate())
    }

    function refresh() {
        today = todayOverride !== "" ? todayOverride : game.today()
        const completed = gameStore.completedDates()
        dailyDone = completed.indexOf(today) >= 0
        streak = gameStore.currentStreak(today)
        const base = parseDate(today)
        const marks = []
        for (let back = 6; back >= 0; --back) {
            const day = new Date(base.getFullYear(), base.getMonth(), base.getDate() - back)
            const done = completed.indexOf(isoOf(day)) >= 0
            marks.push({
                letter: Qt.locale().dayName(day.getDay(), Locale.NarrowFormat),
                state: done ? "done" : back === 0 ? "today" : "missed"
            })
        }
        week = marks
    }

    Component.onCompleted: refresh()
    onVisibleChanged: if (visible) refresh()
    Connections {
        target: gameStore
        function onChanged() { root.refresh() }
    }

    readonly property string dailySummary:
        dailyDone ? qsTr("Done for today. The next set comes at midnight.")
        : qsTr("The same tiles for all players. Today's set is available.")

    // ---- the cards ----

    component PlayCard: ModeCard {
        objectName: "playCard"
        heading: qsTr("Play")
        summary: qsTr("Short rounds. Then the solver helps you.")
        tone: "play"
        headingSize: root.wide ? 150 : 96
        onClicked: root.modeRequested("play", "")

        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            Repeater {
                model: [
                    { kind: "numbers", label: qsTr("Numbers"), icon: "numbers" },
                    { kind: "letters", label: qsTr("Letters"), icon: "letters" },
                    { kind: "conundrum", label: qsTr("Conundrum"), icon: "conundrum" }
                ]
                delegate: ArcadeButton {
                    objectName: "play_" + modelData.kind
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.minimumWidth: 0
                    text: modelData.label
                    // Three buttons share the card: on a narrow one the words alone fit.
                    iconName: root.wide ? modelData.icon : ""
                    fontSize: root.wide ? Theme.sizeBody : 14
                    leftPadding: root.wide ? 16 : 4
                    rightPadding: root.wide ? 16 : 4
                    onClicked: root.modeRequested("play", modelData.kind)
                }
            }
        }
    }

    component DailyCard: ModeCard {
        objectName: "dailyCard"
        heading: qsTr("Daily")
        summary: root.dailySummary
        tone: "daily"
        //: A short date, day and month, as a Qt date format ("24 Dec").
        badgeText: root.today === "" ? "" : root.parseDate(root.today).toLocaleDateString(Qt.locale(), qsTr("d MMM"))
        headingSize: root.wide ? 72 : 48
        onClicked: root.modeRequested("daily", "")

        StreakBadge {
            // Over the empty top of the count's line.
            Layout.topMargin: root.wide ? 0 : -14
            inverted: true
            days: root.streak
            milestone: root.streak < 7 ? 7 : root.streak < 30 ? 30 : 0
        }
        Row {
            objectName: "dailyWeek"
            spacing: 6
            Accessible.ignored: true
            Repeater {
                model: root.week
                delegate: Column {
                    spacing: 3
                    // Each day is a mark and a shape: a tick, a question mark or a dash.
                    ArcadeSurface {
                        width: 30
                        height: 26
                        shadowOffset: 0
                        outlineWidth: Theme.outlineThin
                        outlineColor: Theme.brightInk
                        fill: modelData.state === "done" ? Theme.lime
                              : modelData.state === "today" ? Theme.cream : "transparent"
                        dashed: modelData.state === "missed"
                        Icon {
                            anchors.centerIn: parent
                            visible: modelData.state === "done"
                            name: "check"
                            size: 14
                            color: Theme.brightInk
                        }
                        Text {
                            anchors.centerIn: parent
                            visible: modelData.state === "today"
                            text: "?"
                            font.family: Theme.display
                            font.pixelSize: 16
                            font.weight: Font.Bold
                            color: Theme.brightInk
                        }
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: modelData.letter
                        color: Theme.violetInk
                        font.family: Theme.sans
                        font.pixelSize: 11
                        font.weight: Font.Bold
                    }
                }
            }
        }
    }

    component HostCard: ModeCard {
        objectName: "hostCard"
        heading: qsTr("Host")
        summary: qsTr("A game for 2 to 8 players.")
        tone: "host"
        iconName: "host"
        headingSize: root.wide ? 64 : 48
        onClicked: root.modeRequested("host", "")
    }

    component SolveCard: ModeCard {
        objectName: "solveCard"
        heading: qsTr("Solve")
        summary: qsTr("All the answers, step by step.")
        tone: "solve"
        iconName: "solve"
        headingSize: root.wide ? 64 : 48
        onClicked: root.modeRequested("solve", "")
    }

    // A wide window: Play on the left, Daily above Host and Solve on the right.
    Component {
        id: wideLayout
        RowLayout {
            spacing: 22
            PlayCard {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 11
            }
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 9
                spacing: 22
                DailyCard {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredHeight: 3
                }
                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredHeight: 2
                    spacing: 22
                    HostCard { Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1 }
                    SolveCard { Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1 }
                }
            }
        }
    }

    // Held upright: one card under another, Host and Solve sharing a row.
    Component {
        id: portraitLayout
        ColumnLayout {
            id: portrait
            // The height that shows without scrolling. The cards close up to fit in it, down to
            // what their words need.
            property real room: 0
            readonly property real least: wordmark.implicitHeight + 3 * spacing
                                          + playCard.implicitHeight + dailyCard.implicitHeight + lastRow.least
            height: Math.max(least, Math.min(implicitHeight, room))
            spacing: 12
            // The navigation rail carries the name on a wide window; here it is the heading.
            Text {
                id: wordmark
                objectName: "wordmark"
                Layout.fillWidth: true
                text: qsTr("Countdown Solver")
                color: Theme.ink
                font.family: Theme.heading
                font.pixelSize: 30
                font.weight: Theme.headingWeight
                font.italic: Theme.leanHeadings
                font.capitalization: Font.AllUppercase
                horizontalAlignment: Text.AlignLeft
                elide: Text.ElideRight
                Accessible.role: Accessible.Heading
                Accessible.name: text
            }
            // Each card has a usual height, and grows when its words need more (a long translation,
            // or a script with tall lines).
            PlayCard {
                id: playCard
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: implicitHeight
                Layout.preferredHeight: Math.max(240, implicitHeight)
            }
            DailyCard {
                id: dailyCard
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: implicitHeight
                Layout.preferredHeight: Math.max(270, implicitHeight)
            }
            RowLayout {
                id: lastRow
                readonly property real least: Math.max(hostCard.implicitHeight, solveCard.implicitHeight)
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: least
                Layout.preferredHeight: Math.max(170, least)
                spacing: 18
                HostCard {
                    id: hostCard
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.fillHeight: true
                }
                SolveCard {
                    id: solveCard
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.fillHeight: true
                }
            }
        }
    }

    Flickable {
        id: flick
        anchors.fill: parent
        contentWidth: width
        contentHeight: Math.max(content.y + content.implicitHeight + root.shadowRoom + 8, height)
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

        Item {
            id: content
            x: root.sideMargin
            y: root.wide ? 8 : 12
            width: flick.width - 2 * root.sideMargin - root.shadowRoom
            height: Math.max(implicitHeight, room)
            readonly property real room: flick.height - y - root.shadowRoom - 8
            implicitHeight: root.wide ? 560 : (portraitLoader.item ? portraitLoader.item.height : 0)

            Loader {
                active: root.wide
                anchors.fill: parent
                sourceComponent: wideLayout
            }
            Loader {
                id: portraitLoader
                active: !root.wide
                width: parent.width
                sourceComponent: portraitLayout
                onLoaded: item.room = Qt.binding(() => content.room)
            }
        }
    }
}
