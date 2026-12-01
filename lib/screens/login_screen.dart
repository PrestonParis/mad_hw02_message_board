import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/message.dart';
import '../services/auth_service.dart';
import '../services/user_service.dart';

/// Sign in, or switch to registration. AuthGate changes screens when the
/// auth state changes, so these forms never navigate to the board themselves.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.auth});
  final AuthService auth;
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _registering = false;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Icon(Icons.forum_rounded, size: 56, color: Theme.of(context).colorScheme.primary),
                  const SizedBox(height: 8),
                  Text(_registering ? 'Create your account' : 'Welcome back',
                      textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 20),
                  _registering ? RegisterForm(auth: widget.auth) : SignInForm(auth: widget.auth),
                  const SizedBox(height: 8),
                  TextButton(
                    key: const Key('toggle-mode'),
                    onPressed: () => setState(() => _registering = !_registering),
                    child: Text(_registering ? 'I already have an account' : 'New here? Create an account'),
                  ),
                ]),
              ),
            ),
          ),
        ),
      );
}

void _showError(BuildContext context, String message) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));

class SignInForm extends StatefulWidget {
  const SignInForm({super.key, required this.auth});
  final AuthService auth;
  @override
  State<SignInForm> createState() => _SignInFormState();
}

class _SignInFormState extends State<SignInForm> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await widget.auth.signIn(email: _email.text, password: _password.text);
    } on FirebaseAuthException catch (e) {
      if (mounted) _showError(context, authMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Form(
        key: _formKey,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TextFormField(
            key: const Key('login-email'),
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder()),
            validator: validateEmail,
          ),
          const SizedBox(height: 12),
          TextFormField(
            key: const Key('login-password'),
            controller: _password,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Password', border: OutlineInputBorder()),
            validator: (v) => (v ?? '').isEmpty ? 'Enter your password.' : null,
            onFieldSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('login-submit'),
            onPressed: _busy ? null : _submit,
            child: _busy
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Sign in'),
          ),
        ]),
      );
}

class RegisterForm extends StatefulWidget {
  const RegisterForm({super.key, required this.auth});
  final AuthService auth;
  @override
  State<RegisterForm> createState() => _RegisterFormState();
}

class _RegisterFormState extends State<RegisterForm> {
  final _formKey = GlobalKey<FormState>();
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _users = UserService();
  String _role = 'student';
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_first, _last, _email, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final cred = await widget.auth.register(email: _email.text, password: _password.text);
      final user = cred.user;
      if (user == null) throw StateError('no user');
      try {
        await _users.saveUserRecord(user, firstName: _first.text, lastName: _last.text, role: _role);
      } catch (_) {
        // Auth succeeded but Firestore failed: ProfileGate will offer a retry
        // for this same uid. Do not create the account again.
        if (mounted) _showError(context, 'Account created, but your profile was not saved. Retry on the next screen.');
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) _showError(context, authMessage(e));
    } catch (_) {
      if (mounted) _showError(context, 'Registration failed. Try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    InputDecoration deco(String label) => InputDecoration(labelText: label, border: const OutlineInputBorder());
    const gap = SizedBox(height: 12);
    return Form(
      key: _formKey,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
            child: TextFormField(key: const Key('reg-first'), controller: _first, decoration: deco('First name'),
                textCapitalization: TextCapitalization.words, validator: (v) => UserRecord.validateName(v, 'first name')),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextFormField(key: const Key('reg-last'), controller: _last, decoration: deco('Last name'),
                textCapitalization: TextCapitalization.words, validator: (v) => UserRecord.validateName(v, 'last name')),
          ),
        ]),
        gap,
        DropdownButtonFormField<String>(
          key: const Key('reg-role'),
          initialValue: _role,
          decoration: deco('Role'),
          items: [for (final r in UserRecord.roles) DropdownMenuItem(value: r, child: Text(r))],
          onChanged: (v) => setState(() => _role = v ?? 'student'),
        ),
        gap,
        TextFormField(key: const Key('reg-email'), controller: _email, keyboardType: TextInputType.emailAddress,
            decoration: deco('Email'), validator: validateEmail),
        gap,
        TextFormField(key: const Key('reg-password'), controller: _password, obscureText: true,
            decoration: deco('Password (6+ characters)'), validator: validatePassword),
        gap,
        TextFormField(
          key: const Key('reg-confirm'),
          controller: _confirm,
          obscureText: true,
          decoration: deco('Confirm password'),
          validator: (v) => v != _password.text ? 'Passwords do not match.' : null,
        ),
        const SizedBox(height: 16),
        FilledButton(
          key: const Key('reg-submit'),
          onPressed: _busy ? null : _submit,
          child: _busy
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Create account'),
        ),
      ]),
    );
  }
}
