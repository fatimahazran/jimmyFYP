import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../data/achievements.dart';
import '../data/avatar_options.dart';
import '../data/level_rules.dart';
import '../pages/settings_page.dart';
import 'jimmy_notifications.dart';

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

class JimmyTopBar extends StatefulWidget {
  final bool showBackButton;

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
  // COLORS
  // =========================================================

  static const Color darkColor =
      Color(0xFF161925);

  static const Color greyText =
      Color(0xFF667085);

  static const Color yellowColor =
      Color.fromARGB(255, 255, 219, 56);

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
                        Container(
                          width: 44,
                          height: 44,
                          padding:
                              const EdgeInsets.all(
                            4,
                          ),
                          decoration:
                              const BoxDecoration(
                            color: softYellow,
                            shape:
                                BoxShape.circle,
                          ),
                          child: Image.asset(
                            'assets/images/bee.png',
                            fit: BoxFit.contain,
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

              const Spacer(),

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
  // BACK BUTTON (no box, soft circle on hover)
  // =========================================================

  Widget _buildBackButton() {
    return Tooltip(
      message: 'Back',
      child: Material(
        color: Colors.transparent,

        shape: const CircleBorder(),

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
              const CircleBorder(),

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
    // Same default as Settings (avatar_01) if not chosen yet.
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
          BoxDecoration(
        color: avatar.color,

        shape: BoxShape.circle,

        border: Border.all(
          color: Colors.white,
          width: 2,
        ),

        boxShadow: [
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
        ],
      ),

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