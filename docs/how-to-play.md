# How to play

The app opens on a home screen with a card for each mode: **Play**, **Daily**, **Host** and **Solve**.
The navigation (the sidebar on a wide window, the tabs along the bottom of a phone) takes you back to
it and on to Settings. Play, Daily and Host are being added; at the moment their pages are empty.

**Solve** holds the three solver screens below, one screen per round, chosen with the switch at the top
of the page. This section walks through each one: what to enter and how to read the result.

## Numbers

![Numbers page](assets/screenshots/numbers.png)

1. Fill the six selection tiles from the number pads: the accent-coloured
   pad (25, 50, 75, 100) for the "large" numbers, and 1–10 for the
   "small" ones — pick any mix, same as on the show.
2. Enter a target between 100 and 999 on the keypad.
3. The result card shows:
   - The best value the solver reached, in large type.
   - A badge next to it — filled accent if it's an **exact** match, or
     "N away" if not (only shown when *flag inexact* is on in Settings;
     otherwise it's shown quietly either way).
   - Numbered **working steps**, one calculation per line (e.g.
     `75 × 6 = 450`), building up to the final value. Each number from the
     six tiles is used at most once, and every intermediate result stays a
     positive whole number — same constraints as the TV show.

If a tile or the target is still empty, the card prompts you for what's
missing instead of showing a result.

## Letters

![Letters page](assets/screenshots/letters.png)

1. Fill the nine letter tiles using the on-screen keyboard (or your
   keyboard) — any mix of vowels and consonants, same as the show.
2. The result card shows:
   - The **longest word(s)** found, as accent-coloured chips — there can
     be more than one if several words tie for longest.
   - Every other valid word, grouped by length (longest first) as outline
     chips, with a "showing X of Y" count if the list is capped (see
     *max results* in Settings below).

## Conundrum

![Conundrum page](assets/screenshots/conundrum.png)

1. Nine scrambled letters are shown as tiles — use the `↻` button to
   generate a new one, or type your own nine letters.
2. Reveal the solution: a 3-column grid of accent tiles spells out the
   single word that uses all nine letters. Any other valid nine-letter
   answers are listed below it.

## Settings

![Settings page](assets/screenshots/settings.png)

- **Appearance** — light, dark, or system (follows your OS setting).
- **Sound and haptics** — short sound effects (off until you turn them on) and,
  on a phone, vibration (on until you turn it off).
- **Solver** — minimum word length for Letters results, whether to flag
  inexact Numbers results with the "N away" badge, and a max-results
  slider to cap how many Letters words are shown.
- **Dictionary** — switch between the bundled word list (about 140,000 words
  in English) and your own `words.txt`. **Custom** is available once the app
  has found that file; see
  [Using your own word list](getting-started.md#using-your-own-word-list).
- **About** — the version, a link to the source on GitHub, and **Third-party
  licences** for the libraries, fonts and word list bundled with the app.

The theme, minimum word length, *flag when no exact answer* switch, max-results
slider, sound and haptics switches and display language are remembered between launches. The word list
choice isn't — it starts on the bundled list each time.

## Using the keyboard

Everything in the app can be used without a mouse.

- **Tab** and **Shift+Tab** move between buttons, pads, keys, switches, sliders
  and links in reading order. The control that has the focus gets a teal
  outline, set a little way off its edge. The outline only appears for
  keyboard focus — clicking with the mouse doesn't draw it.
- **Space** or **Enter** presses the outlined control: a button or key, a link,
  a segment such as Light / Dark / System, or a switch.
- To read a licence text in **Third-party licences**, press **Tab** until the
  text is outlined, then scroll it with the arrow keys, **Page Up**,
  **Page Down**, **Home** and **End**.
- When no control is outlined, typing works as it always has. On Numbers,
  digits fill the six tiles and then the target, **Space** or **Enter**
  commits a typed number (and **Enter** solves once all six are set); on
  Letters and Conundrum, letters fill the rack and **Enter** solves.
  **Backspace** removes the last entry and **Esc** clears the board.
- Screen readers announce each control by its on-screen label and kind —
  button, tab, radio button, switch, slider or link — and read each tile as its
  value, or "empty".

## Languages

Settings also has a language picker: **English**, plus **French, German,
Spanish, Arabic, Hebrew, Yiddish, Japanese, and Simplified Chinese** — including
right-to-left layout for Arabic and Hebrew, shown here with the display language
set to Arabic:

![Settings page in Arabic, showing the mirrored right-to-left layout](assets/screenshots/settings-arabic-rtl.png)

Switching the display language changes the UI chrome (menus, buttons,
Settings itself). For French, German, Spanish, Arabic, Hebrew and Yiddish it
also changes gameplay: the Letters and Conundrum rounds solve against that
language's own dictionary and alphabet rules (e.g. French draws a 10-letter
rack instead of 9; German keeps *ä/ö/ü* distinct from *a/o/u*), not just the
on-screen labels. Japanese and Simplified Chinese translate the interface
only, and their Letters and Conundrum rounds use the English word list. The
Numbers game is language-independent — it's arithmetic, not words.

The Japanese and Chinese text is drawn with a font from your system. Windows,
macOS, Android and iOS have one; on Linux, install a CJK font (for example Noto
Sans CJK) if the characters show as empty boxes.

Numbers shown in the interface — the word count in the sidebar, for example —
are formatted for the display language, not for your operating system's
region: `140,425` in English, `140.425` in German.
