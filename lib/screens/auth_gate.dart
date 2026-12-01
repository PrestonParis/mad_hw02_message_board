import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/message.dart';
import '../services/auth_service.dart';
import '../services/user_service.dart';
import 'board_screen.dart';
import 'login_screen.dart';

/// Routes by auth state: signed out -> LoginScreen, signed in -> ProfileGate.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});
  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  final AuthService _auth = AuthService();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _auth.authState,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Scaffold(body: Center(child: Text('Cannot read sign-in state. Restart and retry.')));
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        final user = snapshot.data;
        if (user == null) return LoginScreen(auth: _auth);
        return ProfileGate(key: ValueKey(user.uid), user: user, auth: _auth);
      },
    );
  }
}

/// Keeps the board behind a complete five-field user record. Registration
/// signs the user in before the record write finishes, so being signed in is
/// not proof the record exists.
class ProfileGate extends StatefulWidget {
  const ProfileGate({super.key, required this.user, required this.auth});
  final User user;
  final AuthService auth;
  @override
  State<ProfileGate> createState() => _ProfileGateState();
}

class _ProfileGateState extends State<ProfileGate> {
  final UserService _users = UserService();
  late final Stream<Map<String, dynamic>?> _record = _users.watchRecord(widget.user.uid);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Map<String, dynamic>?>(
      stream: _record,
      builder: (context, snap) {
        if (snap.hasError) {
          return _ProblemScreen(
            message: 'Could not load your profile. Check your connection.',
            onSignOut: widget.auth.signOut,
          );
        }
        if (!snap.hasData && snap.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        final data = snap.data;
        if (!UserRecord.isComplete(data)) {
          return CompleteProfileScreen(user: widget.user, users: _users, onSignOut: widget.auth.signOut);
        }
        return BoardScreen(user: widget.user, record: UserService.fromMap(data!), auth: widget.auth);
      },
    );
  }
}

class _ProblemScreen extends StatelessWidget {
  const _ProblemScreen({required this.message, required this.onSignOut});
  final String message;
  final VoidCallback onSignOut;
  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(message),
            TextButton(onPressed: onSignOut, child: const Text('Sign out')),
          ]),
        ),
      );
}

/// Shown when the account exists but the user record was not saved (for
/// example, the network dropped right after registration). Retries the
/// record write for the same uid instead of creating a new account.
class CompleteProfileScreen extends StatefulWidget {
  const CompleteProfileScreen({super.key, required this.user, required this.users, required this.onSignOut});
  final User user;
  final UserService users;
  final VoidCallback onSignOut;
  @override
  State<CompleteProfileScreen> createState() => _CompleteProfileScreenState();
}

class _CompleteProfileScreenState extends State<CompleteProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _first = TextEditingController();
  final _last = TextEditingController();
  String _role = 'student';
  bool _busy = false;

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await widget.users.saveUserRecord(widget.user, firstName: _first.text, lastName: _last.text, role: _role);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Profile not saved. Check your connection and retry.')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Finish your profile'), actions: [
          TextButton(onPressed: widget.onSignOut, child: const Text('Sign out')),
        ]),
        body: Form(
          key: _formKey,
          child: ListView(padding: const EdgeInsets.all(24), children: [
            const Text('Your account was created, but your profile was not saved yet.'),
            const SizedBox(height: 16),
            TextFormField(controller: _first, decoration: const InputDecoration(labelText: 'First name'),
                validator: (v) => UserRecord.validateName(v, 'first name')),
            TextFormField(controller: _last, decoration: const InputDecoration(labelText: 'Last name'),
                validator: (v) => UserRecord.validateName(v, 'last name')),
            DropdownButtonFormField<String>(
              initialValue: _role,
              decoration: const InputDecoration(labelText: 'Role'),
              items: [for (final r in UserRecord.roles) DropdownMenuItem(value: r, child: Text(r))],
              onChanged: (v) => setState(() => _role = v ?? 'student'),
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: _busy ? null : _save, child: const Text('Save profile')),
          ]),
        ),
      );
}
