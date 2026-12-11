// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtTest
import Countdown

// The debug-only component gallery instantiates every component in every state,
// so loading it cleanly in both themes and both directions is a smoke test of
// the whole set.
TestCase {
    id: testCase
    name: "Gallery"
    when: windowShown
    visible: true
    width: 900
    height: 700

    Component { id: galleryComponent; ComponentGallery {} }
    Component { id: mainComponent; Main {} }

    function cleanup() {
        Theme.mode = "system"
        Motion.reduceSetting = false
        languageManager.setLanguage("en")
    }

    function test_loadsWithoutWarnings_data() {
        return [
            { tag: "light", theme: "light", language: "en" },
            { tag: "dark", theme: "dark", language: "en" },
            { tag: "arabic", theme: "light", language: "ar" }
        ]
    }

    function test_loadsWithoutWarnings(data) {
        failOnWarning(/ComponentGallery|components\//)
        Theme.mode = data.theme
        verify(languageManager.setLanguage(data.language))
        const gallery = createTemporaryObject(galleryComponent, testCase,
                                              { width: testCase.width, height: testCase.height })
        verify(gallery !== null)
        wait(50)
    }

    function test_theShellOffersItOnlyInADebugBuild() {
        // The test engine sets no `debugBuild` property, like a release build.
        const shell = mainComponent.createObject(null)
        verify(shell !== null)
        compare(shell.galleryAvailable, false)
        shell.destroy()
    }
}
