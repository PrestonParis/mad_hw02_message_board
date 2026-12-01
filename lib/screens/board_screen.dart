import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/message.dart';
import '../services/auth_service.dart';
import '../services/board_service.dart';

/// The live message board. It renders from one snapshots() stream created in
/// initState, so posts from any device appear without a refresh, and
/// navigating or rebuilding never opens a second subscription.
class BoardScreen extends StatefulWidget {
  const BoardScreen({super.key, required this.user, required this.record, required this.auth, this.board});
  final User user;
  final UserRecord record;
  final AuthService auth;
  final BoardService? board;
  @override
  State<BoardScreen> createState() => _BoardScreenState();
}

class _BoardScreenState extends State<BoardScreen> {
  late final BoardService _board = widget.board ?? BoardService();
  late final Stream<List<Message>> _stream = _board.messageBoard();
  final _composer = TextEditingController();
  final _scroll = ScrollController();
  late String _draftId = _board.newDraftId();
  bool _sending = false;

  @override
  void dispose() {
    _composer.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _snack(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _post() async {
    if (_sending) return; // guard against a second tap in the same frame
    final err = Message.validate(_composer.text);
    if (err != null) {
      _snack(err);
      return;
    }
    setState(() => _sending = true);
    try {
      await _board.postMessage(
        draftId: _draftId,
        authorUid: widget.user.uid,
        authorName: widget.record.fullName,
        text: _composer.text,
      );
      _composer.clear();
      _draftId = _board.newDraftId(); // next message gets a new id
    } catch (e) {
      // Keep the text and the same draft id, so retrying cannot duplicate.
      if (mounted) _snack(boardMessage(e));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _edit(Message m) async {
    final newText = await showDialog<String>(context: context, builder: (_) => _EditDialog(initial: m.text));
    if (newText == null || newText.trim() == m.text) return;
    final err = Message.validate(newText);
    if (err != null) {
      _snack(err);
      return;
    }
    try {
      await _board.editMessage(messageId: m.id, newText: newText);
    } catch (e) {
      if (mounted) _snack(boardMessage(e));
    }
  }

  Future<void> _delete(Message m) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete this message?'),
        content: Text('"${m.text}"', maxLines: 3, overflow: TextOverflow.ellipsis),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(key: const Key('delete-confirm'), onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await _board.deleteMessage(messageId: m.id);
    } catch (e) {
      if (mounted) _snack(boardMessage(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Vault Board'),
        actions: [
          Center(child: Text(widget.record.firstName, key: const Key('signed-in-name'))),
          IconButton(key: const Key('sign-out'), tooltip: 'Sign out', onPressed: widget.auth.signOut, icon: const Icon(Icons.logout)),
        ],
      ),
      body: Column(children: [
        Expanded(
          child: StreamBuilder<List<Message>>(
            stream: _stream,
            builder: (context, snap) {
              if (snap.hasError) {
                return Center(
                  key: const Key('board-error'),
                  child: Padding(padding: const EdgeInsets.all(24), child: Text(boardMessage(snap.error!), textAlign: TextAlign.center)),
                );
              }
              if (!snap.hasData) return const Center(child: CircularProgressIndicator());
              final messages = snap.data!;
              if (messages.isEmpty) {
                return const Center(
                  key: Key('board-empty'),
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Text('The board is empty.\nBe the first to post something!', textAlign: TextAlign.center),
                  ),
                );
              }
              // reverse: true anchors the list at the bottom like a chat, so
              // the newest message is always visible (and built) even when
              // the keyboard is open. Order on screen is still oldest -> newest.
              return ListView.builder(
                key: const Key('board-list'),
                controller: _scroll,
                reverse: true,
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: messages.length,
                itemBuilder: (context, i) {
                  final m = messages[messages.length - 1 - i];
                  return _MessageTile(
                    key: ValueKey(m.id),
                    message: m,
                    mine: m.authorUid == widget.user.uid,
                    onEdit: () => _edit(m),
                    onDelete: () => _delete(m),
                  );
                },
              );
            },
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
            child: Row(children: [
              Expanded(
                child: TextField(
                  key: const Key('composer'),
                  controller: _composer,
                  minLines: 1,
                  maxLines: 4,
                  maxLength: Message.maxLength,
                  decoration: const InputDecoration(hintText: 'Write a message…', border: OutlineInputBorder(), counterText: ''),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                key: const Key('post'),
                tooltip: 'Post',
                onPressed: _sending ? null : _post,
                icon: _sending
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.send),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _MessageTile extends StatelessWidget {
  const _MessageTile({super.key, required this.message, required this.mine, required this.onEdit, required this.onDelete});
  final Message message;
  final bool mine;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  String _time(DateTime t) {
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final m = t.minute.toString().padLeft(2, '0');
    return '${t.month}/${t.day} $h:$m ${t.hour < 12 ? 'AM' : 'PM'}';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final meta = message.isPending
        ? 'Sending…'
        : '${_time(message.createdAt!.toLocal())}${message.isEdited ? ' · edited' : ''}';
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      color: mine ? scheme.primaryContainer : scheme.surfaceContainerHighest,
      child: ListTile(
        title: Text(message.authorName + (mine ? ' (you)' : ''), style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 2),
          Text(message.text, style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 4),
          Text(meta, style: Theme.of(context).textTheme.bodySmall),
        ]),
        // Edit/delete are only offered on your own messages (UX). The
        // security rules are what actually block anyone else's writes.
        trailing: mine
            ? PopupMenuButton<String>(
                key: Key('menu-${message.id}'),
                onSelected: (v) => v == 'edit' ? onEdit() : onDelete(),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit')),
                  PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              )
            : null,
      ),
    );
  }
}

/// Owns its TextEditingController so the controller is disposed only after
/// the dialog's closing animation finishes (disposing it right after
/// showDialog returns crashes the still-animating TextField).
class _EditDialog extends StatefulWidget {
  const _EditDialog({required this.initial});
  final String initial;
  @override
  State<_EditDialog> createState() => _EditDialogState();
}

class _EditDialogState extends State<_EditDialog> {
  late final TextEditingController _c = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Edit message'),
        content: TextField(
          key: const Key('edit-field'),
          controller: _c,
          maxLines: 4,
          minLines: 1,
          maxLength: Message.maxLength,
          autofocus: true,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(key: const Key('edit-save'), onPressed: () => Navigator.pop(context, _c.text), child: const Text('Save')),
        ],
      );
}
