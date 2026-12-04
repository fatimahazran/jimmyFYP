import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../data/achievements.dart';
import '../data/avatar_options.dart';
import '../data/level_rules.dart';
import '../data/user_stats.dart';
import '../pages/achievement_library_page.dart';
import '../pages/assignment_management_page.dart';
import '../pages/journal_page.dart';
import '../pages/leaderboard_page.dart';
import '../pages/settings_page.dart';
import 'jimmy_notifications.dart';
import 'hex_widgets.dart';

// =========================================================
// JIMMY TOP BAR (shared by Dashboard, Assignment Management,
// Settings and future pages)
// =========================================================
//
// Shows:
//   [Back]  (bee) Jimmy        [Bell + badge]  (avatar  Full Name
//                                                       @username)
//
// Reads users/{uid} in realtime, so avatar and name update
// immediately after the user saves Settings.
//
// Usage:
//   const JimmyTopBar()                          -> with back button
//   JimmyTopBar(showBackButton: false, ...)      -> Dashboard
//   JimmyTopBar(backEnabled: !_isSaving)         -> block back while saving
// =========================================================

/// The main pages in the top bar menu.
enum JimmyNavPage {
  dashboard,
  assignments,
  leaderboard,
  achievements,
  journal,

  /// A page that is not in the menu (e.g. Settings).
  none,
}

class _NavItem {
  final JimmyNavPage page;
  final String label;
  final String description;
  final IconData icon;

  const _NavItem({
    required this.page,
    required this.label,
    required this.description,
    required this.icon,
  });
}

const List<_NavItem> _navItems = [
  _NavItem(
    page: JimmyNavPage.dashboard,
    label: 'Dashboard',
    description: 'Your overview, points and check-in',
    icon: Icons.space_dashboard_rounded,
  ),
  _NavItem(
    page: JimmyNavPage.assignments,
    label: 'Assignments',
    description: 'All your assignments and calendar',
    icon: Icons.assignment_rounded,
  ),
  _NavItem(
    page: JimmyNavPage.leaderboard,
    label: 'Leaderboard',
    description: 'Top students this semester',
    icon: Icons.leaderboard_rounded,
  ),
  _NavItem(
    page: JimmyNavPage.achievements,
    label: 'Achievements',
    description: 'Badges, titles and your showcase',
    icon: Icons.emoji_events_rounded,
  ),
  _NavItem(
    page: JimmyNavPage.journal,
    label: 'Journal',
    description: 'Your daily check-ins and diary',
    icon: Icons.menu_book_rounded,
  ),
];

class JimmyTopBar extends StatefulWidget {
  final bool showBackButton;

  /// Which menu item is highlighted.
  final JimmyNavPage current;

  /// True on pages inside a section (e.g. Add Assignment,
  /// Assignment Detail): the item is highlighted, and
  /// tapping it still goes to the section's main page.
  final bool onSubPage;

  /// Set to false to temporarily block the back button
  /// (e.g. while an assignment is being saved).
  final bool backEnabled;

  /// Optional. Custom action when the profile chip is tapped.
  /// If null, the chip opens Settings (see below).
  final VoidCallback? onProfileTap;

  /// Tapping the avatar / name opens Settings.
  /// Set to false on the Settings page itself.
  final bool openSettingsOnProfileTap;

  const JimmyTopBar({
    super.key,
    this.showBackButton = true,
    this.current = JimmyNavPage.none,
    this.onSubPage = false,
    this.backEnabled = true,
    this.onProfileTap,
    this.openSettingsOnProfileTap = true,
  });

  @override
  State<JimmyTopBar> createState() =>
      _JimmyTopBarState();
}

