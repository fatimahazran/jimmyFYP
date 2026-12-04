import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'signup_page.dart';
import 'dashboard_page.dart';
import '../widgets/auth_widgets.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({
    super.key,
  });

  @override
  State<LoginPage> createState() =>
      _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  // =========================================================
  // CONTROLLERS
  // =========================================================

  final TextEditingController _loginController =
      TextEditingController();

  final TextEditingController _passwordController =
      TextEditingController();

  final FocusNode _passwordFocusNode =
      FocusNode();

  // =========================================================
  // STATE
  // =========================================================

  bool _isPasswordVisible = false;
  bool _isLoggingIn = false;

  // Colors and form styles: lib/widgets/auth_widgets.dart

  // =========================================================
  // LOGIN
  // =========================================================

  Future<void> _login() async {
    if (_isLoggingIn) {
      return;
    }

    final String loginInput =
        _loginController.text
            .trim()
            .toLowerCase();

    final String password =
        _passwordController.text;

    if (loginInput.isEmpty ||
        password.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Please enter your username/email and password.',
          ),
        ),
      );

      return;
    }

    try {
      setState(() {
        _isLoggingIn = true;
      });

      String email;

      // =====================================================
      // LOGIN USING EMAIL
      // =====================================================

      if (loginInput.contains('@')) {
        email = loginInput;
      }

      // =====================================================
      // LOGIN USING USERNAME
      // =====================================================

      else {
        final DocumentSnapshot<
                Map<String, dynamic>>
            usernameDoc =
            await FirebaseFirestore.instance
                .collection(
                  'usernames',
                )
                .doc(
                  loginInput,
                )
                .get();

        if (!usernameDoc.exists ||
            usernameDoc.data() == null) {
          if (!mounted) return;

          ScaffoldMessenger.of(context)
              .showSnackBar(
            const SnackBar(
              content: Text(
                'Username not found.',
              ),
            ),
          );

          return;
        }

        final Map<String, dynamic> data =
            usernameDoc.data()!;

        final String usernameEmail =
            (data['email'] ?? '')
                .toString()
                .trim()
                .toLowerCase();

        if (usernameEmail.isEmpty) {
          if (!mounted) return;

          ScaffoldMessenger.of(context)
              .showSnackBar(
            const SnackBar(
              content: Text(
                'This username needs to be updated. Please login using your email.',
              ),
            ),
          );

          return;
        }

        email =
            usernameEmail;
      }

      // =====================================================
      // FIREBASE AUTH LOGIN
      // =====================================================

      await FirebaseAuth.instance
          .signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Login successful!',
          ),
        ),
      );

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) =>
              const DashboardPage(),
        ),
      );
    } on FirebaseAuthException catch (e) {
      String message =
          'Unable to login. Please check your details.';

      if (e.code ==
          'invalid-credential') {
        message =
            'Incorrect username/email or password.';
      } else if (e.code ==
          'user-disabled') {
        message =
            'This account has been disabled.';
      } else if (e.code ==
          'invalid-email') {
        message =
            'Please enter a valid email address.';
      } else if (e.code ==
          'too-many-requests') {
        message =
            'Too many login attempts. Please try again later.';
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content: Text(
            message,
          ),
        ),
      );
    } on FirebaseException catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content: Text(
            'Firebase error: ${e.message ?? e.code}',
          ),
        ),
      );
    } catch (e) {
  debugPrint('USERNAME LOGIN ERROR: $e');

  if (!mounted) return;

  ScaffoldMessenger.of(context)
      .showSnackBar(
    SnackBar(
      content: Text(
        'Error: $e',
      ),
    ),
  );
}finally {
      if (mounted) {
        setState(() {
          _isLoggingIn = false;
        });
      }
    }
  }

  // =========================================================
  // RESET PASSWORD
  // =========================================================

  Future<void> _resetPassword() async {
    final String input =
        _loginController.text
            .trim()
            .toLowerCase();

    if (input.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Please enter your email first.',
          ),
        ),
      );

      return;
    }

    if (!input.contains('@')) {
      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Please enter your email address to reset your password.',
          ),
        ),
      );

      return;
    }

    try {
      await FirebaseAuth.instance
          .sendPasswordResetEmail(
        email: input,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Password reset email sent. Please check your inbox.',
          ),
        ),
      );
    } on FirebaseAuthException catch (e) {
      String message =
          'Unable to send reset email.';

      if (e.code ==
          'invalid-email') {
        message =
            'Please enter a valid email address.';
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content: Text(
            message,
          ),
        ),
      );
    }
  }

  // =========================================================
  // BUILD
  // =========================================================
  //
  // Layout and form parts come from
  // lib/widgets/auth_widgets.dart (shared with Sign up).
  // =========================================================

  void _openSignup() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            const SignupPage(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      panel: const HivePanel(
        headline: 'Small progress.\nBig buzz.',
        description:
            'A bee visits hundreds of flowers to fill one jar of honey.\n'
            'Finish your assignments step by step and watch your hive grow.',
        pills: [
          '⭐ Earn points as you progress',
          '👑 Level up to Queen Bee',
          '🏆 Climb the leaderboard',
        ],
      ),
      formBuilder: _buildForm,
    );
  }

  Widget _buildForm(
    bool showLogo,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ---------- Logo (phone only) ----------
        if (showLogo) ...[
          const Center(
            child: JimmyLogo(
              textColor: Color.fromARGB(255, 6, 37, 81),
            ),
          ),

          const SizedBox(
            height: 28,
          ),
        ],

        // ---------- Login / Register toggle ----------
        AuthTabs(
          loginSelected: true,
          onRegister: _isLoggingIn
              ? null
              : _openSignup,
        ),

        const SizedBox(
          height: 30,
        ),

        const AuthFormTitle(
          title: 'Welcome back, busy bee',
          subtitle: 'Login to see your assignments and points.',
        ),

        const SizedBox(
          height: 28,
        ),

        // ---------- Username / email ----------
        const AuthFieldLabel(
          'Username or email',
        ),

        const SizedBox(
          height: 8,
        ),

        TextField(
          controller: _loginController,
          enabled: !_isLoggingIn,
          textInputAction: TextInputAction.next,
          onSubmitted: (_) {
            FocusScope.of(context).requestFocus(
              _passwordFocusNode,
            );
          },
          decoration: authInputDecoration(
            hint: 'yourname or student@example.com',
          ),
        ),

        const SizedBox(
          height: 20,
        ),

        // ---------- Password ----------
        Row(
          children: [
            const AuthFieldLabel(
              'Password',
            ),

            const Spacer(),

            AuthLinkText(
              'Forgot password?',
              onTap: _isLoggingIn
                  ? null
                  : _resetPassword,
            ),
          ],
        ),

        const SizedBox(
          height: 8,
        ),

        TextField(
          controller: _passwordController,
          focusNode: _passwordFocusNode,
          enabled: !_isLoggingIn,
          obscureText: !_isPasswordVisible,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) {
            _login();
          },
          decoration: authInputDecoration(
            hint: 'Your password',
            suffix: authShowHideButton(
              visible: _isPasswordVisible,
              onTap: () {
                setState(() {
                  _isPasswordVisible =
                      !_isPasswordVisible;
                });
              },
            ),
          ),
        ),

        const SizedBox(
          height: 26,
        ),

        AuthPrimaryButton(
          label: 'Login',
          loading: _isLoggingIn,
          onPressed: _login,
        ),

        const SizedBox(
          height: 26,
        ),

        AuthSwitchLine(
          question: 'New here?',
          linkText: 'Create an account',
          onTap: _isLoggingIn
              ? null
              : _openSignup,
        ),
      ],
    );
  }

  // =========================================================
  // DISPOSE
  // =========================================================

  @override
  void dispose() {
    _loginController.dispose();
    _passwordController.dispose();
    _passwordFocusNode.dispose();

    super.dispose();
  }
}
