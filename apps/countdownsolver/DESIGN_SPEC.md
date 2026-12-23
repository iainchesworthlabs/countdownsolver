# Countdown Solver design system: Arcade

**Every second is a block.** Flat colour fields, 3 px ink outlines, hard offset shadows, square corners, one lean
angle, and large condensed numerals. No gradients on the app's surfaces, no glow, no blur. The chosen mock is
[`docs/design/directions/arcade/`](../../docs/design/directions/arcade/NOTES.md); this file is what the app implements.

Nothing here may borrow from the TV show: no likeness of its clock, set, colours, logo, type or music.

The tokens live in code, and code is the source of truth:

| Tokens | Singleton |
|---|---|
| Colour, type, shape, elevation, focus | [`qml/Theme.qml`](qml/Theme.qml) |
| Motion | [`qml/Motion.qml`](qml/Motion.qml) |
| Per-form-factor sizes | [`qml/Metrics.qml`](qml/Metrics.qml) |
| Sound and haptics | [`qml/Feedback.qml`](qml/Feedback.qml), [`feedback/feedback_controller.cpp`](feedback/feedback_controller.cpp) |

Reference a token rather than writing a colour, a duration or a shadow offset into a component.

---

## 1. Colour

Light is the default; `Theme.mode` is `light`, `dark` or `system`, and is saved as `appearance/theme`.

### Surfaces and text

| Token | Light | Dark | Use |
|---|---|---|---|
| `bg` | `#fff1df` | `#1d1236` | The page ("paper") |
| `panel` | `#fffaf2` | `#34265a` | Panels, controls, rows ("card") |
| `sidebar` | `#fffaf2` | `#170e2c` | Navigation rail and tab bar |
| `desk` | `#f0dfc4` | `#130b25` | Backdrop behind content |
| `ink` | `#180f2e` | `#fff1df` | Primary text |
| `muted` | `#54486f` | `#c3b5e4` | Secondary text |
| `faint` | `#675a85` | `#b0a1d4` | Labels and meta |
| `line` (`border`), `shadow` | `#180f2e` | `#07030f` | Outlines, offset shadows |
| `ghost` | ink at 22% | cream at 22% | Dashed placeholders. Never carries text |

### Bright fields

Each has one job. Text on them is `brightInk` (`#180f2e`), except on violet, which takes `violetInk` (white).
Never put white on coral, lime or pink.

| Token | Light | Dark | Job |
|---|---|---|---|
| `lime` (`tile`) | `#cbf53c` | `#cbf53c` | Number tiles, success, streak |
| `coral` | `#ff5a45` | `#ff6a55` | Primary action, letter tiles, last ten seconds |
| `violet` | `#5a2ad8` | `#6c3cea` | The target, results, the coach |
| `pink` (`warnBg`) | `#ffa8d6` | `#ff9ccf` | Tiles you made, "N away", Solve |
| `cream` | `#fff1df` | `#fff1df` | Text on an `brightInk` field |

Tiles (lime, coral, pink) never share a style with controls (`panel`), so what you play with stands out from what you
press.

### Accent

One role, "this is current": selection, links and keyboard focus.

| Token | Light | Dark |
|---|---|---|
| `accent` | `#5a2ad8` | `#cbf53c` |
| `accentInk` | `#ffffff` | `#180f2e` |
| `accentSoft` | `#e8defc` | `#46347a` |

### Contrast

WCAG 2.x relative luminance, computed by script. All pass AA for normal text (4.5:1).

| Pair | Light | Dark |
|---|---|---|
| `ink` on `bg` | 16.48 | 15.85 |
| `ink` on `panel` | 17.62 | 12.03 |
| `muted` on `bg` | 7.46 | 9.27 |
| `muted` on `panel` | 7.98 | 7.03 |
| `faint` on `bg` | 5.60 | 7.46 |
| `faint` on `panel` | 5.98 | 5.66 |
| `accent` on `bg` | 6.85 | 13.98 |
| `accent` on `panel` | 7.33 | 10.61 |
| `accent` on `accentSoft` | 5.91 | 8.20 |
| `ink` on `accentSoft` | 14.20 | 9.30 |
| `accentInk` on `accent` | 7.62 | 14.53 |
| `brightInk` on `lime` | 14.53 | 14.53 |
| `brightInk` on `coral` | 5.93 | 6.49 |
| `brightInk` on `pink` | 10.31 | 9.51 |
| `violetInk` on `violet` | 7.62 | 6.05 |
| `lime` on `violet` (large numerals only) | 6.04 | 4.80 |
| `cream` on `brightInk` | 16.48 | 16.48 |

State is never colour alone: a selected tile sinks into its shadow, inverts and gains a ring; a made tile has a corner
notch; a used letter becomes a dashed outline.

---

## 2. Type

| Token | Latin | Arabic | Hebrew, Yiddish | Use |
|---|---|---|---|---|
| `sans` | Barlow | Cairo | Noto Sans Hebrew | Body and controls |
| `heading` | Barlow Condensed | Cairo | Noto Sans Hebrew | Titles, button labels |
| `display` (`mono`) | Barlow Condensed | Barlow Condensed | Barlow Condensed | Digits, Latin tiles, equations |

