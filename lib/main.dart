import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'firebase_options.dart';
import 'pages/login_page.dart';
import 'pages/dashboard_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const JimmyApp());
}

class JimmyApp extends StatelessWidget {
  const JimmyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Jimmy',
      home: const AuthGate(),
    );
  }
}

// =========================================================
// AUTH GATE
// =========================================================
//
// Decides the first screen when the app opens:
//   - already logged in  -> DashboardPage
//   - not logged in      -> LoginPage
//
// Only the FIRST auth state is used. After that, login and
// logout keep using their own Navigator calls, so this gate
// never swaps screens unexpectedly.
// =========================================================

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<User?>(
      future: FirebaseAuth.instance
          .authStateChanges()
          .first,
      builder: (context, snapshot) {
        if (snapshot.connectionState !=
            ConnectionState.done) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (snapshot.data != null) {
          return const DashboardPage();
        }

        return const LoginPage();
      },
    );
  }
}
