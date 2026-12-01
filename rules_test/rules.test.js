// Spice #2 (Rules Unit Tester): automated security-rules tests.
// Run from the project root:
//   firebase emulators:exec --only firestore --project demo-hw02 "npm --prefix rules_test test"
import { test, before, after, beforeEach } from "node:test";
import { readFileSync } from "node:fs";
import { initializeTestEnvironment, assertSucceeds, assertFails } from "@firebase/rules-unit-testing";
import { doc, getDoc, getDocs, collection, setDoc, updateDoc, deleteDoc, serverTimestamp } from "firebase/firestore";

let env;
const userRecord = (uid, extra = {}) => ({
  uid, firstName: "Ada", lastName: "Lovelace", role: "student", registrationDateTime: serverTimestamp(), ...extra,
});
const msg = (authorUid, extra = {}) => ({
  text: "Hello board", authorUid, authorName: "Ada Lovelace", createdAt: serverTimestamp(), ...extra,
});

before(async () => {
  env = await initializeTestEnvironment({
    projectId: "demo-hw02",
    firestore: { rules: readFileSync(new URL("../firestore.rules", import.meta.url), "utf8"), host: "127.0.0.1", port: 8080 },
  });
});
after(async () => env.cleanup());
beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, "users/ada"), { uid: "ada", firstName: "Ada", lastName: "Lovelace", role: "student", registrationDateTime: new Date() });
    await setDoc(doc(db, "messages/m1"), { text: "Ada's post", authorUid: "ada", authorName: "Ada Lovelace", createdAt: new Date() });
  });
});

const as = (uid) => env.authenticatedContext(uid).firestore();
const signedOut = () => env.unauthenticatedContext().firestore();

// ---------- the four required denial / allow cases ----------
test("signed-out read of messages is denied", async () => {
  await assertFails(getDocs(collection(signedOut(), "messages")));
  await assertFails(getDoc(doc(signedOut(), "messages/m1")));
});

test("cross-uid update and delete are denied", async () => {
  await assertFails(updateDoc(doc(as("grace"), "messages/m1"), { text: "hijacked", editedAt: serverTimestamp() }));
  await assertFails(deleteDoc(doc(as("grace"), "messages/m1")));
});

test("create with a forged authorUid is denied", async () => {
  await assertFails(setDoc(doc(as("grace"), "messages/m2"), msg("ada")));
});

test("correct author can create, read, update and delete", async () => {
  const db = as("ada");
  await assertSucceeds(setDoc(doc(db, "messages/m2"), msg("ada")));
  await assertSucceeds(getDoc(doc(db, "messages/m2")));
  await assertSucceeds(updateDoc(doc(db, "messages/m2"), { text: "edited", editedAt: serverTimestamp() }));
  await assertSucceeds(deleteDoc(doc(db, "messages/m2")));
});

// ---------- extra message guards ----------
test("any signed-in user can read the board", async () => {
  await assertSucceeds(getDocs(collection(as("grace"), "messages")));
});

test("owner cannot change authorUid or createdAt, or add fields", async () => {
  const db = as("ada");
  await assertFails(updateDoc(doc(db, "messages/m1"), { authorUid: "grace", editedAt: serverTimestamp() }));
  await assertFails(updateDoc(doc(db, "messages/m1"), { createdAt: serverTimestamp(), editedAt: serverTimestamp() }));
  await assertFails(updateDoc(doc(db, "messages/m1"), { text: "x", likes: 99, editedAt: serverTimestamp() }));
});

test("message text must be 1..500 characters and createdAt must be server time", async () => {
  const db = as("ada");
  await assertFails(setDoc(doc(db, "messages/e"), msg("ada", { text: "" })));
  await assertFails(setDoc(doc(db, "messages/l"), msg("ada", { text: "x".repeat(501) })));
  await assertSucceeds(setDoc(doc(db, "messages/ok"), msg("ada", { text: "x".repeat(500) })));
  await assertFails(setDoc(doc(db, "messages/t"), msg("ada", { createdAt: new Date("2020-01-01") })));
});

// ---------- private user record ----------
test("user record is private to its owner", async () => {
  await assertSucceeds(getDoc(doc(as("ada"), "users/ada")));
  await assertFails(getDoc(doc(as("grace"), "users/ada")));
  await assertFails(getDoc(doc(signedOut(), "users/ada")));
});

test("user record must have exactly the five fields, server time, own uid", async () => {
  const db = as("grace");
  await assertSucceeds(setDoc(doc(db, "users/grace"), userRecord("grace")));
  await env.clearFirestore();
  await assertFails(setDoc(doc(db, "users/grace"), userRecord("ada")));                       // uid mismatch
  await assertFails(setDoc(doc(db, "users/grace"), userRecord("grace", { admin: true })));    // extra field
  await assertFails(setDoc(doc(db, "users/grace"), userRecord("grace", { role: "admin" })));  // unknown role
  await assertFails(setDoc(doc(db, "users/grace"), userRecord("grace", { registrationDateTime: new Date("2020-01-01") })));
  await assertFails(setDoc(doc(as("grace"), "users/ada"), userRecord("ada")));                // someone else's record
});

test("owner may fix names but not role, uid or registration time", async () => {
  const db = as("ada");
  await assertSucceeds(updateDoc(doc(db, "users/ada"), { firstName: "Augusta" }));
  await assertFails(updateDoc(doc(db, "users/ada"), { role: "instructor" }));
  await assertFails(updateDoc(doc(db, "users/ada"), { registrationDateTime: serverTimestamp() }));
  await assertFails(deleteDoc(doc(db, "users/ada")));
});
