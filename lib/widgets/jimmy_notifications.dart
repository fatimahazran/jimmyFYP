import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../data/achievements.dart';
import '../data/motivation.dart';
import '../pages/assignment_detail_page.dart';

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

  await showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close notifications',
    barrierColor:
        Colors.black.withValues(
      alpha: 0.12,
    ),
    transitionDuration:
        const Duration(
      milliseconds: 160,
    ),
    pageBuilder: (
      dialogContext,
      animation,
      secondaryAnimation,
    ) {
      final double screenWidth =
          MediaQuery.of(dialogContext)
              .size
              .width;

      final bool small =
          screenWidth < 600;

      return SafeArea(
        child: Align(
          alignment: Alignment.topRight,
          child: Padding(
            padding: EdgeInsets.only(
              top: 84,
              right: small ? 12 : 40,
              left: 12,
            ),
            child: Material(
              color: Colors.white,
              elevation: 8,
              shadowColor:
                  Colors.black.withValues(
                alpha: 0.15,
              ),
              borderRadius:
                  BorderRadius.circular(
                20,
              ),
              clipBehavior: Clip.antiAlias,
              child: SizedBox(
                width: math.min(
                  410,
                  screenWidth - 24,
                ),
                child: ConstrainedBox(
                  constraints:
                      const BoxConstraints(
                    maxHeight: 540,
                  ),
                  child:
                      JimmyNotificationsBuilder(
                    builder: (
                      context,
                      data,
                    ) {
                      return _NotificationsPanelContent(
                        data: data,
                        highlightSince:
                            previousLastSeen,
                      );
                    },
                  ),
                ),
              ),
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
      return FadeTransition(
        opacity: animation,
        child: child,
      );
    },
  );
}

class _NotificationsPanelContent
    extends StatelessWidget {
  final NotificationsData data;

  final DateTime? highlightSince;

  const _NotificationsPanelContent({
    required this.data,
    required this.highlightSince,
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
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        // ---------- Header ----------
        Padding(
          padding:
              const EdgeInsets.fromLTRB(
            20,
            16,
            8,
            8,
          ),
          child: Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Notifications',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight:
                            FontWeight.w800,
                        color: _darkColor,
                      ),
                    ),
                    SizedBox(
                      height: 2,
                    ),
                    Text(
                      'Reminders and recent points',
                      style: TextStyle(
                        fontSize: 12,
                        color: _greyText,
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
                  Icons.close,
                  color: _darkColor,
                ),
              ),
            ],
          ),
        ),

        const Divider(
          height: 1,
        ),

        // ---------- List ----------
        Flexible(
          child: data.items.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(
                    32,
                  ),
                  child: Column(
                    mainAxisSize:
                        MainAxisSize.min,
                    children: [
                      Text(
                        '🎉',
                        style: TextStyle(
                          fontSize: 34,
                        ),
                      ),
                      SizedBox(
                        height: 10,
                      ),
                      Text(
                        'You\'re all caught up',
                        style: TextStyle(
                          fontWeight:
                              FontWeight.w700,
                          color: _darkColor,
                        ),
                      ),
                      SizedBox(
                        height: 4,
                      ),
                      Text(
                        'No reminders right now.',
                        style: TextStyle(
                          fontSize: 12,
                          color: _greyText,
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.separated(
                  shrinkWrap: true,
                  padding:
                      const EdgeInsets.symmetric(
                    vertical: 8,
                  ),
                  itemCount: data.items.length,
                  separatorBuilder: (
                    context,
                    index,
                  ) =>
                      const SizedBox(
                    height: 2,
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
                              final NavigatorState navigator =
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
                                    assignmentId:
                                        item.assignmentId!,
                                  ),
                                ),
                              );
                            },
                    );
                  },
                ),
        ),

        // ---------- Footer hint ----------
        if (!data.deadlineReminderOn) ...[
          const Divider(
            height: 1,
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              12,
              20,
              14,
            ),
            child: Text(
              'Deadline reminders are turned off. '
              'Turn them on in Settings > Notifications & Reminders.',
              style: TextStyle(
                fontSize: 11,
                color: _greyText,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

// =========================================================
// ONE NOTIFICATION ROW (used in panel + dashboard card)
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

  @override
  Widget build(
    BuildContext context,
  ) {
    return InkWell(
      onTap: onTap,
      hoverColor:
          _softYellow.withValues(
        alpha: 0.5,
      ),
      child: Container(
        color: isNew
            ? const Color(0xFFFFFCEF)
            : Colors.transparent,
        padding:
            const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 10,
        ),
        child: Row(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            Container(
              width: 38,
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _iconBackground(),
                shape: BoxShape.circle,
              ),
              child: Text(
                item.emoji,
                style: const TextStyle(
                  fontSize: 17,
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
                  Text(
                    item.title,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight:
                          FontWeight.w700,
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
                    style: const TextStyle(
                      fontSize: 12,
                      color: _greyText,
                      height: 1.35,
                    ),
                  ),

                  const SizedBox(
                    height: 4,
                  ),

                  Text(
                    timeLabel(
                      item,
                    ),
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(
                        0xFF98A2B3,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            if (isNew)
              Container(
                width: 9,
                height: 9,
                margin:
                    const EdgeInsets.only(
                  top: 4,
                  left: 8,
                ),
                decoration:
                    const BoxDecoration(
                  color: _yellowColor,
                  shape: BoxShape.circle,
                ),
              ),
          ],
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