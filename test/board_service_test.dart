import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hw02_message_board/services/board_service.dart';

void main() {
  late FakeFirebaseFirestore db;
  late BoardService board;

  setUp(() {
    db = FakeFirebaseFirestore();
    board = BoardService(db);
  });

  Future<void> post(String id, String text, {String uid = 'ada'}) =>
      board.postMessage(draftId: id, authorUid: uid, authorName: 'Ada L', text: text);

  test('create stores uid, name, trimmed text and createdAt', () async {
    await post('m1', '  Hello board  ');
    final d = (await db.collection('messages').doc('m1').get()).data()!;
    expect(d['text'], 'Hello board');
    expect(d['authorUid'], 'ada');
    expect(d['createdAt'], isNotNull);
    expect(d.keys.toSet(), {'text', 'authorUid', 'authorName', 'createdAt'});
  });

  test('Spice #4: the same draft posted twice creates exactly one message', () async {
    final id = board.newDraftId();
    final first = await board.postMessage(draftId: id, authorUid: 'ada', authorName: 'Ada L', text: 'Once');
    final second = await board.postMessage(draftId: id, authorUid: 'ada', authorName: 'Ada L', text: 'Once');
    expect(first, isTrue);
    expect(second, isFalse);
    expect((await db.collection('messages').get()).size, 1);
  });

  test('two concurrent posts of the same draft still give one message', () async {
    final id = board.newDraftId();
    await Future.wait([post(id, 'tap'), post(id, 'tap')]);
    expect((await db.collection('messages').get()).size, 1);
  });

  test('stream is ordered oldest first and updates on every change', () async {
    final emissions = <List<String>>[];
    final sub = board.messageBoard().listen((l) => emissions.add(l.map((m) => m.text).toList()));
    await post('a', 'first');
    await post('b', 'second');
    await post('c', 'third');
    await board.editMessage(messageId: 'b', newText: 'second (edited)');
    await board.deleteMessage(messageId: 'b');
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await sub.cancel();
    expect(emissions.last, ['first', 'third']);
    expect(emissions.any((e) => e.contains('second (edited)')), isTrue);
  });

  test('delete removes exactly one message and leaves others untouched', () async {
    await post('a', 'one');
    await post('b', 'two');
    await post('c', 'three');
    final before = {for (final d in (await db.collection('messages').get()).docs) d.id: d.data()};
    await board.deleteMessage(messageId: 'b');
    final after = {for (final d in (await db.collection('messages').get()).docs) d.id: d.data()};
    expect(after.keys, unorderedEquals(['a', 'c']));
    expect(after['a'], before['a']);
    expect(after['c'], before['c']);
  });

  test('edit changes only text and editedAt', () async {
    await post('a', 'original');
    final before = (await db.collection('messages').doc('a').get()).data()!;
    await board.editMessage(messageId: 'a', newText: 'changed');
    final after = (await db.collection('messages').doc('a').get()).data()!;
    expect(after['text'], 'changed');
    expect(after['editedAt'], isNotNull);
    expect(after['authorUid'], before['authorUid']);
    expect(after['createdAt'], before['createdAt']);
  });
}
