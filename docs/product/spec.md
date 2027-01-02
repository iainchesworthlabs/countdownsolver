# Product specification

Status: version 1.0.0 is the first release of this specification. [How to play](../how-to-play.md) describes the app for its
players, and the [roadmap](../roadmap.md) says what comes next. The library work it needed is listed in
[Engine requirements](engine-requirements.md). It says what the app does, not what it looks like.

## The pitch

Countdown Solver is a free word and numbers puzzle game with a solver inside. Play a 30-second round and then see the
best answer and how to get there. Take on the daily set that everyone gets and share your score without spoiling it.
Put a tablet or TV in the middle of the room and let it run a game night. Or type in any round and have it solved. No
ads, no accounts, no data collected, and it works offline.

## Who it is for

- People who like word and arithmetic puzzles and want a few minutes of play with feedback.
- Families, classes and friends who want one device to run a game for the room.
- People checking a round they saw or played elsewhere. Solve is for them.

## The three round types

Every mode is built from these.

### Letters

- **Tiles.** A rack of 9 letters (French: 10), drawn without replacement from the language's weighted letter pool.
- **Vowels and consonants.** In English, German and Spanish a 9-letter rack holds 3, 4 or 5 vowels; a French
  10-letter rack holds 4, 5 or 6. Arabic, Hebrew and Yiddish have no vowel rule.
- **Choosing.** The player picks "vowel" or "consonant" one tile at a time. A choice that would make a legal rack
  impossible is unavailable. "Fill the rest" draws the remaining tiles at random, and "Deal for me" draws a whole rack
  at the chosen difficulty. Without a vowel rule there is only "Deal for me".
- **Answer.** One word.
- **Valid** when all of these hold: it is at least 3 letters long; each letter uses a different tile; and it is in the
  active word list. Letters are compared after the language's folding rules (for example, French accents are ignored
  and German *ä* is not *a*). There is no separate rule for proper nouns or plurals: the word list decides.
- **Score.** One point per letter. A word that uses every tile scores double (18 points; French 20). An invalid word
  or no word scores 0. Length is counted after folding, so French *œ* is two letters.

### Numbers

- **Tiles.** Six numbers. Large tiles are 25, 50, 75 and 100, one of each. Small tiles are 1 to 10, two of each.
- **Choosing.** The player picks how many large tiles to take, 0 to 4, or "random". The rest are small.
- **Target.** A random number from 101 to 999. Generated rounds always have an exact solution.
- **Answer.** A number the player has made, with its working. Each step takes two available numbers and one of
  `+ − × ÷`, and replaces them with the result. Every result must be a positive whole number: a step that would give
  zero, a negative number or a remainder is refused. Not every tile has to be used.
- **Score**, by the distance between the answer and the target:

| Distance | Points |
|---|---|
| 0 | 10 |
| 1 to 5 | 7 |
| 6 to 10 | 5 |
| more than 10, or no answer | 0 |

### Conundrum

- **Tiles.** The letters of one word of rack length, scrambled. Generated conundrums have only one word that uses all
  the letters, and the scramble never reads as that word.
- **Answer.** One word that uses every tile.
- **Valid** when it uses every tile and is in the word list. If a typed-in or custom conundrum has several such words,
  any of them is correct.
- **Score.** 10 for a correct answer, otherwise 0. Speed does not change the score.

## The clock

- A round has 30 seconds. It starts once all the tiles (and the target) are shown. With no clock, the round ends when
  the player says they are done (in Host, when the host stops it).
- Settings offers **30 seconds**, **60 seconds** or **No clock**. The setting applies to Play, Daily and Host.
- The end of time is signalled both visibly and audibly, and announced to a screen reader.
- If the app goes into the background, the tiles are hidden. In Play and Host the clock pauses, and there is also a
  pause button. In Daily the clock keeps running.

## Answer entry

Nothing is checked, and no hint is given about validity, until the reveal. The exception is a conundrum, where each
try is checked when it is entered.

