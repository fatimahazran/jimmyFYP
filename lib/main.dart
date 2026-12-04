import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'firebase_options.dart';
import 'pages/login_page.dart';
import 'pages/dashboard_page.dart';
import 'widgets/auth_widgets.dart';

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
      title: 'Jimmy – Gamified Assignment Manager for Students',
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
          return const _AuthLoading();
        }

        if (snapshot.data != null) {
          return const DashboardPage();
        }

        return const LoginPage();
      },
    );
  }
}

/// Shown for a moment while Firebase checks the login.
class _AuthLoading extends StatelessWidget {
  const _AuthLoading();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Color(0xFFFFF9EC),
      body: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(
            painter: AuthDotsPainter(),
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                JimmyLogo(
                  textColor: Color(0xFF161925),
                ),
                SizedBox(
                  height: 24,
                ),
                SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    color: Color(0xFF161925),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
