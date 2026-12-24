# Writing style

The public text follows the writing rules of ASD-STE100, Simplified Technical English (STE), Issue 9, as far as this page
says. It is not certified. The standard is a licensed document and is not in this repository: get it from
[asd-ste100.org](https://www.asd-ste100.org/).

## Which text

| Text | What is checked |
|---|---|
| The app | Each string of `qsTr()` and `tr()`, read from a [translation catalogue](translations.md) |
| The README, [home](index.md), [how to play](how-to-play.md), [installing](installing.md), [getting started](getting-started.md), [FAQ](faq.md), [support](support.md) and [privacy](privacy.md) | The whole page |
| [`store/app-store.md`](store/app-store.md) | The block after each `store-field` comment. The notes around them are not checked |

The translations, the Google Play text and the other pages are not checked.

## Checked by script

`python3 tools/ci/check_ste.py`:

- A sentence has 25 words or fewer. A step (an item of a numbered list) has 20 words or fewer.
- A paragraph has 6 sentences or fewer.
- No contractions.
- No progressive tense ("is running") and no perfect tense ("has finished"). The script finds the usual forms only.
- No would, could, might, should, shall or may. Use must, can, will or an `if` clause.
- No e.g., i.e., etc., vs, via or and/or. No semicolon and no long dash.
- None of the words and phrases of `AVOID` in the script, which says what to write instead.
- App Store: each field is there and within its limit.

If a page must quote text that breaks a word rule, add it to `tools/docs/ste_exceptions.json` with the reason. Sentence and
paragraph length have no exceptions.

## Checked by a person

1. Use one word for one thing, with one meaning and one part of speech.
2. Use the active voice. In a step, always use it.
3. Write one instruction in each step, and start it with the verb. Put the condition first.
4. Write one topic in each paragraph, with the most important sentence first.
5. Use the articles a, an and the.
6. Do not use an -ing word as a verb or a noun, except in a technical name.
7. Do not write a noun cluster of more than three words.
8. Do not use idioms, humour or figures of speech.
9. Each word is in the STE dictionary with that meaning, or is a technical name or technical verb below.
10. Each claim is true of the build that ships.

## Technical names and verbs

STE lets a project have its own. These stay as they are, whether or not the dictionary has them.

- Products and platforms: Countdown Solver, Iain Chesworth Labs, App Store, Google Play, iPhone, iPad, iOS, Android, Windows,
  macOS, Linux, GitHub, iCloud, SCOWL, and the tools and libraries of the build.
- The game: round, tile, rack, target, numbers, letters, conundrum, deciding conundrum, vowel, consonant, word list,
  dictionary, difficulty, Easy, Normal, Hard, solution, exact solution, whole number, working, clock, timer, score, final
  scores, scoreboard, point, streak, set, player, claim, tie, share card, Play, Daily, Host, Solve.
- The interface: button, tab, sidebar, switch, key, outline, focus, label, theme, haptics, Reduce motion, link, file, folder,
  screen reader, settings.
- The project and the law: build, preset, branch, pull request, review, process, feature, release, security policy, support,
  backup, log file, download, tracking, broadcaster, endorsed, affiliated.
- Technical verbs: play, deal, solve, score, scramble, buzz, decide, tap, press, type, enter, check, mark, clear, share, copy,
  save, load, undo, reset, leave, hide, download, build, run, add, subtract, multiply, divide.

## Other choices

- Spelling is British English: colour, licence (noun), programme.
- A short label or a result of the game ("Spot on!", "Got it!") can be a fragment. A message is a full sentence.
- When you change a string of the app, keep its meaning. If the meaning changes, change each translation too.
