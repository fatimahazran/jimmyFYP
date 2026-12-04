import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../data/leaderboard_service.dart';
import '../data/achievements.dart';
import '../data/user_stats.dart';
import '../data/level_rules.dart';
import '../data/motivation.dart';
import '../widgets/achievement_widgets.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/daily_checkin_card.dart';
import '../widgets/jimmy_notifications.dart';
import '../widgets/level_widgets.dart';
import '../widgets/jimmy_card.dart';
import '../widgets/jimmy_top_bar.dart';

import 'achievement_library_page.dart';
import 'add_assignment_page.dart';
import 'assignment_management_page.dart';
import 'assignment_detail_page.dart';
import 'journal_page.dart';
import 'leaderboard_page.dart';
import 'settings_page.dart';
import '../widgets/hex_widgets.dart';

part 'dashboard/summary.dart';
part 'dashboard/assignment_progress.dart';
part 'dashboard/gamification.dart';
part 'dashboard/bottom_section.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({
    super.key,
  });

  @override
  State<DashboardPage> createState() =>
      _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  // =========================================================
  // USER DATA
  // =========================================================

  String _userName = 'User';
  bool _isLoadingName = true;

  // Total points from users/{uid}.points (realtime).
  int _points = 0;

  // Points earned today (from pointHistory, realtime).
  int _pointsToday = 0;

  // users/{uid}.stats (lib/data/user_stats.dart), realtime.
  Map<String, dynamic> _stats = {};

  // Full users/{uid} data (for the Achievements preview).
  Map<String, dynamic> _userData = {};

  // Top 15 leaderboard (live) for the Ranking card.
  Stream<QuerySnapshot<Map<String, dynamic>>>?
      _leaderboardStream;

  StreamSubscription<
          QuerySnapshot<Map<String, dynamic>>>?
      _todayPointsSubscription;

  // Realtime listener for users/{uid}, so the welcome name
  // updates immediately after the user changes it in Settings.
  StreamSubscription<
          DocumentSnapshot<Map<String, dynamic>>>?
      _userSubscription;

  // Assignment stream is created ONCE in initState.
  // (If it is created inside build(), every setState would
  // restart the stream and show the loading spinner again.)
  Stream<QuerySnapshot<Map<String, dynamic>>>?
      _assignmentStream;

  // =========================================================
  // COLORS
  // =========================================================

  static const Color backgroundColor =
      Color(0xFFFFF9EC);

  static const Color cardColor =
      Colors.white;

  static const Color darkColor =
      Color(
    0xFF161925,
  );

  static const Color greyText =
      Color(
    0xFF667085,
  );

  static const Color yellowColor =
      Color.fromARGB(
    255,
    255,
    219,
    56,
  );

  static const Color softYellow =
      Color.fromARGB(
    255,
    255,
    249,
    224,
  );

  // =========================================================
  // INITIAL LOAD
  // =========================================================

  @override
  void initState() {
    super.initState();

    final User? currentUser =
        FirebaseAuth.instance.currentUser;

    if (currentUser != null) {
      _assignmentStream =
          FirebaseFirestore.instance
              .collection(
                'assignments',
              )
              .where(
                'userId',
                isEqualTo:
                    currentUser.uid,
              )
              .snapshots();
    }

    _listenToUserName();

    _listenToTodayPoints();

    // Recalculate statistics once when the Dashboard opens
    // (also fills stats, leaderboard and achievements).
    refreshUserStats();

    _leaderboardStream =
        topLeaderboardQuery()
            .snapshots();

    // Daily motivation dialog (once a day, after the
    // first frame so the page is visible behind it).
    WidgetsBinding.instance
        .addPostFrameCallback(
      (_) {
        if (mounted) {
          maybeShowDailyMotivation(
            context,
          );
        }
      },
    );
  }

  @override
  void dispose() {
    _userSubscription?.cancel();

    _todayPointsSubscription?.cancel();

    super.dispose();
  }

  // =========================================================
  // LISTEN TO USER NAME (REALTIME)
  // =========================================================

  void _listenToUserName() {
    final User? currentUser =
        FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      // Called from initState, so no setState here.
      _isLoadingName = false;

      return;
    }

    _userSubscription =
        FirebaseFirestore.instance
            .collection(
              'users',
            )
            .doc(
              currentUser.uid,
            )
            .snapshots()
            .listen(
      (userDoc) {
        _applyUserName(
          userDoc,
        );
      },
      onError: (error) {
        debugPrint(
          'Error loading user name: $error',
        );

        if (!mounted) return;

        setState(() {
          _userName =
              'User';

          _isLoadingName =
              false;
        });
      },
    );
  }

  // =========================================================
  // POINTS EARNED TODAY (for "+X today" on the Points card)
  // =========================================================

  void _listenToTodayPoints() {
    final User? currentUser =
        FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      return;
    }

    final DateTime now =
        DateTime.now();

    final DateTime startOfToday =
        DateTime(
      now.year,
      now.month,
      now.day,
    );

    _todayPointsSubscription =
        FirebaseFirestore.instance
            .collection(
              'users',
            )
            .doc(
              currentUser.uid,
            )
            .collection(
              'pointHistory',
            )
            .where(
              'createdAt',
              isGreaterThanOrEqualTo:
                  Timestamp.fromDate(
                startOfToday,
              ),
            )
            .snapshots()
            .listen(
      (snapshot) {
        int total = 0;

        for (final record
            in snapshot.docs) {
          final dynamic value =
              record.data()['points'];

          if (value is num) {
            total += value.toInt();
          }
        }

        if (!mounted) return;

        setState(() {
          _pointsToday =
              total;
        });
      },
      onError: (error) {
        debugPrint(
          'Error loading today points: $error',
        );
      },
    );
  }

  void _applyUserName(
    DocumentSnapshot<Map<String, dynamic>>
        userDoc,
  ) {
    try {
      if (userDoc.exists &&
          userDoc.data() != null) {
        final Map<String, dynamic> data =
            userDoc.data()!;

        final String fullName =
            (data['fullName'] ?? 'User')
                .toString()
                .trim();

        final String firstName =
            fullName.isNotEmpty
                ? fullName
                    .split(' ')
                    .first
                : 'User';

        // Statistics (weekly goal, streak, completions).
        final dynamic statsValue =
            data['stats'];

        final Map<String, dynamic> stats =
            statsValue is Map
                ? Map<String, dynamic>.from(
                    statsValue,
                  )
                : {};

        // Points collected so far.
        final dynamic pointsValue =
            data['points'];

        final int points =
            pointsValue is num
                ? pointsValue.toInt()
                : 0;

        if (!mounted) return;

        setState(() {
          _userName =
              firstName;

          _points =
              points < 0
                  ? 0
                  : points;

          _stats =
              stats;

          _userData =
              data;

          _isLoadingName =
              false;
        });

        // New achievements? Show the pop-up.
        WidgetsBinding.instance
            .addPostFrameCallback(
          (_) => _checkNewAchievements(),
        );
      } else {
        if (!mounted) return;

        setState(() {
          _userName =
              'User';

          _isLoadingName =
              false;
        });
      }
    } catch (e) {
      debugPrint(
        'Error loading user name: $e',
      );

      if (!mounted) return;

      setState(() {
        _userName =
            'User';

        _isLoadingName =
            false;
      });
    }
  }

  // =========================================================
  // NAVIGATION
  // =========================================================

  Future<void>
      _openAddAssignmentPage() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (context) =>
                const AddAssignmentPage(),
      ),
    );

    _checkNewAchievements();
  }

  // Shows "Achievement unlocked!" when the Dashboard is the
  // page on screen (lib/widgets/achievement_widgets.dart).
  void _checkNewAchievements() {
    if (!mounted ||
        _userData.isEmpty) {
      return;
    }

    if (ModalRoute.of(context)?.isCurrent != true) {
      return;
    }

    maybeShowNewAchievements(
      context,
      _userData,
    );
  }

  void _openAssignmentManagement() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (context) =>
                const AssignmentManagementPage(),
      ),
    ).then(
      (_) => _checkNewAchievements(),
    );
  }

  void _openLeaderboard() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (context) =>
                const LeaderboardPage(),
      ),
    ).then(
      (_) => _checkNewAchievements(),
    );
  }

  void _openAchievements() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (context) =>
                const AchievementLibraryPage(),
      ),
    ).then(
      (_) => _checkNewAchievements(),
    );
  }

  void _openJournal() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (context) =>
                const JournalPage(),
      ),
    ).then(
      (_) => _checkNewAchievements(),
    );
  }

  void _openSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (context) =>
                const SettingsPage(),
      ),
    ).then(
      (_) => _checkNewAchievements(),
    );
  }

  void _openAssignmentDetail(
    String assignmentId,
  ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (context) =>
                AssignmentDetailPage(
          assignmentId:
              assignmentId,
        ),
      ),
    ).then(
      (_) => _checkNewAchievements(),
    );
  }

  // =========================================================
  // BUILD
  // =========================================================

  @override
  Widget build(
    BuildContext context,
  ) {
    final User? currentUser =
        FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      return const Scaffold(
        body: Center(
          child: Text(
            'Please login first.',
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor:
          backgroundColor,

      body: Stack(
        fit: StackFit.expand,
        children: [
          // Cream dotted background (lib/widgets/auth_widgets.dart)
          const Positioned.fill(
            child: CustomPaint(
              painter: AuthDotsPainter(),
            ),
          ),

          Column(
        children: [
          // Shared top bar (lib/widgets/jimmy_top_bar.dart)
          JimmyTopBar(
            showBackButton: false,
            current: JimmyNavPage.dashboard,
            onProfileTap: _openSettings,
          ),

          Expanded(
            child: StreamBuilder<
                QuerySnapshot<
                    Map<String, dynamic>>>(
              stream:
                      _assignmentStream,

              builder:
                  (
                context,
                snapshot,
              ) {
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding:
                          const EdgeInsets.all(
                        30,
                      ),

                      child: Text(
                        'Unable to load assignments:\n'
                        '${snapshot.error}',
                      ),
                    ),
                  );
                }

                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child:
                        CircularProgressIndicator(),
                  );
                }

                final List<
                        QueryDocumentSnapshot<
                            Map<String,
                                dynamic>>>
                    assignments =
                    List<
                        QueryDocumentSnapshot<
                            Map<String,
                                dynamic>>>.from(
                  snapshot.data?.docs ??
                      [],
                );

                // =============================================
                // SORT BY DEADLINE
                // =============================================

                assignments.sort(
                  (
                    a,
                    b,
                  ) {
                    final Timestamp?
                        deadlineA =
                        a.data()[
                                'deadline']
                            as Timestamp?;

                    final Timestamp?
                        deadlineB =
                        b.data()[
                                'deadline']
                            as Timestamp?;

                    if (deadlineA ==
                            null &&
                        deadlineB ==
                            null) {
                      return 0;
                    }

                    if (deadlineA ==
                        null) {
                      return 1;
                    }

                    if (deadlineB ==
                        null) {
                      return -1;
                    }

                    return deadlineA
                        .compareTo(
                      deadlineB,
                    );
                  },
                );

                return SingleChildScrollView(
                  child:
                      LayoutBuilder(
                    builder:
                        (
                      context,
                      constraints,
                    ) {
                      final double width =
                          constraints
                              .maxWidth;

                      final double
                          horizontalPadding =
                          width < 600
                              ? 20
                              : width <
                                      1000
                                  ? 35
                                  : 60;

                      return Center(
                        child:
                            ConstrainedBox(
                          constraints:
                              const BoxConstraints(
                            maxWidth:
                                1500,
                          ),

                          child:
                              Padding(
                            padding:
                                EdgeInsets.symmetric(
                              horizontal:
                                  horizontalPadding,

                              vertical:
                                  40,
                            ),

                            child:
                                Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment
                                      .start,

                              children: [
                                _buildWelcomeSection(
                                  width,
                                  assignments,
                                ),

                                const SizedBox(
                                  height:
                                      30,
                                ),

                                // Daily check-in + today's motivation
                                // (lib/widgets/daily_checkin_card.dart)
                                const DailyCheckinCard(),

                                const SizedBox(
                                  height:
                                      35,
                                ),

                                _buildSummarySection(
                                  width,
                                  assignments,
                                ),

                                const SizedBox(
                                  height:
                                      35,
                                ),

                                _buildMainSection(
                                  width,
                                  assignments,
                                ),

                                const SizedBox(
                                  height:
                                      35,
                                ),

                                _buildBottomSection(
                                  width,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
        ],
      ),
    );
  }

  // =========================================================
  // MAIN CONTENT
  // =========================================================

  Widget _buildMainSection(
    double width,
    List<
            QueryDocumentSnapshot<
                Map<String, dynamic>>>
        assignments,
  ) {
    if (width >=
        900) {
      return Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          Expanded(
            flex:
                2,

            child:
                _buildAssignmentProgress(
              assignments,
            ),
          ),

          const SizedBox(
            width:
                25,
          ),

          Expanded(
            child:
                _buildGamification(),
          ),
        ],
      );
    }

    return Column(
      children: [
        _buildAssignmentProgress(
          assignments,
        ),

        const SizedBox(
          height:
              25,
        ),

        _buildGamification(),
      ],
    );
  }

  // =========================================================
}
