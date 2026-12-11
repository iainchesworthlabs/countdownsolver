# Editorial

The puzzle page of a very good newspaper. The player writes in black ink; the solver answers in an editor's red pencil.
Everything is type and rules: no cards, no rounded boxes, no icons that a word would do better.

The typographic idea: **the numbers are the headlines.** The target is set as large as the screen allows, the tiles are
cells of a ruled table, and the working is annotated arithmetic with a hand-drawn underline where it counts.

Open `index.html`. `?screen=` picks `home`, `numbers`, `reveal`, `letters`, `daily`, `host`, `solve`, `rtl` or `icon`;
`&theme=light|dark`; `&still=1` freezes the clock at 17 seconds and hides the reviewer's "mock" tab.

## The clock

Thirty strokes of ink in six gates of five. Each second the red pencil strikes one out and its ink thins to a hairline;
when a gate is used up, one long slash crosses all five. The amount of black left is the time left, so it can be read
from across a room without a number. The last five seconds turn the remaining strokes red and heavier (a change of
weight as well as colour). "Hide count" removes the figure for people who dislike a ticking number.

The same gate is the streak, the round scores and the app icon.

## Colour

One accent. Red means "the editor is speaking" (marks, notes, ticks) or "time is gone". It never fills a button.

| Token | Light | Dark | Use |
|---|---|---|---|
| `paper` | `#E6E8E1` | `#121411` | The page: cool newsprint, not cream |
| `paper-lift` | `#F6F7F2` | `#1E211C` | Tiles, the share clipping |
| `paper-press` | `#D6D9D0` | `#282B25` | Pressed and hovered |
| `ink` | `#11120F` | `#E9EBE2` | Text, rules, primary buttons |
| `ink-2` | `#44463F` | `#B2B5A9` | Secondary text |
| `pencil` | `#B3240C` | `#FF7A5C` | The accent |
| `on-ink` | `#EEF0E9` | `#11120F` | Text on ink |
| `hair` | ink at 28% | ink at 26% | Decorative rules only, never the sole carrier of meaning |

Measured contrast (WCAG 2.x relative luminance, computed by script):

| Text on background | Light | Dark |
|---|---|---|
| ink on paper | 15.21 | 15.39 |
| ink on paper-lift | 17.46 | 13.53 |
| ink on paper-press | 13.15 | 11.93 |
| ink-2 on paper | 7.75 | 8.89 |
| ink-2 on paper-lift | 8.89 | 7.81 |
| ink-2 on paper-press | 6.70 | 6.89 |
| pencil on paper | 5.35 | 7.22 |
| pencil on paper-lift | 6.14 | 6.35 |
| on-ink on ink | 16.36 | 15.62 |

All pass AA for normal text. Used-up tiles are faded further; they are disabled controls and also carry a strike-through
(numbers) or their position in the word (letters).

State is never colour alone: a selected tile inverts, a used number is struck through, an answered player has a tick
and the word "In", the current difficulty is bold and underlined.

## Type

| Role | Mock (Windows) | To bundle (OFL) | Settings |
|---|---|---|---|
| Display: masthead, target, tiles | Sitka Banner | **Newsreader**, 72 pt optical size | 700 and 400 italic, tracking -2 to -4% |
| Text: body, annotations | Sitka Text | Newsreader, 16 pt optical size | 400, italic for asides |
| Labels | Franklin Gothic Medium | **Libre Franklin** 600 | 11 to 14 px, all capitals, tracking +10 to +16% |
| Arabic | system fallback | **Amiri** (display), Noto Naskh Arabic (text) | No capitals, no tracking, about 15% larger |
| Hebrew | not mocked | **Frank Ruhl Libre** | Same roles as Newsreader |

Scale on a phone: 11, 12, 14, 17, 21, 27, 34, 52, 92, 164. On a desktop the top two steps grow to about 200 and 300.
Figures are lining everywhere, tabular where they change in place.

## Shape and layout

- Square corners. Structure comes from three rules: hairline (1 px), heavy (3 to 4 px) and double (masthead, clipping).
- Phone: one column, thumb actions at the bottom. Desktop: three columns with rules between, each with a job (the
  target and clock, the tiles, the working). Host: the puzzle on the left, a league table on the right.
- Tiles are table cells that touch, not separate objects. This is the sharpest difference from a tile-based game.
- The only irregular shapes are the pencil strokes and the torn edge of the share clipping.

## Motion

Quiet, quick, and written by hand.

