// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
pragma Singleton
import QtQuick

// Arcade design tokens: the single source of truth for colour, type, shape and
// elevation (see ../DESIGN_SPEC.md; motion is in Motion.qml, per-form-factor
// sizes in Metrics.qml). Flip `mode` to switch the whole app between themes.
QtObject {
    // "light" | "dark" | "system" - system (the default) follows the OS setting.
    // Seeded from the saved preference (appearance/theme), which main() has
    // already read before any QML loads - so the first frame is the saved
    // theme, not the default one - and written back below whenever it
    // changes. Guarded against a null `preferences`, same as `languageManager`
    // further down.
    property string mode: preferences ? preferences.theme : "system"
    onModeChanged: {
        if (preferences && preferences.theme !== mode) {
            preferences.theme = mode
        }
    }

    readonly property bool dark: mode === "system"
        ? (Qt.styleHints.colorScheme === Qt.ColorScheme.Dark)
        : mode === "dark"

    // ---- surfaces and text (light / dark) ----
    readonly property color desk:       dark ? "#130b25" : "#f0dfc4"   // window backdrop
    readonly property color bg:         dark ? "#1d1236" : "#fff1df"   // "paper": the page
    readonly property color panel:      dark ? "#34265a" : "#fffaf2"   // "card": panels, controls, rows
    readonly property color sidebar:    dark ? "#170e2c" : "#fffaf2"   // navigation rail and tab bar
    readonly property color ink:        dark ? "#fff1df" : "#180f2e"   // primary text
    readonly property color muted:      dark ? "#c3b5e4" : "#54486f"   // secondary text
    readonly property color faint:      dark ? "#b0a1d4" : "#675a85"   // labels / meta (still AA)
    readonly property color line:       dark ? "#07030f" : "#180f2e"   // outlines
    readonly property color shadow:     dark ? "#07030f" : "#180f2e"   // hard offset shadows
    readonly property color border:     line
    // Dashed placeholders and ruled lines. Decorative: never carries text.
    readonly property color ghost:      dark ? "#38fff1df" : "#38180f2e"

    // ---- the bright fields. Each has one job; text on them is `brightInk`,
    //      except on violet, which takes `violetInk`. ----
    readonly property color lime:       "#cbf53c"                      // number tiles, success, streak
    readonly property color coral:      dark ? "#ff6a55" : "#ff5a45"   // primary action, letter tiles, last ten seconds
    readonly property color violet:     dark ? "#6c3cea" : "#5a2ad8"   // the target, results, the coach
    readonly property color pink:       dark ? "#ff9ccf" : "#ffa8d6"   // tiles you made, Solve
    readonly property color brightInk:   "#180f2e"
    readonly property color violetInk:   "#ffffff"
    readonly property color cream:      "#fff1df"                      // light text on `brightInk` fields

    // ---- semantic roles ----
    // The one colour that marks "this is current": selection, links, focus.
    readonly property color accent:     dark ? "#cbf53c" : "#5a2ad8"
    readonly property color accentInk:  dark ? "#180f2e" : "#ffffff"   // text on accent
    readonly property color accentSoft: dark ? "#46347a" : "#e8defc"
    readonly property color tile:       lime                           // a filled number tile
    readonly property color tileInk:    brightInk
    readonly property color tileBorder: line
    readonly property color warnBg:     pink                           // "N away" badge
    readonly property color warnInk:    brightInk

    // ---- type ----
    // Barlow is Latin only. Arabic gets Cairo, Hebrew and Yiddish get Noto Sans
    // Hebrew (Rubik lacks the rafe that Yiddish needs); all are bundled as
    // application fonts (see main.cpp). Bound to
    // languageManager.currentLanguage (a NOTIFYing property) rather than
    // Qt.locale(), so it re-evaluates on every language switch. Guarded against
    // a null languageManager - a QML binding re-evaluation can land before the
    // context property is (re)resolved (see LanguageManager's
    // retranslate()/currentLanguageChanged sequencing).
    readonly property var rtlFonts: ({
        "ar": "Cairo",
        "he": "Noto Sans Hebrew",
        "yi": "Noto Sans Hebrew",
    })
    readonly property string scriptFont: languageManager
        ? (rtlFonts[languageManager.currentLanguage] || "")
        : ""
    // True in Arabic, Hebrew and Yiddish: no lean, no tracking (neither the
    // scripts nor the fonts have an italic voice, and tracking breaks Arabic
    // joining). Hierarchy comes from weight and size instead.
    readonly property bool rtlScript: scriptFont !== ""

    readonly property string sans: scriptFont || "Barlow"                     // body and controls
    readonly property string heading: scriptFont || "Barlow Condensed"        // titles and button labels
    readonly property string display: "Barlow Condensed"                      // digits, Latin tiles, equations
    readonly property string mono: display                                    // numbers and working steps

    // Right-to-left layout: shadows and leans flip with it.
    readonly property bool mirrored: Qt.application.layoutDirection === Qt.RightToLeft
    readonly property bool leanHeadings: !rtlScript
    readonly property real labelTracking: rtlScript ? 0 : 1.8
    // Cairo and Noto Sans Hebrew have much taller line boxes than Barlow;
    // headings and labels close them up so the screens keep their height.
    readonly property real tightLine: rtlScript ? 0.75 : 1.0
    readonly property int headingWeight: rtlScript ? Font.ExtraBold : Font.Bold

    // Pixel sizes: [phone, desktop] where they differ.
    readonly property int sizeMega: 138          // the Play headline (phone)
    readonly property int sizeTarget: 118        // the target number (phone)
    readonly property int sizeTargetWide: 138
    readonly property int sizeTileNumeral: 56
    readonly property int sizeTileNumeralWide: 76
    readonly property int sizeTitle: 28
    readonly property int sizeTitleWide: 36
    readonly property int sizeEquation: 28
    readonly property int sizeEquationWide: 38
    readonly property int sizeButton: 22
    readonly property int sizeBody: 16
    readonly property int sizeSmall: 14
    readonly property int sizeLabel: 13          // tracked capitals

    // ---- shape and elevation ----
    // Square corners, a 3px outline, a solid shadow down and toward the end
    // side (it flips in right-to-left), one lean angle. No blur anywhere.
    readonly property int radiusCard:    0
    readonly property int radiusControl: 0
    readonly property int outline:       3
    readonly property int outlineThin:   2
    readonly property int shadowSmall:   3       // small square buttons, chips
    readonly property int shadowControl: 5       // buttons, tiles, rows
    readonly property int shadowPanel:   6       // panels and cards
    readonly property int shadowHero:    10      // large fields on desktop
    readonly property real lean:         8       // degrees
    readonly property int gap:  12
    readonly property int pad:  16
    readonly property int touchTarget: 44        // smallest hit area

    // Keyboard-focus ring (see components/FocusRing.qml): a line in the accent
    // colour, drawn outside the control's edge. The Flickables that hold
    // edge-flush controls inset their content by focusRingOutset so the ring is
    // never clipped.
    readonly property int focusRingWidth:  3
    readonly property int focusRingOffset: 3
    readonly property int focusRingOutset: focusRingWidth + focusRingOffset
}
