# Main Spice: Release Readiness Gate

- **APK:** `app-release.apk` (submitted as `HW02_MessageBoard.apk`), version 1.0.0+1, SHA-256 prefix `d6ab9677b81d8879`, built with `flutter build apk --release` on 2026-12-01.
- **Backend:** production Firebase project `mad-hw02-board` (not emulators).
- **Device A:** Android emulator "Medium Phone" (sdk_gphone16k_arm64), Android 17.
- **Device B:** Android emulator "flutter_pixel" (sdk_gphone64_arm64), Android 16.
- **Accounts:** synthetic, `ada.release@example.test` (A) and `grace.release@example.test` (B).

| # | Device | Action | Expected | Observed | Result | Evidence |
|---|---|---|---|---|---|---|
| 1 | A | Launch the installed release APK | Styled splash while Firebase initializes, then login | Brown "Vault Board" splash with spinner, then "Welcome back" | PASS | R01 |
| 2 | A | Register Ada (first, last, role, email, password) | Account created, board opens | Board opened with the empty state | PASS | R02, R03 |
| 3 | – | Read `users/{Ada uid}` from production (REST) | Exactly uid, firstName, lastName, role, registrationDateTime | All five fields; registrationDateTime 2026-12-01T19:27:08Z | PASS | user_record.json |
| 4 | A | Empty board before any post | Intentional empty state | "The board is empty. Be the first to post something!" | PASS | R03 |
| 5 | B | Sign in with email "not-an-email" | Inline validation, no Firebase call | "Enter a valid email address." / "Enter your password." | PASS | R05 |
| 6 | A | Post "Hello from device A" | Appears on A | Appears as "Ada Release (you)" with time | PASS | R04 |
| 7 | B | Register Grace while A's post exists | B's board shows A's message | Shown, with no refresh | PASS | R06 |
| 8 | B → A | Grace posts "Hi from device B" | A updates live without refresh | Appeared on A within ~2 s | PASS | R07 |
| 9 | A | Edit own message | Text changes, marked "edited", B updates | "Hello from device A - edited" on A and B | PASS | R08, R09, R10 |
| 10 | A | Rapidly tap Post 3 times on "Double tap test" | Exactly one message | Production holds 1 "Double tap test" document | PASS | R11 |
| 11 | A | Delete "Double tap test" while 2 others exist | Only that message removed | Remaining: the edited message + Grace's; both unchanged | PASS | R12, R13, R14 |
| 12 | – | Signed-out read, cross-uid edit/delete, forged create (REST, production) | 403 PERMISSION_DENIED from rules | All 6 denied; 2 controls allowed | PASS | production_denials.md |
| 13 | A | Force-stop and relaunch the app | Still signed in (authStateChanges), board restored | Board shown with both messages | PASS | R15 |
| 14 | A | Sign out | Back to login; board not reachable | "Welcome back" login screen | PASS | R16 |
| 15 | B | Airplane mode on, post "Posted while offline" | No silent duplicate; user can retry | Post button showed a spinner while the transaction waited; nothing reached production. After reconnecting, the button re-enabled with the text kept (the failure snackbar was not captured) | PASS (documented behavior) | R17, R18 |
| 16 | B | Tap Post again online (same draft id) | Exactly one message | 1 copy of "Posted while offline" in production | PASS | R19 |

No failures in this run. Two app bugs were found and fixed *before* this release build, during emulator testing:
1. The newest post rendered off-screen when the keyboard was open.
2. The edit dialog used a disposed text controller.

Both are in the commit history.