All four families are bundled and under the SIL Open Font License; their licence texts are in `resources/fonts/`, they
are listed in `REUSE.toml` and on the third-party licences screen. Japanese and Chinese use the system's fonts.

The mock's notes suggested Rubik for Hebrew and Yiddish. It has no rafe (U+05BF), which Yiddish needs, so the app
keeps Noto Sans Hebrew, which it already carried.

| Role | Token | Phone | Desktop |
|---|---|---|---|
| Mega headline | `sizeMega` | 138 | 290 |
| Target | `sizeTarget` / `sizeTargetWide` | 118 | 138 |
| Tile numeral | `sizeTileNumeral` / `…Wide` | 56 | 76 |
| Screen title | `sizeTitle` / `…Wide` | 28 | 36 |
| Equation | `sizeEquation` / `…Wide` | 28 | 38 |
| Button | `sizeButton` | 22 | 22 |
| Body | `sizeBody`, `sizeSmall` | 16, 14 | 16, 14 |
| Label (tracked capitals) | `sizeLabel` | 13 | 13 |

Titles and numerals are bold italic: the italic is the lean, so text is never sheared. In Arabic, Hebrew and Yiddish
(`Theme.rtlScript`) there is no lean, no tracking and no capitals, and hierarchy comes from weight and size. Digits
and equations keep the display face and read left to right in every language.

---

## 3. Shape and elevation

| Token | Value | Use |
|---|---|---|
| `radiusCard`, `radiusControl` | 0 | Corners are square |
| `outline` | 3 | Controls, tiles, panels |
| `outlineThin` | 2 | Small parts: pips, keys |
| `shadowSmall` | 3 | Square buttons, chips |
| `shadowControl` | 5 | Buttons, tiles, rows |
| `shadowPanel` | 6 | Panels |
| `shadowHero` | 10 | Large fields on desktop |
| `lean` | 8° | Shapes that lean: pips, tags, timer blocks |
| `touchTarget` | 44 | Smallest hit area |

A shadow is a second solid rectangle behind the control, offset down and toward the end side; in right-to-left
layouts the offset flips. Pressing a control moves it by the offset and hides the shadow.

---

## 4. Focus

A `focusRingWidth` (3 px) line in `accent`, `focusRingOffset` (3 px) outside the control, drawn by
`components/FocusRing.qml`. It shows for keyboard focus only (Tab and Shift+Tab), never after a click or a tap. A
control flush with the window edge draws it inside.

---

## 5. Motion

Things land, they do not fade. Every duration comes from `Motion`, which returns 0 when motion is reduced.

| Token | Value | Use |
|---|---|---|
| `press` | 60 ms | A control travelling into its shadow |
| `pop` | 450 ms | Something arriving (`Easing.OutBack`, overshoot 1.7) |
| `slam` | 380 ms | A result or step arriving |
| `stagger` | 70 ms | Between items arriving in turn |
| `revealStep` | 550 ms | Between the steps of a reveal |
| `shake` | 260 ms, 5 px | Time up, an exact hit, a rejected move |
| `thumpSlow`, `thumpFast` | 1000 ms, 500 ms | The timer's last ten and last five seconds |

Nothing loops except the timer's last seconds. Motion is reduced when the in-app setting
(`appearance/reduceMotion`, off by default) or the operating system's preference asks for it. Reduced motion removes
movement, never information: the timer still counts down, one block at a time.

---

## 6. Sound and haptics

All sounds are original, dry and percussive; nothing melodic that could recall a TV theme. They are synthesised by
[`tools/build_sounds.py`](../../tools/build_sounds.py) ([the files](resources/sounds/README.md)).

A screen says what happened, `Feedback.play("pick")`; the table below is implemented once, in
`feedback/feedback_controller.cpp`.

| Event | Sound | Haptic |
|---|---|---|
| `pick` a tile | Short wooden "tok" | Light |
| `combine` | Two toks, the second higher | Medium |
| `reject` an invalid move | Dull thud | Double light |
| `tick`, each of the last ten seconds | Block clack, rising | Light, last five only |
| `timeUp` | Blocks falling | Heavy |
| `step` of a reveal | Clack, a step higher each time | Light |
| `exact` hit | Clack run and a clap | Success |

Sound and haptics each have their own switch in Settings, saved as `feedback/sound` (off by default) and
`feedback/haptics` (on by default). The haptics switch only shows on a device that can vibrate.

| Event | Where the app raises it today |
|---|---|
| `pick` | A number, target digit or letter is entered |
| `combine` | Nowhere yet: no screen combines tiles |
| `reject` | An entry that is not allowed, or a solve with nothing to show |
| `tick`, `timeUp` | `RoundTimer`, as it counts down; so far only the component gallery has one |
| `step` | Each line of the numbers working, 70 ms apart; a letters solve that finds words |
| `exact` | An exact numbers answer, after its steps; a solved conundrum |

`Feedback.reveal(steps, exact)` plays a reveal; a timer set straight to a value, rather than counting down, is silent.

---

