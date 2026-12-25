// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtTest
import Countdown

TestCase {
    id: testCase
    name: "SettingsPage"

    Component { id: pageComponent; SettingsPage {} }

    function cleanup() {
        Metrics.formFactor = FormFactor.desktop
        Motion.reduceSetting = false
    }

    function textsOf(item, out) {
        out = out || []
        for (let i = 0; i < item.children.length; ++i) {
            const child = item.children[i]
            if (child.text !== undefined && child.contentWidth !== undefined && child.text !== "")
                out.push(child)
            textsOf(child, out)
        }
        return out
    }

    function isInside(item, ancestor) {
        for (let at = item; at; at = at.parent) {
            if (at === ancestor) return true
        }
        return false
    }

    function overlap(a, b) {
        return a.x < b.x + b.width && b.x < a.x + a.width && a.y < b.y + b.height && b.y < a.y + a.height
    }

    function rectIn(page, item) {
        const at = item.mapToItem(page, 0, 0)
        return { x: at.x, y: at.y, width: item.width, height: item.height }
    }

    function formFactors() {
        return [
            { tag: "iPhone SE",       form: FormFactor.phonePortrait,  w: 375, h: 500 },
            { tag: "smallest phone",  form: FormFactor.phonePortrait,  w: 320, h: 400 },
            { tag: "phone landscape", form: FormFactor.phoneLandscape, w: 844, h: 300 },
            { tag: "iPad mini",       form: FormFactor.tabletPortrait, w: 744, h: 700 }
        ]
    }

    // The setting names and their descriptions wrap onto more lines instead of
    // running past the end of their card.
    function test_textFitsItsBox_data() { return formFactors() }

    function test_textFitsItsBox(data) {
        Metrics.formFactor = data.form
        const page = createTemporaryObject(pageComponent, testCase, { width: data.w, height: data.h })
        verify(page !== null)
        wait(50)
        const texts = textsOf(page)
        verify(texts.length > 10, "found " + texts.length + " texts")
        for (const text of texts) {
            verify(text.contentWidth <= text.width + 1,
                   "\"" + text.text + "\" is " + text.contentWidth + " wide in a box " + text.width + " wide")
        }
        page.destroy()
        wait(10)
    }

    // The haptics row is only there on a phone, which the tests are not.
    function test_textFitsItsBoxWithHaptics_data() { return formFactors() }

    function test_textFitsItsBoxWithHaptics(data) {
        Feedback.hapticsAvailable = true
        test_textFitsItsBox(data)
        Feedback.hapticsAvailable = false
    }

    // Where two settings sit in a row (label left, control right), the control
    // does not cover the label.
    function test_controlsDoNotCoverTheirLabels_data() { return formFactors() }

    function test_controlsDoNotCoverTheirLabels(data) {
        Metrics.formFactor = data.form
        const page = createTemporaryObject(pageComponent, testCase, { width: data.w, height: data.h })
        verify(page !== null)
        for (const name of ["themeSeg", "langCombo", "dictSeg", "minLenSeg"]) {
            const control = findChild(page, name)
            verify(control !== null, name)
            const box = rectIn(page, control)
            for (const text of textsOf(page)) {
                if (isInside(text, control)) continue
                const at = rectIn(page, text)
                // What the text paints, which is wider than its box when it overflows.
                at.width = text.contentWidth
                verify(!overlap(box, at), name + " covers \"" + text.text + "\"")
            }
        }
        page.destroy()
        wait(10)
    }

    function test_instantiatesAndBindsToSolver() {
        const page = createTemporaryObject(pageComponent, testCase)
        verify(page !== null)

        // These bindings call solver.fullDictionaryAvailable()/versionDetails()
        // directly, so successfully finding them confirms the QML<->Solver
        // wiring works end to end, not just that Solver's C++ API is correct.
        const dictSeg = findChild(page, "dictSeg")
        verify(dictSeg !== null)
        compare(dictSeg.enabled, solver.fullDictionaryAvailable())

        const themeSeg = findChild(page, "themeSeg")
        verify(themeSeg !== null)
        compare(themeSeg.options.length, 3)

        const about = findChild(page, "aboutText")
        verify(about !== null)
        verify(about.versionLines.length > 0)
        verify(about.versionLines[0].length > 0)
    }

    // The link goes to the organisation's repository, not the old owner's name.
    function test_repositoryLinkPointsAtTheOrganisationRepository() {
        const page = createTemporaryObject(pageComponent, testCase)
        verify(page !== null)
        verify(findChild(page, "repoLink") !== null)
        compare(page.repositoryUrl.toString(), "https://github.com/iainchesworthlabs/countdownsolver")
    }

    function test_reduceMotionSwitchWritesTheSetting() {
        if (Motion.systemPrefersReduced)
            skip("The operating system asks for reduced motion, so the switch is disabled")
        const page = createTemporaryObject(pageComponent, testCase)
        verify(page !== null)
        const sw = findChild(page, "reduceMotionSwitch")
        verify(sw !== null)
        compare(sw.checked, false)

        // What a click does: flips the switch, then emits toggled().
        sw.toggle()
        sw.toggled()
        compare(Motion.reduceSetting, true)
        compare(preferences.reduceMotion, true)

        sw.toggle()
        sw.toggled()
        compare(Motion.reduceSetting, false)
        compare(preferences.reduceMotion, false)

        // Still bound after being toggled.
        Motion.reduceSetting = true
        compare(sw.checked, true)
    }

    // The store rules want the unofficial statement and the privacy and support pages in the app.
    function test_aboutCarriesTheUnofficialStatementAndTheLinks() {
        const page = createTemporaryObject(pageComponent, testCase)
        verify(page !== null)

        const statement = findChild(page, "unofficialStatement")
        verify(statement !== null)
        compare(statement.text, "Countdown Solver is an unofficial app. It is not affiliated with or endorsed by the television programme Countdown, its broadcaster or its producers.")

        const privacy = findChild(page, "privacyLink")
        verify(privacy !== null)
        compare(page.privacyUrl.toString(), "https://iainchesworthlabs.com/countdownsolver/privacy/")
        compare(a11y.info(privacy).role, "Link")
        const support = findChild(page, "supportLink")
        verify(support !== null)
        compare(page.supportUrl.toString(), "https://iainchesworthlabs.com/countdownsolver/support/")
        compare(a11y.info(support).role, "Link")
    }

    // The Open Font Licence asks for each typeface's copyright and licence to travel with it.
    function test_licensesDialogCarriesTheFontNotices() {
        const page = createTemporaryObject(pageComponent, testCase)
        verify(page !== null)

        for (const name of ["Barlow", "Barlow Condensed", "Cairo", "Noto Sans Hebrew"]) {
            const entry = page.licensesDialog.entries.filter(function (e) { return e.name === name })[0]
            verify(entry !== undefined, name)
            verify(entry.copyright.indexOf("Copyright") === 0, name)
            verify(entry.notice.indexOf("SIL OPEN FONT LICENSE Version 1.1") >= 0, name)
        }
    }

    // The app's own licence, and Qt's with its copyright and where its source is.
    function test_licensesDialogCarriesTheAppAndQtNotices() {
        const page = createTemporaryObject(pageComponent, testCase)
        verify(page !== null)

        const own = page.licensesDialog.entries.filter(function (e) { return e.name === "Countdown Solver" })[0]
        verify(own !== undefined)
        verify(own.copyright.indexOf("Iain Chesworth") >= 0)
        verify(own.notice.indexOf("GNU GENERAL PUBLIC LICENSE") >= 0)
        verify(own.sourceUrl.indexOf("https://github.com/iainchesworthlabs/countdownsolver") === 0)

        const qt = page.licensesDialog.entries.filter(function (e) { return e.name === "Qt 6" })[0]
        verify(qt !== undefined)
        verify(qt.copyright.indexOf("The Qt Company") >= 0)
        verify(qt.notice.indexOf("GNU LESSER GENERAL PUBLIC LICENSE") >= 0)
        verify(qt.sourceUrl.indexOf("https://download.qt.io/official_releases/qt/6.") === 0)
        verify(qt.sourceNote.length > 0)
    }

    // The English word list's licences ask for their text to travel with the app.
    function test_licensesDialogCarriesTheWordListNotice() {
        const page = createTemporaryObject(pageComponent, testCase)
        verify(page !== null)

        const entry = page.licensesDialog.entries.filter(function (e) { return e.name === "SCOWL" })[0]
        verify(entry !== undefined)
        verify(entry.copyright.indexOf("J Ross Beresford") >= 0)
        verify(entry.notice.indexOf("Copyright 2000-2018 by Kevin Atkinson") >= 0)
        verify(entry.notice.indexOf("The UK Advanced Cryptics Dictionary") >= 0)
        verify(entry.notice.indexOf("LICENSING INFORMATION") >= 0)
    }

    // The German list's licence text travels with it, and is read from words_de.json rather than
    // written into the dialog.
    function test_licensesDialogCarriesTheGermanWordListNotice() {
        const page = createTemporaryObject(pageComponent, testCase)
        verify(page !== null)

        const entry = page.licensesDialog.entries.filter(function (e) { return e.name.indexOf("enz/german-wordlist") === 0 })[0]
        verify(entry !== undefined)
        compare(entry.licenseName, "CC0 1.0 Universal")
        verify(entry.copyright.indexOf("public domain") >= 0)
        verify(entry.notice.indexOf("tanglet-20260903") >= 0)
        verify(entry.notice.indexOf("CC0 1.0 Universal") >= 0)
    }

    // The Arabic list's licence and authors travel with it, and are read from words_ar.json
    // rather than written into the dialog.
    function test_licensesDialogCarriesTheArabicWordListNotice() {
        const page = createTemporaryObject(pageComponent, testCase)
        verify(page !== null)

        const entry = page.licensesDialog.entries.filter(function (e) { return e.name.indexOf("Ayaspell") === 0 })[0]
        verify(entry !== undefined)
        compare(entry.licenseName, "GNU General Public License, version 2 or later")
        verify(entry.copyright.indexOf("Mohamed Kebdani") >= 0)
        verify(entry.notice.indexOf("GPL 2.0/LGPL 2.1/MPL 1.1 tri-license") >= 0)
        verify(entry.notice.indexOf("Mohamed Kebdani") >= 0)
    }

    // The Spanish list's licence statement and credits travel with it, and are read from
    // words_es.json rather than written into the dialog.
    function test_licensesDialogCarriesTheSpanishWordListNotice() {
        const page = createTemporaryObject(pageComponent, testCase)
        verify(page !== null)

        const entry = page.licensesDialog.entries.filter(function (e) { return e.name.indexOf("RLA-ES") === 0 })[0]
        verify(entry !== undefined)
        compare(entry.licenseName, "GNU General Public License, version 3 or later")
        verify(entry.copyright.indexOf("Santiago Bosio") >= 0)
        verify(entry.notice.indexOf("triple esquema de") >= 0)
        verify(entry.notice.indexOf("Santiago Bosio") >= 0)
        verify(entry.notice.indexOf("expanding its affix rules") >= 0)
    }

    // The Hebrew list's licence asks for its notice to travel with it, and it is read from
    // words_he.json rather than written into the dialog.
    function test_licensesDialogCarriesTheHebrewWordListNotice() {
        const page = createTemporaryObject(pageComponent, testCase)
        verify(page !== null)

        const entry = page.licensesDialog.entries.filter(function (e) { return e.name.indexOf("Hspell") === 0 })[0]
        verify(entry !== undefined)
        compare(entry.licenseName, "GNU Affero General Public License, version 3")
        verify(entry.copyright.indexOf("Nadav Har'El") >= 0)
        verify(entry.notice.indexOf("Hspell version 1.4 was used") >= 0)
        verify(entry.notice.indexOf("Affero General Public License") >= 0)
    }

    // The French list's licence asks for its notice to travel with it, and it is read from
    // words_fr.json rather than written into the dialog.
    function test_licensesDialogCarriesTheFrenchWordListNotice() {
        const page = createTemporaryObject(pageComponent, testCase)
        verify(page !== null)

        const entry = page.licensesDialog.entries.filter(function (e) { return e.name.indexOf("Dicollecte") === 0 })[0]
        verify(entry !== undefined)
        compare(entry.licenseName, "Mozilla Public License, version 2.0")
        verify(entry.copyright.indexOf("Olivier R.") >= 0)
        verify(entry.notice.indexOf("Mozilla Public License") >= 0)
        verify(entry.notice.indexOf("Olivier R.") >= 0)
    }

    // The Yiddish list's licence statement and authors travel with it, and are read from
    // words_yi.json rather than written into the dialog.
    function test_licensesDialogCarriesTheYiddishWordListNotice() {
        const page = createTemporaryObject(pageComponent, testCase)
        verify(page !== null)

        const entry = page.licensesDialog.entries.filter(function (e) { return e.name.indexOf("YIVO") === 0 })[0]
        verify(entry !== undefined)
        compare(entry.licenseName, "GNU General Public License, version 3 or later")
        verify(entry.copyright.indexOf("Simcha") >= 0)
        verify(entry.notice.indexOf("GPLv3+ and Creative Commons BY-SA 3.0") >= 0)
        verify(entry.notice.indexOf("Finkel") >= 0)
    }

    function test_licensesLinkOpensDialog() {
        const page = createTemporaryObject(pageComponent, testCase)
        verify(page !== null)

        const link = findChild(page, "licensesLink")
        verify(link !== null)

        const dialog = page.licensesDialog
        verify(dialog !== null)
        compare(dialog.visible, false)

        // Entries pull solver.qtVersion() live, so a populated version string
        // confirms the QML<->Solver wiring works, not just that the array
        // literal itself is non-empty.
        verify(dialog.entries.length > 0)
        const qt = dialog.entries.filter(function (e) { return e.name === "Qt 6" })[0]
        verify(qt !== undefined)
        verify(qt.version.length > 0)

        dialog.open()
        compare(dialog.visible, true)
        dialog.close()
    }

    function test_resetStatisticsAndHistoryAsksFirstAndKeepsTheSettings() {
        const page = createTemporaryObject(pageComponent, testCase)
        verify(page !== null)
        gameStore.recordRound({ type: "numbers", points: 10, maxPoints: 10, wordLength: 0, exact: true })
        gameStore.saveDaily({ date: "2027-02-10", rounds: [] })
        preferences.clockSeconds = 60

        const button = findChild(page, "resetButton")
        verify(button !== null)
        compare(a11y.info(button).role, "Button")
        compare(a11y.info(button).name, "Reset statistics and history")
        verify(button.height >= Theme.touchTarget)

        button.clicked()
        tryVerify(function () { return page.resetSheet.visible }, 2000)
        compare(gameStore.statistics().numbers.played, 1, "nothing is erased until it is confirmed")
        page.resetSheet.close()
        tryVerify(function () { return !page.resetSheet.visible }, 2000)
        compare(gameStore.statistics().numbers.played, 1, "Cancel keeps everything")

        button.clicked()
        tryVerify(function () { return page.resetSheet.visible }, 2000)
        page.confirmResetButton.clicked()
        compare(gameStore.statistics().numbers.played, 0)
        compare(gameStore.dailyHistory().length, 0)
        compare(preferences.clockSeconds, 60, "the settings stay")
        preferences.clockSeconds = 30
    }

    // ---- the Developer card ----

    function test_fiveTapsOnTheVersionShowTheDeveloperCard() {
        const page = createTemporaryObject(pageComponent, testCase, { width: 900, height: 700 })
        verify(page !== null)
        for (let i = 0; i < 5; ++i) {
            compare(findChild(page, "developerCard"), null, "after " + i + " taps")
            page.versionTaps += 1
        }
        const card = findChild(page, "developerCard")
        verify(card !== null)
        compare(findChild(card, "profilingStatus").text, "Off.")

        const profiling = findChild(card, "profilingSwitch")
        profiling.toggle()
        profiling.clicked()
        verify(developer.profilingOn)
        verify(profiling.checked)
        verify(findChild(card, "profilingStatus").text.indexOf("192.168.1.78") > 0)

        // While it is on, the card needs no taps.
        const later = createTemporaryObject(pageComponent, testCase, { width: 900, height: 700 })
        verify(findChild(later, "developerCard") !== null)

        profiling.toggle()
        profiling.clicked()
        verify(!developer.profilingOn)
        verify(!profiling.checked)

        const wait = findChild(card, "launchWaitSwitch")
        wait.toggle()
        wait.clicked()
        verify(developer.waitNextLaunch)
        developer.waitNextLaunch = false
        verify(!wait.checked)
    }
}