class _JimmyTopBarState
    extends State<JimmyTopBar> {
  // =========================================================
  // TICKLE JIMMY (hidden "Tickle Jimmy" achievement)
  // =========================================================
  //
  // Tap the bee logo 10 times quickly (each tap within
  // 2 seconds of the last one).
  // =========================================================

  int _tickles = 0;

  DateTime? _lastTickle;

  Future<void> _tickleJimmy() async {
    final DateTime now =
        DateTime.now();

    if (_lastTickle == null ||
        now.difference(_lastTickle!) >
            const Duration(
              seconds: 2,
            )) {
      _tickles = 0;
    }

    _lastTickle = now;
    _tickles++;

    if (_tickles < 10) {
      return;
    }

    _tickles = 0;

    final User? user =
        FirebaseAuth.instance.currentUser;

    if (user == null) {
      return;
    }

    ScaffoldMessenger.of(context)
        .showSnackBar(
      const SnackBar(
        content: Text(
          'Hehe! That tickles! 🐝',
        ),
      ),
    );

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .set(
        {
          'tickledJimmy': true,
        },
        SetOptions(
          merge: true,
        ),
      );

      await refreshUserStats();
    } catch (error) {
      debugPrint(
        'Unable to save tickle: $error',
      );
    }
  }

  // =========================================================
  // COLORS
  // =========================================================

  static const Color darkColor =
      Color(0xFF161925);

  static const Color greyText =
      Color(0xFF667085);

  static const Color softYellow =
      Color.fromARGB(255, 255, 244, 197);

  static const Color lightGrey =
      Color(0xFFF8F6EE);

  static const Color borderColor =
      Color(0xFFEFE8D2);

  // =========================================================
  // USER STREAM (created once)
  // =========================================================

  Stream<DocumentSnapshot<Map<String, dynamic>>>?
      _userStream;

  @override
  void initState() {
    super.initState();

    final User? currentUser =
        FirebaseAuth.instance.currentUser;

    if (currentUser != null) {
      _userStream =
          FirebaseFirestore.instance
              .collection(
                'users',
              )
              .doc(
                currentUser.uid,
              )
              .snapshots();
    }
  }

  // =========================================================
  // BUILD
  // =========================================================

  @override
  Widget build(
    BuildContext context,
  ) {
    return LayoutBuilder(
      builder: (
        context,
        constraints,
      ) {
        final bool small =
            constraints.maxWidth <
                600;

        // Menu style by width:
        //   >= 1250  icons + labels in the bar
        //   >= 900   icons only (with tooltips)
        //   < 900    "Menu" button -> bottom sheet
        final bool navLabels =
            constraints.maxWidth >= 1250;

        final bool navInBar =
            constraints.maxWidth >= 900;

        return Container(
          height: 78,

          padding:
              EdgeInsets.symmetric(
            horizontal:
                small ? 14 : 40,
          ),

          decoration:
              BoxDecoration(
            color: Colors.white,

            border: const Border(
              bottom: BorderSide(
                color:
                    Color(
                  0xFFF0E6C8,
                ),
              ),
            ),

            boxShadow: [
              BoxShadow(
                color:
                    Colors.black
                        .withValues(
                  alpha: 0.03,
                ),
                blurRadius: 12,
                offset:
                    const Offset(
                  0,
                  4,
                ),
              ),
            ],
          ),

          child: Row(
            children: [
              // Back button (light chevron + divider)
              if (widget
                  .showBackButton) ...[
                _buildBackButton(),

                SizedBox(
                  width:
                      small ? 8 : 12,
                ),

                // Thin vertical divider
                Container(
                  width: 1,
                  height: 28,
                  color: borderColor,
                ),

                SizedBox(
                  width:
                      small ? 10 : 16,
                ),
              ],

              // Jimmy logo -> tap to go to Dashboard
              Tooltip(
                message:
                    'Go to Dashboard',
                child: InkWell(
                  // Blocked while saving (same as Back).
                  onTap: widget.backEnabled
                      ? () {
                          // Dashboard is the first page after
                          // login, so close every page above it.
                          Navigator.of(
                            context,
                          ).popUntil(
                            (route) =>
                                route.isFirst,
                          );
                        }
                      : null,
                  borderRadius:
                      BorderRadius.circular(
                    30,
                  ),
                  hoverColor:
                      softYellow.withValues(
                    alpha: 0.6,
                  ),
                  child: Padding(
                    padding:
                        const EdgeInsets.fromLTRB(
                      2,
                      2,
                      12,
                      2,
                    ),
                    child: Row(
                      mainAxisSize:
                          MainAxisSize.min,
                      children: [
                        // Tap 10 times quickly for a secret badge.
                        Listener(
                          onPointerDown: (_) {
                            _tickleJimmy();
                          },
                          child: Container(
                          width: 44,
                          height: 44,
                          padding:
                              const EdgeInsets.all(
                            4,
                          ),
                          decoration:
                              const ShapeDecoration(color: softYellow, shape: HexagonBorder(),),
                          child: Image.asset(
                            'assets/images/bee.png',
                            fit: BoxFit.contain,
                          ),
                        ),
                        ),

                        const SizedBox(
                          width: 10,
                        ),

                        Text(
                          'Jimmy',
                          style:
                              GoogleFonts.pacifico(
                            fontSize: 22,
                            color: darkColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Main menu (wide screens)
              Expanded(
                child: navInBar
                    ? Center(
                        child: _buildNavLinks(
                          showLabels: navLabels,
                        ),
                      )
                    : const SizedBox(),
              ),

              // Menu button (narrow screens)
              if (!navInBar) ...[
                _iconButton(
                  icon: Icons.menu_rounded,
                  tooltip: 'Menu',
                  onTap: _openNavSheet,
                ),

                SizedBox(
                  width:
                      small ? 8 : 14,
                ),
              ],

              // Notifications bell + red badge
              // (lib/widgets/jimmy_notifications.dart)
              JimmyNotificationsBuilder(
                builder: (
                  context,
                  data,
                ) {
                  final int unread =
                      data.unreadCount;

                  return Stack(
                    clipBehavior:
                        Clip.none,
                    children: [
                      _iconButton(
                        icon: unread > 0
                            ? Icons
                                .notifications_active_outlined
                            : Icons
                                .notifications_none_rounded,
                        tooltip:
                            'Notifications',
                        onTap: () {
                          showNotificationsPanel(
                            context,
                            previousLastSeen:
                                data.lastSeen,
                          );
                        },
                      ),

                      if (unread > 0)
                        Positioned(
                          top: -5,
                          right: -5,
                          child: IgnorePointer(
                            child: Container(
                              constraints:
                                  const BoxConstraints(
                                minWidth: 20,
                              ),
                              height: 20,
                              padding:
                                  const EdgeInsets
                                      .symmetric(
                                horizontal: 5,
                              ),
                              alignment:
                                  Alignment.center,
                              decoration:
                                  BoxDecoration(
                                color:
                                    const Color(
                                  0xFFE5484D,
                                ),
                                borderRadius:
                                    BorderRadius
                                        .circular(
                                  10,
                                ),
                                border:
                                    Border.all(
                                  color: Colors
                                      .white,
                                  width: 2,
                                ),
                              ),
                              child: Text(
                                unread > 9
                                    ? '9+'
                                    : '$unread',
                                style:
                                    const TextStyle(
                                  color: Colors
                                      .white,
                                  fontSize: 10,
                                  fontWeight:
                                      FontWeight
                                          .w800,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),

              SizedBox(
                width:
                    small ? 8 : 14,
              ),

              // Profile avatar + name
              StreamBuilder<
                  DocumentSnapshot<
                      Map<String,
                          dynamic>>>(
                stream:
                    _userStream,
                builder: (
                  context,
                  snapshot,
                ) {
                  final Map<String,
                          dynamic>?
                      data =
                      snapshot.data
                          ?.data();

                  final int points =
                      data?['points'] is num
                          ? (data!['points'] as num)
                              .toInt()
                          : 0;

                  // Title from the Achievement Library.
                  final String title =
                      data == null
                          ? ''
                          : equippedTitleText(
                              data,
                              achievementProgressForUser(
                                data,
                              ),
                            );

                  return _buildProfileChip(
                    small: small,
                    title: title,
                    level:
                        levelForPoints(
                      points,
                    ).current.level,
                    avatarId:
                        data?['avatarId']
                            ?.toString(),
                    fullName:
                        (data?['fullName'] ??
                                '')
                            .toString()
                            .trim(),
                    username:
                        (data?['username'] ??
                                '')
                            .toString()
                            .trim(),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  // =========================================================
  // NAVIGATION
  // =========================================================
  //
  // The Dashboard is always the first page after login.
  // Every other menu page opens ON TOP of the Dashboard
  // (pages in between are closed), so Back always returns
  // to the Dashboard and pages never pile up.
  // =========================================================

  void _goTo(
    JimmyNavPage page,
  ) {
    // Already on this main page: nothing to do.
    if (!widget.backEnabled ||
        (page == widget.current &&
            !widget.onSubPage)) {
      return;
    }

    final NavigatorState navigator =
        Navigator.of(
      context,
    );

    if (page == JimmyNavPage.dashboard) {
      navigator.popUntil(
        (route) => route.isFirst,
      );
      return;
    }

    final Widget target;

    switch (page) {
      case JimmyNavPage.assignments:
        target = const AssignmentManagementPage();
      case JimmyNavPage.leaderboard:
        target = const LeaderboardPage();
      case JimmyNavPage.achievements:
        target = const AchievementLibraryPage();
      case JimmyNavPage.journal:
        target = const JournalPage();
      case JimmyNavPage.dashboard:
      case JimmyNavPage.none:
        return;
    }

    navigator.pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (context) => target,
      ),
      (route) => route.isFirst,
    );
  }

  /// Menu in the bar: a soft pill holding all main pages.
  Widget _buildNavLinks({
    required bool showLabels,
  }) {
    return Container(
      padding: const EdgeInsets.all(
        4,
      ),
      decoration: BoxDecoration(
        color: lightGrey,
        borderRadius: BorderRadius.circular(
          30,
        ),
        border: Border.all(
          color: borderColor,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final _NavItem item in _navItems)
            _navButton(
              item,
              showLabel: showLabels,
            ),
        ],
      ),
    );
  }

  Widget _navButton(
    _NavItem item, {
    required bool showLabel,
  }) {
    final bool active =
        item.page == widget.current;

    final Color foreground =
        active
            ? const Color.fromARGB(255, 255, 219, 56)
            : greyText;

    final Widget content = AnimatedContainer(
      duration: const Duration(
        milliseconds: 200,
      ),
      padding: EdgeInsets.symmetric(
        horizontal: showLabel ? 14 : 11,
        vertical: 9,
      ),
      decoration: BoxDecoration(
        color: active
            ? darkColor
            : Colors.transparent,
        borderRadius: BorderRadius.circular(
          24,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            item.icon,
            size: 19,
            color: foreground,
          ),

          if (showLabel) ...[
            const SizedBox(
              width: 7,
            ),

            Text(
              item.label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: active
                    ? FontWeight.w800
                    : FontWeight.w600,
                color: active
                    ? Colors.white
                    : darkColor,
              ),
            ),
          ],
        ],
      ),
    );

    return Tooltip(
      message: showLabel
          ? item.description
          : item.label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.backEnabled
              ? () => _goTo(
                    item.page,
                  )
              : null,
          borderRadius: BorderRadius.circular(
            24,
          ),
          hoverColor: softYellow,
          child: content,
        ),
      ),
    );
  }

  /// Menu on small screens: a bottom sheet with big rows.
  void _openNavSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFFFFF9EC),
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(
            26,
          ),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              16,
              0,
              16,
              16,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(
                    left: 6,
                    bottom: 10,
                  ),
                  child: Text(
                    'Go to',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                      color: greyText,
                    ),
                  ),
                ),

                for (final _NavItem item in _navItems)
                  _sheetRow(
                    item,
                    onTap: () {
                      Navigator.pop(
                        sheetContext,
                      );
                      _goTo(
                        item.page,
                      );
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _sheetRow(
    _NavItem item, {
    required VoidCallback onTap,
  }) {
    final bool active =
        item.page == widget.current;

    return Padding(
      padding: const EdgeInsets.only(
        bottom: 6,
      ),
      child: Material(
        color: active
            ? softYellow
            : Colors.transparent,
        borderRadius: BorderRadius.circular(
          16,
        ),
        child: InkWell(
          onTap: widget.backEnabled
              ? onTap
              : null,
          borderRadius: BorderRadius.circular(
            16,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: active
                        ? darkColor
                        : lightGrey,
                    borderRadius: BorderRadius.circular(
                      12,
                    ),
                  ),
                  child: Icon(
                    item.icon,
                    size: 21,
                    color: active
                        ? const Color.fromARGB(255, 255, 219, 56)
                        : darkColor,
                  ),
                ),

                const SizedBox(
                  width: 14,
                ),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.label,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: darkColor,
                        ),
                      ),

                      const SizedBox(
                        height: 2,
                      ),

                      Text(
                        item.description,
                        style: const TextStyle(
                          fontSize: 12,
                          color: greyText,
                        ),
                      ),
                    ],
                  ),
                ),

                if (active &&
                    !widget.onSubPage)
                  const Text(
                    'You are here',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: greyText,
                    ),
                  )
                else
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: greyText,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // =========================================================
  // BACK BUTTON (no box, soft circle on hover)
  // =========================================================

  Widget _buildBackButton() {
    return Tooltip(
      message: 'Back',
      child: Material(
        color: Colors.transparent,

        shape: const HexagonBorder(),

        clipBehavior: Clip.antiAlias,

        child: InkWell(
          // null = disabled (e.g. while saving)
          onTap: widget.backEnabled
              ? () {
                  Navigator.pop(
                    context,
                  );
                }
              : null,

          customBorder:
              const HexagonBorder(),

          hoverColor: softYellow,

          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(
              Icons.chevron_left_rounded,
              color: widget.backEnabled
                  ? darkColor
                  : greyText.withValues(
                      alpha: 0.4,
                    ),
              size: 30,
            ),
          ),
        ),
      ),
    );
  }

  // =========================================================
  // ICON BUTTON
  // =========================================================

  Widget _iconButton({
    required IconData icon,
    required String tooltip,
    VoidCallback? onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: lightGrey,

        borderRadius:
            BorderRadius.circular(
          14,
        ),

        child: InkWell(
          onTap: onTap ?? () {},

          borderRadius:
              BorderRadius.circular(
            14,
          ),

          hoverColor: softYellow,

          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(
              icon,
              color: darkColor,
              size: 22,
            ),
          ),
        ),
      ),
    );
  }

  // =========================================================
  // PROFILE CHIP
  // =========================================================

  Widget _buildProfileChip({
    required bool small,
    required String title,
    required int level,
    required String? avatarId,
    required String fullName,
    required String username,
  }) {
    // Same default as Settings (defaultAvatarId) if not chosen yet.
    final AvatarOption avatar =
        getAvatarById(
      avatarId,
    );

    final String displayName =
        fullName.isNotEmpty
            ? fullName
            : username;

    final Widget avatarCircle =
        Container(
      width: 40,
      height: 40,

      alignment:
          Alignment.center,

      decoration:
          ShapeDecoration(color: avatar.color, shadows: [
          BoxShadow(
            color:
                Colors.black
                    .withValues(
              alpha: 0.08,
            ),
            blurRadius: 6,
            offset:
                const Offset(
              0,
              2,
            ),
          ),
        ], shape: HexagonBorder(side: BorderSide(
          color: Colors.white,
          width: 2,
        )),),

      child: Text(
        avatar.emoji,
        style:
            const TextStyle(
          fontSize: 20,
        ),
      ),
    );

    Widget chip;

    // Small screen: avatar only.
    if (small ||
        displayName.isEmpty) {
      chip = avatarCircle;
    } else {
      // Wide screen: avatar + real name + username.
      chip = Container(
        padding:
            const EdgeInsets.fromLTRB(
          5,
          5,
          18,
          5,
        ),

        decoration:
            BoxDecoration(
          color: lightGrey,

          borderRadius:
              BorderRadius.circular(
            30,
          ),

          border: Border.all(
            color: borderColor,
          ),
        ),

        child: Row(
          mainAxisSize:
              MainAxisSize.min,
          children: [
            avatarCircle,

            const SizedBox(
              width: 10,
            ),

            ConstrainedBox(
              constraints:
                  const BoxConstraints(
                maxWidth: 170,
              ),

              child: Column(
                mainAxisSize:
                    MainAxisSize.min,
                crossAxisAlignment:
                    CrossAxisAlignment
                        .start,
                children: [
                  Text(
                    displayName,
                    maxLines: 1,
                    overflow:
                        TextOverflow
                            .ellipsis,
                    style:
                        const TextStyle(
                      fontSize: 14,
                      fontWeight:
                          FontWeight.w700,
                      color: darkColor,
                    ),
                  ),

                  // "@siti · Lv 3"
                  if (username
                      .isNotEmpty)
                    Text(
                      '@$username · Lv $level',
                      maxLines: 1,
                      overflow:
                          TextOverflow
                              .ellipsis,
                      style:
                          const TextStyle(
                        fontSize: 12,
                        color: greyText,
                      ),
                    ),

                  // "🎖️ Early Bird" (Achievement Library)
                  if (title.isNotEmpty)
                    Text(
                      '🎖️ $title',
                      maxLines: 1,
                      overflow:
                          TextOverflow
                              .ellipsis,
                      style:
                          const TextStyle(
                        fontSize: 11,
                        fontWeight:
                            FontWeight.w800,
                        color: Color(
                          0xFFB07A00,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    // Tap avatar / name -> Settings
    // (no animal name tooltip).
    VoidCallback? onTap =
        widget.onProfileTap;

    if (onTap == null &&
        widget.openSettingsOnProfileTap) {
      onTap = () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) =>
                const SettingsPage(),
          ),
        );
      };
    }

    if (onTap == null) {
      return chip;
    }

    return Tooltip(
      message: 'Open Settings',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius:
              BorderRadius.circular(
            30,
          ),
          child: chip,
        ),
      ),
    );
  }
}