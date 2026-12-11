# Tactile

A tabletop set you want to pick up: ivory and plum resin tiles with real thickness, brass fittings, a green felt mat on a
birch table (walnut at night), and a wooden marble run for a clock.

Open `index.html`. `?screen=` picks a screen, `&theme=light|dark` the theme, `&still=1` freezes the clock at 17 seconds
and hides the reviewer's "Mock" tab.

## The timer: the Marble Run

A glass marble rolls down a zig-zag of three ramps and drops into a brass bell.

- **Thirty notches, one per second.** It rests in a notch, then rolls to the next and settles with a small bounce.
  Each peg it passes drops into the board.
- **Readable without a number.** Pegs standing = time left. Each ramp is ten seconds, engraved 30, 20, 10.
- **The last five seconds change shape as well as colour:** round ivory pegs become gold diamonds, the bell begins to
  rock and the counter turns red with a ring.
- **At zero** the marble reaches the bell, which rings.
- **Touch it** to stop the clock (a "calm" pause for solo play; Daily and Host would disable it).
- **One mechanism, three shapes:** a short strip on a phone, a tall five-ramp board on desktop, a wide board for the
  TV. In right-to-left languages it starts at the right.
- With reduced motion the marble jumps from notch to notch once a second, with no roll or bounce.

## Palette

Tiles come in three materials, and each means one thing: **ivory** is a drawn number or letter, **plum with a brass
inlay** is a large number, **brass** is a number the player made. **Vermilion** is only for the primary action, the
answer reached and the marble. **Felt** is where play happens, and where the coach speaks.

| Token | Light (birch) | Dark (walnut) |
|---|---|---|
| `table` | `#e6d2ae` | `#1c110a` |
| `panel` | `#fcf4e3` | `#332216` |
| `ink` | `#2b1a0e` | `#f8ebd4` |
| `muted` | `#604529` | `#d0b998` |
| `felt` / `felt-hi` | `#22543f` / `#2d6a50` | `#153a2c` / `#1d4b39` |
| `felt-ink` | `#fff4de` | `#f6ead2` |
| `tile-hi` / `tile` / `tile-edge` | `#fffbf1` / `#f8e9c8` / `#bd9254` | `#f6e9cd` / `#e6d2aa` / `#94703c` |
| `tile-ink` | `#2b1a0e` | `#271708` |
| `plum-hi` / `plum` / `plum-edge` | `#86395f` / `#6a2a49` / `#3d1329` | `#8d3f66` / `#70304f` / `#36101f` |
| `brass-hi` / `brass` / `brass-edge` | `#ffe49a` / `#e7b748` / `#8d6417` | `#f6d884` / `#d5a63c` / `#765211` |
| `go-hi` / `go` / `go-edge` | `#c23c1e` / `#ad3115` / `#6e1a07` | `#c64224` / `#ab3216` / `#5c1504` |
| `puck-hi` / `puck` / `puck-edge` | `#53341d` / `#3b2312` / `#170b03` | `#7a5536` / `#5f4027` / `#251407` |
| `board-hi` / `board-lo` | `#c89059` / `#b4783f` | `#6e4526` / `#4d2d17` |
| `groove` / `lip` | `#50290f` / `#e7bf8b` | `#1d0d03` / `#9c6c43` |
| `ring` (selection, focus) | `#2b1a0e`; on felt `#ffd873` | `#ffd873` |

### Measured contrast

WCAG 2.1 ratios, computed by script from the values above. Where a surface is a gradient, the stop that gives the
lower ratio under the text is used (both ends are listed for the run). All pass AA for normal text (4.5 : 1).

