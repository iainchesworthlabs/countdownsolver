// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
pragma Singleton
import QtQuick

// Per-form-factor sizing tokens for the three compact layouts
// (tablet-portrait, phone-portrait, phone-landscape). Corners are square
// everywhere (DESIGN_SPEC.md), and the numeric fonts are sized for Barlow
// Condensed, which is narrower than it is tall. Desktop and TabletLandscape never read this file - `compactIndex` is
// -1 for both, and every desktop/tablet-landscape layout block keeps its
// existing hardcoded literals untouched, so there's no code path where a
// stray Metrics read could silently produce wrong sizing on those two
// (already shipped) form factors.
//
// `formFactor` is written by Main.qml via a Binding (see Main.qml's
// `formFactor` property) - this singleton never computes it itself, since a
// singleton can't reach out to the ApplicationWindow's width/height.
QtObject {
    id: metrics

    property int formFactor: FormFactor.desktop

    readonly property int compactIndex:
          formFactor === FormFactor.tabletPortrait ? 0
        : formFactor === FormFactor.phonePortrait  ? 1
        : formFactor === FormFactor.phoneLandscape ? 2
        : -1

    // On a phone held upright the round timer lies above the tiles, which need the whole width.
    // Everywhere else it stands beside them.
    readonly property bool timerAbove: formFactor === FormFactor.phonePortrait

    // compactIndex clamped to a valid array index (0) - for components that
    // only ever render on a mobile form factor (BottomTabBar/BottomTabButton/
    // ViewToggle/PageHeader/SegChip): they're still *instantiated* (just
    // invisible) on desktop/tablet-landscape since they aren't behind a
    // Loader the way the pages' per-form-factor layouts are, so their
    // Metrics-array bindings evaluate immediately and would otherwise index
    // with -1. The value doesn't matter (never visible there) - it just has
    // to be valid, or QML logs "Unable to assign [undefined] to double/int"
    // on every affected property.
    readonly property int safeIndex: Math.max(compactIndex, 0)

    // Shared components used identically across desktop/tablet-landscape's
    // layout AND the three new form factors (e.g. NumbersPage's
    // NumbersTileCard) read a Metrics value even when compactIndex is -1.
    // `fallback` must be that metric's original, pre-this-feature desktop
    // literal, so desktop stays pixel-identical instead of reading undefined.
    function pick(array, fallback) {
        return compactIndex < 0 ? fallback : array[compactIndex]
    }

    // Tappable hit-boxes must stay >=44px on phones even where the visual
    // size in the sizing table dips below that (target keypad keys, some
    // pad buttons) - apply this to a control's implicitWidth/implicitHeight,
    // never to the drawn Rectangle, so the visible size still matches the
    // mockup while the hit area is padded out around it.
    function touchSize(raw) {
        return (formFactor === FormFactor.phonePortrait || formFactor === FormFactor.phoneLandscape)
            ? Math.max(raw, 44)
            : raw
    }

    // ---- sizing table, indexed by compactIndex [tabletPortrait, phonePortrait, phoneLandscape] ----

    readonly property var numberTile:    ({ size: [72, 54, 44], radius: [0, 0, 0], font: [40, 30, 26] })
    readonly property var largePad:      ({ size: [56, 46, 40], radius: [0, 0, 0], font: [26, 22, 20] })
    readonly property var smallPad:      ({ size: [56, 44, 36], radius: [0, 0, 0], font: [24, 21, 19] })
    readonly property var targetDisplay: ({ size: [62, 50, 44], radius: [0, 0, 0], font: [48, 38, 32], letterSpacing: [4, 3, 3] })
    readonly property var targetKey:     ({ size: [52, 38, 32], radius: [0, 0, 0], font: [24, 19, 17] })
    readonly property var actionButton:  ({ size: [56, 48, 42], radius: [0, 0, 0] })
    readonly property var solveButton:   ({ size: [56, 50, 42], radius: [0, 0, 0], font: [22, 20, 19] })
    // maxWidth is the widest a key grows; OnScreenKeyboard narrows the keys when the
    // card is too narrow for the longest row at that width. gap is the space between
    // keys, pad the keyboard card's inner padding.
    readonly property var qwertyKey:     ({ size: [60, 46, 42], maxWidth: [72, 34, 46], radius: [0, 0, 0], font: [24, 20, 20], gap: [5, 4, 4], pad: [18, 10, 10] })
    readonly property var rackTile:      ({ size: [68, 50, 44], radius: [0, 0, 0], font: [40, 32, 26] })
    readonly property var conundrumTile: ({ w: [60, 52, 48], h: [70, 62, 56], radius: [0, 0, 0], font: [46, 40, 36] })
    readonly property var cardRadius:    ({ value: [0, 0, 0] })
    readonly property var cardPadding:   ({ value: [18, 16, 14] })
    // Vertical gaps on the input screens: between the controls inside a card,
    // and between one card and the next. Tighter on a phone, where the cards
    // and the action buttons have to share a window under 900px tall.
    readonly property var cardSpacing:   ({ inner: [12, 10, 10], outer: [16, 12, 12] })
    readonly property var toggleSwitch:  ({ w: [52, 50, 48], h: [30, 28, 28], radius: [0, 0, 0], knob: [24, 22, 22] })
    readonly property var segChip:       ({ h: [36, 34, 32], radius: [0, 0, 0], font: [15, 14, 13] })
    readonly property var headerTitle:   ({ font: [34, 28, 22] })
    readonly property var headerSubtitle: ({ font: [17, 14, 12] })
    // Only used at index 0/1 (tabletPortrait/phonePortrait) - phone-landscape
    // (index 2) uses PageHeader's compact top bar instead of this header
    // block, so its slot here just repeats the phonePortrait value, unused.
    readonly property var headerPadding: ({ top: [26, 22, 22], side: [26, 18, 18], bottom: [16, 12, 12] })
    readonly property var tabBar:        ({ h: [76, 66, 54], gap: [4, 3, 8], paddingTop: [6, 5, 0] })
    readonly property var tabBadge:      ({ size: [30, 28, 26], radius: [0, 0, 0], font: [16, 15, 14] })
    readonly property var tabLabel:      ({ font: [13, 11, 13] })

    // The Input/Results toggle has its own sizing group - unlike segChip
    // (Settings, label-sized chips), it's either full-width-split (portrait
    // forms, no horizontal padding needed) or content-sized with fixed
    // side-padding (phone-landscape, inline in the compact top bar).
    readonly property var viewToggleBar: ({ radius: [0, 0, 0] })
    readonly property var viewToggle:    ({ h: [46, 40, 34], radius: [0, 0, 0], font: [16, 14, 13], hPad: [0, 0, 18] })
}