| | Touch and mouse | Keyboard |
|---|---|---|
| Letters, Conundrum | Tap rack tiles to spell; tap a letter in the answer to remove it; clear; done. | Type letters that are on the rack (with or without accents, where the language folds them). Backspace removes, Esc clears, Enter is done. |
| Numbers | Tap a number, an operator, a number; the result joins the available numbers. Undo takes back one step; clear takes back all. Tap a result or tile to make it the answer; done. | Type the digits of an available number, then `+ - * /` (`x` also means multiply), then the second number, then Enter to make the step. Backspace undoes, Esc clears, Enter on an empty line is done. |

- In Letters, the player can **keep** one word aside and look for a longer one. When the round ends with both a kept
  word and a different word on the line, the player chooses which to submit, without being told which is valid.
- In Numbers, the answer is the one the player marked, or else the last result they made. With no marked number and no
  step, there is no answer.
- When the clock ends, entry stops and what is there is the answer.
- A conundrum allows any number of tries within the time. A correct word ends the round.

## Reveal and coaching

After every round the app shows:

| Round | What the player sees |
|---|---|
| Letters | Their word, whether it counts and if not why (too short, not on the rack, not in the word list), and their points. The longest word or words. How many words there were of each length, openable to see them. |
| Numbers | Their answer, how far off it was, their points and their working. The best that could be reached and the shortest way there, one step at a time or all at once. How many different solutions exist, openable in Solve. |
| Conundrum | The answer (all answers, if more than one) and whether the player got it. |

The coaching never changes a score.

## Mode: Play

1. **Entry.** From the home screen choose Play, then **one round** (letters, numbers or conundrum) or a **game**:
   letters, letters, numbers, letters, letters, numbers, conundrum.
2. **Set-up.** Choose a difficulty (Easy, Normal, Hard; the last choice is remembered). For each letters round pick
   vowels and consonants; for each numbers round pick how many large tiles.
3. **Round.** Clock and answer entry as above.
4. **Reveal.** As above, then "Next".
5. **End.** After a game: the total out of the maximum (102; French 110), each round to review, and "Play again". After
   one round: "Another" (same type) or home.

Leaving part way discards the game, after a confirmation. Finished rounds count towards statistics.

### Difficulty