| Text pair | Light | Ratio | Dark | Ratio |
|---|---|---|---|---|
| Body text on panel | `#2b1a0e` on `#fcf4e3` | 15.27 | `#f8ebd4` on `#332216` | 12.91 |
| Body text on table | `#2b1a0e` on `#e6d2ae` | 11.29 | `#f8ebd4` on `#1c110a` | 15.72 |
| Secondary text on panel | `#604529` on `#fcf4e3` | 8.06 | `#d0b998` on `#332216` | 8.02 |
| Secondary text on table | `#604529` on `#e6d2ae` | 5.96 | `#d0b998` on `#1c110a` | 9.77 |
| Secondary text on tinted row | `#604529` on `#ede1cb` | 6.82 | `#d0b998` on `#3c2817` | 7.34 |
| Ivory tile numeral | `#2b1a0e` on `#f8e9c8` | 13.91 | `#271708` on `#e6d2aa` | 11.68 |
| Plum tile numeral | `#fff0e4` on `#86395f` | 6.81 | `#fff0e4` on `#8d3f66` | 6.21 |
| Brass tile, target plate | `#2b1a0e` on `#e7b748` | 8.96 | `#2b1a0e` on `#d5a63c` | 7.44 |
| Primary button label | `#fff7ee` on `#c23c1e` | 5.00 | `#fff7ee` on `#c64224` | 4.71 |
| Operator puck, timer counter | `#fff0d4` on `#53341d` | 9.95 | `#fff0d4` on `#7a5536` | 5.87 |
| Text on felt | `#fff4de` on `#2d6a50` | 5.85 | `#f6ead2` on `#1d4b39` | 8.32 |
| Coach heading on felt | `#ffdc80` on `#22543f` | 6.56 | `#ffdc80` on `#153a2c` | 9.44 |
| Run labels, darker end | `#2a1305` on `#b4783f` | 4.77 | `#ffe6c2` on `#4d2d17` | 10.19 |
| Run labels, lighter end | `#2a1305` on `#c89059` | 6.36 | `#ffe6c2` on `#6e4526` | 6.82 |
| Share card small text | `#d9ecdd` on `#2c674e` | 5.38 | same | 5.38 |
| Share card gold text | `#ffdc80` on `#2c674e` | 5.00 | same | 5.00 |

State is never colour alone: a picked tile lifts and gets a ring; a latched operator sinks; "Locked in" is a solid chip
with a tick, "Thinking" a dashed one with dots; each player's pawn carries its own emblem; unused score beads are
hollow.

## Type

| Role | Mock (Windows) | Bundle (SIL OFL) | Size phone / desktop |
|---|---|---|---|
| Display, tiles, buttons | Arial Rounded MT Bold | **Fredoka** 600–700 (Latin, Hebrew) | tile 38 / 56; target 50 / 82 (TV 112); title 21 / 25 |
| Body, labels | Segoe UI Variable | **Nunito** 600–800 (Latin, Cyrillic) | 14 / 16; smallest 11 |
| Arabic | Dubai | **Baloo Bhaijaan 2** (rounded Arabic and Latin) | body +1 to +2 |

Digits in tables and the counter use tabular figures. No letter spacing in Arabic. Check Fredoka's coverage against all
eight languages before committing to it; where a script is missing, fall back to Nunito or a Noto face for that
language only.

## Shape

Squircle-ish tiles (radius about a quarter of the height) with a solid side edge of 7 px and a soft contact shadow.
Operators are round pucks. Fittings are literal: a screwed brass plate for the target, a grooved wooden rail for the
word, sockets where a tile has been taken, beads on a wire for scores, a peg board for the streak. Panels have a 5 px
edge so they read as slabs. Nothing is outlined with a hairline.

## Motion

1. **Everything has weight.** Press: the tile travels 5 px down and its edge shortens (about 120 ms). Release: it
   springs back past rest (`cubic-bezier(.3, 2.2, .5, 1)`).
2. **Things arrive from above and settle once.** Tiles are dealt with a 50 ms stagger; a new result tile snaps in with a
   single overshoot (420 ms).
3. **Cause is visible.** Used tiles leave sockets, the working writes itself on the pad, the marble drops each peg.
4. **The reveal is a sequence:** your marker slides along the brass rule, beads click across, the score medal stamps
   down, then the four steps fall in 750 ms apart, then the coach's note. "Replay" runs it again.
5. **Quiet while thinking.** During a round only the marble moves on its own.

Reduced motion: no entrances, overshoot, wobble or shake; the marble steps once a second; the reveal shows its end
state.

## Sound and haptics (ideas, not in the mock)

- Tile pick: a dry wooden tock, pitched up slightly for each tile in a chain. Light haptic.
- Combine: two tocks and a soft clack as the new tile seats. Medium haptic.
- Not allowed (7 − 7, 7 ÷ 9): a dull felt thud and the shake. Warning haptic.
- Clock: the marble's click in each notch, very quiet, off by default for solo play; from five seconds a soft rising
  rattle.
