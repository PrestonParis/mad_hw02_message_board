# Rules denials against PRODUCTION (mad-hw02-board), 2026-12-01 14:31

Raw Firestore REST calls with real ID tokens, so no app UI is involved. 403 PERMISSION_DENIED comes from the security rules.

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
