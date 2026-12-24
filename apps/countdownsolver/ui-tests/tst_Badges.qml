// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtTest
import Countdown

// The small display pieces: Chip (and AccentChip), ScoreBadge, StreakBadge
// and the title of ShareCard.
TestCase {
    id: testCase
    name: "Badges"
    when: windowShown
    // Items only take focus while visible, and a TestCase is hidden by default.
    visible: true
    width: 600
    height: 400

    Component { id: chipComponent; Chip { text: "Quartz" } }
    Component {
        id: accentChipsComponent
        Row {
            Repeater {
                model: ["CAT", "DOG"]
                delegate: AccentChip {}
            }
        }
    }
    Component { id: scoreComponent; ScoreBadge { score: 7 } }
    Component { id: streakComponent; StreakBadge { days: 12; milestone: 14 } }
    Component { id: shareComponent; ShareCard {} }
    Component { id: spyComponent; SignalSpy {} }

    function cleanup() {
        Theme.mode = "system"
        languageManager.setLanguage("en")
    }

    // ---- helpers ---------------------------------------------------------

    function make(component, props) {
        const item = createTemporaryObject(component, testCase, props || {})
        verify(item !== null)
        return item
    }

    function descendants(item, out) {
        out = out || []
        for (let i = 0; i < item.children.length; ++i) {
            out.push(item.children[i])
            descendants(item.children[i], out)
        }
        return out
    }

    function named(root, name) {
        return descendants(root).filter(function (item) { return item.objectName === name })
    }

    // ---- Chip ------------------------------------------------------------

    function test_aPlainChipIsTextToRead() {
        const chip = make(chipComponent)
        compare(a11y.info(chip).role, "StaticText")
        compare(a11y.info(chip).name, "Quartz")
        compare(chip.focusPolicy, Qt.NoFocus)
        compare(chip.height, 36)
        compare(chip.background.shadowOffset, 0)
        verify(chip.width > 0)
    }

    function test_theDetailIsPartOfTheName() {
        const chip = make(chipComponent)
        const plain = chip.implicitWidth
        chip.detail = "24"
        compare(a11y.info(chip).name, "Quartz, 24")
        verify(chip.implicitWidth > plain)
    }

    function test_anInteractiveChipIsAButton() {
        const chip = make(chipComponent, { interactive: true })
        compare(a11y.info(chip).role, "Button")
        compare(chip.focusPolicy, Qt.TabFocus)
        verify(chip.background.shadowOffset > 0)

        const spy = createTemporaryObject(spyComponent, testCase, { target: chip, signalName: "clicked" })
        chip.forceActiveFocus(Qt.TabFocusReason)
        keyClick(Qt.Key_Space)
        compare(spy.count, 1)
        keyClick(Qt.Key_Return)
        compare(spy.count, 2)
        keyClick(Qt.Key_Enter)
        compare(spy.count, 3)
    }

    function test_chipTones_data() {
        return [
            { tag: "neutral", fill: "panel",  ink: "ink" },
            { tag: "best",    fill: "lime",   ink: "brightInk" },
            { tag: "accent",  fill: "violet", ink: "violetInk" }
        ]
    }

    function test_chipTones(data) {
        const chip = make(chipComponent, { tone: data.tag })
        compare(chip.background.fill, Theme[data.fill])
        compare(chip.textColor, Theme[data.ink])
    }

    function test_accentChipTakesItsWordFromTheModel() {
        const row = make(accentChipsComponent)
        const chips = row.children.filter(function (item) { return item.tone !== undefined })
        compare(chips.length, 2)
        compare(chips.map(function (c) { return c.text }), ["CAT", "DOG"])
        compare(chips.map(function (c) { return c.tone }), ["best", "best"])
        compare(chips[0].height, 44)
    }

    // ---- ScoreBadge ------------------------------------------------------

    function test_scoreIsReadAsOneSentence() {
        const badge = make(scoreComponent)
        compare(a11y.info(badge).role, "StaticText")
        compare(a11y.info(badge).name, "7 out of 10 points")
    }

    function test_aPointIsABlock() {
        const badge = make(scoreComponent)
        const blocks = named(badge, "scoreBlock")
        compare(blocks.length, 10)
        compare(blocks.filter(function (b) { return b.filled }).length, 7)

        badge.score = 10
        compare(blocks.filter(function (b) { return b.filled }).length, 10)
        badge.score = 0
        compare(blocks.filter(function (b) { return b.filled }).length, 0)
    }

    function test_blocksCanBeLeftOut() {
        const badge = make(scoreComponent)
        const full = badge.implicitWidth
        badge.showBlocks = false
        tryVerify(function () { return badge.implicitWidth < full })
        verify(!named(badge, "scoreBlock")[0].visible)
    }

    function test_theLeanFlipsInRightToLeft() {
        const badge = make(scoreComponent)
        verify(badge.slope > 0)
        verify(languageManager.setLanguage("ar"))
        verify(badge.slope < 0)
    }

    // ---- StreakBadge -----------------------------------------------------

    function test_streakIsReadAsOneSentence() {
        const badge = make(streakComponent)
        compare(a11y.info(badge).role, "StaticText")
        compare(a11y.info(badge).name, "12 day streak")
    }

    function test_staircase_data() {
        return [
            { tag: "with a milestone", days: 5,   milestone: 7,   blocks: 6,  goals: 1 },
            { tag: "no milestone",     days: 5,   milestone: 0,   blocks: 5,  goals: 0 },
            { tag: "milestone met",    days: 7,   milestone: 7,   blocks: 7,  goals: 0 },
            { tag: "long, with goal",  days: 100, milestone: 150, blocks: 14, goals: 1 },
            { tag: "long, no goal",    days: 100, milestone: 0,   blocks: 14, goals: 0 },
            { tag: "nothing yet",      days: 0,   milestone: 0,   blocks: 0,  goals: 0 }
        ]
    }

    function test_staircase(data) {
        const badge = make(streakComponent, { days: data.days, milestone: data.milestone })
        const blocks = named(badge, "streakBlock")
        compare(blocks.length, data.blocks)
        compare(blocks.filter(function (b) { return b.goal }).length, data.goals)
        // The dashed block is the last step.
        if (data.goals > 0) {
            verify(blocks[blocks.length - 1].goal)
        }
    }

    function test_theStreakLabelIsNotCutOffInAnyLanguage() {
        for (const language of languageManager.availableLanguages()) {
            const code = language.code
            verify(languageManager.setLanguage(code))
            const label = named(make(streakComponent), "streakLabel")[0]
            verify(!label.truncated && label.contentWidth <= label.width + 0.5 && label.contentHeight <= label.height + 1,
                   code + ": " + label.text + " " + label.contentWidth + "x" + label.contentHeight)
        }
    }

    function test_theShareCardTitleIsNotCutOffInAnyLanguage() {
        for (const language of languageManager.availableLanguages()) {
            const code = language.code
            verify(languageManager.setLanguage(code))
            const title = named(make(shareComponent), "cardTitle")[0]
            verify(!title.truncated && title.contentWidth <= title.width + 0.5 && title.contentHeight <= title.height + 1,
                   code + ": " + title.text + " " + title.contentWidth + "x" + title.contentHeight)
        }
    }

    function test_invertedUsesTheInkForViolet() {
        const badge = make(streakComponent)
        compare(badge.textColor, Theme.ink)
        badge.inverted = true
        compare(badge.textColor, Theme.violetInk)
    }
}
