# Arcade

**Every second is a block.** The clock is a tower of thirty of them, a point is a block, a streak day is a block, and a
day's result is a small skyline you can send to someone. Poster-sized condensed numerals, flat colour fields, 3 px ink
outlines, hard offset shadows and one lean angle. No mascot, no glow, no gradients on the app's surfaces, no blur.

Open `index.html`. `?screen=home|numbers|reveal|letters|daily|host|solve|rtl|icon`, `&theme=light|dark`, `&still=1`.
In the live mock a round starts with 21 seconds left, so the last ten arrive quickly; tap the tower to restart at 30.

## The Stack (timer)

- Thirty leaning slabs. Each second the top one is kicked off and tumbles away; the next one juts out as "you are here".
- Three zones, visible from the first second: violet (30 to 21), lime (20 to 11), striped coral (10 to 1). You can see
  the danger coming, and the stripes mean it does not rely on colour.
- At 10 the number box turns coral and the stack thumps sideways once a second; at 5 it thumps twice a second. It is a
  change of width, not a flash, and stays under 3 Hz.
- At 0: "Time!" slams in, a short shake, then the reveal.
- Reduced motion: slabs simply vanish one per second. No kick, thump, shake or burst.
- Screen readers get the remaining time as the timer's label, announced at 10, 5 and 0.

## Colour tokens

| Token | Light | Dark | Job |
|---|---|---|---|
| `paper` | `#fff1df` | `#1d1236` | Background |
| `card` | `#fffaf2` | `#34265a` | Controls, rows |
| `text` | `#180f2e` | `#fff1df` | Text on paper and card |
| `muted` | `#54486f` | `#c3b5e4` | Secondary text |
| `line`, `shadow` | `#180f2e` | `#07030f` | Outlines, offset shadows |
| `ink` | `#180f2e` | `#180f2e` | Text on any bright field |
| `lime` | `#cbf53c` | `#cbf53c` | Number tiles, success, streak |
| `coral` | `#ff5a45` | `#ff6a55` | Primary action, Play, letter tiles, last ten seconds |
| `violet` | `#5a2ad8` | `#6c3cea` | The target, Daily, the coach |
| `pink` | `#ffa8d6` | `#ff9ccf` | Tiles you made, Solve |

Each colour has a job. Tiles (lime, coral, pink) never share a style with controls (card colour).

### Measured contrast (WCAG 2.x relative luminance, computed by script)

| Pair | Light | Dark |
|---|---|---|
| text on paper | 16.48 | 15.85 |
| text on card | 17.62 | 12.03 |
| muted on paper | 7.46 | 9.27 |
| muted on card | 7.98 | 7.03 |
| ink on lime | 14.53 | 14.53 |
| ink on coral | 5.93 | 6.49 |
| ink on coral ray stripe | 7.18 | 7.99 |
| ink on pink | 10.31 | 9.51 |
| white on violet | 7.62 | 6.05 |
| lime on violet (large numerals only) | 6.04 | 4.80 |
| lime on ink | 14.53 | 14.53 |
| cream `#fff1df` on ink | 16.48 | 16.48 |

All pass AA for normal text. Never put white on coral, lime or pink.

State is never colour alone: a selected tile sinks into its shadow and inverts with a ring; a made tile has a corner
notch; a used letter turns into a dashed outline; "Locked in" and "Thinking" differ in icon, word and border style.

## Shape tokens

- Corners: square. (Only the OS icon mask is rounded.)
- Outline: 3 px. Shadow: 5 px down and toward the end side, solid. 6 to 14 px on large fields.
- Lean: 8 degrees, on headlines, numerals, pips and tags. It flips in right-to-left.
- Pressed: translate by the shadow offset and drop the shadow.

## Type

The mock uses **Bahnschrift** at 75% width, weight 700, with a CSS skew for the lean.

