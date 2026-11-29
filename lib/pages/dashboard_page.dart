import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../data/leaderboard_service.dart';
import '../data/achievements.dart';
import '../data/user_stats.dart';
import '../widgets/achievement_widgets.dart';
import '../widgets/daily_checkin_card.dart';
import '../widgets/jimmy_notifications.dart';
import '../widgets/level_widgets.dart';
import '../widgets/jimmy_top_bar.dart';

import 'achievement_library_page.dart';
import 'add_assignment_page.dart';
import 'assignment_management_page.dart';
import 'assignment_detail_page.dart';
import 'journal_page.dart';
import 'leaderboard_page.dart';
import 'settings_page.dart';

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
      Color.fromARGB(
    255,
    255,
    237,
    182,
  );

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

      body: Column(
        children: [
          // Shared top bar (lib/widgets/jimmy_top_bar.dart)
          JimmyTopBar(
            showBackButton: false,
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
                                _buildWelcomeSection(),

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
    );
  }

  // =========================================================
  // WELCOME
  // =========================================================

  Widget _buildWelcomeSection() {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,

      children: [
        Text(
          _isLoadingName
              ? 'Welcome back!'
              : 'Welcome back, $_userName!',

          style:
              const TextStyle(
            fontSize:
                38,

            fontWeight:
                FontWeight.w800,

            color:
                darkColor,
          ),
        ),

        const SizedBox(
          height:
              5,
        ),

        const Text(
          'Start adding your assignments and track your progress here.',

          style:
              TextStyle(
            fontSize:
                15,

            color:
                Color.fromARGB(
              255,
              85,
              96,
              121,
            ),
          ),
        ),
      ],
    );
  }

  // =========================================================
  // SUMMARY
  // =========================================================

  Widget _buildSummarySection(
    double width,
    List<
            QueryDocumentSnapshot<
                Map<String, dynamic>>>
        assignments,
  ) {
    final int total =
        assignments.length;

    final int pending =
        assignments.where(
      (
        document,
      ) {
        return document.data()[
                'status'] ==
            'Pending';
      },
    ).length;

    final int completed =
        assignments.where(
      (
        document,
      ) {
        return document.data()[
                'status'] ==
            'Completed';
      },
    ).length;

    // =====================================================
    // UPCOMING DEADLINES
    // Within next 7 days
    // =====================================================

    final DateTime now =
        DateTime.now();

    final DateTime today =
        DateTime(
      now.year,
      now.month,
      now.day,
    );

    final DateTime nextSevenDays =
        today.add(
      const Duration(
        days:
            7,
      ),
    );

    final int upcoming =
        assignments.where(
      (
        document,
      ) {
        final Map<String, dynamic>
            data =
            document.data();

        if (data['status'] ==
            'Completed') {
          return false;
        }

        final dynamic
            deadlineValue =
            data['deadline'];

        if (deadlineValue
            is! Timestamp) {
          return false;
        }

        final DateTime date =
            deadlineValue.toDate();

        final DateTime
            deadlineDate =
            DateTime(
          date.year,
          date.month,
          date.day,
        );

        return !deadlineDate
                .isBefore(
              today,
            ) &&
            !deadlineDate
                .isAfter(
              nextSevenDays,
            );
      },
    ).length;

    final List<Widget> cards =
        [
      _summaryCard(
        title:
            'Total Assignments',

        value:
            '$total',

        icon:
            Icons.menu_book_outlined,
      ),

      _summaryCard(
        title:
            'Pending',

        value:
            '$pending',

        icon:
            Icons.access_time,
      ),

      _summaryCard(
        title:
            'Completed',

        value:
            '$completed',

        icon:
            Icons.check_circle_outline,
      ),

      _summaryCard(
        title:
            'Upcoming Deadlines',

        value:
            '$upcoming',

        icon:
            Icons.calendar_month_outlined,
      ),
    ];

    if (width >=
        1100) {
      return Row(
        children: [
          Expanded(
            child:
                cards[0],
          ),

          const SizedBox(
            width:
                20,
          ),

          Expanded(
            child:
                cards[1],
          ),

          const SizedBox(
            width:
                20,
          ),

          Expanded(
            child:
                cards[2],
          ),

          const SizedBox(
            width:
                20,
          ),

          Expanded(
            child:
                cards[3],
          ),
        ],
      );
    }

    if (width >=
        700) {
      return Column(
        children: [
          Row(
            children: [
              Expanded(
                child:
                    cards[0],
              ),

              const SizedBox(
                width:
                    20,
              ),

              Expanded(
                child:
                    cards[1],
              ),
            ],
          ),

          const SizedBox(
            height:
                20,
          ),

          Row(
            children: [
              Expanded(
                child:
                    cards[2],
              ),

              const SizedBox(
                width:
                    20,
              ),

              Expanded(
                child:
                    cards[3],
              ),
            ],
          ),
        ],
      );
    }

    return Column(
      children: [
        cards[0],

        const SizedBox(
          height:
              15,
        ),

        cards[1],

        const SizedBox(
          height:
              15,
        ),

        cards[2],

        const SizedBox(
          height:
              15,
        ),

        cards[3],
      ],
    );
  }

  Widget _summaryCard({
    required String title,
    required String value,
    required IconData icon,
  }) {
    return Container(
      constraints:
          const BoxConstraints(
        minHeight:
            125,
      ),

      padding:
          const EdgeInsets.all(
        24,
      ),

      decoration:
          BoxDecoration(
        color:
            cardColor,

        borderRadius:
            BorderRadius.circular(
          20,
        ),

        boxShadow: [
          BoxShadow(
            color:
                Colors.black
                    .withValues(
              alpha:
                  0.04,
            ),

            blurRadius:
                20,

            offset:
                const Offset(
              0,
              7,
            ),
          ),
        ],
      ),

      child:
          Row(
        children: [
          Expanded(
            child:
                Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              mainAxisAlignment:
                  MainAxisAlignment.center,

              children: [
                Text(
                  title,

                  style:
                      const TextStyle(
                    fontSize:
                        15,

                    color:
                        greyText,

                    fontWeight:
                        FontWeight.w600,
                  ),
                ),

                const SizedBox(
                  height:
                      8,
                ),

                Text(
                  value,

                  style:
                      const TextStyle(
                    fontSize:
                        34,

                    fontWeight:
                        FontWeight.w800,

                    color:
                        darkColor,
                  ),
                ),
              ],
            ),
          ),

          Container(
            width:
                55,

            height:
                55,

            decoration:
                BoxDecoration(
              color:
                  yellowColor,

              borderRadius:
                  BorderRadius.circular(
                17,
              ),
            ),

            child:
                Icon(
              icon,

              color:
                  darkColor,

              size:
                  28,
            ),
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
  // ASSIGNMENT PROGRESS
  // =========================================================

  Widget _buildAssignmentProgress(
    List<
            QueryDocumentSnapshot<
                Map<String, dynamic>>>
        assignments,
  ) {
    return Container(
      width:
          double.infinity,

      constraints:
          const BoxConstraints(
        minHeight:
            330,
      ),

      padding:
          const EdgeInsets.all(
        30,
      ),

      decoration:
          BoxDecoration(
        color:
            cardColor,

        borderRadius:
            BorderRadius.circular(
          22,
        ),
      ),

      child:
          Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          Row(
            crossAxisAlignment:
                CrossAxisAlignment.start,

            children: [
              const Expanded(
                child:
                    Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [
                    Text(
                      'Assignment Progress',

                      style:
                          TextStyle(
                        fontSize:
                            22,

                        fontWeight:
                            FontWeight.w700,
                      ),
                    ),

                    SizedBox(
                      height:
                          5,
                    ),

                    Text(
                      'Track how close you are to finishing your active tasks.',

                      style:
                          TextStyle(
                        color:
                            greyText,

                        fontSize:
                            15,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(
                width:
                    15,
              ),

              ElevatedButton.icon(
                onPressed:
                    _openAddAssignmentPage,

                icon:
                    const Icon(
                  Icons.add,

                  size:
                      18,
                ),

                label:
                    const Text(
                  'Add Assignment',
                ),

                style:
                    ElevatedButton.styleFrom(
                  backgroundColor:
                      yellowColor,

                  foregroundColor:
                      darkColor,

                  elevation:
                      0,
                ),
              ),
            ],
          ),

          const SizedBox(
            height:
                25,
          ),

          if (assignments.isEmpty)
            _buildEmptyAssignments()
          else
            _buildAssignmentList(
              assignments,
            ),

          const SizedBox(
            height:
                20,
          ),

          SizedBox(
            width:
                double.infinity,

            child:
                OutlinedButton.icon(
              onPressed:
                  _openAssignmentManagement,

              icon:
                  const Icon(
                Icons.assignment_outlined,
              ),

              label:
                  const Text(
                'Assignment Management',
              ),

              style:
                  OutlinedButton.styleFrom(
                foregroundColor:
                    darkColor,

                padding:
                    const EdgeInsets.symmetric(
                  vertical:
                      15,
                ),

                side:
                    const BorderSide(
                  color:
                      yellowColor,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyAssignments() {
    return Center(
      child:
          Padding(
        padding:
            const EdgeInsets.symmetric(
          vertical:
              25,
        ),

        child:
            Column(
          children: [
            Container(
              width:
                  70,

              height:
                  70,

              decoration:
                  const BoxDecoration(
                color:
                    yellowColor,

                shape:
                    BoxShape.circle,
              ),

              child:
                  const Icon(
                Icons.assignment_outlined,

                size:
                    35,

                color:
                    darkColor,
              ),
            ),

            const SizedBox(
              height:
                  18,
            ),

            const Text(
              'No assignments yet',

              style:
                  TextStyle(
                fontSize:
                    19,

                fontWeight:
                    FontWeight.w700,

                color:
                    darkColor,
              ),
            ),

            const SizedBox(
              height:
                  5,
            ),

            const Text(
              'Add your first assignment to start tracking your progress.',

              textAlign:
                  TextAlign.center,

              style:
                  TextStyle(
                color:
                    greyText,
              ),
            ),

            const SizedBox(
              height:
                  20,
            ),

            ElevatedButton.icon(
              onPressed:
                  _openAddAssignmentPage,

              icon:
                  const Icon(
                Icons.add,
              ),

              label:
                  const Text(
                'Add Assignment',
              ),

              style:
                  ElevatedButton.styleFrom(
                backgroundColor:
                    yellowColor,

                foregroundColor:
                    darkColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAssignmentList(
    List<
            QueryDocumentSnapshot<
                Map<String, dynamic>>>
        assignments,
  ) {
    final List<
            QueryDocumentSnapshot<
                Map<String, dynamic>>>
        visibleAssignments =
        assignments
            .take(
              4,
            )
            .toList();

    return Column(
      children: [
        for (int index = 0;
            index <
                visibleAssignments
                    .length;
            index++) ...[
          _dashboardAssignmentCard(
            visibleAssignments[
                index],
          ),

          if (index !=
              visibleAssignments
                      .length -
                  1)
            const SizedBox(
              height:
                  15,
            ),
        ],
      ],
    );
  }

  Widget _dashboardAssignmentCard(
    QueryDocumentSnapshot<
            Map<String, dynamic>>
        document,
  ) {
    final Map<String, dynamic> data =
        document.data();

    final String title =
        (data['title'] ??
                'Untitled Assignment')
            .toString();

    final String courseCode =
        (data['courseCode'] ??
                '-')
            .toString();

    final String status =
        (data['status'] ??
                'Pending')
            .toString();

    final int progress =
        data['progress']
                is num
            ? (data['progress']
                    as num)
                .toInt()
            : 0;

    final Timestamp? deadline =
        data['deadline']
                is Timestamp
            ? data['deadline']
                as Timestamp
            : null;

    String deadlineText =
        'No deadline';

    if (deadline !=
        null) {
      final DateTime date =
          deadline.toDate();

      deadlineText =
          '${date.day.toString().padLeft(2, '0')}/'
          '${date.month.toString().padLeft(2, '0')}/'
          '${date.year}';
    }

    Color statusColor =
        const Color(
      0xFFF0F0F0,
    );

    if (status ==
        'In Progress') {
      statusColor =
          const Color(
        0xFFFFE8A3,
      );
    }

    if (status ==
        'Completed') {
      statusColor =
          const Color(
        0xFFD6F5E6,
      );
    }

    return InkWell(
      onTap:
          () {
        _openAssignmentDetail(
          document.id,
        );
      },

      borderRadius:
          BorderRadius.circular(
        16,
      ),

      child:
          Container(
        width:
            double.infinity,

        padding:
            const EdgeInsets.all(
          20,
        ),

        decoration:
            BoxDecoration(
          color:
              const Color(
            0xFFFFFBEC,
          ),

          borderRadius:
              BorderRadius.circular(
            16,
          ),

          border:
              Border.all(
            color:
                const Color(
              0xFFE9E5DB,
            ),
          ),
        ),

        child:
            Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,

          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(
                    horizontal:
                        10,

                    vertical:
                        6,
                  ),

                  decoration:
                      BoxDecoration(
                    color:
                        yellowColor,

                    borderRadius:
                        BorderRadius.circular(
                      20,
                    ),
                  ),

                  child:
                      Text(
                    courseCode,

                    style:
                        const TextStyle(
                      fontSize:
                          12,

                      fontWeight:
                          FontWeight.w700,

                      color:
                          darkColor,
                    ),
                  ),
                ),

                const SizedBox(
                  width:
                      8,
                ),

                Container(
                  padding:
                      const EdgeInsets.symmetric(
                    horizontal:
                        10,

                    vertical:
                        6,
                  ),

                  decoration:
                      BoxDecoration(
                    color:
                        statusColor,

                    borderRadius:
                        BorderRadius.circular(
                      20,
                    ),
                  ),

                  child:
                      Text(
                    status,

                    style:
                        const TextStyle(
                      fontSize:
                          12,

                      fontWeight:
                          FontWeight.w700,

                      color:
                          darkColor,
                    ),
                  ),
                ),

                const Spacer(),

                const Icon(
                  Icons.calendar_today_outlined,

                  size:
                      15,

                  color:
                      greyText,
                ),

                const SizedBox(
                  width:
                      5,
                ),

                Text(
                  deadlineText,

                  style:
                      const TextStyle(
                    fontSize:
                        12,

                    color:
                        greyText,
                  ),
                ),
              ],
            ),

            const SizedBox(
              height:
                  14,
            ),

            Text(
              title,

              style:
                  const TextStyle(
                fontSize:
                    17,

                fontWeight:
                    FontWeight.w700,

                color:
                    darkColor,
              ),
            ),

            const SizedBox(
              height:
                  15,
            ),

            Row(
              mainAxisAlignment:
                  MainAxisAlignment
                      .spaceBetween,

              children: [
                const Text(
                  'Progress',

                  style:
                      TextStyle(
                    fontSize:
                        12,

                    color:
                        greyText,
                  ),
                ),

                Text(
                  '$progress%',

                  style:
                      const TextStyle(
                    fontWeight:
                        FontWeight.w700,

                    color:
                        darkColor,
                  ),
                ),
              ],
            ),

            const SizedBox(
              height:
                  7,
            ),

            LinearProgressIndicator(
              value:
                  progress /
                      100,

              minHeight:
                  8,

              borderRadius:
                  BorderRadius.circular(
                20,
              ),

              backgroundColor:
                  const Color(
                0xFFEAE7DF,
              ),

              color:
                  progress >=
                          100
                      ? Colors.green
                      : yellowColor,
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // GAMIFICATION
  // =========================================================

  Widget _buildGamification() {
    return Container(
      width:
          double.infinity,

      padding:
          const EdgeInsets.all(
        30,
      ),

      decoration:
          BoxDecoration(
        color:
            cardColor,

        borderRadius:
            BorderRadius.circular(
          22,
        ),
      ),

      child:
          Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          const Text(
            'Gamification',

            style:
                TextStyle(
              fontSize:
                  22,

              fontWeight:
                  FontWeight.w700,
            ),
          ),

          const SizedBox(
            height:
                5,
          ),

          const Text(
            'Your points, rank, and achievements.',

            style:
                TextStyle(
              color:
                  greyText,
            ),
          ),

          const SizedBox(
            height:
                25,
          ),

          // Level card (tap to see all levels)
          LevelProgressCard(
            points:
                _points,
          ),

          const SizedBox(
            height:
                15,
          ),

          Row(
            children: [
              Expanded(
                child:
                    _gameCard(
                  icon:
                      Icons.emoji_events_outlined,

                  value:
                      '$_points',

                  label:
                      'Points',

                  subtitle:
                      _pointsToday == 0
                          ? null
                          : _pointsToday > 0
                              ? '+$_pointsToday today'
                              : '$_pointsToday today',
                ),
              ),

              const SizedBox(
                width:
                    15,
              ),

              Expanded(
                child:
                    _buildRankingCard(),
              ),
            ],
          ),

          const SizedBox(
            height:
                25,
          ),

          // =================================================
          // YOUR STATS (users/{uid}.stats)
          // =================================================

          _buildYourStats(),

          const SizedBox(
            height:
                25,
          ),

          // =================================================
          // WEEKLY CHALLENGES (lib/data/weekly_challenges.dart)
          // =================================================

          WeeklyChallengesCard(
            userData:
                _userData,
          ),

          const SizedBox(
            height:
                25,
          ),

          // =================================================
          // ACHIEVEMENTS PREVIEW (lib/data/achievements.dart)
          // =================================================

          _buildAchievementsPreview(),

          const SizedBox(
            height:
                25,
          ),

          SizedBox(
            width:
                double.infinity,

            child:
                ElevatedButton.icon(
              onPressed:
                  _openLeaderboard,

              icon:
                  const Icon(
                Icons.leaderboard_outlined,
              ),

              label:
                  const Text(
                'View Leaderboard',
              ),

              style:
                  ElevatedButton.styleFrom(
                backgroundColor:
                    yellowColor,

                foregroundColor:
                    darkColor,

                padding:
                    const EdgeInsets.symmetric(
                  vertical:
                      15,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // YOUR STATS
  // =========================================================

  int _statValue(
    String key,
  ) {
    final dynamic value =
        _stats[key];

    return value is num
        ? value.toInt()
        : 0;
  }

  Widget _buildYourStats() {
    final int longest =
        _statValue(
      'longestStreak',
    );

    final List<Widget> tiles = [
      _statTile(
        emoji: '✅',
        value:
            _statValue('completedAssignments'),
        label: 'Completed',
      ),
      _statTile(
        emoji: '🚀',
        value:
            _statValue('earlyCompletions'),
        label: 'Early',
      ),
      _statTile(
        emoji: '⏰',
        value:
            _statValue('onTimeCompletions'),
        label: 'On time',
      ),
      _statTile(
        emoji: '🐢',
        value:
            _statValue('lateCompletions'),
        label: 'Late',
      ),
      _statTile(
        emoji: '🔥',
        value:
            _statValue('currentStreak'),
        label: 'Day streak',
        tooltip:
            'Best streak: $longest day${longest == 1 ? '' : 's'}',
      ),
      _statTile(
        emoji: '🏆',
        value:
            _statValue('weeklyGoalsCompleted'),
        label: 'Weekly goals',
        tooltip:
            'Weeks you reached your weekly goal',
      ),
    ];

    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,

      children: [
        const Text(
          'Your Stats',

          style:
              TextStyle(
            fontSize:
                17,

            fontWeight:
                FontWeight.w700,
          ),
        ),

        const SizedBox(
          height:
              12,
        ),

        // 3 tiles per row
        for (int row = 0;
            row < 2;
            row++) ...[
          Row(
            children: [
              for (int column = 0;
                  column < 3;
                  column++) ...[
                Expanded(
                  child:
                      tiles[row * 3 +
                          column],
                ),

                if (column < 2)
                  const SizedBox(
                    width:
                        10,
                  ),
              ],
            ],
          ),

          if (row == 0)
            const SizedBox(
              height:
                  10,
            ),
        ],
      ],
    );
  }

  Widget _statTile({
    required String emoji,
    required int value,
    required String label,
    String? tooltip,
  }) {
    final Widget tile =
        Container(
      padding:
          const EdgeInsets.symmetric(
        vertical:
            12,

        horizontal:
            6,
      ),

      decoration:
          BoxDecoration(
        color:
            const Color(
          0xFFF8F6EE,
        ),

        borderRadius:
            BorderRadius.circular(
          14,
        ),
      ),

      child:
          Column(
        children: [
          Text(
            emoji,

            style:
                const TextStyle(
              fontSize:
                  16,
            ),
          ),

          const SizedBox(
            height:
                4,
          ),

          Text(
            '$value',

            style:
                const TextStyle(
              fontSize:
                  18,

              fontWeight:
                  FontWeight.w800,

              color:
                  darkColor,
            ),
          ),

          Text(
            label,

            maxLines:
                1,

            overflow:
                TextOverflow.ellipsis,

            style:
                const TextStyle(
              fontSize:
                  11,

              color:
                  greyText,
            ),
          ),
        ],
      ),
    );

    if (tooltip == null) {
      return tile;
    }

    return Tooltip(
      message:
          tooltip,

      child:
          tile,
    );
  }

  // =========================================================
  // RANKING CARD (live Top 15)
  // =========================================================

  Widget _buildRankingCard() {
    return StreamBuilder<
        QuerySnapshot<Map<String, dynamic>>>(
      stream:
          _leaderboardStream,
      builder: (
        context,
        snapshot,
      ) {
        final List<LeaderboardEntry> entries =
            snapshot.hasData
                ? rankLeaderboard(
                    snapshot.data!.docs,
                  )
                : [];

        final LeaderboardEntry? me =
            findMyEntry(
          entries,
        );

        final int needed =
            pointsToEnterTop(
          entries,
          _points,
        );

        return _gameCard(
          icon:
              Icons.workspace_premium_outlined,

          value: me == null
              ? '–'
              : '#${me.rank}',

          label:
              'Ranking',

          subtitle: me != null
              ? 'In the Top 15 🎉'
              : needed > 0
                  ? '$needed pts to Top 15'
                  : null,

          subtitlePositive:
              me != null,

          onTap:
              _openLeaderboard,
        );
      },
    );
  }

  // =========================================================
  // ACHIEVEMENTS PREVIEW (3 closest achievements)
  // =========================================================

  Widget _buildAchievementsPreview() {
    final List<AchievementProgress> progress =
        achievementProgressForUser(
      _userData,
    );

    final int unlocked =
        progress
            .where(
              (item) => item.unlocked,
            )
            .length;

    final List<AchievementProgress> next =
        nextAchievements(
      progress,
    );

    // Newest unlocked achievement (with a Share button).
    final List<AchievementProgress> unlockedList =
        recentUnlocks(
      progress,
    );

    final AchievementProgress? latest =
        unlockedList.isEmpty
            ? null
            : unlockedList.first;

    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,

      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Achievements',

                style:
                    TextStyle(
                  fontSize:
                      17,

                  fontWeight:
                      FontWeight.w700,
                ),
              ),
            ),

            Container(
              padding:
                  const EdgeInsets.symmetric(
                horizontal:
                    10,

                vertical:
                    4,
              ),

              decoration:
                  BoxDecoration(
                color:
                    softYellow,

                borderRadius:
                    BorderRadius.circular(
                  20,
                ),
              ),

              child:
                  Text(
                '$unlocked / ${progress.length} unlocked',

                style:
                    const TextStyle(
                  fontSize:
                      12,

                  fontWeight:
                      FontWeight.w700,

                  color:
                      darkColor,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(
          height:
              12,
        ),

        if (latest != null)
          Container(
            margin:
                const EdgeInsets.only(
              bottom:
                  12,
            ),

            padding:
                const EdgeInsets.all(
              12,
            ),

            decoration:
                BoxDecoration(
              color:
                  softYellow,

              borderRadius:
                  BorderRadius.circular(
                14,
              ),
            ),

            child:
                Row(
              children: [
                AchievementBadge(
                  achievement:
                      latest.achievement,

                  unlocked:
                      true,

                  size:
                      42,
                ),

                const SizedBox(
                  width:
                      12,
                ),

                Expanded(
                  child:
                      Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,

                    children: [
                      const Text(
                        'LATEST UNLOCK',

                        style:
                            TextStyle(
                          fontSize:
                              10,

                          fontWeight:
                              FontWeight.w800,

                          letterSpacing:
                              0.6,

                          color:
                              greyText,
                        ),
                      ),

                      Text(
                        latest.achievement.name,

                        maxLines:
                            1,

                        overflow:
                            TextOverflow.ellipsis,

                        style:
                            const TextStyle(
                          fontWeight:
                              FontWeight.w800,

                          color:
                              darkColor,
                        ),
                      ),
                    ],
                  ),
                ),

                ElevatedButton.icon(
                  onPressed: () {
                    showShareAchievementDialog(
                      context,
                      achievement:
                          latest.achievement,
                      unlockedAt:
                          latest.unlockedAt,
                    );
                  },

                  icon:
                      const Icon(
                    Icons.share_rounded,

                    size:
                        16,
                  ),

                  label:
                      const Text(
                    'Share',
                  ),

                  style:
                      ElevatedButton.styleFrom(
                    backgroundColor:
                        darkColor,

                    foregroundColor:
                        Colors.white,

                    elevation:
                        0,
                  ),
                ),
              ],
            ),
          ),

        if (next.isEmpty)
          const Text(
            'You unlocked every achievement! 👑',

            style:
                TextStyle(
              color:
                  greyText,
            ),
          )
        else
          for (final AchievementProgress item
              in next)
            Padding(
              padding:
                  const EdgeInsets.only(
                bottom:
                    10,
              ),

              child:
                  Container(
                padding:
                    const EdgeInsets.all(
                  12,
                ),

                decoration:
                    BoxDecoration(
                  color:
                      const Color(
                    0xFFF8F6EE,
                  ),

                  borderRadius:
                      BorderRadius.circular(
                    14,
                  ),
                ),

                child:
                    Row(
                  children: [
                    AchievementBadge(
                      achievement:
                          item.achievement,

                      unlocked:
                          false,

                      size:
                          42,
                    ),

                    const SizedBox(
                      width:
                          12,
                    ),

                    Expanded(
                      child:
                          Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,

                        children: [
                          Row(
                            children: [
                              Flexible(
                                child:
                                    Text(
                                  item.achievement.name,

                                  overflow:
                                      TextOverflow.ellipsis,

                                  style:
                                      const TextStyle(
                                    fontWeight:
                                        FontWeight.w700,

                                    color:
                                        darkColor,
                                  ),
                                ),
                              ),

                              const SizedBox(
                                width:
                                    6,
                              ),

                              RarityChip(
                                rarity:
                                    item.achievement.rarity,

                                small:
                                    true,
                              ),
                            ],
                          ),

                          Text(
                            item.achievement.description,

                            maxLines:
                                1,

                            overflow:
                                TextOverflow.ellipsis,

                            style:
                                const TextStyle(
                              fontSize:
                                  11,

                              color:
                                  greyText,
                            ),
                          ),

                          const SizedBox(
                            height:
                                6,
                          ),

                          ClipRRect(
                            borderRadius:
                                BorderRadius.circular(
                              10,
                            ),

                            child:
                                LinearProgressIndicator(
                              value:
                                  item.fraction,

                              minHeight:
                                  6,

                              backgroundColor:
                                  const Color(
                                0xFFEAE7DF,
                              ),

                              color:
                                  yellowColor,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(
                      width:
                          10,
                    ),

                    Text(
                      item.progressText,

                      style:
                          const TextStyle(
                        fontSize:
                            11,

                        fontWeight:
                            FontWeight.w700,

                        color:
                            greyText,
                      ),
                    ),
                  ],
                ),
              ),
            ),

        Align(
          alignment:
              Alignment.centerRight,

          child:
              TextButton.icon(
            onPressed:
                _openAchievements,

            icon:
                const Icon(
              Icons.arrow_forward_rounded,

              size:
                  18,
            ),

            label:
                const Text(
              'Open Achievement Library',
            ),

            style:
                TextButton.styleFrom(
              foregroundColor:
                  darkColor,
            ),
          ),
        ),
      ],
    );
  }

  Widget _gameCard({
    required IconData icon,
    required String value,
    required String label,
    String? subtitle,
    bool? subtitlePositive,
    VoidCallback? onTap,
  }) {
    // Green chip for good news (e.g. "+30 today").
    final bool positive =
        subtitlePositive ??
            (subtitle?.startsWith('+') ?? false);

    final Widget card = Container(
      constraints:
          const BoxConstraints(
        minHeight:
            125,
      ),

      padding:
          const EdgeInsets.symmetric(
        vertical: 14,
      ),

      decoration:
          BoxDecoration(
        color:
            const Color.fromARGB(
          255,
          250,
          249,
          210,
        ),

        borderRadius:
            BorderRadius.circular(
          20,
        ),
      ),

      child:
          Column(
        mainAxisAlignment:
            MainAxisAlignment.center,

        children: [
          Icon(
            icon,

            size:
                28,

            color:
                darkColor,
          ),

          const SizedBox(
            height:
                8,
          ),

          Text(
            value,

            style:
                const TextStyle(
              fontSize:
                  28,

              fontWeight:
                  FontWeight.w800,
            ),
          ),

          Text(
            label,

            style:
                const TextStyle(
              color:
                  greyText,
            ),
          ),

          // e.g. "+30 today" (small chip)
          if (subtitle != null) ...[
            const SizedBox(
              height: 5,
            ),

            Container(
              padding:
                  const EdgeInsets.symmetric(
                horizontal: 7,
                vertical: 2,
              ),
              decoration:
                  BoxDecoration(
                color:
                    positive
                        ? const Color(
                            0xFFD6F5E6,
                          )
                        : const Color(
                            0xFFF0F0F0,
                          ),
                borderRadius:
                    BorderRadius.circular(
                  20,
                ),
              ),
              child: Text(
                subtitle,
                style:
                    TextStyle(
                  fontSize: 10.5,
                  fontWeight:
                      FontWeight.w600,
                  color:
                      positive
                          ? const Color(
                              0xFF067647,
                            )
                          : greyText,
                ),
              ),
            ),
          ],
        ],
      ),
    );

    if (onTap == null) {
      return card;
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius:
            BorderRadius.circular(
          20,
        ),
        child: card,
      ),
    );
  }

  // =========================================================
  // BOTTOM SECTION
  // =========================================================

  Widget _buildBottomSection(
    double width,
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
                _buildNotifications(),
          ),

          const SizedBox(
            width:
                25,
          ),

          Expanded(
            child:
                _buildQuickActions(),
          ),
        ],
      );
    }

    return Column(
      children: [
        _buildNotifications(),

        const SizedBox(
          height:
              25,
        ),

        _buildQuickActions(),
      ],
    );
  }

  // =========================================================
  // NOTIFICATIONS
  // =========================================================
  //
  // Shows the SAME live notifications as the bell
  // (lib/widgets/jimmy_notifications.dart):
  // overdue, due soon, daily motivation and recent points.
  // =========================================================

  Widget _buildNotifications() {
    return JimmyNotificationsBuilder(
      builder: (
        context,
        data,
      ) {
        // Show up to 4 here. "View all" opens the bell panel.
        final List<JimmyNotification> preview =
            data.items
                .take(
                  4,
                )
                .toList();

        return Container(
          width:
              double.infinity,

          padding:
              const EdgeInsets.all(
            30,
          ),

          decoration:
              BoxDecoration(
            color:
                cardColor,

            borderRadius:
                BorderRadius.circular(
              22,
            ),
          ),

          child:
              Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,

            children: [
              Row(
                children: [
                  const Text(
                    'Notifications',

                    style:
                        TextStyle(
                      fontSize:
                          22,

                      fontWeight:
                          FontWeight.w700,
                    ),
                  ),

                  // "3 new" chip
                  if (data.unreadCount >
                      0) ...[
                    const SizedBox(
                      width:
                          10,
                    ),

                    Container(
                      padding:
                          const EdgeInsets.symmetric(
                        horizontal:
                            10,

                        vertical:
                            4,
                      ),

                      decoration:
                          BoxDecoration(
                        color:
                            const Color(
                          0xFFE5484D,
                        ),

                        borderRadius:
                            BorderRadius.circular(
                          20,
                        ),
                      ),

                      child:
                          Text(
                        '${data.unreadCount} new',

                        style:
                            const TextStyle(
                          color:
                              Colors.white,

                          fontSize:
                              12,

                          fontWeight:
                              FontWeight.w700,
                        ),
                      ),
                    ),
                  ],

                  const Spacer(),

                  if (data.items.length >
                      preview.length)
                    TextButton(
                      onPressed:
                          () {
                        showNotificationsPanel(
                          context,

                          previousLastSeen:
                              data.lastSeen,
                        );
                      },

                      style:
                          TextButton.styleFrom(
                        foregroundColor:
                            darkColor,
                      ),

                      child:
                          Text(
                        'View all (${data.items.length})',

                        style:
                            const TextStyle(
                          fontWeight:
                              FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),

              const SizedBox(
                height:
                    8,
              ),

              const Text(
                'Reminders and updates to keep you on track.',

                style:
                    TextStyle(
                  color:
                      greyText,
                ),
              ),

              const SizedBox(
                height:
                    20,
              ),

              if (preview.isEmpty) ...[
                const SizedBox(
                  height:
                      15,
                ),

                const Center(
                  child:
                      Text(
                    'No notifications yet.',

                    style:
                        TextStyle(
                      color:
                          greyText,
                    ),
                  ),
                ),

                const SizedBox(
                  height:
                      30,
                ),
              ] else
                Container(
                  decoration:
                      BoxDecoration(
                    border:
                        Border.all(
                      color:
                          const Color(
                        0xFFEFEBE0,
                      ),
                    ),

                    borderRadius:
                        BorderRadius.circular(
                      14,
                    ),
                  ),

                  clipBehavior:
                      Clip.antiAlias,

                  child:
                      Column(
                    children: [
                      for (int i = 0;
                          i <
                              preview.length;
                          i++) ...[
                        NotificationTile(
                          item:
                              preview[i],

                          isNew:
                              data.isNew(
                            preview[i],
                          ),

                          onTap:
                              preview[i].assignmentId ==
                                      null
                                  ? null
                                  : () {
                                      _openAssignmentDetail(
                                        preview[i]
                                            .assignmentId!,
                                      );
                                    },
                        ),

                        if (i <
                            preview.length -
                                1)
                          const Divider(
                            height:
                                1,
                          ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  // =========================================================
  // QUICK ACTIONS
  // =========================================================

  Widget _buildQuickActions() {
    return Container(
      width:
          double.infinity,

      padding:
          const EdgeInsets.all(
        30,
      ),

      decoration:
          BoxDecoration(
        color:
            cardColor,

        borderRadius:
            BorderRadius.circular(
          22,
        ),
      ),

      child:
          Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          const Text(
            'Quick Actions',

            style:
                TextStyle(
              fontSize:
                  22,

              fontWeight:
                  FontWeight.w700,
            ),
          ),

          const SizedBox(
            height:
                8,
          ),

          const Text(
            'Jump to common tasks.',

            style:
                TextStyle(
              color:
                  greyText,
            ),
          ),

          const SizedBox(
            height:
                25,
          ),

          _quickButton(
            icon:
                Icons.add_task,

            label:
                'Add Assignment',

            primary:
                true,

            onPressed:
                _openAddAssignmentPage,
          ),

          const SizedBox(
            height:
                12,
          ),

          _quickButton(
            icon:
                Icons.assignment_outlined,

            label:
                'Assignment Management',

            onPressed:
                _openAssignmentManagement,
          ),

          const SizedBox(
            height:
                12,
          ),

          _quickButton(
            icon:
                Icons.leaderboard_outlined,

            label:
                'Leaderboard',

            onPressed:
                _openLeaderboard,
          ),

          const SizedBox(
            height:
                12,
          ),

          _quickButton(
            icon:
                Icons.emoji_events_outlined,

            label:
                'Achievements',

            onPressed:
                _openAchievements,
          ),

          const SizedBox(
            height:
                12,
          ),

          _quickButton(
            icon:
                Icons.menu_book_outlined,

            label:
                'My Journal',

            onPressed:
                _openJournal,
          ),

          const SizedBox(
            height:
                12,
          ),

          _quickButton(
            icon:
                Icons.settings_outlined,

            label:
                'Settings',

            onPressed:
                _openSettings,
          ),
        ],
      ),
    );
  }

  Widget _quickButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
    bool primary = false,
  }) {
    return SizedBox(
      width:
          double.infinity,

      height:
          50,

      child:
          OutlinedButton.icon(
        onPressed:
            onPressed,

        icon:
            Icon(
          icon,
        ),

        label:
            Text(
          label,
        ),

        style:
            OutlinedButton.styleFrom(
          alignment:
              Alignment.centerLeft,

          backgroundColor:
              softYellow,

          foregroundColor:
              darkColor,

          side:
              const BorderSide(
            color:
                yellowColor,
          ),

          shape:
              RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(
              13,
            ),
          ),
        ),
      ),
    );
  }
}