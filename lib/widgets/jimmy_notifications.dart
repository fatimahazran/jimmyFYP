import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../data/achievements.dart';
import '../data/motivation.dart';
import '../pages/assignment_detail_page.dart';
import 'auth_widgets.dart';
import 'jimmy_card.dart';

// =========================================================
// JIMMY IN-APP NOTIFICATIONS
// =========================================================
//
// No push / browser notifications (not needed for the FYP
// prototype). Notifications are built live from Firestore:
//
//   1. Overdue assignments            (always shown)
//   2. Deadlines coming soon          (Settings: Deadline Reminder
//                                      + Remind Me Before)
//   3. Daily motivation message       (Settings: Daily Motivation)
//   4. Recent points (+ / -)          (users/{uid}/pointHistory)
//
// Unread count:
//   users/{uid}.notificationsLastSeen is saved when the
//   notification panel is opened. A notification is "new"
//   if its time is after that moment. Deadline and motivation
//   notifications use the start of TODAY as their time, so
//   they become "new" again each day until solved.
//
// Used by:
//   - JimmyTopBar bell (badge + panel)
//   - Dashboard "Notifications" box (dashboard_page.dart)
// =========================================================

const Color _darkColor =
    Color(0xFF161925);

const Color _greyText =
    Color(0xFF667085);

const Color _yellowColor =
    Color.fromARGB(255, 255, 219, 56);

const Color _softYellow =
    Color.fromARGB(255, 255, 244, 197);

const Color _lightGrey =
    Color(0xFFF8F6EE);

const Color _cream =
    Color(0xFFFFF9EC);

// =========================================================
// MODEL
// =========================================================

class JimmyNotification {
  /// overdue, due_soon, motivation, milestone,
  /// points_plus, points_minus
  final String type;

  final String emoji;

  final String title;

  final String message;

  /// Used for "new" (unread) and the time label.
  final DateTime time;

  /// If set, tapping opens Assignment Details.
  final String? assignmentId;

  const JimmyNotification({
    required this.type,
    required this.emoji,
    required this.title,
    required this.message,
    required this.time,
    this.assignmentId,
  });
}

class NotificationsData {
  final List<JimmyNotification> items;

  final DateTime? lastSeen;

  /// From Settings (shown as a hint in the panel).
  final bool deadlineReminderOn;

  const NotificationsData({
    required this.items,
    required this.lastSeen,
    required this.deadlineReminderOn,
  });

  bool isNew(
    JimmyNotification notification,
  ) {
    return lastSeen == null ||
        notification.time.isAfter(
          lastSeen!,
        );
  }

  int get unreadCount =>
      items.where(isNew).length;
}

// Daily motivation messages now live in
// lib/data/motivation.dart (shared with the Daily check-in).

// =========================================================
// BUILD THE NOTIFICATION LIST
// =========================================================

DateTime _dateOnly(
  DateTime date,
) {
  return DateTime(
    date.year,
    date.month,
    date.day,
  );
}

