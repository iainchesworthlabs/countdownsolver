# Release checklist: from today to 1.0

Every step between the present state and the 1.0 release, in order. Each is marked:

- **[automation]**: a workflow does it, no one needs to act.
- **[agent]**: an agent (or any contributor) does it in a pull request.
- **[owner]**: only the owner can, because it needs an account, a secret, a setting or a decision. Each has the exact
  names and clicks, so it can be followed without other context.

Version 1.0.0 is on the App Store, on the web and in the GitHub releases since 2026-12-29. The open boxes are for Google
Play, which follows after 1.0, and for later work.

Tick a box in the pull request that finishes the step. Last reviewed 2026-12-12 for the stores' rules; the stores change
them, so re-read the **verify** lines on [Apple](store/app-store.md) and [Google](store/google-play.md) pages at submission.

## 1. Before there is anything to submit

- [x] **[agent]** Listing text, questionnaire answers and asset sizes written: [App Store](store/app-store.md),
  [Google Play](store/google-play.md).
- [x] **[agent]** Privacy page and support page written, published at
  `https://iainchesworthlabs.com/countdownsolver/privacy/` and `.../support/` by the next site release.
- [x] **[agent]** Name and licence findings: [name and licences](store/name-and-licences.md).
- [x] **[agent]** Privacy manifest, export-compliance key, Android target level and 16 KB alignment in the packaging files, and
  the upload steps in `release.yml` (each off until its variable is set): see [releasing](releasing.md).
- [ ] **[owner]** Settle the decisions in [name and licences](store/name-and-licences.md): sole authorship of the code; Qt licence
  for the iOS build; the provenance of the non-English word lists; the wording of the "unofficial" statement; and the register
  search for COUNTDOWN. Decided 2026-12-16: the "unofficial" wording in the specification stands, the Qt licence for iOS is
  settled, and the third round keeps the name "Conundrum".
