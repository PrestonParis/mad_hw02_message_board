import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hw02_message_board/models/message.dart';
import 'package:hw02_message_board/screens/board_screen.dart';
import 'package:hw02_message_board/screens/login_screen.dart';
import 'package:hw02_message_board/services/auth_service.dart';
import 'package:hw02_message_board/services/board_service.dart';

class _FakeUser implements User {
  @override
  String get uid => 'ada';
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('sign-in form shows validation errors before calling Firebase', (tester) async {
    await tester.pumpWidget(MaterialApp(home: LoginScreen(auth: AuthService())));
    await tester.enterText(find.byKey(const Key('login-email')), 'not-an-email');
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pump();
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(find.text('Enter your password.'), findsOneWidget);
  });

  testWidgets('registration validates names, password length and confirmation', (tester) async {
    await tester.pumpWidget(MaterialApp(home: LoginScreen(auth: AuthService())));
    await tester.tap(find.byKey(const Key('toggle-mode')));
    await tester.pump();
    await tester.enterText(find.byKey(const Key('reg-email')), 'ada@example.test');
    await tester.enterText(find.byKey(const Key('reg-password')), '123');
    await tester.enterText(find.byKey(const Key('reg-confirm')), '456');
    await tester.ensureVisible(find.byKey(const Key('reg-submit')));
    await tester.tap(find.byKey(const Key('reg-submit')));
    await tester.pump();
    expect(find.text('Enter your first name.'), findsOneWidget);
    expect(find.text('Password must be at least 6 characters.'), findsOneWidget);
    expect(find.text('Passwords do not match.'), findsOneWidget);
  });

  Widget board(FakeFirebaseFirestore db) => MaterialApp(
        home: BoardScreen(
          user: _FakeUser(),
          record: const UserRecord(uid: 'ada', firstName: 'Ada', lastName: 'L', role: 'student'),
          auth: AuthService(),
          board: BoardService(db),
        ),
      );

  testWidgets('empty board shows an intentional empty state', (tester) async {
    await tester.pumpWidget(board(FakeFirebaseFirestore()));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('board-empty')), findsOneWidget);
  });

  testWidgets('posting adds a message; edit menu only on own messages', (tester) async {
    final db = FakeFirebaseFirestore();
    await db.collection('messages').doc('x').set({
      'text': 'From someone else', 'authorUid': 'grace', 'authorName': 'Grace H', 'createdAt': DateTime(2026, 11, 1),
    });
    await tester.pumpWidget(board(db));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('composer')), 'Hello from Ada');
    await tester.tap(find.byKey(const Key('post')));
    await tester.pumpAndSettle();
    expect(find.text('Hello from Ada'), findsOneWidget);
    expect(find.text('From someone else'), findsOneWidget);
    expect(find.byType(PopupMenuButton<String>), findsOneWidget); // only Ada's message
  });

  testWidgets('empty post is rejected with a message', (tester) async {
    final db = FakeFirebaseFirestore();
    await tester.pumpWidget(board(db));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('post')));
    await tester.pump();
    expect(find.text('Write something first.'), findsOneWidget);
    expect((await db.collection('messages').get()).size, 0);
  });
}
