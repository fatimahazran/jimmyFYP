import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../widgets/auth_widgets.dart';

class SignupPage extends StatefulWidget {
  const SignupPage({
    super.key,
  });

  @override
  State<SignupPage> createState() =>
      _SignupPageState();
}

class _SignupPageState extends State<SignupPage> {
  // =========================================================
  // CONTROLLERS
  // =========================================================

  final TextEditingController _fullNameController =
      TextEditingController();

  final TextEditingController _usernameController =
      TextEditingController();

  final TextEditingController _emailController =
      TextEditingController();

  final TextEditingController _passwordController =
      TextEditingController();

  final TextEditingController _confirmPasswordController =
      TextEditingController();

  // =========================================================
  // STATE
  // =========================================================

  bool _isPasswordVisible = false;
  bool _isConfirmPasswordVisible = false;
  bool _isSigningUp = false;

  // Colors and form styles: lib/widgets/auth_widgets.dart

  // =========================================================
  // SIGN UP
  // =========================================================

  Future<void> _signUp() async {
    if (_isSigningUp) {
      return;
    }

    final String fullName =
        _fullNameController.text
            .trim();

    final String username =
        _usernameController.text
            .trim()
            .toLowerCase();

    final String email =
        _emailController.text
            .trim()
            .toLowerCase();

    final String password =
        _passwordController.text;

    final String confirmPassword =
        _confirmPasswordController.text;

    // =====================================================
    // VALIDATION
    // =====================================================

    if (fullName.isEmpty ||
        username.isEmpty ||
        email.isEmpty ||
        password.isEmpty ||
        confirmPassword.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Please fill in all fields.',
          ),
        ),
      );

      return;
    }

    if (username.contains(' ')) {
      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Username cannot contain spaces.',
          ),
        ),
      );

      return;
    }

    if (password !=
        confirmPassword) {
      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Passwords do not match.',
          ),
        ),
      );

      return;
    }

    try {
      setState(() {
        _isSigningUp = true;
      });

      // =====================================================
      // CHECK USERNAME
      // =====================================================

      final DocumentSnapshot<
              Map<String, dynamic>>
          usernameDoc =
          await FirebaseFirestore.instance
              .collection(
                'usernames',
              )
              .doc(
                username,
              )
              .get();

      if (usernameDoc.exists) {
        if (!mounted) return;

        ScaffoldMessenger.of(context)
            .showSnackBar(
          const SnackBar(
            content: Text(
              'Username is already taken.',
            ),
          ),
        );

        return;
      }

      // =====================================================
      // CREATE FIREBASE AUTH ACCOUNT
      // =====================================================

      final UserCredential
          userCredential =
          await FirebaseAuth.instance
              .createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final User? user =
          userCredential.user;

      if (user == null) {
        throw Exception(
          'Unable to create Firebase user.',
        );
      }

      final String uid =
          user.uid;

      // =====================================================
      // FIRESTORE REFERENCES
      // =====================================================

      final DocumentReference<
              Map<String, dynamic>>
          userReference =
          FirebaseFirestore.instance
              .collection(
                'users',
              )
              .doc(
                uid,
              );

      final DocumentReference<
              Map<String, dynamic>>
          usernameReference =
          FirebaseFirestore.instance
              .collection(
                'usernames',
              )
              .doc(
                username,
              );

      // =====================================================
      // SAVE USER + USERNAME TOGETHER
      // =====================================================

      final WriteBatch batch =
          FirebaseFirestore.instance
              .batch();

      // Private user profile.
      batch.set(
        userReference,
        {
          'fullName':
              fullName,

          'username':
              username,

          'email':
              email,

          'createdAt':
              FieldValue
                  .serverTimestamp(),
        },
      );

      // Username lookup.
      //
      // Email is needed so that Jimmy can convert
      // username -> email before Firebase Auth login.
      batch.set(
        usernameReference,
        {
          'uid':
              uid,

          'email':
              email,
        },
      );

      await batch.commit();

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Account created successfully!',
          ),
        ),
      );

      Navigator.pop(
        context,
      );
    } on FirebaseAuthException catch (e) {
      String message =
          'Something went wrong.';

      if (e.code ==
          'weak-password') {
        message =
            'Password is too weak.';
      } else if (e.code ==
          'email-already-in-use') {
        message =
            'This email is already registered.';
      } else if (e.code ==
          'invalid-email') {
        message =
            'Please enter a valid email address.';
      } else if (e.code ==
          'operation-not-allowed') {
        message =
            'Email and password sign-up is not enabled.';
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
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Failed to create account.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSigningUp = false;
        });
      }
    }
  }

  // =========================================================
  // BUILD
  // =========================================================
  //
  // Layout and form parts come from
  // lib/widgets/auth_widgets.dart (shared with Login).
  // =========================================================

  /// Sign up is opened from Login, so going back = Login.
  void _backToLogin() {
    Navigator.pop(
      context,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      panel: const HivePanel(
        headline: 'Every hive\nstarts small.',
        description:
            'Create your account and start as a tiny Bee Egg.\n'
            'Every assignment you finish brings you closer to Queen Bee.',
        pills: [
          '🥚 Start as a Bee Egg',
          '📝 Add your first assignment',
          '🔥 Build a daily streak',
        ],
      ),
      formBuilder: _buildForm,
    );
  }

  Widget _field({
    required String label,
    required TextEditingController controller,
    required String hint,
    TextInputType? keyboardType,
    bool obscure = false,
    Widget? suffix,
    bool last = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AuthFieldLabel(
          label,
        ),

        const SizedBox(
          height: 8,
        ),

        TextField(
          controller: controller,
          enabled: !_isSigningUp,
          keyboardType: keyboardType,
          obscureText: obscure,
          textInputAction: last
              ? TextInputAction.done
              : TextInputAction.next,
          onSubmitted: (_) {
            if (last) {
              _signUp();
            } else {
              FocusScope.of(context).nextFocus();
            }
          },
          decoration: authInputDecoration(
            hint: hint,
            suffix: suffix,
          ),
        ),

        const SizedBox(
          height: 18,
        ),
      ],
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
          loginSelected: false,
          onLogin: _isSigningUp
              ? null
              : _backToLogin,
        ),

        const SizedBox(
          height: 30,
        ),

        const AuthFormTitle(
          title: 'Join the hive',
          subtitle: 'Create your Jimmy account to start managing your assignments.',
        ),

        const SizedBox(
          height: 26,
        ),

        _field(
          label: 'Full name',
          controller: _fullNameController,
          hint: 'Your full name',
          keyboardType: TextInputType.name,
        ),

        _field(
          label: 'Username',
          controller: _usernameController,
          hint: 'No spaces, e.g. busybee01',
        ),

        _field(
          label: 'Email',
          controller: _emailController,
          hint: 'student@example.com',
          keyboardType: TextInputType.emailAddress,
        ),

        _field(
          label: 'Password',
          controller: _passwordController,
          hint: 'At least 6 characters',
          obscure: !_isPasswordVisible,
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

        _field(
          label: 'Confirm password',
          controller: _confirmPasswordController,
          hint: 'Type your password again',
          obscure: !_isConfirmPasswordVisible,
          last: true,
          suffix: authShowHideButton(
            visible: _isConfirmPasswordVisible,
            onTap: () {
              setState(() {
                _isConfirmPasswordVisible =
                    !_isConfirmPasswordVisible;
              });
            },
          ),
        ),

        const SizedBox(
          height: 8,
        ),

        AuthPrimaryButton(
          label: 'Create account',
          loading: _isSigningUp,
          onPressed: _signUp,
        ),

        const SizedBox(
          height: 26,
        ),

        AuthSwitchLine(
          question: 'Already have an account?',
          linkText: 'Login',
          onTap: _isSigningUp
              ? null
              : _backToLogin,
        ),
      ],
    );
  }

  // =========================================================
  // DISPOSE
  // =========================================================

  @override
  void dispose() {
    _fullNameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();

    super.dispose();
  }
}