- [x] **[agent]** The app changes in [what the app must add](store/name-and-licences.md#what-the-app-must-add-for-review)
  (package G): the statement, the privacy and support links and the licence screen.
- [ ] **[agent]** The icon, screenshots, feature graphic and preview video in the sizes the listing pages give (package H).

## 2. Accounts and agreements (owner only)

Apple:

- [x] Apple Developer Program membership for the organisation or person who will publish (developer.apple.com, Account), paid
  and current.
- [x] In App Store Connect, **Business**: the Paid Apps agreement is not needed for a free app, but the free-apps agreement must
  be accepted (Agreements, Tax and Banking: accept anything shown as "Review").
- [x] **Certificates, Identifiers and Profiles**: the App ID `com.iainchesworthlabs.countdownsolver` exists (Identifiers).
- [x] An App Store distribution provisioning profile for that App ID exists (Profiles). Already stored as the repository secret
  `IOS_PROVISIONING_PROFILE_BASE64` on 2026-10-29; renew it before it expires (the iOS job warns).
- [x] App Store Connect has the app record "Countdown Solver" ([its values](store/app-store.md)).
- [x] Under **TestFlight**, create an internal group and add the testers (up to 100 users of the team).

Google:

- [ ] A Google Play Console developer account, paid ($25 once). Choose **organisation** if there is a registered business,
  because personal accounts created after 13 November 2023 must run a closed test with 12 testers for 14 days
  ([Google Play listing](store/google-play.md#closed-testing-before-production)).
- [ ] Complete the identity verification and the contact details Play Console asks for (public developer address, e-mail).
- [ ] **Create app**: name "Countdown Solver"; default language English (United Kingdom); App; Free; accept the declarations.
- [ ] **Setup, App signing**: choose Play App Signing (the default). Keep the existing upload key; its secrets are already stored as
  `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS` and `ANDROID_KEY_PASSWORD`.

## 3. Secrets and variables (owner only)

Set in GitHub: repository `iainchesworthlabs/countdownsolver`, Settings, Secrets and variables, Actions. Never put a value in a
file, a pull request or a chat. Present on 2026-12-12 and needing nothing: `ANDROID_KEYSTORE_BASE64`,
`ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`, `IOS_PROVISIONING_PROFILE_BASE64`, the organisation
secrets `IOS_DIST_CERT_P12_BASE64`, `IOS_DIST_CERT_PASSWORD`, `APPSTORE_API_KEY_ID`, `APPSTORE_API_ISSUER_ID`,
`APPSTORE_API_PRIVATE_KEY`, `REPO_GPG_PRIVATE_KEY`, `REPO_GPG_PASSPHRASE`, `RELEASE_BOT_APP_ID`, `RELEASE_BOT_PRIVATE_KEY`, and
the variable `SIGN_IOS_UPLOAD` (`true`).

For Google Play, new:

- [ ] In Google Cloud (any project), create a **service account** for uploads, and create a JSON key for it.
- [ ] In Play Console, **Users and permissions**, **Invite new users**: the service account's e-mail, with the permission
  **Release to testing tracks** (and **Release apps to production** when you want production), for this app only.
  (Some accounts must first link the Cloud project under **Setup, API access**.)
- [ ] Add the repository secret **`PLAY_SERVICE_ACCOUNT_JSON`**: the whole text of the JSON key file.
- [ ] Add the repository variable **`PLAY_TRACK`**: `internal` for internal testing (start here). Other values: `alpha` is the
  closed track, `beta` is open testing, `production`. Leave it unset or `false` for no upload.
- [ ] Optional repository variable **`PLAY_RELEASE_STATUS`**: `draft` (the default; the owner presses **Roll out** in Play
  Console) or `completed` (rolls out at once, only once the app has had its first release).

Settings of the repository itself (the site, release approvals) are managed in separate work. Nothing in `release.yml` needs a
new approval.

## 4. Store pages (owner only, pasting from the listing pages)

App Store Connect:

- [x] **App Information**: category Games, Word, then Puzzle; Content Rights: "does not contain, show or access third-party
  content"; age rating answers from [the listing page](store/app-store.md#age-rating).
- [x] **App Privacy**: "No, we do not collect data from this app", and the privacy policy URL.
- [x] **Pricing and Availability**: Free, all territories you want.
- [x] **Prepare for Submission**: paste name, subtitle, promotional text, description, keywords, support URL, marketing URL,
  copyright, and review notes; upload the screenshots (and preview video) from package H; export compliance already answers
  itself from the build.

Play Console:

- [ ] **Main store listing**: name, short and full descriptions, icon, feature graphic, phone and tablet screenshots.
- [ ] **App content**: privacy policy, ads (none), app access, content rating (IARC), target audience, data safety (nothing
  collected), and the news, government, financial and health questions (all no).
- [ ] **Store settings**: category Game, Word; contact e-mail, website.

## 5. Test builds

- [x] **[owner]** Push a pre-release tag from `develop` (for example `v1.0.0-beta.1`; see [releasing](releasing.md)) and approve
  the run when it asks. This is the first run of the upload steps, which have not been run before.
- [ ] **[automation]** The iOS job builds, signs, validates with Apple and uploads (`SIGN_IOS_UPLOAD`). The Android job builds and
  signs the `.apk` and `.aab`, checks the 16 KB alignment, and uploads the `.aab` to `PLAY_TRACK`.
- [x] **[owner]** App Store Connect, TestFlight: wait for processing; if it shows "Missing Compliance" or a privacy manifest warning
  in the e-mail, send the e-mail's text to an agent. Install on at least one iPhone and one iPad.
- [ ] **[owner]** Play Console, Testing, Internal testing: add the testers' e-mail list, copy the opt-in link, install on at least
  one phone and one tablet. Check that the version, the icon and the About screen are right.
- [ ] **[owner]** If the Play account is personal: Testing, Closed testing, create a track, add 12 testers who opt in, and keep
  them opted in for 14 days; then **Apply for production**.
- [ ] **[owner]** Test devices: an iPhone and an iPad with the current iOS, an Android phone and a tablet, one with a small screen.
  Play through each mode, switch language, turn sound and haptics off, rotate, and use a screen reader once.
- [x] **[agent]** Fix what the tests find, in pull requests.

## 6. Submission

- [x] **[agent]** A release pull request (`chore/release-1-0-0`) assembles `CHANGELOG.md` and raises the coverage floors
  ([releasing](releasing.md#making-a-final-release)).
- [x] **[owner]** Merge it, then push the tag `v1.0.0` from `develop` and approve the run.
- [x] **[automation]** The release is published on GitHub and `main` moves to the tag; the site branch moves, so the privacy
  and support pages and the web app go live; iOS and Android builds are uploaded.
- [x] **[owner]** Open the three store URLs in a private window: privacy, support, marketing.
- [x] **[owner]** App Store Connect: the new version, **Build**, choose the uploaded build; add "What's New"; **Add for Review**,
  then **Submit for Review**. Reply to the reviewer in Resolution Center if asked; the first review usually takes a day or two.
- [ ] **[owner]** Play Console: **Production**, **Create new release**, add the build from the track (or let the upload go to
  `production` by setting `PLAY_TRACK`), **Send for review** (**Send changes for review** if asked).
- [x] **[owner]** Choose manual or automatic release after approval, and release.

## 7. After release

- [ ] **[owner]** Watch App Store Connect and Play Console for review messages and a trademark or policy notice from either store.
  The risks and what to do are in [name and licences](store/name-and-licences.md).
- [x] **[agent]** Change `docs/icl-app.json` from `coming-soon` to the live status, and add the store links, in a pull request.
- [x] **[agent]** Update [how to play](how-to-play.md) and [installing](installing.md) with the store links.
- [ ] **[owner]** Later: more store languages (translate the listing text after a native speaker has read it), leaderboards,
  desktop downloads signing.