**Recommended bundle: [Barlow Condensed](https://github.com/jpt/barlow) (SIL OFL)**, Bold and ExtraBold Italic for
display, Barlow Medium and Bold for body. It has real italics, so the app would not need to skew glyphs. It is Latin
only: pair it with **Cairo** (OFL) for Arabic, **Rubik** (OFL) for Hebrew and Yiddish, and Noto Sans for anything
else. Check each shipped language against the chosen files before committing.

| Role | Phone | Desktop |
|---|---|---|
| Mega (Play) | 138 | 290 |
| Target | 118 | 138 (Host: up to 220) |
| Tile numeral | 56 | 76 (Host: 94) |
| Screen title | 28 | 36 |
| Equation | 28 | 38 to 54 |
| Body | 14 to 17 | 16 to 23 |
| Label (tracked capitals) | 13 | 13 to 18 |

Arabic gets no skew, no tracking and no capitals; its hierarchy comes from weight and size. Digits and equations keep
the display face and stay left to right.

## Motion

1. **Things land, they do not fade.** Overshoot easing (`cubic-bezier(.2, 1.5, .4, 1)`), 300 to 500 ms.
2. **Presses are physical.** 60 ms into the shadow.
3. **Spend the noise on moments.** Bursts of square chips only for a made tile, a banked word, a submit, the final
   reveal step and time up. A 260 ms, 5 px shake only for exact hits, time up, a rejected move and the reveal.
4. **The reveal is a story.** "5 away", score counts to 7 as blocks pop in, then the four steps slam in at 550 ms
   intervals, the answer bursts, and the coach speaks last. A tap on Replay runs it again.
5. **Calm between moments.** Nothing loops except the timer's last ten seconds and the Host "thinking" dots.

Streak flair: the streak is a rising staircase with the next milestone drawn as a dashed block. On the day a milestone
is reached, the staircase would topple and rebuild in a new colour (not mocked).

## Sound and haptics (ideas, not built)

All original, dry and percussive; nothing melodic that could recall a TV theme.

| Event | Sound | Haptic |
|---|---|---|
| Pick a tile | Short wooden "tok" | Light tap |
| Combine | Two toks, the second higher | Medium |
| Invalid move | Dull thud | Double light |
| Each second, last ten | Block clack, pitch rising | Light tick, last five only |
| Time up | Stack of blocks falling | Heavy |
| Reveal step | Clack per step, a step higher each time | Light |
| Exact hit | Clack run plus a clap | Success pattern |

Sound and haptics each need their own switch. Host mode plays sound from the host device only.

## Mapping to Qt Quick

| Piece | Cost | How |
|---|---|---|
| Flat fields, 3 px outlines | Trivial | `Rectangle` with `border` |
| Offset shadows | Trivial | A second `Rectangle` behind, offset. No `MultiEffect`, no blur |
| Press into shadow | Easy | `Translate` on pressed, 60 ms `Behavior` |
| The Stack | Easy | `Column` + `Repeater` of 30; one `NumberAnimation` on the departing block |
| Lean | Easy, with care | `Matrix4x4` shear on shapes. Shear text only if no italic font; sheared text can soften, so prefer the real italic |
| Skewed slabs with outlines | Easy to moderate | Shear the `Rectangle` with `antialiasing: true`, or `Shape` with `preferredRendererType: Shape.CurveRenderer` |
| Pop and slam | Easy | `ScaleAnimator`, `Easing.OutBack` |
| Count-up | Trivial | Animated int property |
| Chip bursts | Moderate | 20 plain `Rectangle`s with animators is enough. `QtQuick.Particles` adds weight on WebAssembly for no gain |
| Screen shake | Trivial | `Translate` on the root item |
| Reveal rays | Moderate | A static `Shape` or SVG with `clip: true`; or drop them |
| Hazard stripes | Easy | A tiled SVG or small image; avoid a shader |
| Share card image | Moderate | `Item.grabToImage`, then the platform share sheet (needs platform code per OS) |
| Custom fonts on WebAssembly | Cost in download | Subset them. Barlow Condensed in two weights is small; Arabic and Hebrew faces add more, so load them when that language is chosen |
| Layout mirroring | Moderate | `LayoutMirroring` handles anchors and layouts; shear direction and shadow offset need a `mirrored ? -1 : 1` property; equations set `LayoutMirroring.enabled: false` |

Reduced motion needs a single app-wide flag that every animation reads; Qt has no cross-platform query for it, so it
needs per-platform code and a setting.

## Risks

- **Loud.** Some solver users want a quiet tool. Solve mode is calmer, but it is still this system. A "calm" setting
  (no shake, no bursts) is cheap.
- **Colour budget.** Five bright colours stay legible only while each keeps its one job. New features will be tempted
  to break that.
- **Translation length.** Huge condensed capitals are the least forgiving place for text a third longer. "Play",
  "Daily", "Host" and "Solve" need per-language auto-fit, and capitals do not exist in Arabic or Hebrew, so those
  versions lose some of the poster voice.
- **Timer stress.** A tower that thumps is exciting and, for some, unpleasant. Offer "no clock" practice, and let
  reduced motion also quieten it.
- **Edge placement.** On a phone the Stack takes 52 px of width, which makes the tiles narrower than they could be.
- **Trend.** Hard-shadow, thick-outline design is fashionable now and may date. The block system is the part that is
  ours; the outlines could soften without losing it.
