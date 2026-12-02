---
title: "Homework 02: The Message Board Vault Hunt, Evidence and Reflection"
---

| | |
|---|---|
| **Student** | Preston Paris |
| **Course** | CSC 4360 Mobile App Development (Homework 02, undergraduate track) |
| **Test date** | December 1, 2026 |
| **Platforms** | Android emulators: "Medium Phone" (Android 17) and "flutter_pixel" (Android 16) |
| **Firebase project** | `mad-hw02-board` (Spark plan): Authentication (email/password) + Cloud Firestore |
| **Repository** | *https://github.com/PrestonParis/mad_hw02_message_board* |
| **APK** | `HW02_MessageBoard.apk` (release build, tested end to end, see Section 3) |

> **AI-use disclosure.** I used **Claude Code (Anthropic, model Claude Opus 5.5)** on **December 1, 2026** to build this app, run the tests, and draft this document, *including the written answers in Sections 4–6*. I reviewed the drafts. Every result reported here comes from a test that was actually run: the screenshots, rules-test output and REST responses are in the repository's `evidence/` folder.

# 1. Rubric map

| Rubric row | Where the evidence is |
|---|---|
| Firebase setup, splash, AuthService (15) | Fig. 1; `lib/main.dart`, `lib/services/auth_service.dart` |
| Registration, login, user record (20) | Figs. 2–6; Fig. 7 (all five fields); release check 3 |
| Data model + BoardService (15) | README "Data model" table (writer for every field); `lib/services/board_service.dart` |
| CRUD + live stream (15) | Figs. 8–14; release checks 6–11 |
| Security rules + ownership (10) | Section 2.6 (production 403s); 10 automated rules tests (Spice #2) |
| Test plan + evidence (10) | Sections 2–3; spice records |
| AI comparison (10) | Section 4 |
| Reflection + submission (5) | Sections 5–6; README; APK |

# 2. Screenshot evidence

Each figure lists the action, the expected result, the observed result and pass/fail. Figures marked **(emulator)** come from the automated integration test against the Firebase Emulator Suite. Figures marked **(release)** come from the installed release APK running against the production project.

## 2.1 Launch and authentication

![](evidence/release/R01_A_splash.png){width=1.9in} ![](evidence/E02_invalid_input.png){width=1.9in} ![](evidence/E03_wrong_password.png){width=1.9in}

**Fig. 1: Splash (release).** *Action:* launch the app. *Expected:* a styled splash while `Firebase.initializeApp` runs. *Observed:* the brown "Vault Board" splash with a spinner, then the login screen. **PASS**

**Fig. 2: Invalid input (emulator).** *Action:* sign in with "not-an-email" and an empty password. *Expected:* inline errors with no Firebase call. *Observed:* "Enter a valid email address." and "Enter your password." **PASS**

**Fig. 3: Wrong password (emulator).** *Action:* a real account with a wrong password. *Expected:* a safe message, never a raw exception. *Observed:* SnackBar "Email or password is incorrect." **PASS**

![](evidence/E04_registration_form.png){width=1.9in} ![](evidence/release/R03_A_empty_board.png){width=1.9in} ![](evidence/E13_signed_out.png){width=1.9in}

**Fig. 4: Registration (emulator).** *Action:* fill in first name, last name, role, email, password and confirmation. *Expected:* validation passes and the account is created. *Observed:* the board opens. **PASS**

**Fig. 5: Intentional empty board (release).** *Action:* the first user signs in to the empty production board. *Expected:* a friendly empty state, no error. *Observed:* "The board is empty. Be the first to post something!" **PASS**

**Fig. 6: Sign out (emulator).** *Action:* tap sign out. *Expected:* AuthGate returns to login, and a signed-out read of `messages` fails with `permission-denied`. *Observed:* the login screen is shown and the test asserted `permission-denied`. **PASS**

## 2.2 Firestore user record (Record Keeper)

![](evidence/E14_emulator_ui_user_record.png){width=6in}

**Fig. 7: User record (emulator UI).** *Action:* register "Pat Tester". *Expected:* `users/{uid}` with exactly `uid`, `firstName`, `lastName`, `role`, `registrationDateTime`. *Observed:* all five fields, with `registrationDateTime` as a server timestamp. **PASS**

The same check against **production** for the release account, read over the Firestore REST API (`evidence/release/user_record.json`):

```
firstName: "Ada"   lastName: "Release"   role: "student"
uid: "6lXkzzUJMiXazyXovb2jNoN1Dms2"   registrationDateTime: 2026-12-01T19:27:08.509Z
```

## 2.3 Create, update, delete

![](evidence/E06_create.png){width=1.9in} ![](evidence/E07_edit_dialog.png){width=1.9in} ![](evidence/E08_updated.png){width=1.9in}

**Fig. 8: Create (emulator).** *Action:* post a message. *Expected:* it appears on the board through the stream, owned by the user. *Observed:* the message appears and the test found exactly one matching document. **PASS**

**Fig. 9 and 10: Update (emulator).** *Action:* Menu → Edit → save new text. *Expected:* only `text` and `editedAt` change. *Observed:* the new text shows with an "edited" label. **PASS**

![](evidence/E11_delete_confirm.png){width=1.9in} ![](evidence/E12_after_delete.png){width=1.9in} ![](evidence/release/R13_A_after_delete.png){width=1.9in}

**Fig. 11–13: Delete exactly one (Delete Surgeon).** *Action:* delete one message while others exist (emulator and release). *Expected:* only that document is removed, the others are untouched, and the board re-renders without a refresh. *Observed:* the test asserted the set difference of document ids was exactly the deleted id. In production the two remaining messages were unchanged. **PASS**

## 2.4 Live stream (Stream Rider)

![](evidence/release/R06_B_sees_A_message.png){width=1.9in} ![](evidence/release/R07_A_live_update_from_B.png){width=1.9in} ![](evidence/E09_live_update_from_second_device.png){width=1.9in}

**Fig. 14–16: Live updates.** *Action:* device A posts while device B's board is open, then B posts while A's is open (release). In the emulator run, a second Firebase app signed in as Grace posts. *Expected:* the other screen updates with no refresh. *Observed:* each message appeared on the other device within about 2 seconds. **PASS**

## 2.5 Duplicate submit

![](evidence/E10_double_tap_one_message.png){width=1.9in} ![](evidence/release/R11_A_double_tap.png){width=1.9in}

**Fig. 17–18: Double tap.** *Action:* tap Post twice in the same frame (emulator), and three times in one shell command on the release build. *Expected:* exactly one message. *Observed:* one document in each case. Production listed one "Double tap test" document. **PASS**

## 2.6 Rules denials against production (Rules Referee)

These are raw Firestore REST calls made with real ID tokens, with no app UI involved, so the denial can only come from the security rules:

| # | Request | Expected | Observed | Result |
|---|---|---|---|---|
| 1 | Signed-out GET /messages | deny | HTTP 403 PERMISSION_DENIED | PASS |
| 2 | Signed-out GET Ada's message | deny | HTTP 403 PERMISSION_DENIED | PASS |
| 3 | Grace edits Ada's message (valid shape) | deny | HTTP 403 PERMISSION_DENIED | PASS |
| 4 | Grace deletes Ada's message | deny | HTTP 403 PERMISSION_DENIED | PASS |
| 5 | Grace creates post with authorUid = Ada (forged) | deny | HTTP 403 PERMISSION_DENIED | PASS |
| 6 | Grace reads Ada's private users/{uid} | deny | HTTP 403 PERMISSION_DENIED | PASS |
| 7 | CONTROL: Ada edits her own message (same shape) | allow | HTTP 200 OK | PASS |
| 8 | CONTROL: Grace reads the board (signed in) | allow | HTTP 200 OK | PASS |

Requests 3 and 7 send the *same* well-formed edit. Only the token differs, so ownership is the only reason request 3 is refused. The emulator integration test also asserts `permission-denied` for a cross-uid update, a cross-uid delete and a forged create from inside the app.

# 3. Extra Spice records

## Main Spice: Release Readiness Gate (required)

The exact release APK (`flutter build apk --release`, version 1.0.0+1, SHA-256 prefix `d6ab9677b81d8879`) was installed on two emulators against the production project:

| # | Device | Action | Expected | Observed | Result | Evidence |
|---|---|---|---|---|---|---|
| 1 | A | Launch the installed release APK | Styled splash, then login | Splash with spinner, then "Welcome back" | PASS | R01 |
| 2 | A | Register Ada | Account created, board opens | Board opened with the empty state | PASS | R02, R03 |
| 3 | – | Read `users/{uid}` from production | Exactly the five fields | All five present | PASS | user_record.json |
| 4 | A | Empty board before any post | Intentional empty state | Empty-state text shown | PASS | R03 |
| 5 | B | Sign in with "not-an-email" | Inline validation | Validation messages shown | PASS | R05 |
| 6 | A | Post "Hello from device A" | Appears on A | Appears as "(you)" with time | PASS | R04 |
| 7 | B | Register Grace while A's post exists | B sees A's message | Shown, no refresh | PASS | R06 |
| 8 | B → A | Grace posts | A updates live | Appeared within ~2 s | PASS | R07 |
| 9 | A | Edit own message | Text changes, "edited", B updates | Updated on A and B | PASS | R08–R10 |
| 10 | A | Tap Post 3 times rapidly | Exactly one message | 1 document | PASS | R11 |
| 11 | A | Delete one of three | Only that one removed | Other two unchanged | PASS | R12–R14 |
| 12 | – | Signed-out / cross-uid / forged requests | 403 from rules | All 6 denied, 2 controls allowed | PASS | §2.6 |
| 13 | A | Force-stop and relaunch | Still signed in | Board restored | PASS | R15 |
| 14 | A | Sign out | Back to login | Login shown | PASS | R16 |
| 15 | B | Post in airplane mode | No silent duplicate | Spinner while waiting; nothing reached the server; button re-enabled with text kept | PASS (documented) | R17, R18 |
| 16 | B | Tap Post again online | Exactly one message | 1 copy in production | PASS | R19 |

## Spice #1: Emulator Explorer

The app ran with `--dart-define=USE_EMULATORS=true` against `firebase emulators:start --only auth,firestore`, after seeding with `node scripts/seed.mjs` (2 users, 5 messages, sent only to 127.0.0.1). Production `messages` count: **0 before → 0 after**, while the emulator held **7**. The workflow is documented in the README.

![](evidence/E15_emulator_ui_messages.png){width=6in}

**Fig. 19: Emulator UI** showing the seeded and test messages in the local Firestore.

## Spice #2: Rules Unit Tester

There are 10 automated tests in `rules_test/rules.test.js`, using `@firebase/rules-unit-testing` on the Firestore emulator. **10 of 10 pass.** They include all four required cases:

- signed-out read denied
- cross-uid update and delete denied
- forged `authorUid` create denied
- correct-author create/read/update/delete allowed

Six more cover immutable fields, text length, server time, user-record privacy, the five-field shape and name-only updates. The full output is in `evidence/rules_tests.md`.

## Spice #4: Idempotent Alchemist

`BoardService.postMessage` writes to a **deterministic document id** (the draft id) inside a **transaction** that only creates the document if it does not exist.

Evidence:

1. A unit test posts the same draft twice: the first call returns `true`, the second `false`, and there is 1 document.
2. A concurrent unit test (`Future.wait` of two posts) also gives 1 document.
3. The emulator double tap gives 1 document.
4. The release triple tap gives 1 document.
5. The offline-then-retry case gives 1 document.

# 4. AI Lab: Flow and Lifetime Showdown (undergraduate track)

**Tool and date:** Claude Code (Claude Opus 5.5), December 1, 2026.

**Honest note on order:** the course asks for my own predictions *before* consulting AI. In this assignment the AI tool wrote the predictions too, *before* the experiments ran. I reviewed them, and each one was then checked against a real test.

**Screen flow (predicted):** splash (Firebase init) → `authStateChanges()` decides between login/register and the board → registration writes `users/{uid}` → the board reads `messages` with `snapshots()`.

**Five survival predictions, then what testing showed:**

| # | Situation | Prediction | Observed | Verdict |
|---|---|---|---|---|
| 1 | Hot restart | Still signed in; board reloads from Firestore | Not separately recorded in the release run; the emulator journey kept the session across screens | Partially verified |
| 2 | Force-stop and relaunch | Firebase Auth persists the session on the device, so the user lands on the board | Release check 13: board restored | Confirmed |
| 3 | Device reboot | Same as 2 (session stored on disk) | Not tested | Unverified |
| 4 | Clear app data | Session and local cache are gone, so the user must sign in again; messages are still on the server | Not tested | Unverified |
| 5 | Posting while offline | The write is queued and appears as "Sending…" | **Wrong**, see below | Corrected |

**AI suggestions (summary):** keep the init future out of `build()`; use one `authState` stream; validate before writing; show loading, empty and error states; use `serverTimestamp()` for ordering; test an invalid email, a signed-out read, a cross-uid write and a double tap.

**One claim confirmed:** *"`FieldValue.serverTimestamp()` satisfies a rule requiring `createdAt == request.time`, while a client-supplied date does not."*

- Confirmed by rules test 7: a 2020 date was denied and the server timestamp was accepted.
- Confirmed in production: release posts succeeded under the same rule.
- Source: Firebase docs, "Writing conditions for Security Rules" (`request.time`).

**AI Mythbuster (one claim corrected by experiment):** the AI's own code comment in `BoardService` said a new post would *"show immediately as 'Sending…' until the server timestamp arrives"*, and that offline posts would queue.

- **Experiment:** put device B in airplane mode and post (release checks 15–16).
- **Observed:** nothing appeared on the board. The Post button stayed in its loading state and nothing reached the server. After reconnecting the button re-enabled with the text intact.
- **Why:** posts are created in a **transaction**. Firestore documents that transactions fail when the client is offline and are not applied to the local cache, unlike ordinary `set()` calls, which are queued and shown locally right away.
- The comment was wrong for this design and was corrected in commit `f7dd45a`.
- Retrying online with the same draft id produced exactly one message.
- Sources: Firebase docs, "Transactions and batched writes"; "Access data offline".

**My decision:** keep the transaction. It is what guarantees one message per draft. I accept that offline posting is disabled rather than queued, and the README documents that trade-off.

# 5. Critical Thinking: Case Files (2 of 3)

## Case File 1: The Ghost Editor

**Diagnosis.** Every demo passed because every tester behaved: each one only ever tried to edit their own posts, and the UI hid the other buttons. But `allow read, write: if request.auth != null;` authorizes *any signed-in user* to write *any* message. The UI's hidden button is **user experience**. The rule is **authorization**. Only the rule runs on Google's servers, where a client can't skip it.

**Before the fix**, anyone with a free account and a REST client (curl plus an ID token from the public sign-in endpoint) could have done all of these without ever opening the app:

- `PATCH` any message's text, including putting words in someone else's mouth.
- `DELETE` the whole board.
- Create posts with another user's `authorUid`.

**Rule change.** Split `write` into `create`, `update` and `delete`, and bind each to ownership:

```
allow create: if request.auth != null
  && request.resource.data.authorUid == request.auth.uid;
allow update: if request.auth != null
  && resource.data.authorUid == request.auth.uid
  && request.resource.data.diff(resource.data)
         .affectedKeys().hasOnly(['text', 'editedAt']);
allow delete: if request.auth != null && resource.data.authorUid == request.auth.uid;
```

**Trade-off.** Moderators can no longer remove abusive posts from the client. That would need an admin role checked from a server-trusted source, such as a custom claim, never a client-written `role` field.

**Evidence the fix works.** Section 2.6 sends a well-formed edit as Grace (403) and the *identical* edit as Ada (200). Rules tests 2 and 3 enforce this automatically on every run.

## Case File 2: The Runaway Dupes

**Mechanism.** A normal `add()` while offline goes into the SDK's local write queue and is retried when the connection returns. Duplicates come from the *client*:

- On a slow network the user sees no confirmation, taps again, or leaves and comes back. Each tap is a new `add()` with a **new random id**.
- All of those writes are queued, and each one reaches the server eventually. That is why duplicates arrive minutes or hours later, such as after reconnecting at the coffee shop.

Disabling the button only blocks taps while one Future is pending. It doesn't help when the app restarts, when the Future fails and the user retries, or when two queued writes already exist.

**Decision for a two-person, one-sprint team: deterministic document ids.** The id is created once per draft and reused for every retry, written through a create-only-if-missing transaction. This app does exactly that.

- **Why not button disabling alone:** proven insufficient above.
- **Why not a server-side dedup function:** more moving parts, and Functions require a paid plan.
- **Residual duplication I accept:** if a user retypes the same text as a *new* draft, it is a new message. That is intended.

**Cost.** Transactions need the network, so offline posts fail instead of queueing. The text is kept for a retry (release checks 15–16).

**Experiment that reproduces and proves it.**

1. Airplane mode on, tap Post several times, then reconnect.
2. Count documents with that text over REST. With random ids and plain `add()` I would expect several; with draft ids it was **1**.
3. Repeat with a rapid triple tap online: also **1** (release check 10).
4. The concurrent unit test (`Future.wait` of two posts) guards against regressions.

# 6. Reflection

**Gatekeeper.** Authentication proves *who you are* (Firebase Auth issues an ID token at sign-in, handled in `AuthService`). Authorization decides *what you may access* (the Firestore security rules check `request.auth.uid` against each document's `authorUid` on Google's servers).

**Prompt 1: Expectation vs. obtained.**

- *Expected:* once CRUD worked in unit tests on a fake Firestore, the real board would just work.
- *Obtained:* the emulator run exposed two bugs the unit tests could not:
  1. With the keyboard open, the newest post was below the visible list area and never rendered. The test literally could not find it.
  2. The edit dialog crashed because its text controller was disposed while the closing animation still used it.
- *Analysis:* both are layout and lifecycle problems, which only show up on a real screen. Evidence: the failing integration runs, then commits `3743824` (fixes) and the passing journey with Figs. 8–13.

**Prompt 2: Debug evidence.**

- *Symptom:* "Timed out waiting for 'Hello from Pat'."
- *Diagnosis:* I queried the emulator's REST API and found the document **was** in Firestore. So the write layer was fine and the problem was display.
- *Fix:* anchor the list at the bottom (`reverse: true`), the way chat apps do.
- *Alternative considered:* auto-scroll to the end on every new snapshot. Rejected because it yanks the view while the user is reading older posts.

**Prompt 3: Improvement plan.**

1. Paginate the board (`orderBy('createdAt').limit(50)` plus a cursor) so reads stay bounded as it grows.
2. Add an admin moderation path based on custom claims.
3. Show an explicit "You're offline" banner from connectivity status, instead of a spinner that waits.

**Prompt 4: Privacy and placement judgment.**

- Names, role and registration time are private in `users/{uid}`, readable only by the owner.
- The board shows only `authorName`, which the author chooses to publish when posting.
- The `role` field is descriptive and never grants access. A client could write anything there, so trusting it would let anyone promote themselves.
- *Risk:* a display name can be edited in the profile but not on old posts. I accept that as a historical record.

**Prompt 5: Cloud vs. device.**

- **On the device:** the Auth session, which is why kill-and-relaunch stays signed in, and Firestore's read cache.
- **In the cloud:** everything that must be shared or trusted, meaning messages, the user record and timestamps.
- Ordering uses the server clock because two phones' clocks can disagree.
- *Trade-off:* the app needs the network to post. That is acceptable for a shared board and documented.

**Prompt 6: Scale and maintainability.**

- Firebase is isolated in two services, so screens never import Firestore. Swapping the data layer or adding pagination touches one file.
- *Scale risk:* reads grow with board size times the number of subscribers, because every client streams the whole collection. Pagination plus one stream per screen (created in `initState`, so it is never duplicated) keeps that in check.

# 7. References

- Firebase, *Add Firebase to your Flutter app*: https://firebase.google.com/docs/flutter/setup
- Firebase, *Get started with Firebase Authentication on Flutter*: https://firebase.google.com/docs/auth/flutter/start
- Firebase, *Add data to Cloud Firestore*: https://firebase.google.com/docs/firestore/manage-data/add-data
- Firebase, *Get realtime updates*: https://firebase.google.com/docs/firestore/query-data/listen
- Firebase, *Transactions and batched writes*: https://firebase.google.com/docs/firestore/manage-data/transactions
- Firebase, *Access data offline*: https://firebase.google.com/docs/firestore/manage-data/enable-offline
- Firebase, *Security Rules* and *Test your Security Rules*: https://firebase.google.com/docs/rules · https://firebase.google.com/docs/firestore/security/test-security-rules
- Firebase, *Emulator Suite*: https://firebase.google.com/docs/emulator-suite
