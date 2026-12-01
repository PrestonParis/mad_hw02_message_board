import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hw02_message_board/config/env.dart';
import 'package:hw02_message_board/firebase_options.dart';
import 'package:hw02_message_board/main.dart' as app;
import 'package:integration_test/integration_test.dart';

/// Full message-board journey against the Firebase Emulator Suite, saving
/// numbered screenshots to evidence/. Requires:
///   firebase emulators:start --only auth,firestore   and   node scripts/seed.mjs
///   flutter drive --dart-define=USE_EMULATORS=true \
///     --driver=test_driver/integration_test.dart --target=integration_test/board_flow_test.dart
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  var ready = false;

  Future<void> shot(WidgetTester t, String name) async {
    if (!ready) {
      await binding.convertFlutterSurfaceToImage();
      ready = true;
    }
    await t.pump(const Duration(milliseconds: 600));
    await binding.takeScreenshot(name);
  }

  Future<void> waitFor(WidgetTester t, Finder f, {int seconds = 20}) async {
    for (var i = 0; i < seconds * 10; i++) {
      await t.pump(const Duration(milliseconds: 100));
      if (f.evaluate().isNotEmpty) return;
    }
    throw TestFailure('Timed out waiting for $f');
  }

  Future<void> settle(WidgetTester t, [int ms = 1200]) async {
    for (var i = 0; i < ms ~/ 100; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> tap(WidgetTester t, Finder f) async {
    await t.ensureVisible(f.first);
    await t.pump(const Duration(milliseconds: 200));
    await t.tap(f.first);
    await t.pump(const Duration(milliseconds: 300));
  }

  Future<int> countWithText(String text) async =>
      (await FirebaseFirestore.instance.collection('messages').where('text', isEqualTo: text).get()).size;

  testWidgets('HW02 message board journey', (t) async {
    final stamp = DateTime.now().millisecondsSinceEpoch;
    app.main();

    // E01 splash
    await waitFor(t, find.byKey(const Key('splash')), seconds: 5);
    await shot(t, 'E01_splash');

    // E02 invalid input feedback
    await waitFor(t, find.byKey(const Key('login-email')));
    await t.enterText(find.byKey(const Key('login-email')), 'not-an-email');
    await tap(t, find.byKey(const Key('login-submit')));
    await waitFor(t, find.text('Enter a valid email address.'));
    await shot(t, 'E02_invalid_input');

    // E03 wrong password -> friendly Firebase error
    await t.enterText(find.byKey(const Key('login-email')), 'ada.seed@example.test');
    await t.enterText(find.byKey(const Key('login-password')), 'wrong-password');
    FocusManager.instance.primaryFocus?.unfocus();
    await tap(t, find.byKey(const Key('login-submit')));
    await waitFor(t, find.text('Email or password is incorrect.'));
    await settle(t, 900); // let the snackbar finish sliding in
    await shot(t, 'E03_wrong_password');
    await settle(t, 4500); // let the snackbar go away

    // E04 registration
    await tap(t, find.byKey(const Key('toggle-mode')));
    await t.enterText(find.byKey(const Key('reg-first')), 'Pat');
    await t.enterText(find.byKey(const Key('reg-last')), 'Tester');
    await t.enterText(find.byKey(const Key('reg-email')), 'pat.$stamp@example.test');
    await t.enterText(find.byKey(const Key('reg-password')), 'demo-pass-123');
    await t.enterText(find.byKey(const Key('reg-confirm')), 'demo-pass-123');
    FocusManager.instance.primaryFocus?.unfocus();
    await shot(t, 'E04_registration_form');
    await tap(t, find.byKey(const Key('reg-submit')));
    await waitFor(t, find.byKey(const Key('board-list')));
    await shot(t, 'E05_board_after_registration');

    // User record has exactly the five fields
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final rec = (await FirebaseFirestore.instance.doc('users/$uid').get()).data()!;
    expect(rec.keys.toSet(), {'uid', 'firstName', 'lastName', 'role', 'registrationDateTime'});
    expect(rec['uid'], uid);
    expect(rec['registrationDateTime'], isA<Timestamp>());

    // CREATE
    final created = 'Hello from Pat $stamp';
    await t.enterText(find.byKey(const Key('composer')), created);
    await tap(t, find.byKey(const Key('post')));
    await waitFor(t, find.text(created));
    await settle(t);
    await shot(t, 'E06_create');
    expect(await countWithText(created), 1);

    // UPDATE
    final myId = (await FirebaseFirestore.instance.collection('messages').where('text', isEqualTo: created).get()).docs.single.id;
    await tap(t, find.byKey(Key('menu-$myId')));
    await tap(t, find.text('Edit'));
    await waitFor(t, find.byKey(const Key('edit-field')));
    final edited = 'Edited by Pat $stamp';
    await t.enterText(find.byKey(const Key('edit-field')), edited);
    await shot(t, 'E07_edit_dialog');
    await tap(t, find.byKey(const Key('edit-save')));
    await waitFor(t, find.text(edited));
    await settle(t);
    await shot(t, 'E08_updated');

    // LIVE STREAM: a second Firebase app ("second device") signed in as Grace
    final second = await Firebase.initializeApp(name: 'second-device', options: DefaultFirebaseOptions.currentPlatform);
    final auth2 = FirebaseAuth.instanceFor(app: second);
    final db2 = FirebaseFirestore.instanceFor(app: second);
    await auth2.useAuthEmulator(Env.emulatorHost, 9099);
    db2.useFirestoreEmulator(Env.emulatorHost, 8080);
    final grace = await auth2.signInWithEmailAndPassword(email: 'grace.seed@example.test', password: 'seed-pass-123');
    final live = 'Live from Grace $stamp';
    await db2.collection('messages').add({
      'text': live, 'authorUid': grace.user!.uid, 'authorName': 'Grace Hopper', 'createdAt': FieldValue.serverTimestamp(),
    });
    await waitFor(t, find.text(live)); // appears with no refresh action
    await settle(t);
    await shot(t, 'E09_live_update_from_second_device');

    // RULES: Pat (this device) tries to edit and delete Grace's message
    final graceMsg = (await FirebaseFirestore.instance.collection('messages').where('text', isEqualTo: live).get()).docs.single.id;
    Object? updErr, delErr;
    try {
      await FirebaseFirestore.instance.doc('messages/$graceMsg').update({'text': 'hijacked', 'editedAt': FieldValue.serverTimestamp()});
    } catch (e) {
      updErr = e;
    }
    try {
      await FirebaseFirestore.instance.doc('messages/$graceMsg').delete();
    } catch (e) {
      delErr = e;
    }
    expect(updErr, isA<FirebaseException>().having((e) => e.code, 'code', 'permission-denied'));
    expect(delErr, isA<FirebaseException>().having((e) => e.code, 'code', 'permission-denied'));
    // Forged authorUid create is denied too
    Object? forgeErr;
    try {
      await FirebaseFirestore.instance.collection('messages').add({
        'text': 'forged', 'authorUid': grace.user!.uid, 'authorName': 'Grace Hopper', 'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      forgeErr = e;
    }
    expect(forgeErr, isA<FirebaseException>().having((e) => e.code, 'code', 'permission-denied'));
    expect(find.byKey(Key('menu-$graceMsg')), findsNothing); // UI also offers no menu

    // DUPLICATE SUBMIT: two taps in the same frame
    final dup = 'Double tap $stamp';
    await t.enterText(find.byKey(const Key('composer')), dup);
    await t.ensureVisible(find.byKey(const Key('post')));
    await t.tap(find.byKey(const Key('post')));
    await t.tap(find.byKey(const Key('post')), warnIfMissed: false);
    await waitFor(t, find.text(dup));
    await settle(t, 2000);
    await shot(t, 'E10_double_tap_one_message');
    expect(await countWithText(dup), 1);

    // DELETE exactly one message while others exist
    final before = (await FirebaseFirestore.instance.collection('messages').get()).docs.map((d) => d.id).toSet();
    final dupId = (await FirebaseFirestore.instance.collection('messages').where('text', isEqualTo: dup).get()).docs.single.id;
    await tap(t, find.byKey(Key('menu-$dupId')));
    await tap(t, find.text('Delete'));
    await waitFor(t, find.byKey(const Key('delete-confirm')));
    await shot(t, 'E11_delete_confirm');
    await tap(t, find.byKey(const Key('delete-confirm')));
    for (var i = 0; i < 100 && find.text(dup).evaluate().isNotEmpty; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.text(dup), findsNothing);
    expect(find.text(edited), findsOneWidget);
    expect(find.text(live), findsOneWidget);
    final after = (await FirebaseFirestore.instance.collection('messages').get()).docs.map((d) => d.id).toSet();
    expect(before.difference(after), {dupId});
    await settle(t);
    await shot(t, 'E12_after_delete');

    // SIGN OUT -> login screen; signed-out read denied
    await tap(t, find.byKey(const Key('sign-out')));
    await waitFor(t, find.byKey(const Key('login-email')));
    Object? readErr;
    try {
      await FirebaseFirestore.instance.collection('messages').get(const GetOptions(source: Source.server));
    } catch (e) {
      readErr = e;
    }
    expect(readErr, isA<FirebaseException>().having((e) => e.code, 'code', 'permission-denied'));
    await shot(t, 'E13_signed_out');
    await auth2.signOut();
  });
}
