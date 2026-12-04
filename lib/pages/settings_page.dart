import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../data/avatar_options.dart';
import '../data/user_stats.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/jimmy_card.dart';
import '../widgets/jimmy_top_bar.dart';

import 'login_page.dart';
import '../widgets/hex_widgets.dart';
import '../widgets/jimmy_dialog.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  // =========================================================
  // COLORS
  // =========================================================

  static const Color backgroundColor =
      Color(0xFFFFF9EC);

  static const Color darkColor = Color(0xFF161925);

  static const Color greyText = Color(0xFF667085);

  static const Color yellowColor =
      Color.fromARGB(255, 255, 219, 56);

  static const Color softYellow =
      Color.fromARGB(255, 255, 244, 197);

  static const Color lightGrey = Color(0xFFF8F6EE);

  // =========================================================
  // 12 PRESET ANIMAL AVATARS
  // =========================================================
  //
  // The avatar list now lives in ONE place:
  //   lib/data/avatar_options.dart
  //
  // Firestore only stores:
  //   avatarId: "avatar_13"   (avatar_13 = Atan • Monkey)
  // =========================================================

  // =========================================================
  // CONTROLLERS
  // =========================================================

  final TextEditingController _fullNameController =
      TextEditingController();

  final TextEditingController _usernameController =
      TextEditingController();

  final TextEditingController _emailController =
      TextEditingController();

  // =========================================================
  // STATE
  // =========================================================

  bool _isLoading = true;
  bool _isSaving = false;

  String _selectedAvatarId = defaultAvatarId;

  /// "MM-DD" or '' (Birthday Buzz badge).
  String _birthday = '';

  int _weeklyGoal = 4;

  String _defaultView = 'List';

  bool _deadlineReminder = true;

  int _reminderDaysBefore = 2;

  bool _dailyMotivation = true;

  // =========================================================
  // INIT
  // =========================================================

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  // =========================================================
  // AVATAR HELPERS
  // =========================================================

  AvatarOption _getAvatar(String avatarId) {
    // Falls back to defaultAvatarId if not found.
    return getAvatarById(avatarId);
  }

  String _getAvatarEmoji(String avatarId) {
    return _getAvatar(avatarId).emoji;
  }

  String _getAvatarName(String avatarId) {
    return _getAvatar(avatarId).name;
  }

  Color _getAvatarColor(String avatarId) {
    return _getAvatar(avatarId).color;
  }

  // =========================================================
  // LOAD SETTINGS
  // =========================================================

  Future<void> _loadSettings() async {
    final User? currentUser =
        FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      return;
    }

    try {
      final DocumentSnapshot<Map<String, dynamic>> userDocument =
          await FirebaseFirestore.instance
              .collection('users')
              .doc(currentUser.uid)
              .get();

      final Map<String, dynamic> data =
          userDocument.data() ?? {};

      final Map<String, dynamic> settings =
          data['settings'] is Map
              ? Map<String, dynamic>.from(
                  data['settings'] as Map,
                )
              : {};

      _fullNameController.text =
          (data['fullName'] ?? '').toString();

      _usernameController.text =
          (data['username'] ?? '').toString();

      _emailController.text =
          (data['email'] ?? currentUser.email ?? '')
              .toString();

      String avatarId =
          (data['avatarId'] ?? defaultAvatarId).toString();

      final bool avatarExists =
          avatarOptions.any(
        (avatar) => avatar.id == avatarId,
      );

      if (!avatarExists) {
        avatarId = defaultAvatarId;
      }

      final dynamic weeklyGoal =
          settings['weeklyGoal'];

      final dynamic reminderDays =
          settings['reminderDaysBefore'];

      String defaultView =
          (settings['defaultView'] ?? 'List').toString();

      if (defaultView != 'List' &&
          defaultView != 'Calendar') {
        defaultView = 'List';
      }

      if (!mounted) return;

      setState(() {
        _selectedAvatarId = avatarId;

        _birthday =
            (data['birthday'] ?? '').toString();

        _weeklyGoal =
            weeklyGoal is num
                ? weeklyGoal.toInt()
                : 4;

        _defaultView = defaultView;

        _deadlineReminder =
            settings['deadlineReminder'] is bool
                ? settings['deadlineReminder'] as bool
                : true;

        _reminderDaysBefore =
            reminderDays is num
                ? reminderDays.toInt()
                : 2;

        _dailyMotivation =
            settings['dailyMotivation'] is bool
                ? settings['dailyMotivation'] as bool
                : true;

        _isLoading = false;
      });
    } on FirebaseException catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      _showMessage(
        'Firebase error: ${e.message ?? e.code}',
      );
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      _showMessage(
        'Unable to load settings.',
      );
    }
  }

  // =========================================================
  // SAVE SETTINGS
  // =========================================================

  Future<void> _saveSettings() async {
    final User? currentUser =
        FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      return;
    }

    final String fullName =
        _fullNameController.text.trim();

    if (fullName.isEmpty) {
      _showMessage(
        'Please enter your full name.',
      );

      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .set(
        {
          'fullName': fullName,

          // Save selected avatar.
          'avatarId': _selectedAvatarId,

          // Optional, month and day only.
          'birthday': _birthday,

          'settings': {
            'weeklyGoal': _weeklyGoal,
            'defaultView': _defaultView,
            'deadlineReminder': _deadlineReminder,
            'reminderDaysBefore': _reminderDaysBefore,
            'dailyMotivation': _dailyMotivation,
          },

          'updatedAt':
              FieldValue.serverTimestamp(),
        },
        SetOptions(
          merge: true,
        ),
      );

      if (!mounted) return;

      setState(() {
        _isSaving = false;
      });

      // Update leaderboard name / avatar and stats.
      refreshUserStats();

      _showMessage(
        'Settings saved successfully.',
      );
    } on FirebaseException catch (e) {
      if (!mounted) return;

      setState(() {
        _isSaving = false;
      });

      _showMessage(
        'Firebase error: ${e.message ?? e.code}',
      );
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _isSaving = false;
      });

      _showMessage(
        'Unable to save settings.',
      );
    }
  }

  // =========================================================
  // RESET PASSWORD
  // =========================================================

  Future<void> _resetPassword() async {
    final User? currentUser =
        FirebaseAuth.instance.currentUser;

    final String email =
        currentUser?.email ??
            _emailController.text.trim();

    if (email.isEmpty) {
      _showMessage(
        'No email address found.',
      );

      return;
    }

    try {
      await FirebaseAuth.instance
          .sendPasswordResetEmail(
        email: email,
      );

      if (!mounted) return;

      showDialog<void>(
        context: context,
        builder: (context) {
          return JimmyDialog(
            emoji: '📧',
            title: 'Check your email',
            subtitle: 'Password reset link sent',
            actions: [
              JimmyDialogButton(
                label: 'OK, got it',
                icon: Icons.check_rounded,
                onPressed: () {
                  Navigator.pop(context);
                },
              ),
            ],
            child: JimmyDialogMessage(
              text: 'A password reset link has been sent to:\n\n$email',
              note: "💡 Can't find it? Check your Spam or Promotions folder.",
            ),
          );
        },
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      _showMessage(
        e.message ??
            'Unable to send password reset email.',
      );
    }
  }

  // =========================================================
  // LOGOUT
  // =========================================================

  Future<void> _logout() async {
    final bool? confirm =
        await showDialog<bool>(
      context: context,
      builder: (context) {
        return JimmyDialog(
          emoji: '👋',
          title: 'Log out?',
          subtitle: 'Your progress is saved safely.',
          actions: [
            JimmyDialogButton(
              label: 'Cancel',
              style: JimmyButtonStyle.plain,
              onPressed: () {
                Navigator.pop(
                  context,
                  false,
                );
              },
            ),
            JimmyDialogButton(
              label: 'Log out',
              icon: Icons.logout_rounded,
              style: JimmyButtonStyle.dark,
              onPressed: () {
                Navigator.pop(
                  context,
                  true,
                );
              },
            ),
          ],
          child: const JimmyDialogMessage(
            text: 'Are you sure you want to log out from Jimmy? '
                'Jimmy will be waiting for you to come back! 🐝',
          ),
        );
      },
    );

    if (confirm != true) {
      return;
    }

    await FirebaseAuth.instance.signOut();

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (context) =>
            const LoginPage(),
      ),
      (route) => false,
    );
  }

  // =========================================================
  // MESSAGE
  // =========================================================

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context)
        .hideCurrentSnackBar();

    ScaffoldMessenger.of(context)
        .showSnackBar(
      SnackBar(
        content: Text(message),
      ),
    );
  }

  // =========================================================
  // BUILD
  // =========================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Positioned.fill(
            child: CustomPaint(
              painter: AuthDotsPainter(),
            ),
          ),

          Column(
        children: [
          // Shared top bar (lib/widgets/jimmy_top_bar.dart)
          const JimmyTopBar(
            openSettingsOnProfileTap: false,
          ),

          Expanded(
            child: _isLoading
                ? const Center(
                    child:
                        CircularProgressIndicator(),
                  )
                : SingleChildScrollView(
                    child: LayoutBuilder(
                      builder: (
                        context,
                        constraints,
                      ) {
                        final double width =
                            constraints.maxWidth;

                        final double horizontalPadding =
                            width < 600
                                ? 18
                                : width < 1000
                                    ? 30
                                    : 45;

                        return Center(
                          child: ConstrainedBox(
                            constraints:
                                const BoxConstraints(
                              maxWidth: 1200,
                            ),
                            child: Padding(
                              padding:
                                  EdgeInsets.symmetric(
                                horizontal:
                                    horizontalPadding,
                                vertical: 35,
                              ),
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment
                                        .start,
                                children: [
                                  _buildHeader(),

                                  const SizedBox(
                                    height: 30,
                                  ),

                                  _buildProfileSection(),

                                  const SizedBox(
                                    height: 25,
                                  ),

                                  _buildAssignmentPreferences(),

                                  const SizedBox(
                                    height: 25,
                                  ),

                                  _buildNotificationSection(),

                                  const SizedBox(
                                    height: 25,
                                  ),

                                  _buildAccountSection(),

                                  const SizedBox(
                                    height: 25,
                                  ),

                                  _buildAboutSection(),

                                  const SizedBox(
                                    height: 30,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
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
  // HEADER
  // =========================================================

  Widget _buildHeader() {
    final AvatarOption avatar =
        _getAvatar(
      _selectedAvatarId,
    );

    // Dark hive banner (same style as the Dashboard hero).
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(
          28,
        ),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF232838),
            Color(0xFF12141D),
          ],
        ),
      ),
      child: Stack(
        children: [
          const Positioned.fill(
            child: CustomPaint(
              painter: HoneycombPainter(),
            ),
          ),

          LayoutBuilder(
            builder: (
              context,
              constraints,
            ) {
              final bool small =
                  constraints.maxWidth < 600;

              final Widget text = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: yellowColor.withValues(
                        alpha: 0.1,
                      ),
                      borderRadius: BorderRadius.circular(
                        20,
                      ),
                      border: Border.all(
                        color: yellowColor.withValues(
                          alpha: 0.4,
                        ),
                      ),
                    ),
                    child: const Text(
                      '⚙️ Your hive, your way',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),

                  const SizedBox(
                    height: 14,
                  ),

                  Text(
                    'Settings',
                    style: GoogleFonts.fredoka(
                      fontSize: small ? 32 : 40,
                      fontWeight: FontWeight.w700,
                      height: 1.1,
                      color: Colors.white,
                    ),
                  ),

                  const SizedBox(
                    height: 8,
                  ),

                  const Text(
                    'Manage your profile, assignment preferences and account.',
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.5,
                      color: Color(0xFFD4D7E0),
                    ),
                  ),
                ],
              );

              // Current avatar, floating like the Login bee.
              final Widget badge = Column(
                children: [
                  FloatingBee(
                    child: AnimatedSwitcher(
                      duration: const Duration(
                        milliseconds: 250,
                      ),
                      transitionBuilder: (child, animation) {
                        return ScaleTransition(
                          scale: animation,
                          child: child,
                        );
                      },
                      child: Container(
                        key: ValueKey(
                          avatar.id,
                        ),
                        width: 96,
                        height: 96,
                        alignment: Alignment.center,
                        decoration: ShapeDecoration(color: avatar.color, shape: HexagonBorder(side: BorderSide(
                            color: yellowColor,
                            width: 4,
                          )),),
                        child: Text(
                          avatar.emoji,
                          style: const TextStyle(
                            fontSize: 46,
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(
                    height: 8,
                  ),

                  Text(
                    '${avatar.name} • ${avatar.species}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFB8BCC8),
                    ),
                  ),
                ],
              );

              return Padding(
                padding: EdgeInsets.all(
                  small ? 22 : 32,
                ),
                child: small
                    ? text
                    : Row(
                        children: [
                          Expanded(
                            child: text,
                          ),

                          const SizedBox(
                            width: 25,
                          ),

                          badge,
                        ],
                      ),
              );
            },
          ),
        ],
      ),
    );
  }

  // =========================================================
  // PROFILE
  // =========================================================

  Widget _buildProfileSection() {
    return _settingsCard(
      icon:
          Icons.person_outline,
      title:
          'Profile',
      subtitle:
          'Manage your avatar and personal information.',
      child: Column(
        children: [
          _buildAvatarSelector(),

          const SizedBox(
            height: 28,
          ),

          const Divider(),

          const SizedBox(
            height: 25,
          ),

          _buildTextField(
            controller:
                _fullNameController,
            label:
                'Full Name',
            hint:
                'Enter your full name',
            icon:
                Icons.badge_outlined,
          ),

          const SizedBox(
            height: 18,
          ),

          _buildBirthdayField(),

          const SizedBox(
            height: 18,
          ),

          _buildTextField(
            controller:
                _usernameController,
            label:
                'Username',
            hint:
                'Username',
            icon:
                Icons.alternate_email,
            readOnly:
                true,
            helperText:
                'Username cannot be changed here.',
          ),

          const SizedBox(
            height: 18,
          ),

          _buildTextField(
            controller:
                _emailController,
            label:
                'Email',
            hint:
                'Email',
            icon:
                Icons.email_outlined,
            readOnly:
                true,
            helperText:
                'Email is linked to your Jimmy account.',
          ),

          const SizedBox(
            height: 22,
          ),

          _buildSaveButton(),
        ],
      ),
    );
  }

  // =========================================================
  // AVATAR SELECTOR
  // =========================================================

  Widget _buildAvatarSelector() {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (
            context,
            constraints,
          ) {
            final bool small =
                constraints.maxWidth <
                    550;

            final Widget avatar =
                _buildAvatarCircle(
              avatarId:
                  _selectedAvatarId,
              size: 92,
              showBorder:
                  true,
            );

            final Widget info =
                Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                const Text(
                  'Choose Your Avatar',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight:
                        FontWeight.w700,
                    color:
                        darkColor,
                  ),
                ),

                const SizedBox(
                  height: 5,
                ),

                Text(
                  '${_getAvatarName(_selectedAvatarId)} • ${_getAvatar(_selectedAvatarId).species}',
                  style:
                      const TextStyle(
                    fontSize: 14,
                    fontWeight:
                        FontWeight.w700,
                    color:
                        darkColor,
                  ),
                ),

                const SizedBox(
                  height: 5,
                ),

                const Text(
                  'Pick one of Jimmy\'s 12 animal friends. '
                  'No image upload is required.',
                  style:
                      TextStyle(
                    fontSize: 13,
                    color:
                        greyText,
                    height: 1.5,
                  ),
                ),
              ],
            );

            if (small) {
              return Column(
                children: [
                  avatar,

                  const SizedBox(
                    height: 15,
                  ),

                  Align(
                    alignment:
                        Alignment.centerLeft,
                    child: info,
                  ),
                ],
              );
            }

            return Row(
              children: [
                avatar,

                const SizedBox(
                  width: 22,
                ),

                Expanded(
                  child: info,
                ),
              ],
            );
          },
        ),

        const SizedBox(
          height: 25,
        ),

        LayoutBuilder(
          builder: (
            context,
            constraints,
          ) {
            int columns;

            if (constraints.maxWidth <
                400) {
              columns = 3;
            } else if (constraints
                    .maxWidth <
                650) {
              columns = 4;
            } else {
              // 12 avatars = 2 rows x 6 columns
              columns = 6;
            }

            // Laptop: keep the avatar tiles a friendly size
            // instead of stretching across the whole card.
            return Align(
              alignment: Alignment.centerLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 780,
                ),
                child: GridView.builder(
              shrinkWrap: true,
              physics:
                  const NeverScrollableScrollPhysics(),
              itemCount:
                  avatarOptions.length,
              gridDelegate:
                  SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount:
                    columns,
                crossAxisSpacing:
                    14,
                mainAxisSpacing:
                    16,
                childAspectRatio:
                    0.9,
              ),
              itemBuilder: (
                context,
                index,
              ) {
                return _buildAvatarOption(
                  avatarOptions[index],
                );
              },
            ),
              ),
            );
          },
        ),

        const SizedBox(
          height: 15,
        ),

        const Row(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.info_outline,
              size: 17,
              color:
                  greyText,
            ),

            SizedBox(
              width: 7,
            ),

            Expanded(
              child: Text(
                'The avatar name is only a character name. '
                'Your actual name or username will still be used on your profile and leaderboard.',
                style:
                    TextStyle(
                  color:
                      greyText,
                  fontSize: 11,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // =========================================================
  // INDIVIDUAL AVATAR OPTION
  // =========================================================

  Widget _buildAvatarOption(
    AvatarOption avatar,
  ) {
    final bool selected =
        avatar.id == _selectedAvatarId;

    return Tooltip(
      message: '${avatar.name} • ${avatar.species}',
      child: InkWell(
        onTap: () {
          setState(() {
            _selectedAvatarId =
                avatar.id;
          });
        },
        borderRadius: BorderRadius.circular(
          22,
        ),
        child: AnimatedContainer(
          duration: const Duration(
            milliseconds: 180,
          ),
          padding: const EdgeInsets.all(
            8,
          ),
          decoration: BoxDecoration(
            color: selected
                ? softYellow
                : Colors.white,
            borderRadius: BorderRadius.circular(
              22,
            ),
            border: Border.all(
              color: selected
                  ? darkColor
                  : jimmyCardBorder,
              width: 1.5,
            ),
            // Solid "sticker" shadow; dark when selected.
            boxShadow: [
              BoxShadow(
                color: selected
                    ? darkColor
                    : jimmyCardBorder,
                offset: const Offset(
                  0,
                  4,
                ),
              ),
            ],
          ),
          child: Stack(
            children: [
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedScale(
                      scale: selected
                          ? 1.08
                          : 1,
                      duration: const Duration(
                        milliseconds: 180,
                      ),
                      child: Container(
                        width: 62,
                        height: 62,
                        alignment: Alignment.center,
                        decoration: ShapeDecoration(color: avatar.color, shape: const HexagonBorder(),),
                        child: Text(
                          avatar.emoji,
                          style: const TextStyle(
                            fontSize: 32,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(
                      height: 6,
                    ),

                    Text(
                      avatar.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.fredoka(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: darkColor,
                      ),
                    ),
                  ],
                ),
              ),

              if (selected)
                Positioned(
                  right: 0,
                  top: 0,
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: const ShapeDecoration(color: darkColor, shape: HexagonBorder(),),
                    child: const Icon(
                      Icons.check,
                      size: 15,
                      color: Colors.white,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // =========================================================
  // AVATAR CIRCLE
  // =========================================================

  Widget _buildAvatarCircle({
    required String avatarId,
    required double size,
    bool showBorder = false,
  }) {
    final String emoji =
        _getAvatarEmoji(
      avatarId,
    );

    final Color color =
        _getAvatarColor(
      avatarId,
    );

    return Container(
      width: size,
      height: size,
      alignment:
          Alignment.center,
      decoration:
          ShapeDecoration(color: color, shadows: showBorder
                ? [
                    BoxShadow(
                      color:
                          Colors.black
                              .withValues(
                        alpha: 0.06,
                      ),
                      blurRadius: 10,
                      offset:
                          const Offset(
                        0,
                        3,
                      ),
                    ),
                  ]
                : null, shape: HexagonBorder(side: showBorder
                ? BorderSide(
                    color:
                        yellowColor,
                    width: 4,
                  )
                : BorderSide.none),),
      child: Text(
        emoji,
        style: TextStyle(
          fontSize:
              size * 0.50,
        ),
      ),
    );
  }

  // =========================================================
  // ASSIGNMENT PREFERENCES
  // =========================================================

  Widget _buildAssignmentPreferences() {
    return _settingsCard(
      icon:
          Icons.assignment_outlined,
      title:
          'Assignment Preferences',
      subtitle:
          'Personalise how Jimmy helps you manage assignments.',
      child: Column(
        children: [
          _buildDropdownRow<int>(
            icon:
                Icons.flag_outlined,
            title:
                'Weekly Goal',
            subtitle:
                'Number of assignments you aim to complete each week.',
            value:
                _weeklyGoal,
            items:
                const [
              1,
              2,
              3,
              4,
              5,
              6,
              7,
              8,
              9,
              10,
            ],
            labelBuilder: (
              value,
            ) =>
                '$value assignment${value == 1 ? '' : 's'}',
            onChanged: (
              value,
            ) {
              if (value == null) {
                return;
              }

              setState(() {
                _weeklyGoal =
                    value;
              });
            },
          ),

          const Divider(
            height: 35,
          ),

          _buildDropdownRow<String>(
            icon:
                Icons.view_compact_alt_outlined,
            title:
                'Default Assignment View',
            subtitle:
                'Choose which view opens first in Assignment Management.',
            value:
                _defaultView,
            items:
                const [
              'List',
              'Calendar',
            ],
            labelBuilder: (
              value,
            ) =>
                value,
            onChanged: (
              value,
            ) {
              if (value == null) {
                return;
              }

              setState(() {
                _defaultView =
                    value;
              });
            },
          ),

          const SizedBox(
            height: 22,
          ),

          _buildSaveButton(),
        ],
      ),
    );
  }

  // =========================================================
  // NOTIFICATIONS
  // =========================================================

  Widget _buildNotificationSection() {
    return _settingsCard(
      icon:
          Icons.notifications_none,
      title:
          'Notifications & Reminders',
      subtitle:
          'Set your preferred assignment reminders.',
      child: Column(
        children: [
          _buildSwitchRow(
            icon:
                Icons.event_available_outlined,
            title:
                'Deadline Reminder',
            subtitle:
                'Receive reminders before an assignment deadline.',
            value:
                _deadlineReminder,
            onChanged: (
              value,
            ) {
              setState(() {
                _deadlineReminder =
                    value;
              });
            },
          ),

          if (_deadlineReminder) ...[
            const Divider(
              height: 35,
            ),

            _buildDropdownRow<int>(
              icon:
                  Icons.schedule_outlined,
              title:
                  'Remind Me Before',
              subtitle:
                  'Choose how early Jimmy should remind you.',
              value:
                  _reminderDaysBefore,
              items:
                  const [
                1,
                2,
                3,
                5,
                7,
              ],
              labelBuilder: (
                value,
              ) =>
                  '$value day${value == 1 ? '' : 's'} before',
              onChanged: (
                value,
              ) {
                if (value == null) {
                  return;
                }

                setState(() {
                  _reminderDaysBefore =
                      value;
                });
              },
            ),
          ],

          const Divider(
            height: 35,
          ),

          _buildSwitchRow(
            icon:
                Icons.auto_awesome_outlined,
            title:
                'Daily Motivation',
            subtitle:
                'Allow Jimmy to show motivational reminders.',
            value:
                _dailyMotivation,
            onChanged: (
              value,
            ) {
              setState(() {
                _dailyMotivation =
                    value;
              });
            },
          ),

          const SizedBox(
            height: 14,
          ),

          Container(
            width:
                double.infinity,
            padding:
                const EdgeInsets.all(
              15,
            ),
            decoration:
                BoxDecoration(
              color:
                  lightGrey,
              borderRadius:
                  BorderRadius.circular(
                12,
              ),
            ),
            child:
                const Row(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline,
                  size: 18,
                  color:
                      greyText,
                ),

                SizedBox(
                  width: 10,
                ),

                Expanded(
                  child: Text(
                    'Reminders appear in the notification bell and on your Dashboard. '
                    'Browser push notifications are not available yet.',
                    style:
                        TextStyle(
                      fontSize: 12,
                      color:
                          greyText,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(
            height: 22,
          ),

          _buildSaveButton(),
        ],
      ),
    );
  }

  // =========================================================
  // SAVE BUTTON (same button used in Profile,
  // Assignment Preferences and Notifications)
  // =========================================================
  //
  // All Save buttons call the same _saveSettings(),
  // which saves the whole Settings page at once.
  // =========================================================

  Widget _buildSaveButton() {
    return Align(
      alignment:
          Alignment.centerRight,
      child:
          ElevatedButton.icon(
        onPressed:
            _isSaving
                ? null
                : _saveSettings,
        icon: _isSaving
            ? const SizedBox(
                width: 18,
                height: 18,
                child:
                    CircularProgressIndicator(
                  strokeWidth: 2,
                ),
              )
            : const Icon(
                Icons.save_outlined,
              ),
        label: Text(
          _isSaving
              ? 'Saving...'
              : 'Save Changes',
        ),
        style:
            ElevatedButton.styleFrom(
          backgroundColor:
              yellowColor,
          foregroundColor:
              darkColor,
          elevation: 0,
          padding:
              const EdgeInsets.symmetric(
            horizontal: 22,
            vertical: 16,
          ),
              textStyle: const TextStyle(fontWeight: FontWeight.w800),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: darkColor, width: 1.5),
              ),
        ),
      ),
    );
  }

  // =========================================================
  // ACCOUNT
  // =========================================================

  Widget _buildAccountSection() {
    return _settingsCard(
      icon:
          Icons.lock_outline,
      title:
          'Account',
      subtitle:
          'Manage your password and login session.',
      child: Column(
        children: [
          _accountAction(
            icon:
                Icons.password_outlined,
            title:
                'Reset Password',
            subtitle:
                'Send a password reset link to your registered email.',
            buttonText:
                'Reset Password',
            onPressed:
                _resetPassword,
          ),

          const Divider(
            height: 35,
          ),

          _accountAction(
            icon:
                Icons.logout,
            title:
                'Log Out',
            subtitle:
                'Sign out from your Jimmy account on this device.',
            buttonText:
                'Log Out',
            danger:
                true,
            onPressed:
                _logout,
          ),
        ],
      ),
    );
  }

  // =========================================================
  // ABOUT
  // =========================================================

  Widget _buildAboutSection() {
    return _settingsCard(
      icon:
          Icons.info_outline,
      title:
          'About Jimmy',
      subtitle:
          'About this application.',
      child: Container(
        width:
            double.infinity,
        padding:
            const EdgeInsets.all(
          22,
        ),
        decoration:
            BoxDecoration(
          color:
              softYellow,
          borderRadius:
              BorderRadius.circular(
            16,
          ),
        ),
        child: Row(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            Container(
              width: 65,
              height: 65,
              padding:
                  const EdgeInsets.all(
                10,
              ),
              decoration:
                  const ShapeDecoration(color:
                    Colors.white, shape: HexagonBorder(),),
              child: Image.asset(
                'assets/images/bee.png',
                fit:
                    BoxFit.contain,
              ),
            ),

            const SizedBox(
              width: 18,
            ),

            const Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Text(
                    'Jimmy',
                    style:
                        TextStyle(
                      fontSize: 21,
                      fontWeight:
                          FontWeight.w800,
                      color:
                          darkColor,
                    ),
                  ),

                  SizedBox(
                    height: 4,
                  ),

                  Text(
                    'Version 1.0.0',
                    style:
                        TextStyle(
                      fontSize: 12,
                      color:
                          greyText,
                    ),
                  ),

                  SizedBox(
                    height: 12,
                  ),

                  Text(
                    'A gamified assignment management system designed '
                    'to improve university students\' motivation and '
                    'timely assignment completion.',
                    style:
                        TextStyle(
                      color:
                          greyText,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // SETTINGS CARD
  // =========================================================

  Widget _settingsCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    return Container(
      width:
          double.infinity,
      padding:
          const EdgeInsets.all(
        28,
      ),
      decoration:
          jimmyCardDecoration(),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration:
                    BoxDecoration(
                  color:
                      softYellow,
                  borderRadius:
                      BorderRadius.circular(
                    14,
                  ),
                ),
                child: Icon(
                  icon,
                  color:
                      darkColor,
                ),
              ),

              const SizedBox(
                width: 15,
              ),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.fredoka(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: darkColor,
                      ),
                    ),

                    const SizedBox(
                      height: 4,
                    ),

                    Text(
                      subtitle,
                      style:
                          const TextStyle(
                        color:
                            greyText,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(
            height: 25,
          ),

          child,
        ],
      ),
    );
  }

  // =========================================================
  // BIRTHDAY (optional, for the "Birthday Buzz" badge)
  // =========================================================

  static const List<String> _monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  /// "03-12" -> "12 March"
  String _birthdayText() {
    if (_birthday.length != 5) {
      return 'Not set';
    }

    final int? month =
        int.tryParse(
      _birthday.substring(0, 2),
    );

    final int? day =
        int.tryParse(
      _birthday.substring(3),
    );

    if (month == null ||
        day == null ||
        month < 1 ||
        month > 12) {
      return 'Not set';
    }

    return '$day ${_monthNames[month - 1]}';
  }

  Future<void> _pickBirthday() async {
    final DateTime now =
        DateTime.now();

    DateTime initial =
        DateTime(
      now.year - 20,
      1,
      1,
    );

    if (_birthday.length == 5) {
      final int? month =
          int.tryParse(
        _birthday.substring(0, 2),
      );

      final int? day =
          int.tryParse(
        _birthday.substring(3),
      );

      if (month != null &&
          day != null) {
        initial = DateTime(
          2004,
          month,
          day,
        );
      }
    }

    final DateTime? picked =
        await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(
        1950,
      ),
      lastDate: now,
      helpText: 'Your birthday',
    );

    if (picked == null) {
      return;
    }

    setState(() {
      // Only month and day are saved.
      _birthday =
          '${picked.month.toString().padLeft(2, '0')}-'
          '${picked.day.toString().padLeft(2, '0')}';
    });
  }

  Widget _buildBirthdayField() {
    final bool isSet =
        _birthday.length == 5;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Birthday (optional)',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: darkColor,
          ),
        ),

        const SizedBox(
          height: 8,
        ),

        Material(
          color: const Color(
            0xFFFFFBEC,
          ),
          borderRadius: BorderRadius.circular(
            14,
          ),
          child: InkWell(
            onTap: _pickBirthday,
            borderRadius: BorderRadius.circular(
              14,
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 13,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(
                  14,
                ),
                border: Border.all(
                  color: jimmyCardBorder,
                  width: 1.5,
                ),
              ),
              child: Row(
                children: [
                  const Text(
                    '🎂',
                    style: TextStyle(
                      fontSize: 18,
                    ),
                  ),

                  const SizedBox(
                    width: 10,
                  ),

                  Expanded(
                    child: Text(
                      _birthdayText(),
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: isSet
                            ? darkColor
                            : greyText,
                      ),
                    ),
                  ),

                  if (isSet)
                    IconButton(
                      tooltip: 'Remove birthday',
                      visualDensity: VisualDensity.compact,
                      onPressed: () {
                        setState(() {
                          _birthday = '';
                        });
                      },
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: greyText,
                      ),
                    )
                  else
                    const Icon(
                      Icons.edit_calendar_outlined,
                      size: 18,
                      color: greyText,
                    ),
                ],
              ),
            ),
          ),
        ),

        const SizedBox(
          height: 6,
        ),

        const Text(
          'Only the day and month are saved, and never shown to others. '
          'Do your Daily check-in on your birthday to unlock a secret badge 🎉',
          style: TextStyle(
            fontSize: 12,
            color: greyText,
            height: 1.4,
          ),
        ),
      ],
    );
  }

  // =========================================================
  // TEXT FIELD
  // =========================================================

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    bool readOnly = false,
    String? helperText,
  }) {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style:
              const TextStyle(
            fontSize: 14,
            fontWeight:
                FontWeight.w700,
            color:
                darkColor,
          ),
        ),

        const SizedBox(
          height: 8,
        ),

        TextField(
          controller:
              controller,
          readOnly:
              readOnly,
          decoration:
              InputDecoration(
            hintText:
                hint,
            prefixIcon:
                Icon(
              icon,
            ),
            helperText:
                helperText,
            filled:
                true,
            fillColor:
                readOnly
                    ? const Color(
                        0xFFF2F2F2,
                      )
                    : lightGrey,
            border:
                OutlineInputBorder(
              borderRadius:
                  BorderRadius.circular(
                14,
              ),
              borderSide:
                  BorderSide.none,
            ),
            enabledBorder:
                OutlineInputBorder(
              borderRadius:
                  BorderRadius.circular(
                14,
              ),
              borderSide:
                  BorderSide.none,
            ),
            focusedBorder:
                OutlineInputBorder(
              borderRadius:
                  BorderRadius.circular(
                14,
              ),
              borderSide:
                  const BorderSide(
                color:
                    yellowColor,
                width: 2,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // =========================================================
  // DROPDOWN
  // =========================================================

  Widget _buildDropdownRow<T>({
    required IconData icon,
    required String title,
    required String subtitle,
    required T value,
    required List<T> items,
    required String Function(T value)
        labelBuilder,
    required ValueChanged<T?> onChanged,
  }) {
    return LayoutBuilder(
      builder: (
        context,
        constraints,
      ) {
        final bool small =
            constraints.maxWidth <
                650;

        final Widget information =
            Row(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration:
                  BoxDecoration(
                color:
                    softYellow,
                borderRadius:
                    BorderRadius.circular(
                  12,
                ),
              ),
              child: Icon(
                icon,
                size: 21,
                color:
                    darkColor,
              ),
            ),

            const SizedBox(
              width: 13,
            ),

            Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style:
                        const TextStyle(
                      fontWeight:
                          FontWeight.w700,
                      color:
                          darkColor,
                    ),
                  ),

                  const SizedBox(
                    height: 4,
                  ),

                  Text(
                    subtitle,
                    style:
                        const TextStyle(
                      color:
                          greyText,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );

        final Widget dropdown =
            Container(
          padding:
              const EdgeInsets.symmetric(
            horizontal: 14,
          ),
          decoration:
              BoxDecoration(
            color:
                lightGrey,
            borderRadius:
                BorderRadius.circular(
              12,
            ),
          ),
          child:
              DropdownButtonHideUnderline(
            child:
                DropdownButton<T>(
              value:
                  value,
              isExpanded:
                  true,
              items:
                  items.map(
                (item) {
                  return DropdownMenuItem<T>(
                    value:
                        item,
                    child: Text(
                      labelBuilder(
                        item,
                      ),
                    ),
                  );
                },
              ).toList(),
              onChanged:
                  onChanged,
            ),
          ),
        );

        if (small) {
          return Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              information,

              const SizedBox(
                height: 14,
              ),

              SizedBox(
                width:
                    double.infinity,
                child:
                    dropdown,
              ),
            ],
          );
        }

        return Row(
          children: [
            Expanded(
              child:
                  information,
            ),

            const SizedBox(
              width: 25,
            ),

            SizedBox(
              width: 220,
              child:
                  dropdown,
            ),
          ],
        );
      },
    );
  }

  // =========================================================
  // SWITCH
  // =========================================================

  Widget _buildSwitchRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Row(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        Container(
          width: 42,
          height: 42,
          decoration:
              BoxDecoration(
            color:
                softYellow,
            borderRadius:
                BorderRadius.circular(
              12,
            ),
          ),
          child: Icon(
            icon,
            size: 21,
            color:
                darkColor,
          ),
        ),

        const SizedBox(
          width: 13,
        ),

        Expanded(
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style:
                    const TextStyle(
                  fontWeight:
                      FontWeight.w700,
                  color:
                      darkColor,
                ),
              ),

              const SizedBox(
                height: 4,
              ),

              Text(
                subtitle,
                style:
                    const TextStyle(
                  color:
                      greyText,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(
          width: 12,
        ),

        Switch(
          value:
              value,
          onChanged:
              onChanged,
          activeThumbColor:
              darkColor,
          activeTrackColor:
              yellowColor,
        ),
      ],
    );
  }

  // =========================================================
  // ACCOUNT ACTION
  // =========================================================

  Widget _accountAction({
    required IconData icon,
    required String title,
    required String subtitle,
    required String buttonText,
    required VoidCallback onPressed,
    bool danger = false,
  }) {
    return LayoutBuilder(
      builder: (
        context,
        constraints,
      ) {
        final bool small =
            constraints.maxWidth <
                650;

        final Widget information =
            Row(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration:
                  BoxDecoration(
                color:
                    danger
                        ? const Color(
                            0xFFFFE2E2,
                          )
                        : softYellow,
                borderRadius:
                    BorderRadius.circular(
                  12,
                ),
              ),
              child: Icon(
                icon,
                size: 21,
                color:
                    danger
                        ? Colors.red
                        : darkColor,
              ),
            ),

            const SizedBox(
              width: 13,
            ),

            Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style:
                        TextStyle(
                      fontWeight:
                          FontWeight.w700,
                      color:
                          danger
                              ? Colors.red
                              : darkColor,
                    ),
                  ),

                  const SizedBox(
                    height: 4,
                  ),

                  Text(
                    subtitle,
                    style:
                        const TextStyle(
                      color:
                          greyText,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );

        final Widget button =
            OutlinedButton.icon(
          onPressed:
              onPressed,
          icon:
              Icon(
            icon,
            size: 18,
          ),
          label:
              Text(
            buttonText,
          ),
          style:
              OutlinedButton.styleFrom(
            foregroundColor:
                danger
                    ? Colors.red
                    : darkColor,
            side:
                BorderSide(
              color:
                  danger
                      ? Colors.red
                      : yellowColor,
            ),
            padding:
                const EdgeInsets.symmetric(
              horizontal: 18,
              vertical: 14,
            ),
          ),
        );

        if (small) {
          return Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              information,

              const SizedBox(
                height: 15,
              ),

              SizedBox(
                width:
                    double.infinity,
                child:
                    button,
              ),
            ],
          );
        }

        return Row(
          children: [
            Expanded(
              child:
                  information,
            ),

            const SizedBox(
              width: 20,
            ),

            button,
          ],
        );
      },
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

    super.dispose();
  }
}