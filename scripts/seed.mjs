// Spice #1 (Emulator Explorer): seed the LOCAL emulators with test users and
// messages. Talks only to 127.0.0.1, so production can never be touched.
//   firebase emulators:start --only auth,firestore     (terminal 1)
//   node scripts/seed.mjs                               (terminal 2)
const PROJECT = "mad-hw02-board";
const AUTH = "http://127.0.0.1:9099";
const FS = `http://127.0.0.1:8080/v1/projects/${PROJECT}/databases/(default)/documents`;
const ADMIN = { Authorization: "Bearer owner", "Content-Type": "application/json" }; // emulator-only admin token

async function signUp(email, password) {
  const r = await fetch(`${AUTH}/identitytoolkit.googleapis.com/v1/accounts:signUp?key=fake-key`, {
    method: "POST", headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ email, password, returnSecureToken: true }),
  });
  const j = await r.json();
  if (!r.ok) throw new Error(JSON.stringify(j));
  return j.localId;
}

const str = (v) => ({ stringValue: v });
const ts = (d) => ({ timestampValue: d.toISOString() });

async function put(path, fields) {
  const r = await fetch(`${FS}/${path}`, { method: "PATCH", headers: ADMIN, body: JSON.stringify({ fields }) });
  if (!r.ok) throw new Error(`${path}: ${await r.text()}`);
}

const people = [
  ["ada.seed@example.test", "Ada", "Lovelace", "student"],
  ["grace.seed@example.test", "Grace", "Hopper", "instructor"],
];
const uids = [];
for (const [email, first, last, role] of people) {
  const uid = await signUp(email, "seed-pass-123");
  uids.push(uid);
  await put(`users/${uid}`, { uid: str(uid), firstName: str(first), lastName: str(last), role: str(role), registrationDateTime: ts(new Date()) });
}
const lines = [
  [0, "Welcome to the seeded board!"],
  [1, "Office hours moved to Thursday."],
  [0, "Is the HW02 rubric posted?"],
  [1, "Yes, check the Grading Rubric section."],
  [0, "Thanks!"],
];
const start = Date.now() - lines.length * 60_000;
for (const [i, [who, text]] of lines.entries()) {
  await put(`messages/seed${i + 1}`, {
    text: str(text), authorUid: str(uids[who]), authorName: str(`${people[who][1]} ${people[who][2]}`),
    createdAt: ts(new Date(start + i * 60_000)),
  });
}
console.log(`Seeded ${people.length} users and ${lines.length} messages into the emulators (project ${PROJECT}).`);
console.log("Sign in as ada.seed@example.test / seed-pass-123");