Difficulty changes which rounds are dealt, never the rules, the clock or the scoring. The measures are defined in
[Engine requirements](engine-requirements.md#e6-difficulty-rating).

- **Letters:** Easy racks have many long words; Hard racks have few.
- **Numbers:** Easy targets can be reached in 2 or 3 steps, Normal ones need 4, Hard ones need 5 or more.
- **Conundrum:** Easy scrambles leave part of the word recognisable; Hard ones do not.

In Letters, difficulty applies only to "Deal for me". In Numbers it decides the target, whoever picked the tiles.

## Mode: Daily

One set per date, the same for everyone playing in the same language, made on the device from the date.

### The set

| # | Round | Fixed set-up | Maximum |
|---|---|---|---|
| 1 | Letters | Random legal rack | 18 (French 20) |
| 2 | Numbers | 1 large tile | 10 |
| 3 | Letters | Random legal rack | 18 (French 20) |
| 4 | Numbers | 2 large tiles | 10 |
| 5 | Conundrum | | 10 |

All Daily rounds are Normal difficulty. The maximum is 66 (French 70).

### Which date

**The device's local calendar date.** The new set arrives at the player's own midnight, which is when people expect a
day to change, and a streak cannot break because of a time zone offset. With UTC the set would change mid-afternoon or
mid-morning in much of the world. The cost is that friends far apart can be on different sets for some hours; the set's
date on the share card makes that visible.

A set is identified by its date. There is no set number and no first date.

### The same for everyone

- The set depends only on the date, the language and the generator version. Numbers rounds are the same in every
  language. Letters and conundrum rounds differ by language.
- Daily always uses the bundled word list, never a custom `words.txt`.
- A language has its own letters and conundrum rounds only once its word list is large enough
  ([Languages](#languages)). Until then it plays the English ones.
- A change to the generator or to a bundled word list would change future sets. Such a change takes effect from a
  stated date at least 90 days after the release that carries it, and that release keeps what it needs to make the
  earlier sets until then.

### Playing it

1. **Entry.** The home screen shows today's number, whether it is done, and the current streak.
2. **Rounds** are played in order, each started by the player. Tiles are dealt for them.
3. **One attempt.** A round's answer is saved as it is typed. If the app is closed during a round, the clock runs on;
   when the app returns, the player has whatever time is left, and if there is none the saved answer is submitted.
4. **Reveal** follows each round.
5. **End.** The score, each round to review, the streak, the share card, and the time until the next set. Opening Daily
   again that date shows this screen.

The language is fixed for a date when its first round starts, so a date can be played only once. A set started before
midnight can be finished after it, and counts for the date it started.

### Streaks

- A date is **completed** when all five rounds have been submitted. The score does not matter.
- The **current streak** is the number of consecutive completed dates ending today, or ending yesterday if today's set
  is not yet completed. Otherwise it is 0.
- The **best streak** is the longest run ever.
- There are no freezes, repairs or purchases, and past sets cannot be played.
- Moving the device's date back cannot replay a completed date. The app does not otherwise try to detect clock changes.

### Share card

Offered as text, and as an image with the same content, through the system share sheet (clipboard where there is
none). It contains:

- "Countdown Solver Daily", the date of the set, and the language
- the total out of the maximum
- one mark per round showing its type and how well it went: full points, some points or none. The marks differ by
  shape, not only colour.
- the current streak
- "60 s" or "no clock" if the clock setting was not 30 seconds on any round
- the link `https://iainchesworthlabs.com/countdownsolver/`

It never contains letters, numbers, words or working, and no name or identifier.

### Offline

Everything works with no connection, including on the web once the page has loaded.

### Leaderboard (optional, after 1.0)

A daily leaderboard through Game Center (iOS) and Play Games (Android), off until the player turns it on. Only the
day's score is sent, and only for sets played entirely on the 30-second clock. It would require: a leaderboard set up
in App Store Connect and Play Console; platform code for each service; the Play Games SDK in the Android build; updated
privacy page, Apple privacy label and Play data safety answers; and a decision about local dates, since the services
reset daily boards on their own clock. The web and desktop downloads would have none.

## Mode: Host

One device runs a game for 2 to 8 people in the same room. Players need nothing but paper.

### Set-up

1. Enter the players' names (defaults: Player 1, Player 2 and so on).
2. Choose the game: **Short** (letters, numbers, letters, conundrum), **Full** (letters, letters, numbers, letters,
   letters, numbers, conundrum) or **Custom** (1 to 20 rounds in any order).
3. Choose the clock and difficulty.

Players take turns, in the order entered, to choose the tiles. The app says whose turn it is.

### A letters or numbers round

1. The chooser picks tiles; the app draws them and runs the clock. Players work on paper.
2. **Declare.** For each player, enter what they claim: a word length, a number, or "nothing". All claims are entered
   before any is checked.
3. **Check.** Starting with the best claim (longest word, or nearest number), the app asks each player who made it to
   show their answer: type the word, or enter the working step by step. A word must also have the declared length, and
   working must arrive at the declared number.
4. If at least one answer at that claim is valid, checking stops. If none is, move to the next best claim.
5. **Score.** Every player with a valid answer at the best valid claim scores its points (the tables above). Everyone
   else scores 0. Two numbers equally far from the target, one above and one below, count as the same claim.
6. **Reveal,** then the scores.

### A conundrum round

- The clock runs while the scramble is shown. A player buzzes by pressing their name, or their number key (1 to 8).
- The clock stops. The player says the word and it is typed in.
- Correct: they score 10 and the round ends. Wrong: they are out of this round and the clock resumes.
- The round ends when someone is right, everyone is out, or time runs out.

### Overrides and end

- The host can **accept** a word the list does not have, or **undo** a round's result. This is for house rules and is
  only in Host.
- The final screen ranks the players. Equal scores share a place; "Play a deciding conundrum" is offered when first
  place is shared.
- A game in progress is saved and can be resumed after the app is closed. Host results do not count towards personal
  statistics.

### Second screen

Nothing secret is ever on screen before the reveal, so mirroring or casting the device to a TV (HDMI, AirPlay, Google
Cast) is the supported way. A separate board-only window is not part of 1.0.

## Mode: Solve

Today's three solver screens, with what they do now: any six numbers from 1 to 100 and a target from 100 to 999; any
letters up to the rack size; a custom `words.txt`; the minimum word length, maximum results and "flag inexact"
settings. Added:

| Round | Addition |
|---|---|
| Numbers | Every distinct solution (or every closest one), shortest first. A difficulty rating. The working one step at a time. |
| Letters | A difficulty rating. Check a particular word and be told why it does or does not count. |
| Conundrum | The answer stays hidden until asked for, including for a random one. A difficulty rating. |

Two solutions are the same if they differ only in the order the same sum or product is worked in
([exact rule](engine-requirements.md#e9-all-solutions)). Solve has no clock and no score, and does not affect statistics.

## Saved data

Everything is stored on the device. Nothing is synced by the app, though the operating system's own backup may include
it.

| Data | Contents |
|---|---|
| Settings | Theme, display language, clock, difficulty, sound, haptics, reduced motion, and the Solve settings |
| Statistics | From Play and Daily, per round type: rounds played, total points, full-points rounds, longest word, exact numbers rounds |
| Daily history | Per date: language, generator version, each round's answer, points and clock setting |
| Streaks | Current and best (derived from the history) |
| Game in progress | The Daily round under way; the Host game under way |
| `words.txt` | The player's own word list, as today |

Settings has **Reset statistics and history**, with a confirmation. It leaves the settings and `words.txt`.

### Upgrading from the released app

These must carry over unchanged. The organisation name `CountdownSolver`, application name `Countdown Solver` and
application identifier `com.iainchesworthlabs.countdownsolver` therefore do not change, and no organisation domain is
added, even if the display name does.

| Key | Values | Default |
|---|---|---|
| `appearance/theme` | `light`, `dark`, `system` | `system` |
| `solver/minLen` | 3 to 5 | 4 |
| `solver/maxResults` | 20 to 150 | 60 |
| `solver/flagInexact` | `true`, `false` | `true` |
| `language/code` | a supported language code | the system language if supported, else `en` |

`words.txt` in the app's configuration folder also carries over. New data has a version number so that later releases
can convert it. An invalid or unreadable value falls back to its default; unreadable history is set aside, not
deleted. Releases up to `v0.3.0-beta.4` used a different Android application identifier, so nothing can be carried over
from them on Android.

## Accessibility

Every mode must be usable under each of these.

- **Keyboard.** Every action has a keyboard route, in reading order, with a visible focus indicator.
- **Screen reader.** Every control and tile has a name and role. The app announces the tiles and target when dealt,
  10 seconds left, time up, and the result. It does not announce every second.
- **Time.** The 60-second and no-clock settings cost nothing but a note on the Daily share card.
- **Reduced motion.** Follows the system setting, with its own switch. Tile and clock animation become instant
  changes; the remaining time is still shown.
- **Sound and haptics.** Each can be turned off. Neither ever carries information that is not also on screen. Sound
  follows the device's silent mode where the platform has one.
- **Colour and contrast.** Text meets WCAG 2.2 AA (4.5:1, or 3:1 for large text); controls and focus indicators meet
  3:1. Nothing is shown by colour alone.
- **Size.** Text follows the system text size up to 200% without loss of content. Touch targets are at least 44 by 44
  points.
- **Right to left.** In Arabic, Hebrew and Yiddish the interface mirrors and racks and words read right to left.
  Numbers and arithmetic stay left to right.

## Languages

The interface stays in the nine current languages: English, French, German, Spanish, Arabic, Hebrew, Yiddish, Japanese
and Simplified Chinese. One setting chooses both the interface and the word list, as today. Japanese and Simplified
Chinese play letters rounds in English. Numbers rules are the same everywhere.

Seven languages have a list of their own, from about 46,500 words (Yiddish) to about 434,000 (Hebrew). A list is **large
enough** for Daily when it has at least 20,000 words, at least 2,000 of them of rack length, and a licence that allows
store distribution. Play, Host and Solve use the language's own list whatever its size, say so when it is small, and
relax difficulty when no round matches it.

At 1.0 all seven lists are large enough, so each of these languages has its own Daily. Japanese and Simplified Chinese
play the English one. The lists come from open sources ([word lists](https://github.com/iainchesworthlabs/countdownsolver/blob/develop/docs/word-lists.md)).
They were put in place before Daily ships because replacing one later would change the sets.

## Platforms

| | iOS and iPadOS | Android | Web | Windows | macOS | Linux |
|---|---|---|---|---|---|---|
| Delivery | App Store | APK in the GitHub releases; Google Play after 1.0 | iainchesworthlabs.com | Direct download | Direct download | Direct download |
| Main input | Touch, keyboard | Touch, keyboard | Both | Keyboard, mouse | Keyboard, mouse | Keyboard, mouse |
| Window | Full screen, both orientations | Full screen, both orientations | Browser window | Resizable | Resizable | Resizable |
| Share | Share sheet | Share sheet | Share sheet, else clipboard | Clipboard | Share sheet or clipboard | Clipboard |
| Haptics | Yes | Yes | No | No | No | No |
| Custom `words.txt` | No | No | No | Yes | Yes | Yes |
| Leaderboard, if added | Game Center | Play Games | No | No | No | No |
| Saved data | App storage | App storage | Browser storage; clearing site data erases it | User profile | User profile | User profile |
| Offline | Yes | Yes | After the page loads | Yes | Yes | Yes |

All platforms have all four modes.

## Privacy

Countdown Solver collects no data. It has no accounts, ads, purchases, analytics or crash reporting, asks for no
permissions, and makes no network requests of its own. Links open in the browser only when the player chooses them.
Sharing sends what the player sees, to where they choose. Logs stay on the device. The web version is served by an
ordinary web host, which sees the visitor's address as any website does. Store answers: Apple "Data Not Collected";
Google Play, no data collected or shared. The iPhone and iPad builds have a profiler, off until a person starts it on the
hidden Developer card (see [profiling](../profiling.md)); it needs the local network permission and does not use the
internet. A leaderboard, if added, would be the one exception and would be described as
such.

## The name and trademarks

The app is called Countdown Solver. It is an independent puzzle game.

This statement appears on the About screen, in each store description, on the web page and in the README:

> Countdown Solver is an unofficial app. It is not affiliated with or endorsed by the television programme Countdown,
> its broadcaster or its producers.

These must never appear in the app, its assets, its store listings or its web page:

- the programme's logo, lettering, set, colours as a scheme, or any image from it
- its clock face, or anything drawn to resemble it
- its theme or clock music, or sounds made to resemble them
- the names, likenesses or voices of its presenters or contestants, or the names of its segments (one exception: the third round is called "Conundrum", an ordinary English word, which the
  owner decided to keep on 2026-12-16)
- "official", "as seen on TV", or any wording that suggests a connection
- the broadcaster's or producers' names, except in the statement above

The fallback name, in case a store objects, is **Sum & Spell**. The stores and trademark registers have not yet been
checked for it. The identifiers in
[Upgrading from the released app](#upgrading-from-the-released-app) stay as they are if it is used.

## Not in 1.0

Leaderboards, online multiplayer, players joining from their own phones, accounts, cloud sync, a server, ads, purchases,
notifications, an archive of past Daily sets, streak freezes, achievements, a separate TV window, tvOS or watchOS apps,
desktop store releases, definitions of words, and new languages.

## Decisions

Settled by the owner on 2026-12-11.

| # | Question | Decision |
|---|---|---|
| 1 | Does Daily change at local midnight or at UTC midnight? | Local. See [Which date](#which-date). |
| 2 | Are leaderboards in 1.0? | No. They may be added later; without them the privacy answer is simply "no data". |
| 3 | The non-English word lists are too small for a game. What ships in 1.0? | Daily letters rounds in English everywhere, other modes as today. A language gets its own Daily when an openly licensed list is large enough. By 1.0 all seven lists were ([languages](#languages)). |
| 4 | Can the English list be distributed in the stores? | Yes. It is now built from SCOWL, an openly licensed list. |
| 5 | In Host, does only the best answer score, or every valid answer? | Only the best. It makes declaring matter. |
| 6 | May Daily be played on a 60-second or no clock? | Yes, marked on the share card. |
| 7 | What is the fallback name? | "Sum & Spell", subject to checking the stores and trademark registers. |
| 8 | Are generated numbers rounds always solvable exactly? | Yes. Solve still handles any input. |
| 9 | How is a Daily set identified? | By its date, not by a number. |