- Time: one real hand-bell strike. Strong haptic.
- Reveal: bead clicks counting the points; a short two-note chime only for an exact answer.
- All synthesised or recorded by us. No music, and nothing like the show's.
- Host mode: "locked in" gives each player's phone a thunk and the TV a tock.

## Mapping to Qt Quick

**Cheap**

- Tile, puck, button and card thickness: two or three stacked `Rectangle`s with `radius` (edge below, face above with a
  vertical `Gradient`). Pressing moves the face's `y`. No shader needed.
- Overshoot: `Behavior on y { NumberAnimation { easing.type: Easing.OutBack } }`, or `SpringAnimation`.
- The marble run: `Shape` with `ShapePath` (`PathSvg`) for the three groove strokes, built once; pegs from a
  `Repeater`; the marble is one `Image` driven by `PathInterpolator`. Only the marble and one peg change each second.
  Use `Shape.CurveRenderer` (Qt 6.6+) or multisampling so the grooves are not jagged.
- Beads, peg board, ruler, sockets: plain rectangles.
- Right to left: `LayoutMirroring` for the layout; the run takes a `mirror` flag and builds its path flipped; wrap
  equations in an item with mirroring off.

**Moderate**

- Soft contact shadows. Do not use a live `MultiEffect` blur per tile: ship one pre-blurred shadow as a `BorderImage`
  (9-patch) and scale it. It looks the same and costs one textured quad. `RectangularShadow` (Qt 6.9+) is a good
  alternative if the minimum Qt allows it.
- Wood grain and felt: small tileable PNG or WebP textures with `fillMode: Image.Tile` (about 20–40 KB each, per theme),
  rather than drawing paths or running a noise shader.
- Brass: a linear gradient is enough; the screws are an SVG image.
- Inset shadows (sockets, grooves): Qt has none built in. Use a `BorderImage` for the socket.

**Costly or to avoid**

- `MultiEffect` shadows or blur on many items, especially on WebAssembly and low-end Android. Reserve it for nothing,
  or at most the single share card.
- Rendering the whole run in `Canvas` every frame.
- Diagonal gradients and radial gradients: `Rectangle.gradient` is vertical or horizontal only. Use `Shape` gradients
  or images (the marble and bell are best as images).
- Fonts on WebAssembly: there are no system fonts to lean on, so every face is downloaded. Subset Fredoka and Nunito
  (about 40–80 KB each for Latin); load Arabic and other scripts only when the language is chosen (150 KB or more).
- Share card: draw it as a QML item and use `grabToImage`; sharing the file needs per-platform code under
  `src/app/platform/<os>/`.

A reasonable first build is one `ResinTile.qml`, one `SlabButton.qml`, one `MarbleRun.qml` and six or seven image
assets.

## Icon

`icon.svg`: the marble on a pale wooden zig-zag on green felt. It reads as three things at 48 px (green square, pale Z,
red dot) and shares its object with the timer. For store assets, make separate Android adaptive layers and a
simplified 16/32 px version without the brass stud.

## Risks

- **Skeuomorphism can look dated or childish** if the textures are overdone. Keep the grain faint and the materials to
  these five.
- **The zig-zag reads as a letter Z** in the icon. It is meant as a track, but test it with people who have not seen the
  app.
- **The run takes space**, about 150 px on a phone. On small phones it shrinks; a calm mode could replace it with the
  counter alone.
- **Time is spatial but not linear to the eye:** the turns take path length without taking seconds, so the marble moves
  faster round a bend.
- **Warm, low-saturation surfaces** wash out on a poor projector. Host mode should be tested on a real television; a
  higher-contrast variant may be needed.
- **More art to maintain** per theme than either a flat or a typographic design, and a new screen needs a designer to
  decide what object it is.
- **Nine letter slots** do not fit 44 px wide on one phone row, so an eighth letter wraps the rail to two rows and
  moves the tiles below it.
- **Translations:** the target plate, pucks and tiles are language-free, but the three-button letter toolbar and the
  mode tabs will be tight with strings a third longer.

## What is illustrative

Scoring, the difficulty scale, the coaching sentences and the names of the five solution routes are
placeholders. The five routes themselves were checked by script, tile by tile. Arabic strings are simple and should be
reviewed by a native speaker. The Conundrum round is not mocked.