## 7. Components

In `qml/components/`. Each works on its own. A debug build shows them all in both themes in the component gallery
(Ctrl+Shift+G, or the link at the bottom of Settings).

| Component | What it is | Properties and signals |
|---|---|---|
| `ArcadeSurface` | Outlined field with a hard shadow; the base of the rest | `fill`, `outlineColor`, `outlineWidth`, `shadowOffset`, `shadowColor`, `sunk`, `dashed`; `faceX`, `faceY` |
| `Icon` | Drawn icon | `name`, `color`, `size` |
| `ArcadeButton` | Primary (coral) or secondary button | `text`, `primary`, `iconName`, `iconOnly`, `fontSize`, `shadowOffset`; `clicked` |
| `FlatButton` | `ArcadeButton` that draws the `←` and `↻` the pages put in `text` | as `ArcadeButton` |
| `PadButton` | Number pad and keyboard key | `text`, `accent`, `mono`, `fontSize`; `clicked` |
| `LinkButton` | Text link | `text`; `clicked` |
| `Tile` | Number or letter tile | `label`, `kind` (`number`, `letter`, `made`), `mono`, `fontSize`, `interactive`, `pending`, `selected`, `placed`, `revealed`; `filled`, `tileState`; `clicked` |
| `RoundTimer` | The Stack: one block per second | `duration` (30), `remaining` (set by the caller), `urgentFrom`, `criticalFrom`, `showCount`, `horizontal` (lies along the width, for a phone held upright); `secondsLeft`, `phase` (`ready`, `running`, `urgent`, `finished`); `finished` |
| `ModeCard` | Home screen card for a mode | `heading`, `summary`, `tone` (`play`, `daily`, `host`, `solve`), `iconName`, `badgeText`, `headingSize`; children go above the heading; `clicked` |
| `ResultBanner` | The verdict of a reveal | `kicker`, `value`, `unit`, `detail`, `tone` (`success`, `close`, `neutral`), `compact`; children go below; `land()` |
| `Chip` | Word or tag | `text`, `detail`, `tone` (`neutral`, `best`, `accent`), `interactive`, `fontSize`; `clicked` |
| `ScoreBadge` | Score as a number and blocks | `score`, `outOf`, `showBlocks`, `textColor` |
| `StreakBadge` | Streak count and staircase | `days`, `milestone`, `inverted`, `textColor` |
| `SegControl` | Segmented control | `options`, `currentIndex`, `stretch`, `accessibleName`; `activated(index)` |
| `Sheet` | Modal sheet: from the bottom when narrow, centred when wide | `heading`, `subheading`, `closeText`; children are the scrolling body; `open()`, `close()` |
| `Card` | Panel with a shadow | `cornerRadius` |
| `BottomTabBar` | Phone and tablet-portrait navigation | `tabs` (`[title, glyph, iconName]`), `currentIndex`, `safeLeft`, `safeRight`, `safeBottom`; `tabActivated(index)` |
| `SideRail` | Desktop navigation | `tabs`, `currentIndex`, `brandTop`, `brandBottom`; children are the footer; `tabActivated(index)` |
| `FocusRing` | Keyboard focus ring | declared as a child of the control; `inside`, `controlRadius` |

Shadows are drawn outside an item's bounds: leave room for them between neighbours and inside anything that clips.

---

## 8. Layout

- **Desktop and tablet landscape:** navigation rail, then input and results side by side.
- **Tablet portrait, phone portrait, phone landscape:** bottom tab bar; input and results are separate views.
- Layouts mirror in right-to-left languages. Arithmetic does not.
- Leave room for text a third longer than English.

---

## 9. Solver contract (QML ⇄ C++)

The QML calls a `solver` context property; the exact return shapes are in [`solver.hpp`](solver.hpp):

- `solveNumbers(numbers:[int], target:int)` → `{ value, diff, exact, steps:[string] }`
- `solveLetters(rack:string, minLen:int, maxResults:int)` →
  `{ total, shown, maxLen, longest:[string], groups:[{ len, words:[string] }] }`
- `solveConundrum(letters:string)` → `{ found, answers:[string] }`
- `randomRack()` / `randomConundrum()` → `string` (nine letters; `""` disables)

A working step reads `"<hi> <op> <lo> = <result>"` with `op` one of `+ − × ÷` (U+2212, U+00D7, U+00F7).

---

## 10. App icon

Three blocks of the round timer lean at the 8 degrees of the system. The top block is knocked off. The field is violet
with a darker band; the blocks are lime, cream and coral, with ink outlines and hard shadows.

[`resources/icon/app.svg`](resources/icon/app.svg) is the source. If you change it, make these files again:

| File | Form |
|---|---|
| `resources/icon/app_256.png`, `docs/assets/favicon.png` | 256 px, round corners, transparent outside them |
| `resources/icon/app.ico` | 16, 24, 32, 48, 64, 128 and 256 px |
| `docs/assets/logo.svg` | The same drawing |
| `platform/ios/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png` | 1024 px, square corners, no transparency (iOS rounds them) |

Do not use a clock face or letter tiles in the icon: they recall the television programme.
