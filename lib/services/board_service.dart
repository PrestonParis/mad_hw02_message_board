import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/message.dart';

/// Every Firestore call for the public message board lives here. Widgets get
/// typed [Message] objects and never import cloud_firestore.
class BoardService {
  BoardService([this._injected]);
  final FirebaseFirestore? _injected;
  FirebaseFirestore get _db => _injected ?? FirebaseFirestore.instance; // lazy: safe before init

  CollectionReference<Map<String, dynamic>> get _messages => _db.collection('messages');

  /// A fresh id for a draft. The composer creates one when it starts a new
  /// message and reuses it for every retry of that same message.
  String newDraftId() => _messages.doc().id;

  /// READ (live): the whole board, oldest first, re-emitted on every change.
  /// Posts are created in a transaction, which is never applied locally, so a
  /// new post appears once the server confirms it (verified offline: nothing
  /// shows until reconnect). "Sending…" only appears for a document whose
  /// server timestamp is still pending, e.g. a write from another client.
  Stream<List<Message>> messageBoard() => _messages
      .orderBy('createdAt')
      .snapshots(includeMetadataChanges: true)
      .map((snap) => snap.docs.map(_toMessage).toList());

  /// CREATE (idempotent): the document id is the draft id, and the
  /// transaction only writes if that document does not exist yet. A double
  /// tap or a retry of the same draft therefore produces exactly one message.
  /// Returns true if this call created the message, false if it already
  /// existed.
  Future<bool> postMessage({
    required String draftId,
    required String authorUid,
    required String authorName,
    required String text,
  }) {
    final ref = _messages.doc(draftId);
    return _db.runTransaction((tx) async {
      final existing = await tx.get(ref);
      if (existing.exists) return false;
      tx.set(ref, {
        'text': text.trim(),
        'authorUid': authorUid,
        'authorName': authorName,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return true;
    });
  }

  /// UPDATE: own message only (enforced by security rules).
  Future<void> editMessage({required String messageId, required String newText}) =>
      _messages.doc(messageId).update({'text': newText.trim(), 'editedAt': FieldValue.serverTimestamp()});

  /// DELETE: own message only (enforced by security rules).
  Future<void> deleteMessage({required String messageId}) => _messages.doc(messageId).delete();

  static Message _toMessage(QueryDocumentSnapshot<Map<String, dynamic>> d) {
    final data = d.data(); // pending server timestamps read as null
    return Message(
      id: d.id,
      text: data['text'] as String? ?? '',
      authorUid: data['authorUid'] as String? ?? '',
      authorName: data['authorName'] as String? ?? 'Unknown',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      editedAt: (data['editedAt'] as Timestamp?)?.toDate(),
    );
  }
}

/// Friendly text for Firestore errors (permission-denied is expected when a
/// user tries to change someone else's message).
String boardMessage(Object e) {
  if (e is FirebaseException) {
    return switch (e.code) {
      'permission-denied' => 'You can only change your own messages.',
      'unavailable' => 'You are offline. Your change will sync when you reconnect.',
      'not-found' => 'That message was already deleted.',
      _ => 'Something went wrong (${e.code}). Try again.',
    };
  }
  return 'Something went wrong. Try again.';
}
