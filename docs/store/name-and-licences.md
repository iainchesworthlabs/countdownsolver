# Name and licences

What could stop the stores or a rights holder, with the evidence found on 2026-12-12 and a recommendation for each. This is
a risk assessment from public sources, not legal advice. The owner decides what is marked **Owner decides**.

## The name

**Decision made (owner, 2026-12-12): the app stays "Countdown Solver".** No rename is recommended and the fallback name was not
researched further. What follows is the one risk to know about.

| Question | Risk | Evidence |
|---|---|---|
| Will a store reject the name at review? | Low | Both stores enforce trademark rules mainly on complaint. Unofficial apps with "Countdown" in the title have been listed for years: "Countdown Game & Solver" (iOS, live since 2018, updated 2024) and "Countdown Numbers & Letters 2" (live since 2016, says it is inspired by the show, no disclaimer). The official app has had no update since 2016. I found no reported takedowns, which is weak evidence because takedowns are rarely published. |
| Will the rights holder complain later? | Medium | "Countdown" is a Channel 4 programme running since 1982, based on the French "Des chiffres et des lettres". A UK application for a COUNTDOWN word mark in classes 9, 16, 28 and 41 was filed on 13 October 2025 (UKIPO journal; the applicant could not be seen). The registers could not be searched directly (UKIPO refused the fetch; EUIPO and USPTO need an interactive search). The word is also an everyday word used by many unrelated timer apps, which helps but does not protect a game that evokes the programme. |
| Apple and Google rules involved | | Apple guidelines 5.2.1 (third-party trademarks), 4.1(c) (another developer's name or brand) and 2.3.7 (trademarked terms in metadata). Google Play's impersonation and intellectual property policy (unauthorised use of a similar trademark likely to confuse about source). Neither mentions television-show names as such. |

What lowers the risk, all already in the [specification](../product/spec.md#the-name-and-trademarks): no logo, clock face, music,
presenter names or imagery; the "unofficial" statement in the app and every listing; no "official" or "as seen on TV".

**Recommendation.** Keep the name. Make the exposure small: put the statement in the app (see below), keep "Countdown" out of
keywords and screenshots, lead the listing with the game and not the programme, and keep the old name's search results from
mattering by never mentioning the programme except in the statement. If a complaint comes, the store tells you and gives time
to answer; a rename of the store name and the display name is a metadata change only (the bundle and package identifiers stay).

**Owner decides:** (1) search the UK, EU and US registers once yourself, or by a trade-mark attorney, for COUNTDOWN in classes
9, 28 and 41, and see who filed the October 2025 application; (2) whether to accept a medium risk of a later complaint.

**A word in the game itself.** The specification forbids "the names of its segments", yet the third round type is called
"Conundrum", which is the programme's name for its final round. "Conundrum" is an ordinary English word, so the risk is small,
but the specification and the product disagree. Recommendation: rename the round in the app and in the listings to a plain term
("Nine-letter puzzle" is what the listing text above says), or keep the word and amend the specification. The listing text on
these pages avoids it, and so does the keyword list. **Decided 2026-12-16:** the owner keeps the name "Conundrum" in the app,
and the specification allows it. The listings and screenshots may use it.

## Word lists and other bundled material

| Component | Licence | Store use | Finding and recommendation |
|---|---|---|---|
| English word list (`words_en.txt`) | Built by `tools/build_word_list.py` from SCOWL 2020.12.07, size up to 80, under `LicenseRef-SCOWL`, with the UK Advanced Cryptics Dictionary notice | Allowed | Permissive, no share-alike. The notice must be shown and reproduced verbatim; both texts are in `LICENSES/LicenseRef-SCOWL.txt` and the licence screen shows the notice. |
| French, German, Spanish, Arabic, Hebrew, Yiddish lists (181 to 618 words each) | Recorded as project work (GPL-3.0-or-later in `REUSE.toml`); no upstream source is recorded | Unconfirmed | They are small hand-made lists with no stated source, so there is no upstream licence to breach, but the repository cannot prove it. A separate work package is replacing or clearing them; this page does not duplicate it. Until it reports: the owner writes down where each list came from, or ships 1.0 with English lists in Daily only (which is what the specification already does). |
| Fonts: Barlow, Barlow Condensed, Cairo, Noto Sans Hebrew | SIL Open Font Licence 1.1; texts in `resources/fonts/*-OFL.txt` | Allowed | The OFL asks that the copyright and licence travel with the font. The licence screen shows a name and a link only. See "What the app must add". |
| Sounds (22 files) | Synthesised by `tools/build_sounds.py` from sine waves and noise; nothing sampled | Allowed | Provenance is clean. They must not imitate the programme's music or clock; none does. |
| Haptics | Platform APIs | Allowed | No licence issue. |
| Icon and images | Project-authored | Allowed | Package H makes the store icon; it must not resemble the programme's logo. |
| vcpkg dependencies | None ship (Catch2 is test-only) | Allowed | |
| Qt 6.12 (Core, Gui, Quick, QuickControls2, Concurrent) | LGPL-3.0 (and GPL-3.0, or commercial) | Android: allowed; iOS: **problem** | See below. |
| The app itself | GPL-3.0-or-later | **Problem for the App Store** | See below. |

### Qt and the App Store

This is the one finding that could stop the iOS release, and it is not about the name.

- Qt on iOS links **statically** into the app. The LGPL-3.0 lets a user replace the library, which a signed App Store build does
  not allow, and Qt's own advice is to use a commercial licence for iOS. The GPL-3.0 route has the same difficulty.
- The app is itself **GPL-3.0-or-later**. A copyright holder may distribute their own work through the store (the GPL binds
  others, not the holder), but only for code they own entirely. The repository has no contributor licence agreement, so check
  that nobody else has contributed code. Apple's terms are also widely read as incompatible with the GPL for third-party code,
  which matters for Qt, not for the owner's own code.
- Google Play is tolerant: with Qt shipped as separate `.so` files in the bundle and the full source offered, the LGPL can be met.
- Heart Boom Maths is an Iain Chesworth Labs game built on Qt and shipped through the App Store; whatever licence choice was
  made for it is the precedent. I could not see it from here.

**Recommendation.** Before submitting to Apple: (1) confirm sole authorship of all code; (2) decide on a commercial Qt licence
for the iOS build (or take the legal view that the app's own source offer and Qt's LGPL relinking offer suffice, which is a
risk Apple's reviewers do not usually test but which a rights holder could); (3) add an App Store exception to the app's
licence if it stays GPL. Google Play and the website can go ahead on the present licences. **Owner decides** all three.

The web build uses Qt under GPL-3.0 (`web/notices.txt`) and links the source, which is consistent.

## What the app must add for review

Each is a requirement from a store rule or a licence. Items 1 to 7 are in the app from 2026-12-17: the statement and the links are in Settings, About, and the licence texts, copyrights and source links are in Third-party licences. The Qt entry cites the LGPL-3.0 text and links to the source of the Qt release in use, which is what a dynamically linked build needs; the owner has settled the Qt licence for iOS (see the [release checklist](../release-checklist.md)), so check that this wording matches it before a first iOS submission.

| # | Requirement | Where it comes from |
|---|---|---|
| 1 | The "unofficial, not affiliated" statement on the About screen, in `qsTr`, with the wording in the [specification](../product/spec.md#the-name-and-trademarks) once the owner signs off on it. It is in the privacy page and the listings today but **not in the app**. | The spec; Apple 5.2 and 2.3; the roadmap. |
| 2 | A link to the privacy policy inside the app (Settings, About): `https://iainchesworthlabs.com/countdownsolver/privacy/`. | Apple guideline 5.1.1(i). |
| 3 | A link to support (`https://iainchesworthlabs.com/countdownsolver/support/`) in the same place. | Apple 1.5. |
| 4 | Licence screen: copyright line and a "Show licence text" notice for each OFL font, not only a link. | OFL 1.1, condition 2. |
| 5 | Licence screen: an entry for the app's own licence with the source link, and one for the own-work material (sounds, icon, word lists, translations). | GPL-3.0; completeness. |
| 6 | Licence screen: the Qt entry with its copyright, licence text, source offer for 6.12.1 and the third-party components Qt bundles, worded to match the owner's Qt decision above. | LGPL-3.0 section 4. |
| 7 | The SCOWL and UK Advanced Cryptics Dictionary notice stays reachable from About in two taps. | The SCOWL licence. |
| 8 | Settings and scores remain on the device and no network call is added. If a feature adds one, the privacy answers, the export compliance answer and the privacy manifest must change first. | Privacy and export answers on the store pages. |
| 9 | Decide on the "Conundrum" name (above). | Spec; trademark risk. |

None of these needs a permission or a new library.
