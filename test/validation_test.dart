import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hw02_message_board/models/message.dart';
import 'package:hw02_message_board/services/auth_service.dart';

void main() {
  group('Message.validate', () {
    test('rejects empty and whitespace-only text', () {
      expect(Message.validate(''), isNotNull);
      expect(Message.validate('   \n '), isNotNull);
    });
    test('accepts normal text', () => expect(Message.validate('Hello board'), isNull));
    test('length boundary: 500 ok, 501 rejected', () {
      expect(Message.validate('a' * 500), isNull);
      expect(Message.validate('a' * 501), isNotNull);
    });
  });

  group('UserRecord', () {
    final full = {'uid': 'u1', 'firstName': 'Ada', 'lastName': 'Lovelace', 'role': 'student', 'registrationDateTime': DateTime(2026)};
    test('complete record has all five fields', () => expect(UserRecord.isComplete(full), isTrue));
    test('missing any field is incomplete', () {
      for (final k in full.keys) {
        final m = Map<String, dynamic>.from(full)..remove(k);
        expect(UserRecord.isComplete(m), isFalse, reason: 'missing $k');
      }
      expect(UserRecord.isComplete(null), isFalse);
    });
    test('name validation', () {
      expect(UserRecord.validateName('', 'first name'), isNotNull);
      expect(UserRecord.validateName('Ada', 'first name'), isNull);
      expect(UserRecord.validateName('a' * 41, 'first name'), isNotNull);
    });
  });

  group('auth input validation', () {
    test('email', () {
      expect(validateEmail(''), isNotNull);
      expect(validateEmail('not-an-email'), isNotNull);
      expect(validateEmail(' ada@example.test '), isNull);
    });
    test('password must be 6+ characters', () {
      expect(validatePassword('12345'), isNotNull);
      expect(validatePassword('123456'), isNull);
    });
  });

  test('auth errors become friendly messages (never raw codes)', () {
    expect(authMessage(FirebaseAuthException(code: 'invalid-credential')), 'Email or password is incorrect.');
    expect(authMessage(FirebaseAuthException(code: 'email-already-in-use')), contains('already exists'));
    expect(authMessage(FirebaseAuthException(code: 'weak-password')), contains('6 characters'));
    expect(authMessage(FirebaseAuthException(code: 'something-new')), isNot(contains('something-new')));
  });
}
