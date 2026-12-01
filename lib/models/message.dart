/// A board message as the UI sees it. Widgets never touch Firestore types.
class Message {
  const Message({
    required this.id,
    required this.text,
    required this.authorUid,
    required this.authorName,
    this.createdAt,
    this.editedAt,
  });

  final String id;
  final String text;
  final String authorUid;
  final String authorName;

  /// Null while the server timestamp is still pending ("Sending…").
  final DateTime? createdAt;
  final DateTime? editedAt;

  bool get isPending => createdAt == null;
  bool get isEdited => editedAt != null;

  static const int maxLength = 500;

  /// Returns null when [text] is a valid message, otherwise a friendly error.
  static String? validate(String text) {
    final t = text.trim();
    if (t.isEmpty) return 'Write something first.';
    if (t.length > maxLength) return 'Messages can be at most $maxLength characters.';
    return null;
  }
}

/// The five-field user record stored at users/{uid}.
class UserRecord {
  const UserRecord({
    required this.uid,
    required this.firstName,
    required this.lastName,
    required this.role,
    this.registrationDateTime,
  });

  final String uid;
  final String firstName;
  final String lastName;
  final String role;
  final DateTime? registrationDateTime;

  static const roles = ['student', 'instructor', 'guest'];

  String get fullName => '$firstName $lastName';

  /// True only when all five required fields are present.
  static bool isComplete(Map<String, dynamic>? d) =>
      d != null &&
      d['uid'] is String &&
      (d['firstName'] as String? ?? '').isNotEmpty &&
      (d['lastName'] as String? ?? '').isNotEmpty &&
      d['role'] is String &&
      d['registrationDateTime'] != null;

  static String? validateName(String? v, String label) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return 'Enter your $label.';
    if (t.length > 40) return '$label must be 40 characters or fewer.';
    return null;
  }
}
