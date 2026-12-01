import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/message.dart';

/// Owns the private users/{uid} record.
class UserService {
  UserService([this._injected]);
  final FirebaseFirestore? _injected;
  FirebaseFirestore get _db => _injected ?? FirebaseFirestore.instance; // lazy: safe before init

  DocumentReference<Map<String, dynamic>> _ref(String uid) => _db.collection('users').doc(uid);

  /// Writes the five required fields once, at registration. The datetime is a
  /// server timestamp so it cannot be faked by the device clock.
  Future<void> saveUserRecord(User user, {required String firstName, required String lastName, required String role}) =>
      _ref(user.uid).set({
        'uid': user.uid,
        'firstName': firstName.trim(),
        'lastName': lastName.trim(),
        'role': role,
        'registrationDateTime': FieldValue.serverTimestamp(),
      });

  /// Emits the raw record (null if missing) so ProfileGate can check it.
  Stream<Map<String, dynamic>?> watchRecord(String uid) => _ref(uid).snapshots().map((s) => s.data());

  static UserRecord fromMap(Map<String, dynamic> d) => UserRecord(
        uid: d['uid'] as String,
        firstName: d['firstName'] as String,
        lastName: d['lastName'] as String,
        role: d['role'] as String,
        registrationDateTime: (d['registrationDateTime'] as Timestamp?)?.toDate(),
      );
}