List<JimmyNotification> buildJimmyNotifications({
  required Map<String, dynamic>? userData,
  required List<QueryDocumentSnapshot<Map<String, dynamic>>>
      assignments,
  required List<QueryDocumentSnapshot<Map<String, dynamic>>>
      pointHistory,
  DateTime? now,
}) {
  final DateTime current =
      now ?? DateTime.now();

  final DateTime today =
      _dateOnly(
    current,
  );

  // ---------- Settings ----------
  final dynamic rawSettings =
      userData?['settings'];

  final Map settings =
      rawSettings is Map
          ? rawSettings
          : {};

  final bool deadlineReminder =
      settings['deadlineReminder'] is bool
          ? settings['deadlineReminder'] as bool
          : true;

  final int reminderDays =
      settings['reminderDaysBefore'] is num
          ? (settings['reminderDaysBefore'] as num)
              .toInt()
          : 2;

  final bool dailyMotivation =
      settings['dailyMotivation'] is bool
          ? settings['dailyMotivation'] as bool
          : true;

  final List<JimmyNotification> overdue = [];

  final List<JimmyNotification> dueSoon = [];

  // Keep the days for sorting.
  final Map<JimmyNotification, int> dayOrder = {};

  // ---------- Deadlines ----------
  for (final assignment in assignments) {
    final Map<String, dynamic> data =
        assignment.data();

    if (data['status'] == 'Completed') {
      continue;
    }

    final dynamic deadlineValue =
        data['deadline'];

    if (deadlineValue is! Timestamp) {
      continue;
    }

    final int daysLeft =
        _dateOnly(
      deadlineValue.toDate(),
    )
            .difference(
              today,
            )
            .inDays;

    final String title =
        (data['title'] ?? 'Assignment')
            .toString();

    final String courseCode =
        (data['courseCode'] ?? '')
            .toString();

    final int progress =
        data['progress'] is num
            ? (data['progress'] as num).toInt()
            : 0;

    final String details =
        courseCode.isEmpty
            ? '$progress% done'
            : '$courseCode • $progress% done';

    if (daysLeft < 0) {
      final int late = daysLeft.abs();

      final JimmyNotification item =
          JimmyNotification(
        type: 'overdue',
        emoji: '⚠️',
        title:
            '$title is overdue by $late day${late == 1 ? '' : 's'}',
        message: details,
        time: today,
        assignmentId: assignment.id,
      );

      overdue.add(item);

      dayOrder[item] = daysLeft;
    } else if (deadlineReminder &&
        daysLeft <= reminderDays) {
      final String when =
          daysLeft == 0
              ? 'is due today'
              : daysLeft == 1
                  ? 'is due tomorrow'
                  : 'is due in $daysLeft days';

      final JimmyNotification item =
          JimmyNotification(
        type: 'due_soon',
        emoji: '⏰',
        title: '$title $when',
        message: details,
        time: today,
        assignmentId: assignment.id,
      );

      dueSoon.add(item);

      dayOrder[item] = daysLeft;
    }
  }

  // Most overdue first, soonest deadline first.
  overdue.sort(
    (a, b) => dayOrder[a]!.compareTo(
      dayOrder[b]!,
    ),
  );

  dueSoon.sort(
    (a, b) => dayOrder[a]!.compareTo(
      dayOrder[b]!,
    ),
  );

  // ---------- Daily motivation ----------
  final List<JimmyNotification> motivation = [];

  if (dailyMotivation) {
    motivation.add(
      JimmyNotification(
        type: 'motivation',
        emoji: '💪',
        title: 'Daily motivation',
        message:
            sessionMotivation(),
        time: today,
      ),
    );
  }

  // ---------- Achievements unlocked (last 7 days) ----------
  // (type stays 'milestone' so the existing icon style works)
  final List<JimmyNotification> milestones = [];

  if (userData != null) {
    final DateTime weekAgo =
        today.subtract(
      const Duration(
        days: 7,
      ),
    );

    savedUnlocks(
      userData,
    ).forEach(
      (id, unlockedAt) {
        final Achievement? achievement =
            achievementById(
          id,
        );

        if (achievement == null ||
            unlockedAt.isBefore(
              weekAgo,
            )) {
          return;
        }

        milestones.add(
          JimmyNotification(
            type: 'milestone',
            emoji: achievement.emoji,
            title:
                'Achievement unlocked: ${achievement.name} '
                '(${rarityInfo(achievement.rarity).label})',
            message:
                achievement.description,
            time: unlockedAt,
          ),
        );
      },
    );

    milestones.sort(
      (a, b) => b.time.compareTo(
        a.time,
      ),
    );
  }

  // ---------- Recent points ----------
  final List<JimmyNotification> points = [];

  for (final record in pointHistory) {
    final Map<String, dynamic> data =
        record.data();

    final int value =
        data['points'] is num
            ? (data['points'] as num).toInt()
            : 0;

    if (value == 0) {
      continue;
    }

    final dynamic createdAt =
        data['createdAt'];

    final DateTime time =
        createdAt is Timestamp
            ? createdAt.toDate()
            : current;

    final String reason =
        (data['reason'] ?? 'Points')
            .toString();

    final String assignmentTitle =
        (data['assignmentTitle'] ?? '')
            .toString();

    final bool plus = value > 0;

    points.add(
      JimmyNotification(
        type: plus
            ? 'points_plus'
            : 'points_minus',
        emoji: plus ? '⭐' : '➖',
        title: plus
            ? '+$value points'
            : '$value points',
        message: assignmentTitle.isEmpty
            ? reason
            : '$reason • $assignmentTitle',
        time: time,
        // Deleted assignments cannot be opened.
        assignmentId: plus
            ? data['assignmentId']?.toString()
            : null,
      ),
    );
  }

  return [
    ...overdue,
    ...dueSoon,
    ...motivation,
    ...milestones,
    ...points,
  ];
}

