// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Countdown

// Host: one device runs a game for 2 to 8 people in the same room, who need nothing but paper. The
// screen is meant to be mirrored to a TV, so its type is big and its colours high in contrast.
//
// A game is a plan of rounds. In a letters or numbers round one player chooses the tiles, the room
// works on paper against the clock, then each player's claim (a word length or a number, or
// nothing) is entered before any is checked; the best claim is checked first, the host typing the
// word or entering the working (game.scoreHostLetters / scoreHostNumbers say whom to ask next),
// and only the best valid claim scores. A conundrum is a buzz-in. The host can accept a word the
// list lacks and undo the last round. The game is saved after every step and can be resumed. Host
// results never count towards the statistics.
Item {
    id: root

    // "resume" | "setup" | "choose" | "dealing" | "round" | "declare" | "check" | "reveal"
    // | "conundrum" | "final"
    property string phase: "setup"

    // ---- set-up ----
    // The names being edited. Edited in place while typing (so a field is not rebuilt under the
    // cursor) and replaced when a player is added, removed or set from code.
    property var names: [qsTr("Player 1"), qsTr("Player 2")]
    property int nameCount: 2
    // "short" | "full" | "custom"
    property string gameKind: "short"
    property var customPlan: ["letters", "numbers", "letters", "conundrum"]

    // ---- the game ----
    property var players: []
    // The rounds to play, and the plan of the game as set up (a deciding conundrum is appended to
    // `plan` only).
    property var plan: []
    property var basePlan: []
    property int roundIndex: 0
    // How many letters or numbers rounds have been chosen so far: the chooser is turn % players.
    property int turn: 0
    property var scores: []
    // One entry per finished round: { kind, points }.
    property var history: []
    property var round: null
    property bool deciding: false
    // Who may buzz in the conundrum under way.
    property var contenders: []
    property string error: ""
    property int pendingDeal: 0

    // ---- declaring and checking ----
    // What each player typed, and what it means: -1 not entered, 0 nothing, else the claim.
    property var claimTexts: []
    property var claimValues: []
    // Per player: "notYet" | "valid" | "invalid", and the answer they showed.
    property var shown: []
    property var shownAnswers: []
    property var toShow: []
    property int showPos: 0
    // What the last failed check said, for the host.
    property string checkNote: ""
    property bool canAccept: false
    property string pendingWord: ""

    // ---- the result of a round ----
    property var roundPoints: []
    property var bestAnswer: null
    property string revealNote: ""
    property var revealEntries: []

    // ---- the conundrum ----
    property var outPlayers: []
    property int buzzed: -1
    property int winner: -1
    property var tries: []

    property bool pausedByHost: false
    // What gameStore held when the page last went back to its start (for the offer to resume).
    property var savedGame: ({})

    // True from the moment a game is set up until the host is back at the start: the shell hides
    // its navigation so that nothing is left by accident.
    readonly property bool inGame: phase !== "setup" && phase !== "resume"
    readonly property string difficulty: preferences ? preferences.difficulty : "normal"
    readonly property int clockSeconds: preferences ? preferences.clockSeconds : 30
    readonly property string currentKind: plan.length > roundIndex ? plan[roundIndex] : ""
    readonly property bool wide: Metrics.compactIndex < 0
    readonly property real sideMargin: Metrics.pick(Metrics.headerPadding.side, 24)
    readonly property int chooser: players.length > 0 ? turn % players.length : 0
    readonly property string chooserName: players.length > 0 ? players[chooser] : ""
    readonly property int showPlayer: toShow.length > showPos ? toShow[showPos] : -1
    readonly property bool canCheck: {
        if (claimValues.length === 0) return false
        for (const v of claimValues) {
            if (v === -1) return false
        }
        return true
    }
    readonly property var ranking: standings(false)
    readonly property var tiedLeaders: {
        const lead = ranking.filter(e => e.place === 1)
        return lead.length > 1 ? lead.map(e => e.player) : []
    }
    readonly property bool appAway: Qt.application.state === Qt.ApplicationHidden
                                    || Qt.application.state === Qt.ApplicationSuspended
                                    || (Qt.application.state === Qt.ApplicationInactive
                                        && Metrics.formFactor !== FormFactor.desktop)
    readonly property bool clockHeld: pausedByHost || appAway || leaveSheet.visible
                                      || scoresSheet.visible || answerSheet.visible
                                      || (phase === "conundrum" && buzzed >= 0)
    readonly property bool concealed: pausedByHost || appAway
    readonly property int claimMin: round && round.type === "numbers" ? 1 : 3
    readonly property int claimMax: round && round.type === "numbers" ? 9999
                                    : (round && round.rackSize ? round.rackSize
                                       : (round && round.tiles ? round.tiles.length : 9))
    readonly property bool canStart: nameCount >= 2 && nameCount <= 8
                                     && (gameKind !== "custom" || customPlan.length >= 1)
    readonly property string titleText: {
        if (phase === "setup" || phase === "resume") return qsTr("Host")
        if (phase === "final") return qsTr("Final scores")
        return qsTr("Round %1 of %2 · %3").arg(roundIndex + 1).arg(plan.length).arg(kindName(currentKind))
    }
    // Two columns of large rows on a wide screen, one on a phone.
    readonly property bool twoColumns: wide && width >= 900

    property alias leaveSheet: leaveSheet
    property alias confirmLeaveButton: confirmLeave
    property alias scoresSheet: scoresSheet
    property alias answerSheet: answerSheet
    property alias clock: clock

    signal goHome()
    // A reveal asked to open its round in Solve: { type, tiles, target, text }.
    signal openInSolve(var request)

    // ================================================================ helpers

    function kindName(kind) {
        return kind === "numbers" ? qsTr("Numbers") : kind === "letters" ? qsTr("Letters") : qsTr("Conundrum")
    }

    function defaultName(i) {
        return qsTr("Player %1").arg(i + 1)
    }

    function nameOf(i) {
        return i >= 0 && i < players.length ? players[i] : ""
    }

    function planFor(kind) {
        if (kind === "full") {
            return ["letters", "letters", "numbers", "letters", "letters", "numbers", "conundrum"]
        }
        if (kind === "custom") {
            return customPlan.slice()
        }
        return ["letters", "numbers", "letters", "conundrum"]
    }

    function zeros(count, value) {
        const list = []
        for (let i = 0; i < count; ++i) list.push(value === undefined ? 0 : value)
        return list
    }

    function replaced(list, at, value) {
        const copy = Array.from(list)
        copy[at] = value
        return copy
    }

    // The players in rank order: [{ player, name, score, place, delta }]. Equal scores share a
    // place (1, 1, 3). `delta` is this round's points, or -1.
    function standings(withDelta) {
        const list = []
        for (let i = 0; i < players.length; ++i) {
            list.push({
                player: i,
                name: players[i],
                score: i < scores.length ? scores[i] : 0,
                delta: withDelta && i < roundPoints.length ? roundPoints[i] : -1,
                place: 1
            })
        }
        list.sort((a, b) => (b.score - a.score) || (a.player - b.player))
        for (const entry of list) {
            entry.place = 1 + list.filter(other => other.score > entry.score).length
        }
        return list
    }

    function say(text) {
        live.say(text)
    }

    // ================================================================ set-up

    function setName(i, text) {
        names = replaced(names, i, text)
    }

    function editName(i, text) {
        names[i] = text
    }

    function addPlayer() {
        if (nameCount >= 8) {
            return
        }
        const list = Array.from(names).slice(0, nameCount)
        list.push(defaultName(nameCount))
        names = list
        nameCount = list.length
    }

    function removePlayer(i) {
        if (nameCount <= 2 || i < 0 || i >= nameCount) {
            return
        }
        const list = Array.from(names).slice(0, nameCount)
        list.splice(i, 1)
        names = list
        nameCount = list.length
    }

    function chooseGame(kind) {
        gameKind = kind
    }

    function addCustomRound(kind) {
        if (customPlan.length >= 20) {
            return
        }
        customPlan = customPlan.concat([kind])
    }

    function removeCustomRound(i) {
        const list = Array.from(customPlan)
        list.splice(i, 1)
        customPlan = list
    }

    function startGame() {
        if (!canStart) {
            return
        }
        const list = []
        for (let i = 0; i < nameCount; ++i) {
            const typed = String(names[i] === undefined ? "" : names[i]).trim()
            list.push(typed === "" ? defaultName(i) : typed)
        }
        beginGame(list, planFor(gameKind))
    }

    function beginGame(playerNames, kinds) {
        if (gameStore) gameStore.clearHostGame()
        players = playerNames
        basePlan = kinds
        plan = kinds
        roundIndex = 0
        turn = 0
        scores = zeros(playerNames.length)
        history = []
        deciding = false
        beginTurn()
    }

    function playAgain() {
        beginGame(players, basePlan)
    }

    // ================================================================ a turn

    function resetRound() {
        round = null
        error = ""
        claimTexts = []
        claimValues = []
        shown = []
        shownAnswers = []
        toShow = []
        showPos = 0
        checkNote = ""
        canAccept = false
        pendingWord = ""
        roundPoints = []
        bestAnswer = null
        revealNote = ""
        revealEntries = []
        outPlayers = []
        buzzed = -1
        winner = -1
        tries = []
        pausedByHost = false
        clock.stop()
    }

    // The set-up of the round at roundIndex: whose turn to choose, or the conundrum dealt at once.
    function beginTurn() {
        resetRound()
        if (currentKind === "conundrum") {
            contenders = deciding ? tiedLeaders.length > 0 ? tiedLeaders : allPlayers() : allPlayers()
            deal(game.dealConundrum(difficulty))
            saveGame()
            return
        }
        phase = "choose"
        chooserBox.kind = currentKind
        chooserBox.prompt = currentKind === "numbers"
                            ? qsTr("%1 selects the numbers").arg(chooserName)
                            : qsTr("%1 selects the letters").arg(chooserName)
        chooserBox.begin()
        say(chooserBox.prompt)
        saveGame()
    }

    function allPlayers() {
        const list = []
        for (let i = 0; i < players.length; ++i) list.push(i)
        return list
    }

    function deal(id) {
        pendingDeal = id
        phase = "dealing"
    }

    function dealLetters() {
        deal(game.dealLetters(difficulty))
    }

    function dealNumbers(large) {
        deal(game.dealNumbers(large, difficulty))
    }

    function retryDeal() {
        beginTurn()
    }

    function roundDealt(r) {
        round = r
        if (r.type === "conundrum") {
            startConundrum()
        } else {
            startRound()
        }
    }

    // ================================================================ the clock

    function startClock() {
        pausedByHost = false
        if (clockSeconds > 0) {
            clock.start(clockSeconds)
        } else {
            clock.stop()
        }
    }

    function syncClock() {
        if (!clock.running) {
            return
        }
        if (clockHeld) clock.pause()
        else clock.resume()
    }
    onClockHeldChanged: syncClock()

    RoundClock {
        id: clock
        onTimeUp: {
            Feedback.play("timeUp")
            root.say(qsTr("Time is up."))
            if (root.phase === "round") root.beginDeclare()
            else if (root.phase === "conundrum") root.endConundrum()
        }
        onWarning: seconds => root.say(qsTr("%n second(s) left.", "", seconds))
        onSecondsLeftChanged: {
            if (secondsLeft > 0 && secondsLeft <= 10 && running) {
                Feedback.play("tick", secondsLeft)
            }
        }
    }

    // ================================================================ a letters or numbers round

    // Shows the tiles and runs the clock. `r` is the round map (for the tests: any fixed round).
    function startRoundWith(r) {
        if (resetNeeded()) {
            resetRound()
        }
        round = r
        startRound()
    }

    function resetNeeded() {
        return phase === "setup" || phase === "resume"
    }

    function startRound() {
        turn += 1
        phase = "round"
        startClock()
        say(round.type === "numbers"
            ? qsTr("Target %1. Your numbers: %2.").arg(round.target).arg(round.tiles.join(", "))
            : qsTr("Your letters: %1.").arg(round.tiles.join(", ")))
        saveGame()
    }

    // Ends a running round, as the host's Stop does (and time up).
    function stopRound() {
        if (phase !== "round") {
            return
        }
        clock.stop()
        beginDeclare()
    }

    function finishNow() {
        if (phase === "round") stopRound()
        else if (phase === "conundrum") endConundrum()
    }

    function beginDeclare() {
        claimTexts = zeros(players.length, "")
        claimValues = zeros(players.length, -1)
        shown = zeros(players.length, "notYet")
        shownAnswers = zeros(players.length, null)
        toShow = []
        showPos = 0
        checkNote = ""
        phase = "declare"
        say(qsTr("Enter what each player claims."))
        saveGame()
    }

    // ---- declaring ----

    function claimFromText(text) {
        const t = String(text).trim()
        if (!/^[0-9]+$/.test(t)) {
            return -1
        }
        const n = parseInt(t, 10)
        return n >= claimMin && n <= claimMax ? n : -1
    }

    // While typing: the text stays as typed (it is bound to the field), the meaning is derived.
    function editClaim(i, text) {
        claimTexts[i] = text
        claimValues = replaced(claimValues, i, text.trim() === "" ? -1 : claimFromText(text))
    }

    // From code: a claim (a positive number) for player i.
    function declare(i, value) {
        claimTexts = replaced(claimTexts, i, String(value))
        claimValues = replaced(claimValues, i, claimFromText(String(value)))
    }

    function declareNothing(i) {
        if (claimValues[i] === 0) {
            claimTexts = replaced(claimTexts, i, "")
            claimValues = replaced(claimValues, i, -1)
        } else {
            claimTexts = replaced(claimTexts, i, "")
            claimValues = replaced(claimValues, i, 0)
        }
    }

    // ---- checking ----

    function buildClaims() {
        const claims = []
        for (let i = 0; i < players.length; ++i) {
            claims.push({ declared: claimValues[i] > 0 ? claimValues[i] : null, shown: shown[i] })
        }
        return claims
    }

    function checkAnswers() {
        if (!canCheck || (phase !== "declare")) {
            return
        }
        shown = zeros(players.length, "notYet")
        shownAnswers = zeros(players.length, null)
        checkNote = ""
        runCheck()
    }

    function scoreClaims() {
        const claims = buildClaims()
        return round.type === "numbers" ? game.scoreHostNumbers(claims, round.target)
                                        : game.scoreHostLetters(claims)
    }

    // Asks the engine whom to ask next; settles the round when nobody else needs to show.
    function runCheck() {
        const result = scoreClaims()
        const pending = []
        if (!result.settled && result.toShow) {
            for (const p of result.toShow) {
                if (shown[p] === "notYet") pending.push(p)
            }
        }
        if (result.settled || pending.length === 0) {
            settle(Array.from(result.points))
            return
        }
        toShow = pending
        showPos = 0
        phase = "check"
        prepareShow()
        saveGame()
    }

    function prepareShow() {
        canAccept = false
        pendingWord = ""
        wordField.text = ""
        const p = showPlayer
        if (round.type === "numbers") {
            workLoader.active = false
            workLoader.active = true
        } else {
            workLoader.active = false
        }
        say(round.type === "numbers"
            ? qsTr("%1, show your working to get %2.").arg(nameOf(p)).arg(claimValues[p])
            : qsTr("%1, show your word of %n letter(s).", "", claimValues[p]).arg(nameOf(p)))
    }

    function letterCount(word) {
        return Array.from(String(word).normalize("NFD").replace(/[̀-ͯ]/g, "")).length
    }

    function faultText(fault) {
        switch (fault) {
        case "tooShort": return qsTr("Too short: a word must have 3 letters or more.")
        case "notOnRack": return qsTr("It uses a letter that is not on the rack, or it uses a letter too many times.")
        case "notInWordList": return qsTr("It is not in the word list.")
        case "unrecognised": return qsTr("It has a character this language does not use.")
        }
        return qsTr("It is not correct.")
    }

    // The host typed the word the player shows (letters).
    function submitWord(word) {
        const typed = String(word).trim()
        const p = showPlayer
        if (phase !== "check" || p < 0 || typed === "" || round.type !== "letters") {
            return
        }
        const declared = claimValues[p]
        const result = game.checkWord(round.rack, typed)
        if (result.valid && result.length === declared) {
            markShown(p, "valid", { word: typed })
            return
        }
        pendingWord = typed
        canAccept = false
        if (result.valid) {
            checkNote = qsTr("That word has %n letter(s), not %1.", "", result.length).arg(declared)
        } else {
            checkNote = faultText(result.fault)
            canAccept = result.fault === "notInWordList" && letterCount(typed) === declared
        }
        Feedback.play("reject")
        say(checkNote)
    }

    // Host override: the word is not in the list, but the room accepts it.
    function acceptAnyway() {
        const p = showPlayer
        if (phase !== "check" || p < 0 || !canAccept || pendingWord === "") {
            return
        }
        markShown(p, "valid", { word: pendingWord, accepted: true })
    }

    function cannotShow() {
        const p = showPlayer
        if (phase !== "check" || p < 0) {
            return
        }
        markShown(p, "invalid", null)
    }

    // The working the host entered for the player shown (numbers).
    function submitNumbers(answer) {
        const p = showPlayer
        if (phase !== "check" || p < 0 || round.type !== "numbers") {
            return
        }
        const steps = answer && answer.steps ? answer.steps : []
        const value = answer && answer.answer ? Number(answer.answer) : 0
        const result = game.scoreNumbers(round.tiles, round.target, steps, value)
        const ok = result.valid && result.hasAnswer && result.value === claimValues[p]
        if (ok) {
            markShown(p, "valid", { steps: steps, answer: value })
        } else {
            markShown(p, "invalid", null,
                      qsTr("%1's working does not give %2.").arg(nameOf(p)).arg(claimValues[p]))
        }
    }

    function markShown(p, state, answer, note) {
        shown = replaced(shown, p, state)
        shownAnswers = replaced(shownAnswers, p, answer)
        checkNote = note ? note : ""
        say(state === "valid" ? qsTr("%1's answer is correct.").arg(nameOf(p))
                              : qsTr("%1's answer is not correct.").arg(nameOf(p)))
        Feedback.play(state === "valid" ? "exact" : "reject")
        if (showPos + 1 < toShow.length) {
            showPos += 1
            prepareShow()
        } else {
            workLoader.active = false
            runCheck()
        }
    }

    // ---- the result ----

    // The best answer shown among the valid ones (the longest word, or the nearest number).
    function pickBestAnswer() {
        let best = -1
        for (let i = 0; i < players.length; ++i) {
            if (shown[i] !== "valid") continue
            if (best < 0) {
                best = i
            } else if (round.type === "numbers") {
                if (Math.abs(claimValues[i] - round.target) < Math.abs(claimValues[best] - round.target)) best = i
            } else if (claimValues[i] > claimValues[best]) {
                best = i
            }
        }
        if (best >= 0) {
            return shownAnswers[best]
        }
        return round.type === "numbers" ? { steps: [], answer: 0 } : { word: "" }
    }

    function resultSentence(points) {
        const parts = []
        for (let i = 0; i < players.length; ++i) {
            if (points[i] > 0) parts.push(qsTr("%1 scores %n point(s)", "", points[i]).arg(players[i]))
        }
        return parts.length > 0 ? parts.join(". ") + "." : qsTr("No player gets points.")
    }

    // The round is over: add its points, show the standings.
    function settle(points) {
        roundPoints = points
        scores = scores.map((s, i) => s + (points[i] ? points[i] : 0))
        history = history.concat([{ kind: round.type, points: points }])
        if (round.type === "conundrum") {
            bestAnswer = { solved: winner >= 0, words: tries.map(t => t.word) }
            revealNote = winner >= 0 ? qsTr("%1 solved it.").arg(nameOf(winner)) : qsTr("No player solved it.")
        } else {
            bestAnswer = pickBestAnswer()
            if (round.type === "numbers") {
                revealNote = bestAnswer.answer > 0 ? qsTr("Best answer shown: %1.").arg(bestAnswer.answer)
                                                   : qsTr("No answer was correct.")
            } else {
                revealNote = bestAnswer.word && bestAnswer.word !== ""
                             ? qsTr("Best word shown: %1.").arg(String(bestAnswer.word).toUpperCase())
                             : qsTr("No word was correct.")
            }
        }
        revealEntries = standings(true)
        phase = "reveal"
        say(resultSentence(points))
        saveGame()
    }

    // Host override: take the round's points back and return to its declare step (a conundrum
    // starts again).
    function undoRound() {
        if (phase !== "reveal" || history.length === 0) {
            return
        }
        const last = history[history.length - 1]
        scores = scores.map((s, i) => s - (last.points[i] ? last.points[i] : 0))
        history = history.slice(0, history.length - 1)
        roundPoints = []
        bestAnswer = null
        revealNote = ""
        revealEntries = []
        if (last.kind === "conundrum") {
            outPlayers = []
            startConundrum()
        } else {
            shown = zeros(players.length, "notYet")
            shownAnswers = zeros(players.length, null)
            toShow = []
            showPos = 0
            checkNote = ""
            phase = "declare"
            say(qsTr("Round undone. Enter the claims again."))
            saveGame()
        }
    }

    function nextRound() {
        if (phase !== "reveal") {
            return
        }
        if (roundIndex + 1 < plan.length) {
            roundIndex += 1
            beginTurn()
        } else {
            toFinal()
        }
    }

    // ================================================================ the conundrum

    function startConundrum() {
        const out = []
        for (let i = 0; i < players.length; ++i) out.push(contenders.indexOf(i) < 0)
        outPlayers = out
        buzzed = -1
        winner = -1
        tries = []
        checkNote = ""
        phase = "conundrum"
        startClock()
        say(qsTr("Conundrum. Your letters: %1.").arg(round.tiles.join(", ")))
        saveGame()
    }

    // For the tests: a fixed conundrum, with only `who` (default everyone) buzzing.
    function startConundrumWith(r, who) {
        round = r
        contenders = who ? who : allPlayers()
        startConundrum()
    }

    function buzz(i) {
        if (phase !== "conundrum" || pausedByHost || buzzed >= 0 || i < 0 || i >= players.length || outPlayers[i]) {
            return
        }
        buzzed = i
        Feedback.play("pick")
        say(qsTr("%1 buzzed.").arg(players[i]))
        syncClock()
        Qt.callLater(() => conundrumWord.forceActiveFocus())
    }

    function cancelBuzz() {
        if (buzzed < 0) {
            return
        }
        buzzed = -1
        conundrumWord.text = ""
        syncClock()
        root.forceActiveFocus()
    }

    // The host typed the word the player who buzzed said.
    function answerConundrum(word) {
        const typed = String(word).trim()
        const p = buzzed
        if (phase !== "conundrum" || p < 0 || typed === "") {
            return
        }
        tries = tries.concat([{ player: p, word: typed }])
        const result = game.checkConundrum(round.scramble, typed)
        conundrumWord.text = ""
        if (result.correct) {
            winner = p
            buzzed = -1
            Feedback.play("exact")
            endConundrum()
            return
        }
        Feedback.play("reject")
        outPlayers = replaced(outPlayers, p, true)
        buzzed = -1
        say(qsTr("%1 is out of this round.").arg(players[p]))
        if (outPlayers.indexOf(false) < 0) {
            endConundrum()
        } else {
            syncClock()
            root.forceActiveFocus()
        }
    }

    // Someone is right, everyone is out, time is up, or the host ends it.
    function endConundrum() {
        if (phase !== "conundrum") {
            return
        }
        clock.stop()
        buzzed = -1
        const points = zeros(players.length)
        if (winner >= 0) {
            points[winner] = game.maxPoints("conundrum")
        }
        settle(points)
    }

    // ================================================================ the end

    function toFinal() {
        phase = "final"
        if (gameStore) gameStore.clearHostGame()
        const lead = ranking.filter(e => e.place === 1)
        say(lead.length > 1
            ? qsTr("%1 share the first position.").arg(lead.map(e => e.name).join(", "))
            : qsTr("%1 wins with %n point(s).", "", lead[0].score).arg(lead[0].name))
    }

    // Deals one more conundrum among only the players tied for first.
    function playDecider() {
        if (phase !== "final" || tiedLeaders.length < 2) {
            return
        }
        deciding = true
        plan = plan.concat(["conundrum"])
        roundIndex = plan.length - 1
        beginTurn()
    }

    // ================================================================ saving and resuming

    function savedPhase() {
        switch (phase) {
        case "choose":
        case "dealing":
            return "choose"
        case "round":
        case "declare":
        case "check":
            return "declare"
        case "conundrum":
            return "conundrum"
        case "reveal":
            return "reveal"
        }
        return ""
    }

    function saveGame() {
        const saved = savedPhase()
        if (!gameStore || saved === "") {
            return
        }
        gameStore.saveHostGame({
            version: 1,
            phase: saved,
            players: players,
            plan: plan,
            basePlan: basePlan,
            roundIndex: roundIndex,
            turn: turn,
            scores: scores,
            history: history,
            deciding: deciding,
            contenders: contenders,
            round: round,
            claimTexts: claimTexts,
            roundPoints: roundPoints,
            bestAnswer: bestAnswer,
            revealNote: revealNote,
            gameKind: gameKind,
            customPlan: customPlan
        })
    }

    // Whether `value` is a list. (Lists that come back from the saved data are sequences, not JavaScript
    // arrays, so Array.isArray says no to them.)
    function isList(value) {
        return value !== undefined && value !== null && typeof value !== "string"
               && typeof value.length === "number"
    }

    function isResumable(saved) {
        return !!saved && typeof saved.phase === "string" && saved.phase !== ""
               && isList(saved.players) && saved.players.length >= 2
               && isList(saved.plan) && saved.plan.length > 0
               && isList(saved.scores) && saved.scores.length === saved.players.length
    }

    // Back to the start: the offer to resume where a game is saved, otherwise the set-up.
    function resetToStart() {
        // A deal still under way is dropped.
        pendingDeal = 0
        clock.stop()
        pausedByHost = false
        const saved = gameStore ? gameStore.hostGame() : ({})
        savedGame = saved
        phase = isResumable(saved) ? "resume" : "setup"
    }

    function startNew() {
        if (gameStore) gameStore.clearHostGame()
        phase = "setup"
    }

    function resumeGame() {
        const saved = gameStore ? gameStore.hostGame() : ({})
        if (!isResumable(saved)) {
            phase = "setup"
            return
        }
        resetRound()
        players = Array.from(saved.players)
        plan = Array.from(saved.plan)
        basePlan = Array.from(isList(saved.basePlan) ? saved.basePlan : saved.plan)
        roundIndex = saved.roundIndex ? saved.roundIndex : 0
        turn = saved.turn ? saved.turn : 0
        scores = Array.from(saved.scores)
        history = isList(saved.history) ? Array.from(saved.history) : []
        deciding = !!saved.deciding
        contenders = isList(saved.contenders) ? Array.from(saved.contenders) : allPlayers()
        if (saved.gameKind) gameKind = saved.gameKind
        if (isList(saved.customPlan)) customPlan = Array.from(saved.customPlan)
        names = Array.from(saved.players)
        nameCount = saved.players.length
        if (saved.phase === "declare" && saved.round) {
            round = saved.round
            beginDeclare()
            const texts = isList(saved.claimTexts) ? Array.from(saved.claimTexts) : []
            claimTexts = zeros(players.length, "").map((t, i) => texts[i] ? texts[i] : "")
            claimValues = claimTexts.map(t => t.trim() === "" ? -1 : claimFromText(t))
        } else if (saved.phase === "conundrum" && saved.round) {
            round = saved.round
            startConundrum()
        } else if (saved.phase === "reveal" && saved.round) {
            round = saved.round
            roundPoints = isList(saved.roundPoints) ? Array.from(saved.roundPoints) : zeros(players.length)
            bestAnswer = saved.bestAnswer
            revealNote = saved.revealNote ? saved.revealNote : ""
            revealEntries = standings(true)
            phase = "reveal"
        } else {
            beginTurn()
        }
    }

    // ================================================================ leaving

    // The back button: a game asks first (and stays saved); the set-up goes straight home.
    function requestLeave() {
        if (inGame) leaveSheet.open()
        else goHome()
    }

    function leave() {
        resetToStart()
        goHome()
    }

    function finishAndGoHome() {
        if (gameStore) gameStore.clearHostGame()
        phase = "setup"
        goHome()
    }

    // The keyboard's "confirm the current step".
    function confirmStep() {
        if (phase === "declare") {
            if (canCheck) checkAnswers()
        } else if (phase === "reveal") {
            nextRound()
        } else if (phase === "round") {
            stopRound()
        }
    }

    // ================================================================ plumbing

    Component.onCompleted: {
        resetToStart()
        forceActiveFocus()
    }

    focus: true
    Keys.onPressed: event => {
        if (phase === "conundrum" && buzzed < 0 && event.key >= Qt.Key_1 && event.key <= Qt.Key_8) {
            buzz(event.key - Qt.Key_1)
            event.accepted = true
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            confirmStep()
            event.accepted = true
        }
    }

    onPhaseChanged: Qt.callLater(function () {
        if (phase === "declare") {
            const first = declareRepeater.itemAt(0)
            if (first) first.field.forceActiveFocus()
        } else if (phase === "check" && round && round.type === "letters") {
            wordField.forceActiveFocus()
        } else if (phase !== "setup") {
            root.forceActiveFocus()
        }
    })

    Connections {
        target: game
        function onFinished(id, result) {
            if (id !== root.pendingDeal) {
                return
            }
            root.pendingDeal = 0
            if (!result.ok) {
                root.error = qsTr("The app cannot deal the round.")
                return
            }
            root.roundDealt(result)
        }
    }

    LiveRegion { id: live }

    // ================================================================ building blocks

    component HostField: TextField {
        id: field
        implicitHeight: 52
        font.family: Theme.sans
        font.pixelSize: Theme.sizeButton
        color: Theme.ink
        placeholderTextColor: Theme.faint
        selectByMouse: true
        leftPadding: 12
        rightPadding: 12
        horizontalAlignment: Text.AlignLeft
        Accessible.role: Accessible.EditableText
        background: ArcadeSurface {
            fill: Theme.panel
            shadowOffset: Theme.shadowSmall
        }
        FocusRing { controlRadius: Theme.radiusControl }
    }

    component Heading: Text {
        Layout.fillWidth: true
        color: Theme.ink
        font.family: Theme.heading
        font.pixelSize: Metrics.compactIndex < 0 ? Theme.sizeTitleWide : Theme.sizeTitle
        font.weight: Theme.headingWeight
        font.italic: Theme.leanHeadings
        font.capitalization: Font.AllUppercase
        wrapMode: Text.WordWrap
        horizontalAlignment: Text.AlignLeft
        Accessible.role: Accessible.Heading
        Accessible.name: text
    }

    component Note: Text {
        Layout.fillWidth: true
        color: Theme.muted
        font.family: Theme.sans
        font.pixelSize: Theme.sizeBody
        wrapMode: Text.WordWrap
        horizontalAlignment: Text.AlignLeft
    }

    // A scrolling screen: children go in a centred column.
    component Screen: Flickable {
        id: screen
        default property alias body: column.data
        property real maxWidth: 1100

        Layout.fillWidth: true
        Layout.fillHeight: true
        contentWidth: width
        contentHeight: column.implicitHeight + 2 * Theme.focusRingOutset
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar {}

        ColumnLayout {
            id: column
            width: Math.min(screen.width - 2 * Theme.focusRingOutset - Theme.shadowPanel, screen.maxWidth)
            x: Math.max(Theme.focusRingOutset, Math.round((screen.width - width - Theme.shadowPanel) / 2))
            y: Theme.focusRingOutset
            spacing: Theme.gap
        }
    }

    // The tiles (and the target) big for the room. `hidden` shows blanks.
    component RoundBoard: ColumnLayout {
        id: board
        property var round: null
        property int maxTile: 120
        property bool hidden: false
        readonly property var tiles: round && round.tiles ? round.tiles : []
        readonly property bool numbers: !!round && round.type === "numbers"
        readonly property int count: Math.max(tiles.length, 1)
        readonly property real tileSize: Math.max(30, Math.min(maxTile, Math.floor((width - (count - 1) * 8) / count)))

        spacing: Theme.gap
        // Without this a layout grows no wider than its content, and the tiles, which are sized from
        // the width, stay at their smallest.
        Layout.maximumWidth: Number.POSITIVE_INFINITY

        Rectangle {
            visible: board.numbers
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: targetText.implicitWidth + 48
            implicitHeight: targetText.implicitHeight + 8
            color: Theme.violet
            border.width: Theme.outline
            border.color: Theme.line
            Accessible.role: Accessible.StaticText
            Accessible.name: board.hidden ? qsTr("Target hidden") : qsTr("Target %1").arg(board.round ? board.round.target : "")
            Text {
                id: targetText
                objectName: "targetText"
                anchors.centerIn: parent
                text: board.hidden ? "???" : (board.round && board.round.target ? String(board.round.target) : "")
                color: Theme.violetInk
                font.family: Theme.display
                font.pixelSize: Math.max(48, Math.min(Theme.sizeTargetWide, board.tileSize * 1.3))
                font.weight: Theme.headingWeight
                Accessible.ignored: true
            }
        }
        Row {
            objectName: "tileRow"
            Layout.alignment: Qt.AlignHCenter
            spacing: 8
            Accessible.role: Accessible.Grouping
            Accessible.name: board.hidden ? qsTr("Tiles hidden") : qsTr("Tiles: %1").arg(board.tiles.join(", "))
            Repeater {
                model: board.tiles
                delegate: Tile {
                    width: board.tileSize
                    height: width
                    kind: board.numbers ? "number" : "letter"
                    mono: board.numbers
                    fontSize: Math.round(width * (board.numbers ? 0.5 : 0.62))
                    label: board.hidden ? "" : String(modelData)
                    Accessible.ignored: board.hidden
                }
            }
        }
    }

    // ================================================================ the screen

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: root.sideMargin / 2
        spacing: Theme.gap

        // ---- top bar ----
        RowLayout {
            Layout.fillWidth: true
            visible: root.phase !== "resume"
            spacing: Theme.gap

            ArcadeButton {
                objectName: "leaveButton"
                iconOnly: true
                iconName: "back"
                text: qsTr("Leave")
                onClicked: root.requestLeave()
            }
            Text {
                objectName: "hostTitle"
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                Layout.preferredHeight: root.wide ? implicitHeight : Theme.touchTarget
                text: root.titleText
                color: Theme.ink
                font.family: Theme.heading
                font.pixelSize: root.wide ? Theme.sizeTitleWide : Theme.sizeTitle
                font.weight: Theme.headingWeight
                font.italic: Theme.leanHeadings
                font.capitalization: Font.AllUppercase
                // The round and its kind do not fit on one line of a phone beside the buttons.
                wrapMode: Text.WordWrap
                fontSizeMode: Text.Fit
                minimumPixelSize: 12
                verticalAlignment: Text.AlignVCenter
                horizontalAlignment: Text.AlignLeft
                Accessible.role: Accessible.Heading
                Accessible.name: text
            }
            ArcadeButton {
                objectName: "scoresButton"
                // Its label shrinks, so that a long translation leaves room for the title on a phone.
                Layout.maximumWidth: root.wide ? Number.POSITIVE_INFINITY : 108
                visible: root.inGame && root.phase !== "final"
                text: qsTr("Scores")
                onClicked: scoresSheet.open()
            }
            ArcadeButton {
                objectName: "pauseButton"
                visible: (root.phase === "round" || root.phase === "conundrum") && root.clockSeconds > 0
                         && !clock.expired
                iconOnly: true
                iconName: "pause"
                text: qsTr("Pause")
                onClicked: root.pausedByHost = true
            }
        }

        // ---- the offer to resume ----
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.phase === "resume"

            ColumnLayout {
                anchors.centerIn: parent
                width: Math.min(parent.width - 2 * Theme.focusRingOutset, 560)
                spacing: Theme.gap
                Heading {
                    text: qsTr("There is a game to continue")
                    horizontalAlignment: Text.AlignHCenter
                }
                Note {
                    objectName: "resumeSummary"
                    text: {
                        const saved = root.savedGame
                        return saved && saved.players
                               ? qsTr("%n player(s), round %1 of %2.", "", saved.players.length)
                                     .arg((saved.roundIndex ? saved.roundIndex : 0) + 1)
                                     .arg(saved.plan ? saved.plan.length : 0)
                               : ""
                    }
                    horizontalAlignment: Text.AlignHCenter
                }
                ArcadeButton {
                    objectName: "resumeGame"
                    Layout.fillWidth: true
                    primary: true
                    text: qsTr("Continue the game")
                    onClicked: root.resumeGame()
                }
                ArcadeButton {
                    objectName: "startNew"
                    Layout.fillWidth: true
                    text: qsTr("Start a new game")
                    onClicked: root.startNew()
                }
                ArcadeButton {
                    objectName: "resumeHome"
                    Layout.fillWidth: true
                    text: qsTr("Home")
                    onClicked: root.goHome()
                }
            }
        }

        // ---- set-up ----
        Screen {
            id: setupScreen
            maxWidth: 760
            visible: root.phase === "setup"

            SectionLabel { text: qsTr("Players") }
            Repeater {
                id: nameRepeater
                model: root.nameCount
                delegate: RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.gap
                    HostField {
                        objectName: "playerName" + index
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        text: root.names[index] === undefined ? "" : root.names[index]
                        placeholderText: root.defaultName(index)
                        maximumLength: 24
                        Accessible.name: qsTr("Name of player %1").arg(index + 1)
                        onTextEdited: root.editName(index, text)
                    }
                    ArcadeButton {
                        objectName: "removePlayer" + index
                        iconOnly: true
                        iconName: "close"
                        text: qsTr("Remove player %1").arg(index + 1)
                        enabled: root.nameCount > 2
                        onClicked: root.removePlayer(index)
                    }
                }
            }
            ArcadeButton {
                objectName: "addPlayer"
                Layout.fillWidth: true
                text: qsTr("Add a player")
                enabled: root.nameCount < 8
                onClicked: root.addPlayer()
            }
            Note {
                text: qsTr("From 2 to 8 players. They select the tiles one after the other, in this sequence.")
                font.pixelSize: Theme.sizeSmall
            }

            SectionLabel { text: qsTr("The game") }
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.gap
                Repeater {
                    model: ["short", "full", "custom"]
                    delegate: ArcadeButton {
                        objectName: "game" + (modelData === "short" ? "Short" : modelData === "full" ? "Full" : "Custom")
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.minimumWidth: 0
                        primary: root.gameKind === modelData
                        text: modelData === "short" ? qsTr("Short") : modelData === "full" ? qsTr("Full") : qsTr("Custom")
                        Accessible.checkable: true
                        Accessible.checked: root.gameKind === modelData
                        leftPadding: 6
                        rightPadding: 6
                        onClicked: root.chooseGame(modelData)
                    }
                }
            }
            Note {
                objectName: "gameSummary"
                text: root.gameKind === "short"
                      ? qsTr("Four rounds: letters, numbers, letters and a conundrum.")
                      : root.gameKind === "full"
                        ? qsTr("Seven rounds: letters, letters, numbers, letters, letters, numbers and a conundrum.")
                        : qsTr("%n round(s), in the sequence that you select.", "", root.customPlan.length)
            }

            ColumnLayout {
                visible: root.gameKind === "custom"
                Layout.fillWidth: true
                spacing: Theme.gap
                Flow {
                    objectName: "customList"
                    Layout.fillWidth: true
                    spacing: Theme.gap
                    Repeater {
                        model: root.customPlan
                        delegate: ArcadeButton {
                            objectName: "customRound" + index
                            fontSize: Theme.sizeBody
                            iconName: modelData
                            text: qsTr("%1. %2").arg(index + 1).arg(root.kindName(modelData))
                            Accessible.name: qsTr("Remove round %1, %2").arg(index + 1).arg(root.kindName(modelData))
                            onClicked: root.removeCustomRound(index)
                        }
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.gap
                    Repeater {
                        model: ["letters", "numbers", "conundrum"]
                        delegate: ArcadeButton {
                            objectName: "customAdd" + (modelData === "letters" ? "Letters" : modelData === "numbers" ? "Numbers" : "Conundrum")
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            Layout.minimumWidth: 0
                            fontSize: Theme.sizeBody
                            leftPadding: 6
                            rightPadding: 6
                            enabled: root.customPlan.length < 20
                            text: qsTr("Add %1").arg(root.kindName(modelData))
                            onClicked: root.addCustomRound(modelData)
                        }
                    }
                }
                Note {
                    text: qsTr("From 1 to 20 rounds. Tap a round to remove it.")
                    font.pixelSize: Theme.sizeSmall
                }
            }

            SectionLabel { text: qsTr("Clock") }
            SegControl {
                objectName: "clockChoice"
                Layout.fillWidth: true
                stretch: true
                accessibleName: qsTr("Clock")
                options: [qsTr("30 seconds"), qsTr("60 seconds"), qsTr("No clock")]
                currentIndex: root.clockSeconds === 60 ? 1 : root.clockSeconds === 0 ? 2 : 0
                onActivated: index => { if (preferences) preferences.clockSeconds = [30, 60, 0][index] }
            }
            SectionLabel { text: qsTr("Difficulty") }
            SegControl {
                objectName: "difficulty"
                Layout.fillWidth: true
                stretch: true
                accessibleName: qsTr("Difficulty")
                options: [qsTr("Easy"), qsTr("Normal"), qsTr("Hard")]
                currentIndex: ["easy", "normal", "hard"].indexOf(root.difficulty)
                onActivated: index => { if (preferences) preferences.difficulty = ["easy", "normal", "hard"][index] }
            }

            ArcadeButton {
                objectName: "startGame"
                Layout.fillWidth: true
                primary: true
                text: qsTr("Start the game")
                iconName: "play"
                enabled: root.canStart
                onClicked: root.startGame()
            }
            Item { Layout.preferredHeight: 4 }
        }

        // ---- choosing the tiles ----
        Screen {
            maxWidth: 760
            visible: root.phase === "choose"

            HostChooser {
                id: chooserBox
                Layout.fillWidth: true
                onRackComplete: r => { root.round = r; root.startRound() }
                onDealLettersRequested: root.dealLetters()
                onDealNumbersRequested: large => root.dealNumbers(large)
            }
        }

        // ---- dealing ----
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.phase === "dealing"
            spacing: Theme.gap

            Item { Layout.fillHeight: true }
            BusyIndicator {
                Layout.alignment: Qt.AlignHCenter
                running: root.phase === "dealing" && root.error === ""
            }
            Text {
                objectName: "dealingLabel"
                Layout.alignment: Qt.AlignHCenter
                text: root.error === "" ? qsTr("Dealing…") : root.error
                color: root.error === "" ? Theme.muted : Theme.ink
                font.family: Theme.sans
                font.pixelSize: Theme.sizeBody
                wrapMode: Text.WordWrap
                horizontalAlignment: Text.AlignHCenter
            }
            ArcadeButton {
                objectName: "retryDeal"
                Layout.alignment: Qt.AlignHCenter
                visible: root.error !== ""
                text: qsTr("Try again")
                onClicked: root.retryDeal()
            }
            Item { Layout.fillHeight: true }
        }

        // ---- the round: tiles for the room, the clock running ----
        // The timer stands beside the tiles, or lies above them on a phone held upright.
        GridLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.phase === "round"
            columnSpacing: Theme.gap
            rowSpacing: Theme.gap

            Item {
                Layout.row: 1
                Layout.column: 0
                Layout.fillWidth: true
                Layout.fillHeight: true

                ColumnLayout {
                    anchors.fill: parent
                    spacing: Theme.gap * 2
                    Item { Layout.fillHeight: true }
                    RoundBoard {
                        objectName: "roundBoard"
                        Layout.fillWidth: true
                        round: root.phase === "round" ? root.round : null
                        maxTile: root.wide ? 130 : 80
                        hidden: root.concealed
                    }
                    Note {
                        objectName: "noClockNote"
                        visible: root.clockSeconds === 0
                        text: qsTr("No clock. Press Stop when all the players are prepared.")
                        horizontalAlignment: Text.AlignHCenter
                    }
                    ArcadeButton {
                        objectName: "stopRound"
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: Math.min(parent.width, 360)
                        primary: true
                        text: qsTr("Stop")
                        onClicked: root.stopRound()
                    }
                    Item { Layout.fillHeight: true }
                }

                Rectangle {
                    objectName: "pauseOverlay"
                    anchors.fill: parent
                    visible: root.pausedByHost && root.phase === "round"
                    color: Theme.bg
                    border.width: Theme.outline
                    border.color: Theme.line
                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: Theme.gap
                        Text {
                            text: qsTr("Paused")
                            color: Theme.ink
                            font.family: Theme.heading
                            font.pixelSize: 48
                            font.weight: Theme.headingWeight
                            font.italic: Theme.leanHeadings
                            font.capitalization: Font.AllUppercase
                            Layout.alignment: Qt.AlignHCenter
                        }
                        ArcadeButton {
                            objectName: "resumeButton"
                            primary: true
                            text: qsTr("Continue")
                            Layout.alignment: Qt.AlignHCenter
                            onClicked: root.pausedByHost = false
                        }
                    }
                }
            }

            RoundTimer {
                objectName: "roundTimer"
                visible: root.clockSeconds > 0
                horizontal: Metrics.timerAbove
                Layout.row: horizontal ? 0 : 1
                Layout.column: horizontal ? 0 : 1
                Layout.fillWidth: horizontal
                Layout.fillHeight: !horizontal
                Layout.preferredWidth: root.wide ? 96 : 56
                duration: root.clockSeconds
                remaining: clock.remaining
                showCount: true
            }
        }

        // ---- declaring ----
        Screen {
            maxWidth: 900
            visible: root.phase === "declare"

            Heading { text: qsTr("What are the claims?") }
            Note {
                text: root.round && root.round.type === "numbers"
                      ? qsTr("Enter the number that each player claims (1 to 9999), or Nothing. You can check the answers when all the players have a claim.")
                      : qsTr("Enter the length of the word that each player claims (3 to %1), or Nothing. You can check the answers when all the players have a claim.").arg(root.claimMax)
            }
            RoundBoard {
                Layout.fillWidth: true
                round: root.phase === "declare" ? root.round : null
                maxTile: root.wide ? 72 : 44
            }
            Repeater {
                id: declareRepeater
                model: root.players.length
                delegate: RowLayout {
                    id: declareRow
                    property alias field: claimField
                    Layout.fillWidth: true
                    spacing: Theme.gap
                    Text {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        text: root.players[index]
                        color: Theme.ink
                        font.family: Theme.heading
                        font.pixelSize: root.wide ? 32 : 24
                        font.weight: Theme.headingWeight
                        elide: Text.ElideRight
                        horizontalAlignment: Text.AlignLeft
                        Accessible.ignored: true
                    }
                    HostField {
                        id: claimField
                        objectName: "declare" + index
                        Layout.preferredWidth: root.wide ? 160 : 96
                        text: root.claimTexts[index] === undefined ? "" : root.claimTexts[index]
                        placeholderText: root.claimValues[index] === 0 ? qsTr("Nothing") : "—"
                        inputMethodHints: Qt.ImhDigitsOnly
                        maximumLength: 4
                        validator: IntValidator { bottom: 0; top: 9999 }
                        horizontalAlignment: Text.AlignHCenter
                        Accessible.name: root.round && root.round.type === "numbers"
                                         ? qsTr("%1: number claimed").arg(root.players[index])
                                         : qsTr("%1: letters in the word").arg(root.players[index])
                        onTextEdited: root.editClaim(index, text)
                        onAccepted: {
                            if (root.canCheck) root.checkAnswers()
                            else claimField.nextItemInFocusChain().forceActiveFocus(Qt.TabFocusReason)
                        }
                    }
                    ArcadeButton {
                        objectName: "declareNothing" + index
                        primary: root.claimValues[index] === 0
                        text: qsTr("Nothing")
                        fontSize: Theme.sizeBody
                        leftPadding: 8
                        rightPadding: 8
                        Accessible.name: qsTr("%1: nothing").arg(root.players[index])
                        Accessible.checkable: true
                        Accessible.checked: root.claimValues[index] === 0
                        onClicked: root.declareNothing(index)
                    }
                }
            }
            ArcadeButton {
                objectName: "checkAnswers"
                Layout.fillWidth: true
                primary: true
                text: qsTr("Check answers")
                iconName: "check"
                enabled: root.canCheck
                onClicked: root.checkAnswers()
            }
            Item { Layout.preferredHeight: 4 }
        }

        // ---- checking: each player who must show their answer ----
        Screen {
            maxWidth: 900
            visible: root.phase === "check"

            Heading {
                objectName: "checkHeading"
                text: root.showPlayer >= 0 ? qsTr("%1 shows their answer").arg(root.nameOf(root.showPlayer)) : ""
            }
            Note {
                objectName: "checkClaim"
                text: root.showPlayer < 0 || !root.round ? ""
                      : root.round.type === "numbers"
                        ? qsTr("They said %1. Enter their working, step by step.").arg(root.claimValues[root.showPlayer])
                        : qsTr("They said %n letter(s). Type the word they show.", "", root.claimValues[root.showPlayer])
            }
            Note {
                objectName: "checkProgress"
                visible: root.toShow.length > 1
                text: qsTr("Answer %1 of %2 at this claim.").arg(root.showPos + 1).arg(root.toShow.length)
                font.pixelSize: Theme.sizeSmall
            }
            RoundBoard {
                Layout.fillWidth: true
                round: root.phase === "check" ? root.round : null
                maxTile: root.wide ? 72 : 44
            }
            Text {
                objectName: "checkNote"
                Layout.fillWidth: true
                visible: root.checkNote !== ""
                text: root.checkNote
                color: Theme.ink
                font.family: Theme.sans
                font.pixelSize: Theme.sizeBody
                font.weight: Font.Bold
                wrapMode: Text.WordWrap
                horizontalAlignment: Text.AlignLeft
                Accessible.role: Accessible.StaticText
                Accessible.name: text
            }

            // letters: the host types the word
            ColumnLayout {
                visible: !!root.round && root.round.type === "letters"
                Layout.fillWidth: true
                spacing: Theme.gap
                HostField {
                    id: wordField
                    objectName: "wordField"
                    Layout.fillWidth: true
                    placeholderText: qsTr("The word")
                    inputMethodHints: Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase | Qt.ImhLatinOnly
                    font.capitalization: Font.AllUppercase
                    Accessible.name: qsTr("The word shown")
                    onTextEdited: { root.canAccept = false; root.checkNote = "" }
                    onAccepted: root.submitWord(text)
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.gap
                    ArcadeButton {
                        objectName: "checkWord"
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        primary: true
                        text: qsTr("Check the word")
                        enabled: wordField.text.trim() !== ""
                        onClicked: root.submitWord(wordField.text)
                    }
                    ArcadeButton {
                        objectName: "acceptAnyway"
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        visible: root.canAccept
                        text: qsTr("Accept the answer")
                        onClicked: root.acceptAnyway()
                    }
                }
            }

            // numbers: the working, entered step by step
            Loader {
                id: workLoader
                objectName: "workLoader"
                Layout.fillWidth: true
                Layout.preferredHeight: root.wide ? 560 : 520
                active: false
                visible: active && !!root.round && root.round.type === "numbers"
                sourceComponent: NumbersEntry { }
                onLoaded: item.round = Qt.binding(() => root.round)
            }
            Connections {
                target: workLoader.item
                ignoreUnknownSignals: true
                function onDoneRequested() { workLoader.item.finish() }
                function onAnswerReady(answer) { root.submitNumbers(answer) }
            }

            ArcadeButton {
                objectName: "cannotShow"
                Layout.fillWidth: true
                text: qsTr("Cannot show it")
                onClicked: root.cannotShow()
            }
            Item { Layout.preferredHeight: 4 }
        }

        // ---- the result of a round, and the standings ----
        Screen {
            maxWidth: 1300
            visible: root.phase === "reveal"

            Heading {
                objectName: "revealHeading"
                text: qsTr("Round %1 scores").arg(root.roundIndex + 1)
            }
            Note {
                objectName: "revealNote"
                text: root.revealNote
                font.pixelSize: root.wide ? Theme.sizeButton : Theme.sizeBody
            }
            HostScoreboard {
                objectName: "revealBoard"
                Layout.fillWidth: true
                entries: root.revealEntries
                twoColumns: root.twoColumns
                compact: !root.wide
            }
            Flow {
                Layout.fillWidth: true
                spacing: Theme.gap
                ArcadeButton {
                    objectName: "showAnswer"
                    text: root.round && root.round.type === "conundrum" ? qsTr("Show the answer")
                                                                           : qsTr("Show the best answer")
                    onClicked: answerSheet.open()
                }
                ArcadeButton {
                    objectName: "undoRound"
                    text: qsTr("Undo this round")
                    enabled: root.history.length > 0
                    onClicked: root.undoRound()
                }
                ArcadeButton {
                    objectName: "nextRound"
                    primary: true
                    iconName: "forward"
                    text: root.roundIndex + 1 < root.plan.length ? qsTr("Next round") : qsTr("See results")
                    onClicked: root.nextRound()
                }
            }
            Item { Layout.preferredHeight: 4 }
        }

        // ---- the conundrum ----
        GridLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.phase === "conundrum"
            columnSpacing: Theme.gap
            rowSpacing: Theme.gap

            Screen {
                Layout.row: 1
                Layout.column: 0
                maxWidth: 1100

                RoundBoard {
                    objectName: "conundrumBoard"
                    Layout.fillWidth: true
                    round: root.phase === "conundrum" ? root.round : null
                    maxTile: root.wide ? 120 : 64
                    hidden: root.concealed
                }
                Note {
                    visible: root.buzzed < 0
                    text: root.clockSeconds === 0
                          ? qsTr("No clock. Press a name or its number key (1 to %1) to buzz.").arg(root.players.length)
                          : qsTr("Press your name, or its number key (1 to %1), to buzz.").arg(root.players.length)
                    horizontalAlignment: Text.AlignHCenter
                }

                ArcadeButton {
                    objectName: "resumeConundrum"
                    Layout.alignment: Qt.AlignHCenter
                    visible: root.pausedByHost && root.phase === "conundrum"
                    primary: true
                    text: qsTr("Continue")
                    onClicked: root.pausedByHost = false
                }

                // Who buzzed: the host types the word that was said.
                ColumnLayout {
                    objectName: "buzzPanel"
                    visible: root.buzzed >= 0
                    Layout.fillWidth: true
                    spacing: Theme.gap
                    Heading {
                        objectName: "buzzedHeading"
                        text: qsTr("%1 buzzed").arg(root.nameOf(root.buzzed))
                    }
                    HostField {
                        id: conundrumWord
                        objectName: "conundrumWord"
                        Layout.fillWidth: true
                        placeholderText: qsTr("The word they say")
                        inputMethodHints: Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase | Qt.ImhLatinOnly
                        font.capitalization: Font.AllUppercase
                        Accessible.name: qsTr("The word said")
                        onAccepted: root.answerConundrum(text)
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.gap
                        ArcadeButton {
                            objectName: "submitConundrum"
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            primary: true
                            text: qsTr("Check the word")
                            enabled: conundrumWord.text.trim() !== ""
                            onClicked: root.answerConundrum(conundrumWord.text)
                        }
                        ArcadeButton {
                            objectName: "cancelBuzz"
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            text: qsTr("Cancel")
                            onClicked: root.cancelBuzz()
                        }
                    }
                }

                GridLayout {
                    objectName: "buzzGrid"
                    visible: root.buzzed < 0
                    Layout.fillWidth: true
                    columns: root.wide ? Math.min(4, Math.max(2, root.players.length)) : 2
                    columnSpacing: Theme.gap + Theme.shadowControl
                    rowSpacing: Theme.gap + Theme.shadowControl
                    Repeater {
                        model: root.players.length
                        delegate: ArcadeButton {
                            objectName: "buzz" + index
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            Layout.minimumWidth: 0
                            Layout.preferredHeight: root.wide ? 88 : 72
                            enabled: !root.outPlayers[index] && root.buzzed < 0 && !root.pausedByHost
                            fontSize: root.wide ? 28 : 20
                            text: root.outPlayers[index] ? qsTr("%1 (out)").arg(root.players[index])
                                                         : qsTr("%1  [%2]").arg(root.players[index]).arg(index + 1)
                            Accessible.name: root.outPlayers[index]
                                             ? qsTr("%1, out of this round").arg(root.players[index])
                                             : qsTr("Buzz: %1, key %2").arg(root.players[index]).arg(index + 1)
                            onClicked: root.buzz(index)
                        }
                    }
                }
                ArcadeButton {
                    objectName: "endRound"
                    Layout.fillWidth: true
                    visible: root.clockSeconds === 0 && root.buzzed < 0
                    text: qsTr("End round")
                    onClicked: root.endConundrum()
                }
                Item { Layout.preferredHeight: 4 }
            }

            RoundTimer {
                objectName: "conundrumTimer"
                visible: root.clockSeconds > 0
                horizontal: Metrics.timerAbove
                Layout.row: horizontal ? 0 : 1
                Layout.column: horizontal ? 0 : 1
                Layout.fillWidth: horizontal
                Layout.fillHeight: !horizontal
                Layout.preferredWidth: root.wide ? 96 : 56
                duration: root.clockSeconds
                remaining: clock.remaining
                showCount: true
            }
        }

        // ---- the end ----
        Screen {
            maxWidth: 1300
            visible: root.phase === "final"

            Heading {
                objectName: "finalHeading"
                text: root.tiedLeaders.length > 1 ? qsTr("It is a tie") : qsTr("%1 wins").arg(root.ranking.length > 0 ? root.ranking[0].name : "")
            }
            HostScoreboard {
                objectName: "finalBoard"
                Layout.fillWidth: true
                entries: root.ranking
                twoColumns: root.twoColumns
                compact: !root.wide
            }
            Flow {
                Layout.fillWidth: true
                spacing: Theme.gap
                ArcadeButton {
                    objectName: "playDecider"
                    visible: root.tiedLeaders.length > 1
                    text: qsTr("Play a deciding conundrum")
                    onClicked: root.playDecider()
                }
                ArcadeButton {
                    objectName: "playAgain"
                    primary: true
                    text: qsTr("Play again")
                    onClicked: root.playAgain()
                }
                ArcadeButton {
                    objectName: "finalHome"
                    text: qsTr("Home")
                    onClicked: root.finishAndGoHome()
                }
            }
            Item { Layout.preferredHeight: 4 }
        }
    }

    // ================================================================ sheets

    // The standings during a game.
    Sheet {
        id: scoresSheet
        objectName: "scoresSheet"
        parent: root
        heading: qsTr("Scores")
        subheading: root.phase === "final" || root.phase === "setup" ? ""
                    : qsTr("Round %1 of %2 · %3").arg(root.roundIndex + 1).arg(root.plan.length).arg(root.kindName(root.currentKind))
        HostScoreboard {
            objectName: "sheetBoard"
            Layout.fillWidth: true
            Layout.preferredHeight: implicitHeight
            entries: root.ranking
            twoColumns: false
            compact: true
            highlight: root.phase === "choose" ? root.chooser : -1
            rowPrefix: "sheetRow"
        }
    }

    // The best answer of a round, with the coaching.
    Sheet {
        id: answerSheet
        objectName: "answerSheet"
        parent: root
        heading: qsTr("The best answer")
        Loader {
            id: answerLoader
            objectName: "answerLoader"
            Layout.fillWidth: true
            Layout.preferredHeight: Math.max(240, Math.min(root.height - 200, 560))
            active: answerSheet.visible && root.round !== null && root.bestAnswer !== null
            sourceComponent: !root.round ? null
                             : root.round.type === "numbers" ? numbersReveal
                             : root.round.type === "conundrum" ? conundrumReveal
                             : lettersReveal
        }
    }
    Component {
        id: lettersReveal
        LettersReveal {
            round: root.round
            answer: root.bestAnswer
            onOpenInSolve: text => {
                answerSheet.close()
                root.openInSolve({ type: "letters", tiles: [], target: 0, text: text })
            }
        }
    }
    Component {
        id: numbersReveal
        NumbersReveal {
            round: root.round
            answer: root.bestAnswer
            onOpenInSolve: (tiles, target) => {
                answerSheet.close()
                root.openInSolve({ type: "numbers", tiles: tiles, target: target, text: "" })
            }
        }
    }
    Component {
        id: conundrumReveal
        ConundrumReveal {
            round: root.round
            answer: root.bestAnswer
            onOpenInSolve: text => {
                answerSheet.close()
                root.openInSolve({ type: "conundrum", tiles: [], target: 0, text: text })
            }
        }
    }

    // Leaving a game in progress: it stays saved, to resume.
    Sheet {
        id: leaveSheet
        objectName: "leaveSheet"
        parent: root
        heading: qsTr("Leave this game?")
        subheading: qsTr("The game is saved. You can continue it from Host.")
        closeText: qsTr("Keep playing")
        ArcadeButton {
            id: confirmLeave
            objectName: "confirmLeave"
            Layout.fillWidth: true
            primary: true
            text: qsTr("Leave game")
            onClicked: { leaveSheet.close(); root.leave() }
        }
    }
}
