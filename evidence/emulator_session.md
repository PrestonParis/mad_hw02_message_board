# Spice #1, Emulator Explorer: production untouched

| Check | When | Result |
|---|---|---|
| Production `messages` count (REST, signed-in probe account) | before emulator session | 0 |
| Emulator `messages` count | after seed + integration test | 7 |
| Production `messages` count | after emulator session | 0 |

The app ran with `--dart-define=USE_EMULATORS=true` (Auth :9099, Firestore :8080).
`scripts/seed.mjs` writes only to 127.0.0.1. Production stayed at 0 messages
while the emulator held 7, so no emulator traffic reached the real project.
Recorded 2026-12-01 14:25 EST.
