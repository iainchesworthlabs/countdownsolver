# Design directions: brief

**Chosen: [Arcade](arcade/NOTES.md)** (the owner, 11 December 2026).

Countdown Solver is becoming a free puzzle game with the solver as its engine. The owner chose from three mocked
directions before any app code changed. Open [`index.html`](index.html) to compare them.

## What is weak today

Judged from [`src/app/DESIGN_SPEC.md`](../../../src/app/DESIGN_SPEC.md), `Theme.qml` and the
[screenshots](../../assets/screenshots/).

- **It is a data-entry form.** Number pads, a digit keypad and a Solve button. Nothing asks the player to think first.
- **There is no moment.** No clock, no tension, no reveal. The answer appears in a card beside the form.
- **Everything weighs the same.** Tiles, pads, keys and buttons are all pale rounded rectangles with a 1 px border, so
  the six numbers that matter do not stand out from the controls.
- **One accent does every job.** Teal marks the target, the navigation, the badges and the large numbers.
- **The phone layout splits cause from effect.** Input and Results are two tabs, and much of the screen is empty.
- **Small labels are faint.** `faint` (`#9a978d`) on `bg` (`#f7f6f3`) is below 3:1.
- **No identity.** The mark is the letter C in a square. Nothing would be recognised on a home screen.

## Design goals

1. **Play first.** One tap from opening the app to a running round.
2. **The tiles are the star.** What you play with looks and feels different from the controls around it.
3. **Time you can feel** without reading a number, and without stress for people who dislike it.
4. **The reveal is the reward.** Best answer, how far off you were, and the working, told as a short story.
5. **Readable across a room** in Host mode, and in one hand on a phone.
6. **Recognisably ours.** An original look, timer and icon.

## The four modes

| Mode | What it does |
|---|---|
| Play | A numbers, letters or conundrum round against a 30-second clock, then the solver coaches you. |
| Daily | One date-seeded set of rounds for everyone, a streak, and a result card to share. |
| Host | The device runs a game night for 2 to 8 people: draws tiles, runs the clock, checks answers, keeps score. |
| Solve | Today's solver, with every solution, a difficulty rating and step-by-step working. |

Rules and scoring shown in the mocks are illustrative. The product specification decides them.

## Shared constraints

- **Nothing from the TV show.** No likeness of its clock, set, colours, logo, typography or music. In particular: no
  round clock face with a sweeping hand, and no blue-and-yellow studio scheme. The name stays "Countdown Solver".
- **Platforms:** iPhone, iPad, Android, web (WebAssembly), Windows, macOS, Linux. Built in Qt 6 Quick/QML, so favour
  what it draws cheaply.
- **Languages:** eight, including right-to-left ones. Layouts mirror; arithmetic stays left to right. Leave room for
  text a third longer than English.
- **Accessibility:** text contrast at least WCAG AA, touch targets at least 44 pt, state never shown by colour alone,
  reduced motion respected.
- **Art and fonts:** all artwork original (SVG or CSS). A font is used only if its licence lets the app bundle it;
  the mocks use system fonts and name the recommended one.
- **Mocks:** static HTML, CSS and a little JavaScript. No build step, no frameworks, no network requests.

## What each mock shows

Home with the four modes, a Play numbers round with a running timer, the coaching reveal, a Play letters round, the
Daily result with streak and share card, the Host scoreboard, Solve results, one right-to-left screen and an app icon
concept; at 390 px and 1280 px wide, light and dark.

Each is `<name>/index.html`. Query parameters pick a state directly: `?screen=` (`home`, `numbers`, `reveal`,
`letters`, `daily`, `host`, `solve`, `rtl`, `icon`), `&theme=` (`light`, `dark`) and `&still=1` (freeze the timer for
a screenshot).

All three use the same sample data, so they can be compared like for like.
