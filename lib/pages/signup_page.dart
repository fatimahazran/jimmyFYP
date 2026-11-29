import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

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

  // =========================================================
  // COLORS
  // =========================================================

  static const Color backgroundColor =
      Color(
    0xFFFCFAF4,
  );

  static const Color yellowColor =
      Color(
    0xFFF1DC53,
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:
          backgroundColor,

      body: Center(
        child:
            SingleChildScrollView(
          padding:
              const EdgeInsets.all(
            20,
          ),

          child: Container(
            width:
                440,

            padding:
                const EdgeInsets.all(
              45,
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
                // TITLE
                // =============================================

                const Text(
                  'Create Account',

                  style:
                      TextStyle(
                    fontSize:
                        28,

                    fontWeight:
                        FontWeight.w700,

                    color:
                        darkColor,
                  ),
                ),

                const SizedBox(
                  height:
                      8,
                ),

                const Text(
                  'Create your Jimmy account to start managing your assignments.',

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
                // FULL NAME
                // =============================================

                TextField(
                  controller:
                      _fullNameController,

                  enabled:
                      !_isSigningUp,

                  textInputAction:
                      TextInputAction.next,

                  decoration:
                      InputDecoration(
                    labelText:
                        'Full Name',

                    prefixIcon:
                        const Icon(
                      Icons.person_outline,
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
                // USERNAME
                // =============================================

                TextField(
                  controller:
                      _usernameController,

                  enabled:
                      !_isSigningUp,

                  textInputAction:
                      TextInputAction.next,

                  decoration:
                      InputDecoration(
                    labelText:
                        'Username',

                    prefixIcon:
                        const Icon(
                      Icons.alternate_email,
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
                // EMAIL
                // =============================================

                TextField(
                  controller:
                      _emailController,

                  enabled:
                      !_isSigningUp,

                  keyboardType:
                      TextInputType.emailAddress,

                  textInputAction:
                      TextInputAction.next,

                  decoration:
                      InputDecoration(
                    labelText:
                        'Email',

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

                  enabled:
                      !_isSigningUp,

                  obscureText:
                      !_isPasswordVisible,

                  textInputAction:
                      TextInputAction.next,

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
                      18,
                ),

                // =============================================
                // CONFIRM PASSWORD
                // =============================================

                TextField(
                  controller:
                      _confirmPasswordController,

                  enabled:
                      !_isSigningUp,

                  obscureText:
                      !_isConfirmPasswordVisible,

                  textInputAction:
                      TextInputAction.done,

                  onSubmitted:
                      (_) {
                    _signUp();
                  },

                  decoration:
                      InputDecoration(
                    labelText:
                        'Confirm Password',

                    prefixIcon:
                        const Icon(
                      Icons.lock_reset_outlined,
                    ),

                    suffixIcon:
                        IconButton(
                      icon:
                          Icon(
                        _isConfirmPasswordVisible
                            ? Icons.visibility
                            : Icons.visibility_off,
                      ),

                      onPressed:
                          () {
                        setState(() {
                          _isConfirmPasswordVisible =
                              !_isConfirmPasswordVisible;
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
                      28,
                ),

                // =============================================
                // CREATE ACCOUNT
                // =============================================

                SizedBox(
                  width:
                      double.infinity,

                  height:
                      52,

                  child:
                      ElevatedButton(
                    onPressed:
                        _isSigningUp
                            ? null
                            : _signUp,

                    style:
                        ElevatedButton.styleFrom(
                      backgroundColor:
                          yellowColor,

                      foregroundColor:
                          darkColor,

                      shape:
                          RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(
                          14,
                        ),
                      ),
                    ),

                    child:
                        _isSigningUp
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
                                'Create Account',

                                style:
                                    TextStyle(
                                  fontSize:
                                      16,

                                  fontWeight:
                                      FontWeight.w700,
                                ),
                              ),
                  ),
                ),

                const SizedBox(
                  height:
                      20,
                ),

                // =============================================
                // BACK TO LOGIN
                // =============================================

                Row(
                  mainAxisAlignment:
                      MainAxisAlignment.center,

                  children: [
                    const Text(
                      'Already have an account?',

                      style:
                          TextStyle(
                        color:
                            greyText,
                      ),
                    ),

                    TextButton(
                      onPressed:
                          _isSigningUp
                              ? null
                              : () {
                                  Navigator.pop(
                                    context,
                                  );
                                },

                      child:
                          const Text(
                        'Login',

                        style:
                            TextStyle(
                          color:
                              darkColor,

                          fontWeight:
                              FontWeight.w700,
                        ),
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
    _fullNameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();

    super.dispose();
  }
}