1. **Ink press** (550 ms): a blot spreads from the point of contact and fades.
2. **Pencil strokes** (550 ms): underlines, rings and slashes are drawn, never faded in.
3. **A new result** (400 ms): the number lands large and settles into its cell, like a stamp.
4. **The reveal** (about 3.5 s): headline, your answer, then one line of working every 650 ms with its margin note;
   the final total gets a double underline; the editor's note arrives last. "Replay" runs it again.
5. **The clock** moves continuously, but only one small stroke moves at a time.

With reduced motion the pencil marks appear complete, nothing slides or blots, and the clock steps once a second.

## Sound and haptics

- Picking a tile: a pencil tap on paper; a light impact.
- Making a result: a short scratch of an underline.
- Each gate of five used up: one longer, soft strike. No per-second tick, and no music.
- Last five seconds: five quiet taps, rising slightly; a matching light haptic.
- Time: a book closing.
- Exact answer: two pencil strokes and a small desk bell; a success haptic.
- Host mode plays these through the shared device only. Everything has an off switch.

## Qt Quick

Cheap:

- Nearly the whole design is `Rectangle`, `Text`, `GridLayout` and 1 to 4 px rules. No blur, gradients or textures.
- Inverted selection, strike-throughs and the ink blot (a scaled, fading circle in a clipped item).
- The clock is 30 rectangles plus 36 short paths. Only the one being struck changes each frame; the others change
  once a second.
- Theming is a handful of colour tokens in `Theme.qml`.

Needs care or costs more:

- **Pencil strokes.** `Shape` with `ShapePath` and `PathSvg`; draw them on with `PathTrim` (Qt 6.10 or later) or
  an animated clip rectangle. `Shape.CurveRenderer` keeps them smooth. A handful per screen is fine.
- **Hairlines on high-DPI.** At 125% or 150% scale a 1 px `Rectangle` can blur or vanish. Use a `Hairline` component
  with `height: 1 / Screen.devicePixelRatio` and snap its position to device pixels. Shared cell borders in the tile
  grid should be drawn once by the grid, not by each cell.
- **Baselines and line boxes.** The big numerals rely on tight leading. QML `Text` keeps the font's full line height,
  so use `FontMetrics.tightBoundingRect` or `lineHeightMode` to centre them, and align columns on
  `baselineOffset`. Budget time for this; it is where a QML build would drift from the mock.
- **Text rendering.** Use `Text.QtRendering` or `renderType: Text.CurveRendering` for the 150 to 300 px numerals so
  they stay crisp when scaled.
- **OpenType features.** `font.features` (Qt 6.6 or later) gives `lnum`, `tnum` and `smcp`. The mock uses capitals with
  tracking (`font.capitalization`, `font.letterSpacing`) rather than true small caps, which would depend on the font.
  Variable optical size needs `font.variableAxes` (Qt 6.7 or later); shipping two static instances is simpler.
- **WebAssembly.** No system fonts, so everything is bundled. Newsreader roman and italic, Libre Franklin, Amiri,
  Noto Naskh Arabic and Frank Ruhl Libre come to roughly 1 to 2 MB unsubsetted (estimate, not measured). Subset the
  Latin faces and load Arabic and Hebrew when the language is chosen.
- **Arabic and Hebrew.** Layouts mirror with `LayoutMirroring`; wrap sums in left-to-right isolates and force the tile
  grid left to right. Italic has no equivalent, so asides use the upright face in a smaller size. Never track Arabic.
  Amiri's tall marks need more line height than Newsreader. The tally and underlines mirror; digits do not.
- **Share clipping.** `Item.grabToImage` of the card; the torn edge is a `Shape`.
- **Vertical labels** ("MAKE", the issue number) are a rotated `Text`, and are dropped for Arabic.

## Risks

- **It may read as quiet.** Next to a saturated game it could look like a reading app, and may appeal less to children.
  The reveal and Host mode have to carry the excitement through scale and timing.
- **It lives or dies on typography.** With a fallback font or sloppy spacing it becomes a plain web page. The fonts
  must be bundled and the QML needs a careful pass on every screen size.
- **Long translations.** Large headlines ("So close. Five away.") need per-language copy or auto-fit. German in the
  capitalised labels is the likeliest to overflow.
- **The tally has to be learned.** Five-bar gates are not universal; some regions tally with 正 or boxes. It still
  reads as "ink running out", but test it.
- **Red can read as "wrong".** Here it is also praise (ticks, the circled score). Test that players do not feel marked
  down.
- **Dense tables on small phones.** Below about 360 x 780 the extra detail on Home, the reveal scale and the week
  strip are dropped, and Solve scrolls.