// =========================================================
// LIVE DATA BUILDER (3 Firestore streams, created once)
// =========================================================

class JimmyNotificationsBuilder
    extends StatefulWidget {
  final Widget Function(
    BuildContext context,
    NotificationsData data,
  ) builder;

  const JimmyNotificationsBuilder({
    super.key,
    required this.builder,
  });

  @override
  State<JimmyNotificationsBuilder> createState() =>
      _JimmyNotificationsBuilderState();
}

class _JimmyNotificationsBuilderState
    extends State<JimmyNotificationsBuilder> {
  Stream<DocumentSnapshot<Map<String, dynamic>>>?
      _userStream;

  Stream<QuerySnapshot<Map<String, dynamic>>>?
      _assignmentStream;

  Stream<QuerySnapshot<Map<String, dynamic>>>?
      _historyStream;

  @override
  void initState() {
    super.initState();

    final User? user =
        FirebaseAuth.instance.currentUser;

    if (user == null) {
      return;
    }

    final FirebaseFirestore db =
        FirebaseFirestore.instance;

    _userStream =
        db
            .collection('users')
            .doc(user.uid)
            .snapshots();

    _assignmentStream =
        db
            .collection('assignments')
            .where(
              'userId',
              isEqualTo: user.uid,
            )
            .snapshots();

    _historyStream =
        db
            .collection('users')
            .doc(user.uid)
            .collection('pointHistory')
            .orderBy(
              'createdAt',
              descending: true,
            )
            .limit(8)
            .snapshots();
  }

  @override
  Widget build(
    BuildContext context,
  ) {
    return StreamBuilder<
        DocumentSnapshot<Map<String, dynamic>>>(
      stream: _userStream,
      builder: (
        context,
        userSnapshot,
      ) {
        return StreamBuilder<
            QuerySnapshot<Map<String, dynamic>>>(
          stream: _assignmentStream,
          builder: (
            context,
            assignmentSnapshot,
          ) {
            return StreamBuilder<
                QuerySnapshot<Map<String, dynamic>>>(
              stream: _historyStream,
              builder: (
                context,
                historySnapshot,
              ) {
                final Map<String, dynamic>? userData =
                    userSnapshot.data?.data();

                final dynamic lastSeenValue =
                    userData?['notificationsLastSeen'];

                final dynamic rawSettings =
                    userData?['settings'];

                final bool reminderOn =
                    rawSettings is Map &&
                            rawSettings['deadlineReminder']
                                is bool
                        ? rawSettings['deadlineReminder']
                            as bool
                        : true;

                final NotificationsData data =
                    NotificationsData(
                  items: buildJimmyNotifications(
                    userData: userData,
                    assignments:
                        assignmentSnapshot.data?.docs ??
                            [],
                    pointHistory:
                        historySnapshot.data?.docs ??
                            [],
                  ),
                  lastSeen:
                      lastSeenValue is Timestamp
                          ? lastSeenValue.toDate()
                          : null,
                  deadlineReminderOn: reminderOn,
                );

                return widget.builder(
                  context,
                  data,
                );
              },
            );
          },
        );
      },
    );
  }
}

// =========================================================
// OPEN THE NOTIFICATION PANEL
// =========================================================
//
// [previousLastSeen] keeps the "new" highlights visible while
// the panel is open, even though we mark everything as seen.
// =========================================================

