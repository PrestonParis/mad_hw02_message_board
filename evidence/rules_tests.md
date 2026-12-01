# Rules unit tests (Spice #2), 2026-12-01 14:17 EST

$ firebase emulators:exec --only firestore --project demo-hw02 "npm --prefix rules_test test"
```
✔ signed-out read of messages is denied (520.958875ms)
✔ cross-uid update and delete are denied (67.814ms)
✔ create with a forged authorUid is denied (27.200791ms)
✔ correct author can create, read, update and delete (46.062041ms)
✔ any signed-in user can read the board (31.766834ms)
✔ owner cannot change authorUid or createdAt, or add fields (42.489708ms)
✔ message text must be 1..500 characters and createdAt must be server time (51.437375ms)
✔ user record is private to its owner (40.238333ms)
✔ user record must have exactly the five fields, server time, own uid (61.7505ms)
✔ owner may fix names but not role, uid or registration time (44.913875ms)
ℹ tests 10
ℹ suites 0
ℹ pass 10
ℹ fail 0
ℹ cancelled 0
ℹ skipped 0
ℹ todo 0
ℹ duration_ms 1061.469833
✔  Script exited successfully (code 0)
```
