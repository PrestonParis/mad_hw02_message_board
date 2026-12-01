import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'config/env.dart';
import 'firebase_options.dart';
import 'screens/auth_gate.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MessageBoardApp());
}

class MessageBoardApp extends StatelessWidget {
  const MessageBoardApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Vault Board',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFB4532A)),
          useMaterial3: true,
        ),
        home: const SplashScreen(),
      );
}

/// Shows a styled splash while Firebase initializes, then hands off to
/// AuthGate. The future is created once in initState (not in build), so a
/// rebuild never restarts initialization. Failure shows a retry button.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  late Future<FirebaseApp> _initialization;

  @override
  void initState() {
    super.initState();
    _initialization = _initialize();
  }

  Future<FirebaseApp> _initialize() async {
    final app = await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    if (Env.useEmulators) {
      await FirebaseAuth.instance.useAuthEmulator(Env.emulatorHost, 9099);
      FirebaseFirestore.instance.useFirestoreEmulator(Env.emulatorHost, 8080);
    }
    // Keep the splash visible briefly so it is not just a flash.
    await Future<void>.delayed(const Duration(milliseconds: 900));
    return app;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<FirebaseApp>(
      future: _initialization,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('Firebase could not start. Check your connection.'),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () => setState(() => _initialization = _initialize()),
                  child: const Text('Retry'),
                ),
              ]),
            ),
          );
        }
        if (snapshot.connectionState != ConnectionState.done) return const _Splash();
        return const AuthGate();
      },
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      key: const Key('splash'),
      backgroundColor: scheme.primary,
      body: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.forum_rounded, size: 88, color: scheme.onPrimary),
          const SizedBox(height: 16),
          Text('Vault Board',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: scheme.onPrimary, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text('Chatboards for the new age', style: TextStyle(color: scheme.onPrimary.withValues(alpha: 0.85))),
          const SizedBox(height: 28),
          SizedBox(width: 28, height: 28, child: CircularProgressIndicator(color: scheme.onPrimary, strokeWidth: 3)),
        ]),
      ),
    );
  }
}