Future<void> showNotificationsPanel(
  BuildContext context, {
  DateTime? previousLastSeen,
}) async {
  final User? user =
      FirebaseAuth.instance.currentUser;

  // Mark all as seen (badge disappears).
  if (user != null) {
    FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .set(
      {
        // Device time, so the badge clears immediately.
        'notificationsLastSeen':
            Timestamp.now(),
      },
      SetOptions(
        merge: true,
      ),
    ).catchError(
      (error) {
        debugPrint(
          'Unable to update notificationsLastSeen: $error',
        );
      },
    );
  }

  // Phones: a bottom sheet (full width, slides up).
  // Tablets and laptops: a panel that drops from the bell.
  final bool phone =
      MediaQuery.sizeOf(context).width < 600;

  Widget panelContent() {
    return Material(
      type: MaterialType.transparency,
      child: JimmyNotificationsBuilder(
        builder: (
          context,
          data,
        ) {
          return _NotificationsPanelContent(
            data: data,
            highlightSince: previousLastSeen,
            sheet: phone,
          );
        },
      ),
    );
  }

  await showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close notifications',
    // Dark enough that the panel stands out from the page.
    barrierColor: Colors.black.withValues(
      alpha: 0.45,
    ),
    transitionDuration: const Duration(
      milliseconds: 220,
    ),
    pageBuilder: (
      dialogContext,
      animation,
      secondaryAnimation,
    ) {
      final Size screen =
          MediaQuery.sizeOf(dialogContext);

      if (phone) {
        return Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            width: double.infinity,
            constraints: BoxConstraints(
              maxHeight: screen.height * 0.85,
            ),
            clipBehavior: Clip.antiAlias,
            decoration: const BoxDecoration(
              color: _cream,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(26),
              ),
            ),
            child: SafeArea(
              top: false,
              child: panelContent(),
            ),
          ),
        );
      }

      return SafeArea(
        child: Align(
          alignment: Alignment.topRight,
          child: Padding(
            padding: const EdgeInsets.only(
              top: 84,
              right: 40,
              left: 12,
            ),
            // Sticker panel: cream, dark border, solid shadow.
            child: Container(
              width: math.min(
                420,
                screen.width - 24,
              ),
              constraints: BoxConstraints(
                maxHeight: math.min(
                  560,
                  screen.height - 120,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: _cream,
                borderRadius: BorderRadius.circular(
                  24,
                ),
                border: Border.all(
                  color: _darkColor,
                  width: 1.5,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: _darkColor,
                    offset: Offset(
                      0,
                      6,
                    ),
                  ),
                ],
              ),
              child: panelContent(),
            ),
          ),
        ),
      );
    },
    transitionBuilder: (
      context,
      animation,
      secondaryAnimation,
      child,
    ) {
      if (phone) {
        // Slides up from the bottom.
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 1),
            end: Offset.zero,
          ).animate(
            CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            ),
          ),
          child: child,
        );
      }

      // Drops in from the bell.
      final Animation<double> curved =
          CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutBack,
      );

      return FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          alignment: Alignment.topRight,
          scale: Tween<double>(
            begin: 0.92,
            end: 1,
          ).animate(
            curved,
          ),
          child: child,
        ),
      );
    },
  );
}

