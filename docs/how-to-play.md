# How to play

The app opens on a home screen with a card for each mode: **Play**, **Daily**, **Host** and **Solve**.
The navigation (the sidebar on a wide window, the tabs along the bottom of a phone) takes you back to
it and on to Settings. Solve and the other modes are described below.

## Host

![The Host scoreboard](assets/screenshots/host-scoreboard.png)

One device runs a game for 2 to 8 people in the same room; the players need nothing but paper. Mirror or cast
the screen to a TV: nothing secret is ever on it before the reveal.

1. **Set-up.** Enter the players' names (they default to Player 1, Player 2 and so on), choose **Short**
   (letters, numbers, letters, conundrum), **Full** (the seven rounds of Play) or **Custom** (1 to 20 rounds in
   any order). The clock and difficulty are the ones in Settings and on Play.
2. **Turns.** The players take turns, in the order entered, to choose the tiles; the screen says whose turn it is.
3. **A letters or numbers round.** The tiles and the clock are shown; the players work on paper. Then each
   player's claim is entered, a word length or a number or "nothing", all before any is checked. Checking starts
   with the best claim (the longest word, or the number nearest the target): its players show their answers (the
   host types the word, or enters the working step by step), and checking stops at the first claim with a valid
   answer. Every player with a valid answer at that claim scores its points; everyone else scores 0. Two numbers
   equally far from the target count as the same claim.
4. **A conundrum.** The clock runs while the scramble is shown. A player buzzes by pressing their name or their
   number key (1 to 8); the clock stops and the host types the word they say. A correct word scores 10 and ends
   the round; a wrong one puts that player out of the round and the clock resumes. The round ends when someone is
   right, everyone is out, or time runs out.
5. **House rules.** The host can accept a word the list does not have, and undo the last round's result.
6. **The end.** Players are ranked, equal scores sharing a place; if first place is shared, "Play a deciding
   conundrum" is offered. A game in progress is saved, and offered again the next time Host is opened. Host results
   do not count towards your statistics.

## Daily

![The Daily result and share card](assets/screenshots/daily-result.png)

One set a day, the same tiles for everyone playing in the same language, made on your device from the
date (so no connection is needed). The new set arrives at your own midnight; the set's number is on the
share card. Today's set is five rounds: letters, numbers (one large number), letters, numbers (two large
numbers) and a conundrum, up to 66 points. Every round is at Normal difficulty. Until a language has a word
list big enough for its own Daily, every language plays the English one.

- **Start today's set**, then start each round when you are ready. The round's clock is the one in Settings
  (30 or 60 seconds, or none). If you close the app during a round, the clock keeps running; when you come
  back you have the time that is left, and if there is none, what you had entered is your answer.
- **One attempt.** A date can be played once, and past dates cannot be played. Moving the device's date back
  does not let you replay a completed date.
- **Streak.** A date counts when all five rounds are submitted, whatever the score. The streak is the number
  of consecutive completed dates ending today (or yesterday, if today's set is not finished yet). There are
  no freezes or repairs.
- **Result.** Your score, any round to review, the time until the next set, and a card to share: the set's
  number, the language, your total, one mark for each round (a letter for its kind, and a full, half or empty
  bar for full points, some points or none) and the streak. It is sent as text and as an image through the share
  sheet on iPhone, iPad, Android and in browsers that have one (text only on Android and in the browser), and
  copied to the clipboard on Windows, macOS and Linux. It never contains letters, numbers or words, or a name.
  A 60-second or no-clock round is noted on it.

![Home screen](assets/screenshots/home.png)

## Play

![A Play round](assets/screenshots/play-round.png)

![The coaching after a round](assets/screenshots/play-reveal.png)

Choose **Difficulty** (Easy, Normal or Hard; it is remembered), then either **one round** (numbers,
letters or a conundrum) or **Full game**: letters, letters, numbers, letters, letters, numbers and a
conundrum, out of 102 points (110 in French). Difficulty changes which rounds are dealt, never the rules,
the clock or the scoring.

- **Letters.** Pick "Vowel" or "Consonant" one tile at a time (a choice that would make a legal rack
  impossible is greyed out), "Fill the rest" to draw the others, or "Deal for me" for a whole rack at the
  chosen difficulty. Tap tiles, or type letters, to spell a word; Backspace removes a letter, Esc clears,
  Enter is done. "Keep" sets a word aside while you look for a longer one. A word scores a point a letter,
  double for using every tile.
- **Numbers.** Choose how many large numbers (0 to 4, or random). Tap a number, an operator and a number to
  make a step; or type a number, `+ - * /` (`x` also multiplies), another number and Enter. Every result must
  be a positive whole number. Tap a result to mark it as your answer, otherwise the last result is. 10 points
  for the target, 7 within 5, 5 within 10.
- **Conundrum.** Spell the one word that uses every tile. Each try is checked as you enter it, and you may try as
  often as the clock allows. 10 points.

The clock (30 seconds, 60 seconds or none, in **Settings**) starts when the tiles are shown. The tiles are hidden and the
clock pauses if the app goes to the background, and there is a pause button. When time is up what is on the
line is your answer.

After each round you see your answer, whether it counts and why not if it does not, your points, the best
possible answer, and how to get there; for numbers, one step at a time or all at once. The coaching never
changes the score. After a game you see the total and can review any round. Leaving a game part way asks
first, and the game is discarded.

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

   - A **difficulty** rating (Easy, Normal or Hard, by how many steps the shortest
     exact solution needs), or "No exact solution" if the tiles cannot make the
     target.
4. **Show every solution** lists every distinct way to reach the target (or, if it
   cannot be reached, every way to reach the closest values), shortest first. Two
   solutions are the same if they differ only in the order the same sum or product
   is worked in. Open a solution to read its working one step at a time.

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
   - A **difficulty** rating for the rack.
3. **Check a word** tells you whether a particular word counts for the rack, and if not
   why: it is too short, it needs a letter the rack does not have, or it is not in the
   word list.

## Conundrum

![Conundrum page](assets/screenshots/conundrum.png)

1. Nine scrambled letters are shown as tiles — use the `↻` button to
   generate a new one, or type your own nine letters.
2. The answer stays hidden, for a random conundrum as well, until you press
   **Show the answer**: then a grid of accent tiles spells out the word that uses
   every letter, with any other valid answers below it. A **difficulty** rating
   (how much of the word is left recognisable in the scramble) is shown too.

## Settings

![Settings page](assets/screenshots/settings.png)

- **Appearance** — light, dark, or system (follows your OS setting).
- **Game** — the round length for Play, Daily and Host (30 seconds, 60 seconds or no clock), and
  **Reset statistics and history**, which asks first and clears only the statistics and the Daily history
  (not your settings, your word list or a Host game in progress).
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
