import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'signup_page.dart';
import 'dashboard_page.dart';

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

  // =========================================================
  // COLORS
  // =========================================================

  static const Color yellowColor =
      Color.fromARGB(
    255,
    241,
    220,
    83,
  );

  static const Color darkColor =
      Color(
    0xFF161925,
  );

  static const Color greyText =
      Color(
    0xFF667085,
  );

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
  // Wide screens (laptop): showcase panel on the left,
  // login form on the right.
  // Narrow screens (phone): login form only, with the logo.
  // =========================================================

  static const Color _pageColor =
      Color.fromARGB(255, 255, 234, 173);

  static const Color _fieldFill =
      Color(0xFFFFFCF0);

  static const Color _fieldBorder =
      Color(0xFFEDE7D3);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _pageColor,
      body: Stack(
        children: [
          // Soft background circles.
          Positioned(
            top: -120,
            left: -80,
            child: _backgroundCircle(
              320,
              0.35,
            ),
          ),
          Positioned(
            bottom: -140,
            right: -100,
            child: _backgroundCircle(
              380,
              0.28,
            ),
          ),

          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final bool wide =
                    constraints.maxWidth >= 900;

                return Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(
                      16,
                    ),
                    child: _FadeSlideIn(
                      child: wide
                          ? _buildWideLayout()
                          : _buildFormCard(
                              showLogo: true,
                              compact:
                                  constraints.maxWidth < 480,
                            ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _backgroundCircle(
    double size,
    double alpha,
  ) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(
          alpha: alpha,
        ),
      ),
    );
  }

  // =========================================================
  // WIDE LAYOUT (showcase + form)
  // =========================================================

  Widget _buildWideLayout() {
    return ConstrainedBox(
      constraints: const BoxConstraints(
        maxWidth: 960,
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: _buildShowcasePanel(),
            ),

            const SizedBox(
              width: 20,
            ),

            SizedBox(
              width: 440,
              child: _buildFormCard(
                showLogo: false,
                compact: false,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // SHOWCASE PANEL (left side on wide screens)
  // =========================================================

  Widget _buildShowcasePanel() {
    return Container(
      padding: const EdgeInsets.all(
        40,
      ),
      decoration: BoxDecoration(
        color: darkColor,
        borderRadius: BorderRadius.circular(
          28,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _FloatingBee(
                child: Image.asset(
                  'assets/images/bee.png',
                  width: 64,
                  height: 64,
                ),
              ),

              const SizedBox(
                width: 12,
              ),

              Text(
                'Jimmy',
                style: GoogleFonts.pacifico(
                  fontSize: 36,
                  color: yellowColor,
                ),
              ),
            ],
          ),

          const SizedBox(
            height: 28,
          ),

          const Text(
            'Turn your assignments\ninto a game.',
            style: TextStyle(
              fontSize: 28,
              height: 1.25,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),

          const SizedBox(
            height: 12,
          ),

          const Text(
            'Track your progress, earn points and grow from a '
            'tiny Bee Egg into the Queen Bee.',
            style: TextStyle(
              fontSize: 14,
              height: 1.5,
              color: Color(0xFFB8BCC8),
            ),
          ),

          const SizedBox(
            height: 28,
          ),

          _featureRow(
            '📝',
            'Plan every assignment and its deadline',
          ),
          _featureRow(
            '⭐',
            'Earn points each time you make progress',
          ),
          _featureRow(
            '🏆',
            'Unlock achievements and climb the leaderboard',
          ),

          const Spacer(),

          const SizedBox(
            height: 24,
          ),

          _buildSampleLevelCard(),
        ],
      ),
    );
  }

  Widget _featureRow(
    String emoji,
    String text,
  ) {
    return Padding(
      padding: const EdgeInsets.only(
        bottom: 14,
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white.withValues(
                alpha: 0.08,
              ),
              borderRadius: BorderRadius.circular(
                10,
              ),
            ),
            child: Text(
              emoji,
              style: const TextStyle(
                fontSize: 17,
              ),
            ),
          ),

          const SizedBox(
            width: 12,
          ),

          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// A small example of the level card the student will see.
  Widget _buildSampleLevelCard() {
    return Container(
      padding: const EdgeInsets.all(
        16,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(
          alpha: 0.06,
        ),
        borderRadius: BorderRadius.circular(
          16,
        ),
        border: Border.all(
          color: Colors.white.withValues(
            alpha: 0.08,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Text(
                '🐝  Level 3 · Worker Bee',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),

              Spacer(),

              Text(
                '+15 today',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: yellowColor,
                ),
              ),
            ],
          ),

          const SizedBox(
            height: 12,
          ),

          ClipRRect(
            borderRadius: BorderRadius.circular(
              20,
            ),
            child: TweenAnimationBuilder<double>(
              tween: Tween(
                begin: 0,
                end: 0.65,
              ),
              duration: const Duration(
                milliseconds: 1600,
              ),
              curve: const Interval(
                0.3,
                1,
                curve: Curves.easeOutCubic,
              ),
              builder: (context, value, _) {
                return LinearProgressIndicator(
                  value: value,
                  minHeight: 8,
                  backgroundColor: Colors.white.withValues(
                    alpha: 0.12,
                  ),
                  color: yellowColor,
                );
              },
            ),
          ),

          const SizedBox(
            height: 8,
          ),

          const Text(
            '70 points to 🌼 Busy Bee',
            style: TextStyle(
              fontSize: 12,
              color: Color(0xFFB8BCC8),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // LOGIN FORM CARD
  // =========================================================

  InputDecoration _fieldDecoration({
    required String label,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    OutlineInputBorder border(
      Color color, {
      double width = 1,
    }) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(
          14,
        ),
        borderSide: BorderSide(
          color: color,
          width: width,
        ),
      );
    }

    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(
        color: greyText,
      ),
      floatingLabelStyle: const TextStyle(
        color: darkColor,
        fontWeight: FontWeight.w600,
      ),
      prefixIcon: Icon(
        icon,
        color: greyText,
      ),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: _fieldFill,
      contentPadding: const EdgeInsets.symmetric(
        vertical: 18,
      ),
      border: border(
        _fieldBorder,
      ),
      enabledBorder: border(
        _fieldBorder,
      ),
      disabledBorder: border(
        _fieldBorder,
      ),
      focusedBorder: border(
        yellowColor,
        width: 2,
      ),
    );
  }

  Widget _buildFormCard({
    required bool showLogo,
    required bool compact,
  }) {
    return Container(
      constraints: const BoxConstraints(
        maxWidth: 440,
      ),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 24 : 40,
        vertical: compact ? 32 : 44,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(
          28,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: 0.06,
            ),
            blurRadius: 30,
            offset: const Offset(
              0,
              12,
            ),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ---------- Logo (phone only) ----------
          if (showLogo) ...[
            Center(
              child: Column(
                children: [
                  _FloatingBee(
                    child: Image.asset(
                      'assets/images/bee.png',
                      width: 84,
                      height: 84,
                    ),
                  ),

                  Text(
                    'Jimmy',
                    style: GoogleFonts.pacifico(
                      fontSize: 38,
                      color: const Color.fromARGB(
                        255,
                        6,
                        37,
                        81,
                      ),
                      letterSpacing: 0.5,
                    ),
                  ),

                  const SizedBox(
                    height: 6,
                  ),

                  const Text(
                    'Stay on track. Keep buzzing 🐝',
                    style: TextStyle(
                      fontSize: 13,
                      color: Color(0xFF8A8A8A),
                      letterSpacing: 0.4,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(
              height: 28,
            ),
          ],

          // ---------- Title ----------
          const Text(
            'Welcome back 👋',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: darkColor,
            ),
          ),

          const SizedBox(
            height: 6,
          ),

          const Text(
            'Login to continue managing your assignments.',
            style: TextStyle(
              fontSize: 14,
              color: greyText,
            ),
          ),

          const SizedBox(
            height: 28,
          ),

          // ---------- Username / email ----------
          TextField(
            controller: _loginController,
            enabled: !_isLoggingIn,
            textInputAction: TextInputAction.next,
            onSubmitted: (_) {
              FocusScope.of(context).requestFocus(
                _passwordFocusNode,
              );
            },
            decoration: _fieldDecoration(
              label: 'Username or Email',
              icon: Icons.person_outline,
            ),
          ),

          const SizedBox(
            height: 16,
          ),

          // ---------- Password ----------
          TextField(
            controller: _passwordController,
            focusNode: _passwordFocusNode,
            enabled: !_isLoggingIn,
            obscureText: !_isPasswordVisible,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) {
              _login();
            },
            decoration: _fieldDecoration(
              label: 'Password',
              icon: Icons.lock_outline,
              suffixIcon: IconButton(
                tooltip: _isPasswordVisible
                    ? 'Hide password'
                    : 'Show password',
                icon: Icon(
                  _isPasswordVisible
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: greyText,
                ),
                onPressed: () {
                  setState(() {
                    _isPasswordVisible =
                        !_isPasswordVisible;
                  });
                },
              ),
            ),
          ),

          const SizedBox(
            height: 4,
          ),

          // ---------- Forgot password ----------
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _isLoggingIn
                  ? null
                  : _resetPassword,
              style: TextButton.styleFrom(
                foregroundColor: darkColor,
              ),
              child: const Text(
                'Forgot password?',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),

          const SizedBox(
            height: 8,
          ),

          // ---------- Login button ----------
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              onPressed: _isLoggingIn
                  ? null
                  : _login,
              style: ElevatedButton.styleFrom(
                backgroundColor: yellowColor,
                foregroundColor: darkColor,
                disabledBackgroundColor: yellowColor.withValues(
                  alpha: 0.6,
                ),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(
                    14,
                  ),
                ),
              ),
              child: _isLoggingIn
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: darkColor,
                      ),
                    )
                  : const Text(
                      'Login',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
            ),
          ),

          const SizedBox(
            height: 22,
          ),

          // ---------- Sign up ----------
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                "Don't have an account?",
                style: TextStyle(
                  color: greyText,
                ),
              ),

              TextButton(
                onPressed: _isLoggingIn
                    ? null
                    : () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                const SignupPage(),
                          ),
                        );
                      },
                style: TextButton.styleFrom(
                  foregroundColor: darkColor,
                ),
                child: const Text(
                  'Sign up',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    decoration: TextDecoration.underline,
                    decorationColor: yellowColor,
                    decorationThickness: 3,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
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


// ===========================================================
// LOGIN ANIMATIONS
// ===========================================================

/// Fades and slides the login content in when the page opens.
class _FadeSlideIn extends StatelessWidget {
  final Widget child;

  const _FadeSlideIn({
    required this.child,
  });

  @override
  Widget build(
    BuildContext context,
  ) {
    return TweenAnimationBuilder<double>(
      tween: Tween(
        begin: 0,
        end: 1,
      ),
      duration: const Duration(
        milliseconds: 700,
      ),
      curve: Curves.easeOutCubic,
      child: child,
      builder: (context, t, child) {
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(
              0,
              (1 - t) * 24,
            ),
            child: child,
          ),
        );
      },
    );
  }
}

/// Makes the bee gently float up and down.
class _FloatingBee extends StatefulWidget {
  final Widget child;

  const _FloatingBee({
    required this.child,
  });

  @override
  State<_FloatingBee> createState() =>
      _FloatingBeeState();
}

class _FloatingBeeState extends State<_FloatingBee>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(
    vsync: this,
    duration: const Duration(
      milliseconds: 1800,
    ),
  )..repeat(
      reverse: true,
    );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(
    BuildContext context,
  ) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final double t =
            Curves.easeInOut.transform(
          _controller.value,
        );

        return Transform.translate(
          offset: Offset(
            0,
            -6 * t,
          ),
          child: Transform.rotate(
            angle: (t - 0.5) * 0.1,
            child: child,
          ),
        );
      },
    );
  }
}