class _NotificationsPanelContent
    extends StatelessWidget {
  final NotificationsData data;

  final DateTime? highlightSince;

  /// Shown as a phone bottom sheet (adds a drag handle).
  final bool sheet;

  const _NotificationsPanelContent({
    required this.data,
    required this.highlightSince,
    this.sheet = false,
  });

  bool _isNew(
    JimmyNotification item,
  ) {
    return highlightSince == null ||
        item.time.isAfter(
          highlightSince!,
        );
  }

  @override
  Widget build(
    BuildContext context,
  ) {
    final int newCount =
        data.items.where(_isNew).length;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        // ---------- Header (dark hive) ----------
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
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

              // Drag handle (phone bottom sheet).
              if (sheet)
                Positioned(
                  top: 8,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(
                          alpha: 0.45,
                        ),
                        borderRadius: BorderRadius.circular(
                          4,
                        ),
                      ),
                    ),
                  ),
                ),

              Padding(
                padding: EdgeInsets.fromLTRB(
                  18,
                  sheet ? 24 : 16,
                  8,
                  16,
                ),
                child: Row(
                  children: [
                    FloatingBee(
                      child: Container(
                        width: 46,
                        height: 46,
                        alignment:
                            Alignment.center,
                        decoration: BoxDecoration(
                          color: _yellowColor,
                          borderRadius:
                              BorderRadius.circular(
                            14,
                          ),
                        ),
                        child: const Text(
                          '🔔',
                          style: TextStyle(
                            fontSize: 22,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(
                      width: 12,
                    ),

                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  'Notifications',
                                  style:
                                      GoogleFonts.fredoka(
                                    fontSize: 22,
                                    fontWeight:
                                        FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              if (newCount > 0) ...[
                                const SizedBox(
                                  width: 8,
                                ),
                                Container(
                                  padding:
                                      const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration:
                                      BoxDecoration(
                                    color:
                                        _yellowColor,
                                    borderRadius:
                                        BorderRadius.circular(
                                      20,
                                    ),
                                  ),
                                  child: Text(
                                    '$newCount new',
                                    style:
                                        const TextStyle(
                                      fontSize: 11,
                                      fontWeight:
                                          FontWeight.w800,
                                      color:
                                          _darkColor,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const Text(
                            'Reminders and recent points',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(
                                0xFFB8BCC8,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    IconButton(
                      tooltip: 'Close',
                      onPressed: () {
                        Navigator.pop(
                          context,
                        );
                      },
                      icon: const Icon(
                        Icons.close_rounded,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // ---------- List (cream, dotted) ----------
        Flexible(
          child: Stack(
            children: [
              const Positioned.fill(
                child: CustomPaint(
                  painter: AuthDotsPainter(),
                ),
              ),

              data.items.isEmpty
                  ? Padding(
                      padding:
                          const EdgeInsets.all(
                        32,
                      ),
                      child: Center(
                        child: Column(
                          mainAxisSize:
                              MainAxisSize.min,
                          children: [
                            const FloatingBee(
                              child: Text(
                                '🐝',
                                style: TextStyle(
                                  fontSize: 40,
                                ),
                              ),
                            ),
                            const SizedBox(
                              height: 10,
                            ),
                            Text(
                              'You\'re all caught up!',
                              style:
                                  GoogleFonts.fredoka(
                                fontSize: 19,
                                fontWeight:
                                    FontWeight.w700,
                                color: _darkColor,
                              ),
                            ),
                            const SizedBox(
                              height: 4,
                            ),
                            const Text(
                              'No reminders right now. Keep buzzing!',
                              style: TextStyle(
                                fontSize: 12,
                                color: _greyText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      padding:
                          const EdgeInsets.fromLTRB(
                        14,
                        14,
                        14,
                        16,
                      ),
                      itemCount:
                          data.items.length,
                      separatorBuilder: (
                        context,
                        index,
                      ) =>
                          const SizedBox(
                        height: 10,
                      ),
                      itemBuilder: (
                        context,
                        index,
                      ) {
                        final JimmyNotification item =
                            data.items[index];

                        return NotificationTile(
                          item: item,
                          isNew: _isNew(item),
                          onTap: item.assignmentId ==
                                  null
                              ? null
                              : () {
                                  // Capture the navigator first, then
                                  // close the panel and open the page.
                                  final NavigatorState
                                      navigator =
                                      Navigator.of(
                                    context,
                                  );

                                  navigator.pop();

                                  navigator.push(
                                    MaterialPageRoute(
                                      builder: (
                                        context,
                                      ) =>
                                          AssignmentDetailPage(
                                        assignmentId: item
                                            .assignmentId!,
                                      ),
                                    ),
                                  );
                                },
                        );
                      },
                    ),
            ],
          ),
        ),

        // ---------- Footer hint ----------
        if (!data.deadlineReminderOn)
          Container(
            width: double.infinity,
            padding:
                const EdgeInsets.fromLTRB(
              16,
              12,
              16,
              14,
            ),
            decoration: const BoxDecoration(
              color: _softYellow,
              border: Border(
                top: BorderSide(
                  color: jimmyCardBorder,
                  width: 1.5,
                ),
              ),
            ),
            child: const Text(
              '⏰ Deadline reminders are turned off. '
              'Turn them on in Settings > Notifications & Reminders.',
              style: TextStyle(
                fontSize: 11.5,
                color: _darkColor,
                height: 1.4,
              ),
            ),
          ),
      ],
    );
  }
}

// =========================================================
// ONE NOTIFICATION CARD (used in panel + dashboard card)
// =========================================================

class NotificationTile extends StatelessWidget {
  final JimmyNotification item;

  final bool isNew;

  final VoidCallback? onTap;

  const NotificationTile({
    super.key,
    required this.item,
    this.isNew = false,
    this.onTap,
  });

  Color _iconBackground() {
    switch (item.type) {
      case 'overdue':
        return const Color(0xFFFFE2E2);
      case 'due_soon':
        return _softYellow;
      case 'points_plus':
        return const Color(0xFFD6F5E6);
      case 'milestone':
        return _yellowColor;
      case 'points_minus':
        return const Color(0xFFF0F0F0);
      default:
        return _lightGrey;
    }
  }

  /// Coloured strip on the left of the card.
  Color _accent() {
    switch (item.type) {
      case 'overdue':
        return const Color(0xFFE5484D);
      case 'due_soon':
        return const Color(0xFFF0997B);
      case 'points_plus':
      case 'milestone':
        return const Color(0xFF5BBF7A);
      default:
        return _yellowColor;
    }
  }

  @override
  Widget build(
    BuildContext context,
  ) {
    final BorderRadius radius =
        BorderRadius.circular(
      16,
    );

    return Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: const [
          BoxShadow(
            color: jimmyCardBorder,
            offset: Offset(
              0,
              3,
            ),
          ),
        ],
      ),
      child: Material(
        color: isNew
            ? const Color(0xFFFFFCEF)
            : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: isNew
                ? _yellowColor
                : jimmyCardBorder,
            width: 1.5,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          hoverColor:
              _softYellow.withValues(
            alpha: 0.5,
          ),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment:
                  CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 5,
                  color: _accent(),
                ),

                Expanded(
                  child: Padding(
                    padding:
                        const EdgeInsets.fromLTRB(
                      12,
                      12,
                      12,
                      12,
                    ),
                    child: Row(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          alignment:
                              Alignment.center,
                          decoration: BoxDecoration(
                            color: _iconBackground(),
                            borderRadius:
                                BorderRadius.circular(
                              12,
                            ),
                          ),
                          child: Text(
                            item.emoji,
                            style: const TextStyle(
                              fontSize: 19,
                            ),
                          ),
                        ),

                        const SizedBox(
                          width: 12,
                        ),

                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment
                                    .start,
                            children: [
                              Text(
                                item.title,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight:
                                      FontWeight.w800,
                                  color: item.type ==
                                          'overdue'
                                      ? const Color(
                                          0xFFB42318,
                                        )
                                      : _darkColor,
                                ),
                              ),

                              const SizedBox(
                                height: 2,
                              ),

                              Text(
                                item.message,
                                style:
                                    const TextStyle(
                                  fontSize: 12,
                                  color: _greyText,
                                  height: 1.35,
                                ),
                              ),

                              const SizedBox(
                                height: 6,
                              ),

                              Row(
                                children: [
                                  const Icon(
                                    Icons
                                        .schedule_rounded,
                                    size: 12,
                                    color: Color(
                                      0xFF98A2B3,
                                    ),
                                  ),
                                  const SizedBox(
                                    width: 4,
                                  ),
                                  Text(
                                    timeLabel(
                                      item,
                                    ),
                                    style:
                                        const TextStyle(
                                      fontSize: 11,
                                      fontWeight:
                                          FontWeight.w600,
                                      color: Color(
                                        0xFF98A2B3,
                                      ),
                                    ),
                                  ),
                                  if (onTap != null) ...[
                                    const Spacer(),
                                    const Text(
                                      'Open →',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight:
                                            FontWeight.w800,
                                        color: Color(
                                          0xFFC98B1C,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),

                        if (isNew)
                          Container(
                            margin:
                                const EdgeInsets.only(
                              left: 8,
                            ),
                            padding:
                                const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration:
                                BoxDecoration(
                              color: _darkColor,
                              borderRadius:
                                  BorderRadius.circular(
                                20,
                              ),
                            ),
                            child: const Text(
                              'NEW',
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight:
                                    FontWeight.w800,
                                letterSpacing: 0.6,
                                color: _yellowColor,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "Today", "5 min ago", "2 h ago", "Yesterday", "03/11/2026"
String timeLabel(
  JimmyNotification item,
) {
  if (item.type == 'overdue' ||
      item.type == 'due_soon' ||
      item.type == 'motivation') {
    return 'Today';
  }

  final DateTime now = DateTime.now();

  final Duration difference =
      now.difference(
    item.time,
  );

  if (difference.inMinutes < 1) {
    return 'Just now';
  }

  if (difference.inMinutes < 60) {
    return '${difference.inMinutes} min ago';
  }

  if (difference.inHours < 24 &&
      _dateOnly(now) ==
          _dateOnly(item.time)) {
    return '${difference.inHours} h ago';
  }

  if (_dateOnly(now)
          .difference(
            _dateOnly(item.time),
          )
          .inDays ==
      1) {
    return 'Yesterday';
  }

  final DateTime t = item.time;

  return '${t.day.toString().padLeft(2, '0')}/'
      '${t.month.toString().padLeft(2, '0')}/'
      '${t.year}';
}