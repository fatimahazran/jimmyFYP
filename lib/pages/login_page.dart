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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:
          const Color.fromARGB(
        255,
        255,
        234,
        173,
      ),

      body: Center(
        child: SingleChildScrollView(
          padding:
              const EdgeInsets.all(
            20,
          ),

          child: Container(
            width: 420,

            padding:
                const EdgeInsets.all(
              50,
            ),

            decoration:
                BoxDecoration(
              color:
                  Colors.white,

              borderRadius:
                  BorderRadius.circular(
                24,
              ),

              boxShadow: [
                BoxShadow(
                  color:
                      Colors.black
                          .withValues(
                    alpha:
                        0.05,
                  ),

                  blurRadius:
                      20,

                  offset:
                      const Offset(
                    0,
                    8,
                  ),
                ),
              ],
            ),

            child: Column(
              mainAxisSize:
                  MainAxisSize.min,

              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [
                // =============================================
                // LOGO
                // =============================================

                Center(
                  child: Column(
                    children: [
                      Image.asset(
                        'assets/images/bee.png',
                        width:
                            95,
                        height:
                            95,
                      ),

                      const SizedBox(
                        height:
                            0,
                      ),

                      Text(
                        'Jimmy',

                        style:
                            GoogleFonts.pacifico(
                          fontSize:
                              42,

                          color:
                              const Color.fromARGB(
                            255,
                            6,
                            37,
                            81,
                          ),

                          letterSpacing:
                              0.5,
                        ),
                      ),

                      const SizedBox(
                        height:
                            10,
                      ),

                      const Text(
                        'Stay on track. Keep buzzing 🐝',

                        style:
                            TextStyle(
                          fontSize:
                              13,

                          color:
                              Color(
                            0xFF8A8A8A,
                          ),

                          letterSpacing:
                              0.4,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(
                  height:
                      20,
                ),

                // =============================================
                // TITLE
                // =============================================

                const Text(
                  'Welcome back',

                  style:
                      TextStyle(
                    fontSize:
                        26,

                    fontWeight:
                        FontWeight.bold,

                    color:
                        darkColor,
                  ),
                ),

                const SizedBox(
                  height:
                      8,
                ),

                const Text(
                  'Login to continue managing your assignments.',

                  style:
                      TextStyle(
                    fontSize:
                        15,

                    color:
                        greyText,
                  ),
                ),

                const SizedBox(
                  height:
                      30,
                ),

                // =============================================
                // USERNAME / EMAIL
                // =============================================

                TextField(
                  controller:
                      _loginController,

                  enabled:
                      !_isLoggingIn,

                  textInputAction:
                      TextInputAction.next,

                  onSubmitted:
                      (_) {
                    FocusScope.of(context)
                        .requestFocus(
                      _passwordFocusNode,
                    );
                  },

                  decoration:
                      InputDecoration(
                    labelText:
                        'Username or Email',

                    prefixIcon:
                        const Icon(
                      Icons.email_outlined,
                    ),

                    border:
                        OutlineInputBorder(
                      borderRadius:
                          BorderRadius.circular(
                        14,
                      ),
                    ),
                  ),
                ),

                const SizedBox(
                  height:
                      18,
                ),

                // =============================================
                // PASSWORD
                // =============================================

                TextField(
                  controller:
                      _passwordController,

                  focusNode:
                      _passwordFocusNode,

                  enabled:
                      !_isLoggingIn,

                  obscureText:
                      !_isPasswordVisible,

                  textInputAction:
                      TextInputAction.done,

                  onSubmitted:
                      (_) {
                    _login();
                  },

                  decoration:
                      InputDecoration(
                    labelText:
                        'Password',

                    prefixIcon:
                        const Icon(
                      Icons.lock_outline,
                    ),

                    suffixIcon:
                        IconButton(
                      icon:
                          Icon(
                        _isPasswordVisible
                            ? Icons.visibility
                            : Icons.visibility_off,
                      ),

                      onPressed:
                          () {
                        setState(() {
                          _isPasswordVisible =
                              !_isPasswordVisible;
                        });
                      },
                    ),

                    border:
                        OutlineInputBorder(
                      borderRadius:
                          BorderRadius.circular(
                        14,
                      ),
                    ),
                  ),
                ),

                const SizedBox(
                  height:
                      5,
                ),

                // =============================================
                // FORGOT PASSWORD
                // =============================================

                Align(
                  alignment:
                      Alignment.centerRight,

                  child:
                      TextButton(
                    onPressed:
                        _isLoggingIn
                            ? null
                            : _resetPassword,

                    child:
                        const Text(
                      'Forgot Password?',

                      style:
                          TextStyle(
                        color:
                            darkColor,

                        fontWeight:
                            FontWeight.w400,

                        fontSize:
                            10,
                      ),
                    ),
                  ),
                ),

                // =============================================
                // LOGIN BUTTON
                // =============================================

                SizedBox(
                  width:
                      double.infinity,

                  height:
                      50,

                  child:
                      ElevatedButton(
                    onPressed:
                        _isLoggingIn
                            ? null
                            : _login,

                    style:
                        ElevatedButton.styleFrom(
                      backgroundColor:
                          yellowColor,

                      foregroundColor:
                          darkColor,
                    ),

                    child:
                        _isLoggingIn
                            ? const SizedBox(
                                width:
                                    22,

                                height:
                                    22,

                                child:
                                    CircularProgressIndicator(
                                  strokeWidth:
                                      2.5,

                                  color:
                                      darkColor,
                                ),
                              )
                            : const Text(
                                'Login',

                                style:
                                    TextStyle(
                                  fontWeight:
                                      FontWeight.bold,

                                  fontSize:
                                      16,
                                ),
                              ),
                  ),
                ),

                const SizedBox(
                  height:
                      20,
                ),

                // =============================================
                // SIGN UP
                // =============================================

                Row(
                  mainAxisAlignment:
                      MainAxisAlignment.center,

                  children: [
                    const Text(
                      "Don't have an account?",

                      style:
                          TextStyle(
                        color:
                            greyText,
                      ),
                    ),

                    TextButton(
                      onPressed:
                          _isLoggingIn
                              ? null
                              : () {
                                  Navigator.push(
                                    context,

                                    MaterialPageRoute(
                                      builder:
                                          (context) =>
                                              const SignupPage(),
                                    ),
                                  );
                                },

                      child:
                          const Text(
                        'Sign Up',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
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