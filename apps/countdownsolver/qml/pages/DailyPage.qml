// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Countdown

// Daily: today's set of five rounds, the same for everyone playing in the same language, one
// attempt for each date. The set is made from the date (see game.makeDailySet), the rounds are
// played in order through RoundPlayer, and everything is saved as it happens in gameStore, so that a
// closed app carries on where it was and the clock kept running.
//
// What is saved for a date (see GameStore): { date, number, language, version, set: [round maps],
// rounds: [{ kind, startedAt, clock, snapshot, answer, submitted, points, maxPoints, wordLength,
// exact, recorded }] }.
Item {
    id: root

    // A date to use for today, "YYYY-MM-DD" (for the tests).
    property string todayOverride: ""
    property string today: ""
    // The saved record for `today`, or {}.
    property var record: ({})
    // "intro" (not started, or between rounds), "dealing",
    // "round", "result", "review".
    property string phase: "intro"
    property int roundIndex: 0
    property int reviewIndex: -1
    property string error: ""
    property int pendingSet: 0
    // The round being played: held apart from `record`, which is replaced at every save, so that the
    // round on screen is not restarted by saving it.
    property var activeRound: null
    property int activeIndex: -1
    property string activeDate: ""
    property int streak: 0
    property string untilNext: ""
    property bool copied: false
    // The set on screen was finished after its own midnight, so today's is waiting already.
    property bool finishedLate: false

    readonly property var kinds: ["letters", "numbers", "letters", "numbers", "conundrum"]
    readonly property bool inRound: phase === "round"
    readonly property bool wide: Metrics.compactIndex < 0
    readonly property real sideMargin: Metrics.pick(Metrics.headerPadding.side, 24)
    readonly property var rounds: record.rounds ? Array.from(record.rounds) : []
    readonly property var set: record.set ? Array.from(record.set) : []
    readonly property bool started: set.length === 5
    readonly property bool completed: !!record.completed
    readonly property int clockSetting: preferences ? preferences.clockSeconds : 30
    readonly property int maximum: {
        let sum = 0
        for (const r of set) sum += r.type === "letters" ? 2 * r.rackSize : 10
        return sum
    }
    readonly property int total: {
        let sum = 0
        for (const r of rounds) sum += r.points ? r.points : 0
        return sum
    }

    // The share card, for the tests.
    property alias shareCardItem: card

    signal goHome()
    signal openInSolve(var request)

    function kindName(kind) {
        return kind === "numbers" ? qsTr("Numbers") : kind === "letters" ? qsTr("Letters") : qsTr("Conundrum")
    }

    function parseDate(text) {
        const parts = text.split("-")
        return new Date(Number(parts[0]), Number(parts[1]) - 1, Number(parts[2]))
    }

    // The date as it is shown to the player, in full.
    function dateText(text) {
        return parseDate(text).toLocaleDateString(Qt.locale(), Locale.LongFormat)
    }

    // The day and month, short enough for a badge.
    function dayText(text) {
        //: A short date, day and month, as a Qt date format ("24 Dec").
        return text === "" ? "" : parseDate(text).toLocaleDateString(Qt.locale(), qsTr("d MMM"))
    }

    // The points an answer earns, worked out again (for an answer saved before its score was).
    function pointsFor(round, answer) {
        if (round.type === "letters") {
            return answer && answer.word ? game.checkWord(round.rack, answer.word, round.language || "") : { points: 0, length: 0 }
        }
        if (round.type === "numbers") {
            const s = answer ? game.scoreNumbers(round.tiles, round.target, answer.steps || [], answer.answer || 0)
                             : { points: 0, valid: false, distance: 1 }
            return { points: s.points, exact: s.valid && s.distance === 0 }
        }
        return { points: answer && answer.solved ? 10 : 0 }
    }

    // The answers to the conundrum, for the result (empty until they arrive).
    property var conundrumAnswers: []
    property int _answersRequest: 0

    // Fills in the score of any round that was answered but not scored (the app was closed in
    // between), and the statistics with it.
    function settle() {
        let changed = false
        const list = rounds
        for (let i = 0; i < list.length; ++i) {
            const r = list[i]
            if (r.submitted && r.points === undefined) {
                const scored = pointsFor(set[i], r.answer)
                r.points = scored.points
                r.maxPoints = set[i].type === "letters" ? 2 * set[i].rackSize : 10
                r.wordLength = scored.length || 0
                r.exact = !!scored.exact
                changed = true
            }
            if (r.submitted && !r.recorded) {
                r.recorded = true
                gameStore.recordRound({ type: set[i].type, points: r.points, maxPoints: r.maxPoints,
                                        wordLength: r.wordLength || 0, exact: !!r.exact })
                changed = true
            }
        }
        if (changed) save(list)
    }

    function save(list) {
        const copy = Object.assign({}, record)
        copy.rounds = list
        gameStore.saveDaily(copy)
        record = gameStore.dailyRecord(today)
    }

    function updateRound(index, fields) {
        const list = rounds.map(r => Object.assign({}, r))
        while (list.length <= index) list.push({ kind: kinds[list.length] })
        Object.assign(list[index], fields)
        save(list)
    }

    function nextUnfinished() {
        for (let i = 0; i < 5; ++i) {
            if (!rounds[i] || !rounds[i].submitted) return i
        }
        return -1
    }

    function currentDate() {
        return todayOverride !== "" ? todayOverride : game.today()
    }

    // Reads the date and what is saved for it. With `stay`, a set that has been started keeps its
    // date: one started before midnight can be finished after it.
    function refresh(stay) {
        if (!stay || !started) {
            today = currentDate()
        }
        finishedLate = today !== currentDate()
        record = gameStore.dailyRecord(today)
        streak = gameStore.currentStreak(today)
        updateCountdown()
        if (!started) {
            phase = "intro"
            return
        }
        settle()
        streak = gameStore.currentStreak(today)
        const next = nextUnfinished()
        if (next < 0) {
            phase = "result"
            return
        }
        roundIndex = next
        // A round that was started carries on at once, with whatever time is left.
        if (rounds[next] && rounds[next].startedAt) {
            enterRound()
        } else {
            phase = "intro"
        }
    }

    // At midnight the new set replaces what is on screen, but not a set that is being played, the
    // review of one, or the result of one that was finished late.
    function checkDate() {
        if (today === currentDate() || phase === "round" || phase === "review") {
            return
        }
        if ((phase === "intro" && started) || (phase === "result" && finishedLate)) {
            return
        }
        refresh()
    }

    function updateCountdown() {
        const now = new Date()
        const midnight = new Date(now.getFullYear(), now.getMonth(), now.getDate() + 1)
        const minutes = Math.max(1, Math.ceil((midnight - now) / 60000))
        untilNext = qsTr("%1 h %2 min").arg(Math.floor(minutes / 60)).arg(minutes % 60)
    }

    // Starts the date: makes the set, and with it fixes the language for the date.
    function startToday() {
        error = ""
        pendingSet = game.makeDailySet(today)
        phase = "dealing"
    }

    function enterRound() {
        // Already playing this round: nothing to restart.
        if (phase === "round" && activeIndex === roundIndex && activeDate === today) {
            return
        }
        activeIndex = roundIndex
        activeDate = today
        activeRound = set[roundIndex]
        phase = "round"
    }

    // The player starts the round that is next.
    function startRound() {
        updateRound(roundIndex, { kind: kinds[roundIndex], startedAt: Date.now(), clock: clockSetting,
                                  submitted: false })
        enterRound()
    }

    // Ends the round on screen now, as Done does (for the tests).
    function finishNow() {
        player.finishRound()
    }

    function marks() {
        const result = []
        for (let i = 0; i < rounds.length; ++i) {
            const r = rounds[i]
            const points = r.points || 0
            result.push({ kind: kinds[i],
                          state: points <= 0 ? "none" : points >= r.maxPoints ? "full" : "some" })
        }
        return result
    }

    // "": every round used 30 seconds; otherwise the first setting that was not.
    function clockNote() {
        for (const r of rounds) {
            if (r.clock === 60) return qsTr("60 s")
            if (r.clock === 0) return qsTr("no clock")
        }
        return ""
    }

    function shareResult() {
        const text = card.shareText
        card.grabToImage(function (result) {
            const path = shareService.imagePath()
            result.saveToFile(path)
            shareService.share(text, path)
            root.copied = !shareService.usesShareSheet
        })
    }

    Component.onCompleted: refresh()
    // Coming back to a round that has ended, but whose answer is still on screen, leaves it there.
    onVisibleChanged: if (visible && !(phase === "round" && player.phase === "reveal")) refresh(phase === "round")
    // The result gives the answer to the conundrum, for a player who did not see it in the round.
    onPhaseChanged: {
        if (phase === "result") {
            conundrumAnswers = []
            const last = set[4]
            _answersRequest = last ? game.revealConundrum(String(last.scramble), String(last.language || "")) : 0
        }
    }
    onTodayOverrideChanged: checkDate()

    Timer {
        interval: 30000
        repeat: true
        running: root.visible
        onTriggered: {
            root.updateCountdown()
            root.checkDate()
        }
    }

    Connections {
        target: game
        function onFinished(id, result) {
            if (id === root._answersRequest) {
                root._answersRequest = 0
                root.conundrumAnswers = result.answers || []
                return
            }
            if (id !== root.pendingSet) {
                return
            }
            root.pendingSet = 0
            if (!result.ok) {
                root.error = qsTr("The app cannot deal the round.")
                root.phase = "intro"
                return
            }
            if (result.date !== root.today) {
                // Midnight passed while the set was being made. Nobody has seen it.
                root.refresh()
                return
            }
            const fresh = { date: root.today, language: result.language,
                            version: result.version, set: result.rounds, rounds: [] }
            if (!gameStore.saveDaily(fresh)) {
                root.error = qsTr("The app cannot save the Daily set on this device.")
                root.phase = "intro"
                return
            }
            root.record = gameStore.dailyRecord(root.today)
            root.roundIndex = 0
            root.phase = "intro"
        }
    }

    // ---------------------------------------------------------------- before the set, and between rounds
    Flickable {
        id: introFlick
        anchors.fill: parent
        visible: root.phase === "intro" || root.phase === "dealing"
        contentWidth: width
        contentHeight: introColumn.implicitHeight + 2 * root.sideMargin
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        ColumnLayout {
            id: introColumn
            x: root.sideMargin
            y: root.sideMargin / 2
            width: Math.min(introFlick.width - 2 * root.sideMargin - Theme.shadowPanel, 760)
            spacing: Metrics.pick(Metrics.cardSpacing.outer, 18)

            ModeCard {
                objectName: "dailyBanner"
                Layout.fillWidth: true
                // Grows when the words need more than the usual height.
                Layout.preferredHeight: Math.max(230, implicitHeight)
                // A banner, not a button.
                focusPolicy: Qt.NoFocus
                hoverEnabled: false
                Accessible.role: Accessible.StaticText
                heading: qsTr("Daily")
                summary: qsTr("The same tiles for all players. One try each day.")
                tone: "daily"
                badgeText: root.dayText(root.today)
                headingSize: 56
                StreakBadge {
                    inverted: true
                    days: root.streak
                    milestone: root.streak < 7 ? 7 : root.streak < 30 ? 30 : 0
                }
            }

            Text {
                objectName: "dailyError"
                Layout.fillWidth: true
                visible: root.error !== ""
                text: root.error
                color: Theme.ink
                font.family: Theme.sans
                wrapMode: Text.WordWrap
            }

            // Before the date has been started.
            ColumnLayout {
                visible: root.phase === "intro" && !root.started
                Layout.fillWidth: true
                spacing: Theme.gap
                Text {
                    Layout.fillWidth: true
                    text: qsTr("Five rounds: letters, numbers, letters, numbers and a conundrum, up to %1 points. You start each round, and its clock continues if you close the app. You can play today's set one time only.")
                          .arg((solver.dictionariesReady, 4 * game.rackSize() + 30))
                    color: Theme.muted
                    font.family: Theme.sans
                    wrapMode: Text.WordWrap
                    horizontalAlignment: Text.AlignLeft
                }
                ArcadeButton {
                    objectName: "startToday"
                    Layout.fillWidth: true
                    primary: true
                    text: qsTr("Start today's set")
                    onClicked: root.startToday()
                }
            }

            // Between rounds.
            ColumnLayout {
                visible: root.phase === "intro" && root.started
                Layout.fillWidth: true
                spacing: Theme.gap
                ScoreBadge {
                    objectName: "soFar"
                    score: root.total
                    outOf: root.maximum
                    showBlocks: false
                    textColor: Theme.ink
                }
                SectionLabel {
                    text: qsTr("Round %1 of 5").arg(root.roundIndex + 1)
                }
                Text {
                    objectName: "nextRoundKind"
                    Layout.fillWidth: true
                    text: root.kindName(root.kinds[root.roundIndex])
                    color: Theme.ink
                    font.family: Theme.heading
                    font.pixelSize: 48
                    font.weight: Theme.headingWeight
                    font.italic: Theme.leanHeadings
                    font.capitalization: Font.AllUppercase
                    horizontalAlignment: Text.AlignLeft
                }
                ArcadeButton {
                    objectName: "startRound"
                    Layout.fillWidth: true
                    primary: true
                    text: root.clockSetting > 0 ? qsTr("Start the clock") : qsTr("Start")
                    onClicked: root.startRound()
                }
            }

            RowLayout {
                visible: root.phase === "dealing"
                Layout.alignment: Qt.AlignHCenter
                spacing: Theme.gap
                BusyIndicator { running: root.phase === "dealing" }
                Text {
                    objectName: "dailyDealing"
                    text: qsTr("The app makes today's set…")
                    color: Theme.muted
                    font.family: Theme.sans
                }
            }
        }
    }

    // ---------------------------------------------------------------- a round
    RoundPlayer {
        id: player
        anchors.fill: parent
        anchors.margins: root.sideMargin / 2
        visible: root.phase === "round"
        round: root.phase === "round" ? root.activeRound : null
        clockSeconds: root.rounds[root.roundIndex] && root.rounds[root.roundIndex].clock !== undefined
                      ? root.rounds[root.roundIndex].clock : root.clockSetting
        startedAt: root.rounds[root.roundIndex] && root.rounds[root.roundIndex].startedAt
                   ? root.rounds[root.roundIndex].startedAt : 0
        restoreSnapshot: root.rounds[root.roundIndex] ? root.rounds[root.roundIndex].snapshot || null : null
        // The clock of a Daily round keeps running whatever the app does.
        pausable: false
        title: qsTr("Daily · %1 of 5 · %2").arg(root.roundIndex + 1).arg(root.kindName(root.kinds[root.roundIndex]))
        nextText: root.roundIndex + 1 < 5 ? qsTr("Next round") : qsTr("See the result")
        onEdited: (snapshot, startedAt) => root.updateRound(root.roundIndex, { snapshot: snapshot })
        onSubmitted: answer => root.updateRound(root.roundIndex, { answer: answer, submitted: true })
        onScored: summary => {
            const r = root.rounds[root.roundIndex] || {}
            const fields = { points: summary.points, maxPoints: summary.maxPoints,
                             wordLength: summary.wordLength, exact: summary.exact }
            if (!r.recorded) {
                gameStore.recordRound(summary)
                fields.recorded = true
            }
            root.updateRound(root.roundIndex, fields)
            root.streak = gameStore.currentStreak(root.today)
        }
        onNextRequested: root.refresh(true)
        // Leaving only steps away from the screen: the clock keeps running.
        onLeaveRequested: root.goHome()
        onOpenInSolve: request => root.openInSolve(request)
    }

    // ---------------------------------------------------------------- the result
    Flickable {
        id: resultFlick
        anchors.fill: parent
        visible: root.phase === "result"
        contentWidth: width
        contentHeight: resultColumn.implicitHeight + 2 * root.sideMargin
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        ColumnLayout {
            id: resultColumn
            x: root.sideMargin
            y: root.sideMargin / 2
            width: Math.min(resultFlick.width - 2 * root.sideMargin - Theme.shadowPanel, 760)
            spacing: Theme.gap

            ResultBanner {
                objectName: "dailyResult"
                Layout.fillWidth: true
                kicker: qsTr("Daily · %1").arg(root.dayText(root.today))
                value: String(root.total)
                unit: qsTr("out of %1").arg(root.maximum)
                detail: root.finishedLate ? "" : qsTr("Next set in %1.").arg(root.untilNext)
                tone: root.total >= root.maximum * 0.6 ? "success" : "neutral"
                compact: true
                Accessible.role: Accessible.StaticText
                Accessible.name: qsTr("Daily %1. %2 out of %3 points.").arg(root.dateText(root.today)).arg(root.total).arg(root.maximum)
            }

            ColumnLayout {
                objectName: "resultAnswers"
                Layout.fillWidth: true
                visible: root.conundrumAnswers.length > 0
                spacing: 8
                SectionLabel { text: qsTr("Answer to the conundrum") }
                Flow {
                    Layout.fillWidth: true
                    spacing: 8
                    Repeater {
                        model: root.conundrumAnswers
                        delegate: Chip {
                            tone: "best"
                            fontSize: 22
                            implicitHeight: 44
                            text: modelData
                        }
                    }
                }
            }

            StreakBadge {
                objectName: "resultStreak"
                days: root.streak
                milestone: root.streak < 7 ? 7 : root.streak < 30 ? 30 : 0
            }

            SectionLabel { text: qsTr("See a round again") }
            Repeater {
                model: root.rounds.length
                delegate: ArcadeButton {
                    objectName: "reviewRound_" + index
                    Layout.fillWidth: true
                    text: qsTr("%1. %2 · %3 points").arg(index + 1).arg(root.kindName(root.kinds[index])).arg(root.rounds[index].points || 0)
                    iconName: root.kinds[index]
                    onClicked: { root.reviewIndex = index; root.phase = "review" }
                }
            }

            SectionLabel { text: qsTr("Share") }
            ShareCard {
                id: card
                objectName: "shareCard"
                dateText: root.today
                language: (record.language || "en").toUpperCase()
                total: root.total
                maximum: root.maximum
                marks: root.marks()
                streak: root.streak
                clockNote: root.clockNote()
            }
            ArcadeButton {
                objectName: "shareButton"
                Layout.fillWidth: true
                primary: true
                text: shareService.usesShareSheet ? qsTr("Share") : (root.copied ? qsTr("Copied") : qsTr("Copy result"))
                iconName: "external"
                onClicked: root.shareResult()
            }
            ArcadeButton {
                objectName: "dailyHome"
                Layout.fillWidth: true
                text: qsTr("Home")
                onClicked: root.goHome()
            }
        }
    }

    // ---------------------------------------------------------------- review of one round
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: root.sideMargin / 2
        visible: root.phase === "review" && root.reviewIndex >= 0
        spacing: Theme.gap

        ArcadeButton {
            objectName: "reviewBack"
            iconOnly: true
            iconName: "back"
            text: qsTr("Back to the result")
            onClicked: root.phase = "result"
        }
        Loader {
            Layout.fillWidth: true
            Layout.fillHeight: true
            active: root.phase === "review" && root.reviewIndex >= 0
            sourceComponent: {
                const kind = root.kinds[root.reviewIndex]
                return kind === "numbers" ? numbersReview : kind === "conundrum" ? conundrumReview : lettersReview
            }
        }
        Component {
            id: lettersReview
            LettersReveal { round: root.set[root.reviewIndex]; answer: root.rounds[root.reviewIndex].answer
                            onOpenInSolve: text => root.openInSolve({ type: "letters", tiles: [], target: 0, text: text }) }
        }
        Component {
            id: numbersReview
            NumbersReveal { round: root.set[root.reviewIndex]; answer: root.rounds[root.reviewIndex].answer
                            onOpenInSolve: (tiles, target) => root.openInSolve({ type: "numbers", tiles: tiles, target: target, text: "" }) }
        }
        Component {
            id: conundrumReview
            ConundrumReveal { round: root.set[root.reviewIndex]; answer: root.rounds[root.reviewIndex].answer
                              onOpenInSolve: text => root.openInSolve({ type: "conundrum", tiles: [], target: 0, text: text }) }
        }
    }
}
