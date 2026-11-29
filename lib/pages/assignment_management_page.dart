import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../data/user_stats.dart';
import '../widgets/jimmy_top_bar.dart';

import 'add_assignment_page.dart';
import 'assignment_detail_page.dart';

class AssignmentManagementPage extends StatefulWidget {
  const AssignmentManagementPage({
    super.key,
  });

  @override
  State<AssignmentManagementPage> createState() =>
      _AssignmentManagementPageState();
}

class _AssignmentManagementPageState
    extends State<AssignmentManagementPage> {
  // =========================================================
  // COLORS
  // =========================================================

  static const Color backgroundColor =
      Color.fromARGB(255, 255, 237, 182);

  static const Color cardColor = Colors.white;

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

  // =========================================================
  // STATE
  // =========================================================

  bool _showCalendar = false;

  String _selectedFilter = 'All';

  String _searchText = '';

  final TextEditingController _searchController =
      TextEditingController();

  Timer? _searchDebounce;

  Stream<QuerySnapshot<Map<String, dynamic>>>?
      _assignmentStream;

  // Weekly goal from Settings (users/{uid}.settings.weeklyGoal).
  // Default is 4 if the user has never saved Settings.
  int _weeklyTarget = 4;

  StreamSubscription<
          DocumentSnapshot<Map<String, dynamic>>>?
      _settingsSubscription;

  // Default view from Settings (users/{uid}.settings.defaultView).
  // Only applied ONCE when the page opens, so the List/Calendar
  // toggle still works normally after that.
  bool _defaultViewApplied = false;

  // Streak + weekly goal history (lib/data/user_stats.dart)
  List<String> _activityDays = [];

  List<String> _achievedWeeks = [];

  final GlobalKey _selectedTasksKey =
      GlobalKey();

  DateTime _focusedMonth =
      DateTime(
    DateTime.now().year,
    DateTime.now().month,
  );

  DateTime _selectedCalendarDate =
      DateTime(
    DateTime.now().year,
    DateTime.now().month,
    DateTime.now().day,
  );

  // =========================================================
  // INIT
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
                isEqualTo: currentUser.uid,
              )
              .snapshots();

      _listenToUserSettings(
        currentUser.uid,
      );
    }
  }

  // =========================================================
  // SETTINGS: WEEKLY GOAL + DEFAULT VIEW
  // =========================================================

  void _listenToUserSettings(
    String uid,
  ) {
    _settingsSubscription =
        FirebaseFirestore.instance
            .collection(
              'users',
            )
            .doc(
              uid,
            )
            .snapshots()
            .listen(
      (snapshot) {
        final Map<String, dynamic>? data =
            snapshot.data();

        final dynamic settings =
            data?['settings'];

        int goal = 4;

        if (settings is Map &&
            settings['weeklyGoal'] is num) {
          goal =
              (settings['weeklyGoal'] as num)
                  .toInt();
        }

        // Avoid 0 or negative target
        // (progress bar divides by target).
        if (goal < 1) {
          goal = 1;
        }

        if (!mounted) {
          return;
        }

        // Default view is only applied the first time.
        final bool applyDefaultView =
            !_defaultViewApplied;

        bool openCalendar = _showCalendar;

        if (applyDefaultView) {
          final String defaultView =
              settings is Map
                  ? (settings['defaultView'] ??
                          'List')
                      .toString()
                  : 'List';

          openCalendar =
              defaultView.toLowerCase() ==
                  'calendar';
        }

        final List<String> activityDays =
            readStringList(
          data?['activityDays'],
        );

        final List<String> achievedWeeks =
            readStringList(
          data?['weeklyGoalAchievedWeeks'],
        );

        if (goal == _weeklyTarget &&
            openCalendar == _showCalendar &&
            _defaultViewApplied &&
            activityDays.join(',') ==
                _activityDays.join(',') &&
            achievedWeeks.join(',') ==
                _achievedWeeks.join(',')) {
          return;
        }

        setState(() {
          _weeklyTarget = goal;
          _showCalendar = openCalendar;
          _defaultViewApplied = true;
          _activityDays = activityDays;
          _achievedWeeks = achievedWeeks;
        });
      },
      onError: (error) {
        debugPrint(
          'User settings load error: $error',
        );
      },
    );
  }

  // =========================================================
  // SEARCH
  // =========================================================

  void _onSearchChanged(
    String value,
  ) {
    // Update X button immediately.
    setState(() {});

    // Cancel previous search timer.
    _searchDebounce?.cancel();

    // Wait a short moment before filtering.
    // This makes the search feel smoother.
    _searchDebounce =
        Timer(
      const Duration(
        milliseconds: 180,
      ),
      () {
        if (!mounted) {
          return;
        }

        setState(() {
          _searchText =
              value
                  .trim()
                  .toLowerCase();
        });
      },
    );
  }

  void _submitSearch() {
    _searchDebounce?.cancel();

    setState(() {
      _searchText =
          _searchController.text
              .trim()
              .toLowerCase();
    });
  }

  void _clearSearch() {
    _searchDebounce?.cancel();

    _searchController.clear();

    setState(() {
      _searchText = '';
    });
  }

  // =========================================================
  // NAVIGATION
  // =========================================================

  void _openAddAssignmentPage() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            const AddAssignmentPage(),
      ),
    );
  }

  void _viewAssignment(
    QueryDocumentSnapshot<Map<String, dynamic>>
        document,
  ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            AssignmentDetailPage(
          assignmentId: document.id,
        ),
      ),
    );
  }

  void _editAssignment(
    QueryDocumentSnapshot<Map<String, dynamic>>
        document,
  ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            AddAssignmentPage(
          assignmentId: document.id,
          initialData: document.data(),
        ),
      ),
    );
  }

  // =========================================================
  // DELETE
  // =========================================================

  Future<void> _deleteAssignment(
    QueryDocumentSnapshot<Map<String, dynamic>>
        document,
  ) async {
    final Map<String, dynamic> data =
        document.data();

    final String title =
        (data['title'] ?? 'this assignment')
            .toString();

    // Points this assignment has earned (removed on delete).
    final int pointsEarned =
        data['pointsEarned'] is num
            ? (data['pointsEarned'] as num)
                .toInt()
            : 0;

    final String pointsNote =
        pointsEarned > 0
            ? '\n\n⭐ This assignment earned $pointsEarned points. '
                'Deleting it will remove these points.'
            : '';

    final bool? confirmed =
        await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text(
            'Delete Assignment',
          ),
          content: Text(
            'Are you sure you want to delete "$title"?\n\n'
            'All progress history for this assignment will also be deleted.'
            '$pointsNote',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(
                  context,
                  false,
                );
              },
              child: const Text(
                'Cancel',
              ),
            ),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(
                  context,
                  true,
                );
              },
              icon: const Icon(
                Icons.delete_outline,
              ),
              label: const Text(
                'Delete',
              ),
              style:
                  ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    try {
      final DocumentReference<
              Map<String, dynamic>>
          assignmentRef =
          FirebaseFirestore.instance
              .collection(
                'assignments',
              )
              .doc(
                document.id,
              );

      final QuerySnapshot<
              Map<String, dynamic>>
          updates =
          await assignmentRef
              .collection(
                'updates',
              )
              .get();

      for (final update in updates.docs) {
        await update.reference.delete();
      }

      // Delete the assignment AND remove its points together.
      final WriteBatch batch =
          FirebaseFirestore.instance
              .batch();

      batch.delete(
        assignmentRef,
      );

      final User? currentUser =
          FirebaseAuth.instance
              .currentUser;

      if (pointsEarned > 0 &&
          currentUser != null) {
        final DocumentReference<
                Map<String, dynamic>>
            userRef =
            FirebaseFirestore.instance
                .collection(
                  'users',
                )
                .doc(
                  currentUser.uid,
                );

        batch.set(
          userRef,
          {
            'points':
                FieldValue.increment(
              -pointsEarned,
            ),
          },
          SetOptions(
            merge: true,
          ),
        );

        batch.set(
          userRef
              .collection(
                'pointHistory',
              )
              .doc(),
          {
            'points':
                -pointsEarned,

            'reason':
                'Assignment deleted',

            'type':
                'assignment_deleted',

            'assignmentId':
                document.id,

            'assignmentTitle':
                title,

            'userId':
                currentUser.uid,

            'createdAt':
                FieldValue
                    .serverTimestamp(),
          },
        );
      }

      await batch.commit();

      // Recalculate statistics (runs in the background).
      refreshUserStats();

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content: Text(
            pointsEarned > 0
                ? '"$title" deleted. $pointsEarned points removed.'
                : '"$title" deleted successfully.',
          ),
        ),
      );
    } on FirebaseException catch (e) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content: Text(
            'Firebase error: ${e.message ?? e.code}',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Failed to delete assignment.',
          ),
        ),
      );
    }
  }

  // =========================================================
  // DATE
  // =========================================================

  String _formatDate(
    Timestamp? timestamp,
  ) {
    if (timestamp == null) {
      return '-';
    }

    final DateTime date =
        timestamp.toDate();

    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  String _monthName(
    int month,
  ) {
    const List<String> months = [
      'JAN',
      'FEB',
      'MAR',
      'APR',
      'MAY',
      'JUN',
      'JUL',
      'AUG',
      'SEP',
      'OCT',
      'NOV',
      'DEC',
    ];

    return months[month - 1];
  }

  String _calendarMonthName(
    int month,
  ) {
    const List<String> months = [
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

    return months[month - 1];
  }

  bool _sameDate(
    DateTime a,
    DateTime b,
  ) {
    return a.year == b.year &&
        a.month == b.month &&
        a.day == b.day;
  }

  String _deadlineMessage(
    Timestamp? timestamp,
  ) {
    if (timestamp == null) {
      return '';
    }

    final DateTime date =
        timestamp.toDate();

    final DateTime now =
        DateTime.now();

    final DateTime today =
        DateTime(
      now.year,
      now.month,
      now.day,
    );

    final DateTime deadline =
        DateTime(
      date.year,
      date.month,
      date.day,
    );

    final int difference =
        deadline
            .difference(
              today,
            )
            .inDays;

    if (difference == 0) {
      return 'Due today';
    }

    if (difference == 1) {
      return 'Tomorrow';
    }

    if (difference > 1) {
      return 'in $difference days';
    }

    return '${difference.abs()} days overdue';
  }

  Color _deadlineColor(
    Timestamp? timestamp,
    String status,
  ) {
    if (status == 'Completed') {
      return Colors.green;
    }

    if (timestamp == null) {
      return greyText;
    }

    final DateTime date =
        timestamp.toDate();

    final DateTime now =
        DateTime.now();

    final DateTime today =
        DateTime(
      now.year,
      now.month,
      now.day,
    );

    final DateTime deadline =
        DateTime(
      date.year,
      date.month,
      date.day,
    );

    final int difference =
        deadline
            .difference(
              today,
            )
            .inDays;

    if (difference <= 0) {
      return Colors.red;
    }

    if (difference <= 3) {
      return Colors.orange;
    }

    return greyText;
  }

  // =========================================================
  // WEEKLY GOAL
  // =========================================================

  int _completedThisWeek(
    List<
            QueryDocumentSnapshot<
                Map<String, dynamic>>>
        assignments,
  ) {
    final DateTime now =
        DateTime.now();

    final DateTime today =
        DateTime(
      now.year,
      now.month,
      now.day,
    );

    final DateTime monday =
        today.subtract(
      Duration(
        days: today.weekday - 1,
      ),
    );

    final DateTime nextMonday =
        monday.add(
      const Duration(
        days: 7,
      ),
    );

    int total = 0;

    for (final assignment
        in assignments) {
      final dynamic value =
          assignment.data()['completedAt'];

      if (value is Timestamp) {
        final DateTime completed =
            value.toDate();

        if (!completed.isBefore(
              monday,
            ) &&
            completed.isBefore(
              nextMonday,
            )) {
          total++;
        }
      }
    }

    return total;
  }

  // =========================================================
  // STREAK
  // =========================================================

  // Streak based on ACTIVE DAYS (progress went up),
  // see lib/data/user_stats.dart.
  StreakResult _calculateStreak(
    List<
            QueryDocumentSnapshot<
                Map<String, dynamic>>>
        assignments,
  ) {
    return calculateStreak(
      collectActiveDays(
        activityDays:
            _activityDays,
        assignments: assignments
            .map(
              (document) =>
                  document.data(),
            )
            .toList(),
      ),
    );
  }

  // =========================================================
  // FILTER
  // =========================================================

  bool _matchesCurrentFilter(
    QueryDocumentSnapshot<Map<String, dynamic>>
        document,
  ) {
    final Map<String, dynamic> data =
        document.data();

    final String title =
        (data['title'] ?? '')
            .toString()
            .toLowerCase();

    final String courseCode =
        (data['courseCode'] ?? '')
            .toString()
            .toLowerCase();

    final String search =
        _searchText
            .trim()
            .toLowerCase();

    final bool matchesSearch =
        search.isEmpty ||
            title.contains(
              search,
            ) ||
            courseCode.contains(
              search,
            );

    if (!matchesSearch) {
      return false;
    }

    if (_selectedFilter ==
        'Completed') {
      return data['status'] ==
          'Completed';
    }

    if (_selectedFilter ==
        'High priority') {
      return data['priority'] ==
          'High';
    }

    if (_selectedFilter ==
        'Overdue') {
      final Timestamp? deadline =
          data['deadline']
              as Timestamp?;

      if (deadline == null) {
        return false;
      }

      final DateTime now =
          DateTime.now();

      final DateTime today =
          DateTime(
        now.year,
        now.month,
        now.day,
      );

      final DateTime raw =
          deadline.toDate();

      final DateTime date =
          DateTime(
        raw.year,
        raw.month,
        raw.day,
      );

      return date.isBefore(
            today,
          ) &&
          data['status'] !=
              'Completed';
    }

    if (_selectedFilter ==
        'This week') {
      final Timestamp? deadline =
          data['deadline']
              as Timestamp?;

      if (deadline == null) {
        return false;
      }

      final DateTime now =
          DateTime.now();

      final DateTime today =
          DateTime(
        now.year,
        now.month,
        now.day,
      );

      final DateTime sevenDays =
          today.add(
        const Duration(
          days: 7,
        ),
      );

      final DateTime raw =
          deadline.toDate();

      final DateTime date =
          DateTime(
        raw.year,
        raw.month,
        raw.day,
      );

      return !date.isBefore(
            today,
          ) &&
          !date.isAfter(
            sevenDays,
          );
    }

    return true;
  }

  // =========================================================
  // DISPOSE
  // =========================================================

  @override
  void dispose() {
    _searchDebounce?.cancel();

    _settingsSubscription?.cancel();

    _searchController.dispose();

    super.dispose();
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
          const JimmyTopBar(),

          Expanded(
            child: StreamBuilder<
                QuerySnapshot<
                    Map<String, dynamic>>>(
              stream:
                  _assignmentStream,

              builder: (
                context,
                snapshot,
              ) {
                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Error loading assignments: '
                      '${snapshot.error}',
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
                // SORT DEADLINE
                // =============================================

                assignments.sort(
                  (
                    a,
                    b,
                  ) {
                    final Timestamp?
                        dateA =
                        a.data()[
                                'deadline']
                            as Timestamp?;

                    final Timestamp?
                        dateB =
                        b.data()[
                                'deadline']
                            as Timestamp?;

                    if (dateA == null &&
                        dateB == null) {
                      return 0;
                    }

                    if (dateA == null) {
                      return 1;
                    }

                    if (dateB == null) {
                      return -1;
                    }

                    return dateA.compareTo(
                      dateB,
                    );
                  },
                );

                // =============================================
                // SUMMARY
                // =============================================

                final int totalAssignments =
                    assignments.length;

                final int inProgress =
                    assignments.where(
                  (
                    document,
                  ) {
                    return document
                            .data()['status'] ==
                        'In Progress';
                  },
                ).length;

                final int completed =
                    assignments.where(
                  (
                    document,
                  ) {
                    return document
                            .data()['status'] ==
                        'Completed';
                  },
                ).length;

                int totalProgress = 0;

                for (final document
                    in assignments) {
                  final dynamic value =
                      document
                          .data()['progress'];

                  if (value is num) {
                    totalProgress +=
                        value.toInt();
                  }
                }

                final int averageProgress =
                    totalAssignments == 0
                        ? 0
                        : (totalProgress /
                                totalAssignments)
                            .round();

                // =============================================
                // SEARCH + FILTER
                // =============================================

                final List<
                        QueryDocumentSnapshot<
                            Map<String,
                                dynamic>>>
                    visibleAssignments =
                    assignments
                        .where(
                          _matchesCurrentFilter,
                        )
                        .toList();

                return SingleChildScrollView(
                  child: LayoutBuilder(
                    builder: (
                      context,
                      constraints,
                    ) {
                      final double width =
                          constraints
                              .maxWidth;

                      double horizontalPadding;

                      if (width < 600) {
                        horizontalPadding =
                            18;
                      } else if (width <
                          1000) {
                        horizontalPadding =
                            30;
                      } else {
                        horizontalPadding =
                            45;
                      }

                      return Center(
                        child:
                            ConstrainedBox(
                          constraints:
                              const BoxConstraints(
                            maxWidth: 1450,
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
                                _buildHeader(
                                  width,
                                ),

                                const SizedBox(
                                  height: 30,
                                ),

                                _buildSummaryCards(
                                  width,
                                  totalAssignments,
                                  inProgress,
                                  completed,
                                  averageProgress,
                                ),

                                const SizedBox(
                                  height: 30,
                                ),

                                _buildControlSection(),

                                const SizedBox(
                                  height: 30,
                                ),

                                AnimatedSwitcher(
                                  duration:
                                      const Duration(
                                    milliseconds:
                                        220,
                                  ),

                                  switchInCurve:
                                      Curves.easeOut,

                                  switchOutCurve:
                                      Curves.easeIn,

                                  child:
                                      _showCalendar
                                          ? Container(
                                              key:
                                                  ValueKey(
                                                'calendar-$_searchText-$_selectedFilter',
                                              ),

                                              child:
                                                  _buildCalendarView(
                                                visibleAssignments,
                                              ),
                                            )
                                          : Container(
                                              key:
                                                  ValueKey(
                                                'list-$_searchText-$_selectedFilter',
                                              ),

                                              child:
                                                  _buildAssignmentContent(
                                                visibleAssignments,
                                                assignments,
                                              ),
                                            ),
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
  // HEADER
  // =========================================================

  Widget _buildHeader(
    double width,
  ) {
    final bool small =
        width < 750;

    if (small) {
      return Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          const Text(
            'Assignment Management',
            style: TextStyle(
              fontSize: 32,
              fontWeight:
                  FontWeight.w800,
              color: darkColor,
            ),
          ),

          const SizedBox(
            height: 6,
          ),

          const Text(
            'Manage and track your assignments, progress and deadlines.',
            style: TextStyle(
              fontSize: 15,
              color: greyText,
              height: 1.5,
            ),
          ),

          const SizedBox(
            height: 20,
          ),

          SizedBox(
            width:
                double.infinity,
            child:
                ElevatedButton.icon(
              onPressed:
                  _openAddAssignmentPage,
              icon:
                  const Icon(
                Icons.add,
              ),
              label:
                  const Text(
                'Add New Assignment',
              ),
              style:
                  ElevatedButton.styleFrom(
                backgroundColor:
                    yellowColor,
                foregroundColor:
                    darkColor,
                padding:
                    const EdgeInsets.symmetric(
                  vertical: 17,
                ),
                elevation: 0,
              ),
            ),
          ),
        ],
      );
    }

    return Row(
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Text(
                'Assignment Management',
                style: TextStyle(
                  fontSize: 40,
                  fontWeight:
                      FontWeight.w800,
                  color: darkColor,
                ),
              ),

              SizedBox(
                height: 5,
              ),

              Text(
                'Manage and track your assignments, progress and deadlines.',
                style: TextStyle(
                  fontSize: 16,
                  color: greyText,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(
          width: 25,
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
            'Add New Assignment',
          ),
          style:
              ElevatedButton.styleFrom(
            backgroundColor:
                yellowColor,
            foregroundColor:
                darkColor,
            padding:
                const EdgeInsets.symmetric(
              horizontal: 25,
              vertical: 18,
            ),
            elevation: 0,
          ),
        ),
      ],
    );
  }

  // =========================================================
  // SUMMARY
  // =========================================================

  Widget _buildSummaryCards(
    double width,
    int total,
    int inProgress,
    int completed,
    int averageProgress,
  ) {
    final List<Widget> cards = [
      _summaryCard(
        title:
            'Total Assignments',
        value: '$total',
        subtitle:
            total == 0
                ? 'No assignments yet'
                : '$total task${total == 1 ? '' : 's'}',
        icon:
            Icons.menu_book_outlined,
      ),
      _summaryCard(
        title: 'In Progress',
        value:
            '$inProgress',
        subtitle:
            inProgress == 0
                ? 'No active tasks'
                : '$inProgress active',
        icon:
            Icons.access_time,
      ),
      _summaryCard(
        title: 'Completed',
        value: '$completed',
        subtitle:
            completed == 0
                ? 'No completed tasks'
                : 'Great work!',
        icon:
            Icons.check_circle_outline,
      ),
      _summaryCard(
        title:
            'Avg. Progress',
        value:
            '$averageProgress%',
        subtitle:
            total == 0
                ? 'Start your first task'
                : 'Across all assignments',
        icon:
            Icons.bar_chart,
        highlighted: true,
      ),
    ];

    if (width >= 1100) {
      return Row(
        children: [
          Expanded(
            child: cards[0],
          ),
          const SizedBox(
            width: 20,
          ),
          Expanded(
            child: cards[1],
          ),
          const SizedBox(
            width: 20,
          ),
          Expanded(
            child: cards[2],
          ),
          const SizedBox(
            width: 20,
          ),
          Expanded(
            child: cards[3],
          ),
        ],
      );
    }

    if (width >= 650) {
      return Column(
        children: [
          Row(
            children: [
              Expanded(
                child:
                    cards[0],
              ),
              const SizedBox(
                width: 20,
              ),
              Expanded(
                child:
                    cards[1],
              ),
            ],
          ),
          const SizedBox(
            height: 20,
          ),
          Row(
            children: [
              Expanded(
                child:
                    cards[2],
              ),
              const SizedBox(
                width: 20,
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
          height: 15,
        ),
        cards[1],
        const SizedBox(
          height: 15,
        ),
        cards[2],
        const SizedBox(
          height: 15,
        ),
        cards[3],
      ],
    );
  }

  Widget _summaryCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    bool highlighted = false,
  }) {
    return Container(
      width:
          double.infinity,

      constraints:
          const BoxConstraints(
        minHeight: 165,
      ),

      padding:
          const EdgeInsets.all(
        24,
      ),

      decoration:
          BoxDecoration(
        color:
            highlighted
                ? yellowColor
                : cardColor,

        borderRadius:
            BorderRadius.circular(
          22,
        ),

        boxShadow: [
          BoxShadow(
            color:
                Colors.black
                    .withValues(
              alpha: 0.05,
            ),
            blurRadius: 15,
            offset:
                const Offset(
              0,
              5,
            ),
          ),
        ],
      ),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style:
                      const TextStyle(
                    fontSize: 15,
                    fontWeight:
                        FontWeight.w600,
                    color: darkColor,
                  ),
                ),
              ),

              Container(
                width: 44,
                height: 44,
                decoration:
                    BoxDecoration(
                  color:
                      highlighted
                          ? Colors.white
                              .withValues(
                              alpha:
                                  0.35,
                            )
                          : softYellow,
                  shape:
                      BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: darkColor,
                ),
              ),
            ],
          ),

          const SizedBox(
            height: 20,
          ),

          Text(
            value,
            style:
                const TextStyle(
              fontSize: 36,
              fontWeight:
                  FontWeight.w800,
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
              fontSize: 13,
              color: greyText,
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // CONTROLS
  // =========================================================

  Widget _buildControlSection() {
    return Container(
      width:
          double.infinity,

      padding:
          const EdgeInsets.all(
        20,
      ),

      decoration:
          BoxDecoration(
        color: cardColor,
        borderRadius:
            BorderRadius.circular(
          22,
        ),
      ),

      child: LayoutBuilder(
        builder: (
          context,
          constraints,
        ) {
          final bool wide =
              constraints.maxWidth >
                  950;

          if (wide) {
            return Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child:
                          _buildSearchField(),
                    ),

                    const SizedBox(
                      width: 12,
                    ),

                    _buildViewToggle(),
                  ],
                ),

                const SizedBox(
                  height: 15,
                ),

                _buildQuickFilters(),
              ],
            );
          }

          return Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              _buildSearchField(),

              const SizedBox(
                height: 12,
              ),

              _buildViewToggle(),

              const SizedBox(
                height: 15,
              ),

              _buildQuickFilters(),
            ],
          );
        },
      ),
    );
  }

  // =========================================================
  // SEARCH FIELD
  // =========================================================

  Widget _buildSearchField() {
    return TextField(
      controller:
          _searchController,

      onChanged:
          _onSearchChanged,

      onSubmitted: (_) {
        _submitSearch();
      },

      textInputAction:
          TextInputAction.search,

      decoration:
          InputDecoration(
        hintText:
            'Search assignments or course codes...',

        prefixIcon:
            const Icon(
          Icons.search,
        ),

        suffixIcon:
            _searchController
                    .text
                    .isNotEmpty
                ? IconButton(
                    tooltip:
                        'Clear Search',
                    onPressed:
                        _clearSearch,
                    icon:
                        const Icon(
                      Icons.close,
                    ),
                  )
                : null,

        filled: true,
        fillColor:
            lightGrey,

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
            color: yellowColor,
            width: 2,
          ),
        ),
      ),
    );
  }

  // =========================================================
  // LIST / CALENDAR TOGGLE
  // =========================================================

  Widget _buildViewToggle() {
    return SegmentedButton<bool>(
      segments:
          const [
        ButtonSegment<bool>(
          value: false,
          icon: Icon(
            Icons.list,
          ),
          label: Text(
            'List',
          ),
        ),
        ButtonSegment<bool>(
          value: true,
          icon: Icon(
            Icons.calendar_month,
          ),
          label: Text(
            'Calendar',
          ),
        ),
      ],

      selected: {
        _showCalendar,
      },

      onSelectionChanged: (
        selection,
      ) {
        setState(() {
          _showCalendar =
              selection.first;
        });
      },
    );
  }

  // =========================================================
  // FILTERS
  // =========================================================

  Widget _buildQuickFilters() {
    return Wrap(
      spacing: 9,
      runSpacing: 9,
      children: [
        _filterChip(
          'All',
        ),
        _filterChip(
          'This week',
        ),
        _filterChip(
          'Overdue',
        ),
        _filterChip(
          'Completed',
        ),
        _filterChip(
          'High priority',
        ),
      ],
    );
  }

  Widget _filterChip(
    String text,
  ) {
    final bool selected =
        _selectedFilter == text;

    return InkWell(
      onTap: () {
        setState(() {
          _selectedFilter =
              text;
        });
      },

      borderRadius:
          BorderRadius.circular(
        20,
      ),

      child: Container(
        padding:
            const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 9,
        ),

        decoration:
            BoxDecoration(
          color:
              selected
                  ? darkColor
                  : Colors.white,

          borderRadius:
              BorderRadius.circular(
            20,
          ),

          border:
              Border.all(
            color:
                selected
                    ? darkColor
                    : const Color(
                        0xFFE3DFD4,
                      ),
          ),
        ),

        child: Text(
          text,
          style: TextStyle(
            color:
                selected
                    ? Colors.white
                    : greyText,
            fontWeight:
                FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  // =========================================================
  // LIST CONTENT
  // =========================================================

  Widget _buildAssignmentContent(
    List<
            QueryDocumentSnapshot<
                Map<String, dynamic>>>
        visibleAssignments,
    List<
            QueryDocumentSnapshot<
                Map<String, dynamic>>>
        allAssignments,
  ) {
    return LayoutBuilder(
      builder: (
        context,
        constraints,
      ) {
        if (constraints.maxWidth >=
            1050) {
          return Row(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 7,
                child:
                    _buildAssignmentSection(
                  visibleAssignments,
                ),
              ),

              const SizedBox(
                width: 25,
              ),

              Expanded(
                flex: 3,
                child:
                    _buildAssignmentSidebar(
                  allAssignments,
                ),
              ),
            ],
          );
        }

        return Column(
          children: [
            _buildAssignmentSection(
              visibleAssignments,
            ),

            const SizedBox(
              height: 25,
            ),

            _buildAssignmentSidebar(
              allAssignments,
            ),
          ],
        );
      },
    );
  }

  // =========================================================
  // SIDEBAR
  // =========================================================

  Widget _buildAssignmentSidebar(
    List<
            QueryDocumentSnapshot<
                Map<String, dynamic>>>
        assignments,
  ) {
    return Column(
      children: [
        _buildUpcomingDeadlines(
          assignments,
        ),

        const SizedBox(
          height: 22,
        ),

        _buildWeeklyGoal(
          assignments,
        ),

        const SizedBox(
          height: 22,
        ),

        _buildStreakReminder(
          assignments,
        ),
      ],
    );
  }

  // =========================================================
  // UPCOMING DEADLINES
  // =========================================================

  Widget _buildUpcomingDeadlines(
    List<
            QueryDocumentSnapshot<
                Map<String, dynamic>>>
        assignments,
  ) {
    final DateTime now =
        DateTime.now();

    final DateTime today =
        DateTime(
      now.year,
      now.month,
      now.day,
    );

    final List<
            QueryDocumentSnapshot<
                Map<String, dynamic>>>
        upcoming =
        assignments.where(
      (
        document,
      ) {
        final Map<String, dynamic>
            data =
            document.data();

        final Timestamp?
            timestamp =
            data['deadline']
                as Timestamp?;

        final String status =
            (data['status'] ??
                    'Pending')
                .toString();

        if (timestamp ==
            null) {
          return false;
        }

        if (status ==
            'Completed') {
          return false;
        }

        final DateTime rawDate =
            timestamp.toDate();

        final DateTime deadline =
            DateTime(
          rawDate.year,
          rawDate.month,
          rawDate.day,
        );

        return !deadline.isBefore(
          today,
        );
      },
    ).toList();

    upcoming.sort(
      (
        a,
        b,
      ) {
        final Timestamp aDate =
            a.data()['deadline'];

        final Timestamp bDate =
            b.data()['deadline'];

        return aDate.compareTo(
          bDate,
        );
      },
    );

    final displayAssignments =
        upcoming
            .take(
              4,
            )
            .toList();

    return Container(
      width:
          double.infinity,

      padding:
          const EdgeInsets.all(
        25,
      ),

      decoration:
          BoxDecoration(
        color: cardColor,

        borderRadius:
            BorderRadius.circular(
          22,
        ),

        boxShadow: [
          BoxShadow(
            color:
                Colors.black.withValues(
              alpha: 0.04,
            ),
            blurRadius: 15,
            offset:
                const Offset(
              0,
              5,
            ),
          ),
        ],
      ),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Upcoming Deadlines',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight:
                        FontWeight.w700,
                    color: darkColor,
                  ),
                ),
              ),

              if (upcoming.length >
                  4)
                Text(
                  '+${upcoming.length - 4} more',
                  style:
                      const TextStyle(
                    fontSize: 12,
                    color: greyText,
                  ),
                ),
            ],
          ),

          const SizedBox(
            height: 20,
          ),

          if (displayAssignments
              .isEmpty)
            const Padding(
              padding:
                  EdgeInsets.symmetric(
                vertical: 25,
              ),
              child: Center(
                child: Text(
                  'No upcoming deadlines 🎉',
                  style: TextStyle(
                    color: greyText,
                  ),
                ),
              ),
            )
          else
            ...displayAssignments.map(
              (
                document,
              ) {
                return Padding(
                  padding:
                      const EdgeInsets.only(
                    bottom: 12,
                  ),
                  child:
                      _buildDeadlineItem(
                    document,
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildDeadlineItem(
    QueryDocumentSnapshot<Map<String, dynamic>>
        document,
  ) {
    final Map<String, dynamic> data =
        document.data();

    final String title =
        (data['title'] ??
                'Untitled')
            .toString();

    final String courseCode =
        (data['courseCode'] ??
                '')
            .toString();

    final String status =
        (data['status'] ??
                'Pending')
            .toString();

    final Timestamp?
        deadline =
        data['deadline']
            as Timestamp?;

    if (deadline == null) {
      return const SizedBox();
    }

    final DateTime date =
        deadline.toDate();

    return InkWell(
      onTap: () {
        _viewAssignment(
          document,
        );
      },

      borderRadius:
          BorderRadius.circular(
        18,
      ),

      child: Container(
        width:
            double.infinity,

        padding:
            const EdgeInsets.all(
          16,
        ),

        decoration:
            BoxDecoration(
          color: softYellow,

          borderRadius:
              BorderRadius.circular(
            18,
          ),

          border:
              Border.all(
            color:
                const Color.fromARGB(
              255,
              241,
              212,
              86,
            ),
          ),
        ),

        child: Row(
          children: [
            Container(
              width: 50,
              height: 55,

              decoration:
                  BoxDecoration(
                color:
                    yellowColor,
                borderRadius:
                    BorderRadius.circular(
                  14,
                ),
              ),

              child: Column(
                mainAxisAlignment:
                    MainAxisAlignment.center,
                children: [
                  Text(
                    _monthName(
                      date.month,
                    ),
                    style:
                        const TextStyle(
                      fontSize: 10,
                      fontWeight:
                          FontWeight.w700,
                    ),
                  ),
                  Text(
                    '${date.day}',
                    style:
                        const TextStyle(
                      fontSize: 20,
                      fontWeight:
                          FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(
              width: 14,
            ),

            Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment
                        .start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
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

                  if (courseCode
                      .isNotEmpty) ...[
                    const SizedBox(
                      height: 3,
                    ),
                    Text(
                      courseCode,
                      style:
                          const TextStyle(
                        fontSize: 12,
                        color:
                            greyText,
                      ),
                    ),
                  ],

                  const SizedBox(
                    height: 5,
                  ),

                  Text(
                    _deadlineMessage(
                      deadline,
                    ),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight:
                          FontWeight.w600,
                      color:
                          _deadlineColor(
                        deadline,
                        status,
                      ),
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
  // WEEKLY GOAL
  // =========================================================

  Widget _buildWeeklyGoal(
    List<
            QueryDocumentSnapshot<
                Map<String, dynamic>>>
        assignments,
  ) {
    // Target now comes from Settings.
    final int weeklyTarget =
        _weeklyTarget;

    final int completedThisWeek =
        _completedThisWeek(
      assignments,
    );

    // Saved achieved weeks + this week (if reached now).
    final int weeksAchieved =
        weeklyGoalsCompletedCount(
      achievedWeeks:
          _achievedWeeks,
      reachedThisWeek:
          completedThisWeek >=
              weeklyTarget,
    );

    final double progress =
        (completedThisWeek /
                weeklyTarget)
            .clamp(
              0.0,
              1.0,
            )
            .toDouble();

    return Container(
      width:
          double.infinity,

      padding:
          const EdgeInsets.all(
        24,
      ),

      decoration:
          BoxDecoration(
        color: cardColor,

        borderRadius:
            BorderRadius.circular(
          22,
        ),

        boxShadow: [
          BoxShadow(
            color:
                Colors.black.withValues(
              alpha: 0.04,
            ),
            blurRadius: 15,
            offset:
                const Offset(
              0,
              5,
            ),
          ),
        ],
      ),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons
                    .emoji_events_outlined,
                color: darkColor,
              ),

              SizedBox(
                width: 10,
              ),

              Text(
                'Weekly Goal',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight:
                      FontWeight.w700,
                  color: darkColor,
                ),
              ),
            ],
          ),

          const SizedBox(
            height: 20,
          ),

          Row(
            mainAxisAlignment:
                MainAxisAlignment
                    .spaceBetween,
            children: [
              const Text(
                'Complete assignments',
                style: TextStyle(
                  color: greyText,
                ),
              ),

              Text(
                '$completedThisWeek / $weeklyTarget',
                style:
                    const TextStyle(
                  fontWeight:
                      FontWeight.w700,
                  color: darkColor,
                ),
              ),
            ],
          ),

          const SizedBox(
            height: 12,
          ),

          LinearProgressIndicator(
            value: progress,

            minHeight: 10,

            borderRadius:
                BorderRadius.circular(
              20,
            ),

            backgroundColor:
                const Color(
              0xFFEAE7DF,
            ),

            color:
                completedThisWeek >=
                        weeklyTarget
                    ? Colors.green
                    : yellowColor,
          ),

          const SizedBox(
            height: 12,
          ),

          Text(
            completedThisWeek >=
                    weeklyTarget
                ? 'Weekly goal completed! Great work 🎉'
                : '${weeklyTarget - completedThisWeek} more assignment'
                    '${weeklyTarget - completedThisWeek == 1 ? '' : 's'} '
                    'to reach your weekly goal.',
            style:
                const TextStyle(
              fontSize: 12,
              color: greyText,
            ),
          ),

          const SizedBox(
            height: 12,
          ),

          // Weeks achieved (saved forever)
          Container(
            padding:
                const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 6,
            ),
            decoration:
                BoxDecoration(
              color: softYellow,
              borderRadius:
                  BorderRadius.circular(
                20,
              ),
            ),
            child: Text(
              '🏆 $weeksAchieved week'
              '${weeksAchieved == 1 ? '' : 's'} achieved',
              style:
                  const TextStyle(
                fontSize: 12,
                fontWeight:
                    FontWeight.w700,
                color: darkColor,
              ),
            ),
          ),

          const SizedBox(
            height: 8,
          ),

          const Text(
            'Week: Monday to Sunday. Counts assignments that reach 100% this week.',
            style: TextStyle(
              fontSize: 11,
              color: greyText,
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // STREAK
  // =========================================================

  Widget _buildStreakReminder(
    List<
            QueryDocumentSnapshot<
                Map<String, dynamic>>>
        assignments,
  ) {
    final StreakResult streakResult =
        _calculateStreak(
      assignments,
    );

    final int streak =
        streakResult.current;

    final bool activeToday =
        streakResult.activeToday;

    String message;
    String subtitle;

    if (streak == 0) {
      message =
          'Make progress today to start your streak! 🔥';

      subtitle =
          'Increase the progress of any assignment to count today as an active day.';
    } else if (activeToday) {
      message =
          '$streak day streak! Keep it going 🔥';

      subtitle =
          'You made progress today. Come back tomorrow to continue your streak.';
    } else {
      message =
          '$streak day streak — make progress today! 🔥';

      subtitle =
          'Increase the progress of any assignment today so your streak continues.';
    }

    return Container(
      width:
          double.infinity,

      padding:
          const EdgeInsets.all(
        25,
      ),

      decoration:
          BoxDecoration(
        color: darkColor,
        borderRadius:
            BorderRadius.circular(
          22,
        ),
      ),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons
                    .local_fire_department,
                color: yellowColor,
              ),

              const SizedBox(
                width: 9,
              ),

              const Expanded(
                child: Text(
                  'KEEP THE STREAK',
                  style: TextStyle(
                    color:
                        yellowColor,
                    fontSize: 12,
                    fontWeight:
                        FontWeight.w700,
                    letterSpacing:
                        0.7,
                  ),
                ),
              ),

              if (streak > 0)
                Container(
                  padding:
                      const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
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
                  child: Text(
                    '$streak 🔥',
                    style:
                        const TextStyle(
                      fontWeight:
                          FontWeight.w800,
                      color:
                          darkColor,
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(
            height: 15,
          ),

          Text(
            message,
            style:
                const TextStyle(
              color: Colors.white,
              fontSize: 19,
              fontWeight:
                  FontWeight.w700,
              height: 1.3,
            ),
          ),

          const SizedBox(
            height: 10,
          ),

          Text(
            subtitle,
            style:
                const TextStyle(
              color:
                  Color(
                0xFFB9BBC3,
              ),
              fontSize: 13,
              height: 1.4,
            ),
          ),

          // Best streak record
          if (streakResult.longest >
              0) ...[
            const SizedBox(
              height: 14,
            ),

            Text(
              '🏅 Best: ${streakResult.longest} day'
              '${streakResult.longest == 1 ? '' : 's'}',
              style:
                  const TextStyle(
                color:
                    yellowColor,
                fontSize: 13,
                fontWeight:
                    FontWeight.w700,
              ),
            ),
          ],
        ],
      ),
    );
  }

  // =========================================================
  // ASSIGNMENT SECTION
  // =========================================================

  Widget _buildAssignmentSection(
    List<
            QueryDocumentSnapshot<
                Map<String, dynamic>>>
        assignments,
  ) {
    return Container(
      width:
          double.infinity,

      decoration:
          BoxDecoration(
        color: cardColor,

        borderRadius:
            BorderRadius.circular(
          22,
        ),

        boxShadow: [
          BoxShadow(
            color:
                Colors.black.withValues(
              alpha: 0.04,
            ),
            blurRadius: 15,
            offset:
                const Offset(
              0,
              5,
            ),
          ),
        ],
      ),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Padding(
            padding:
                const EdgeInsets.all(
              25,
            ),

            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment
                            .start,
                    children: [
                      const Text(
                        'Your Assignments',
                        style:
                            TextStyle(
                          fontSize: 22,
                          fontWeight:
                              FontWeight
                                  .w700,
                          color:
                              darkColor,
                        ),
                      ),

                      const SizedBox(
                        height: 4,
                      ),

                      Text(
                        '${assignments.length} '
                        'task${assignments.length == 1 ? '' : 's'} '
                        '• sorted by deadline',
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

                ElevatedButton.icon(
                  onPressed:
                      _openAddAssignmentPage,
                  icon:
                      const Icon(
                    Icons.add,
                  ),
                  label:
                      const Text(
                    'Add',
                  ),
                  style:
                      ElevatedButton
                          .styleFrom(
                    backgroundColor:
                        yellowColor,
                    foregroundColor:
                        darkColor,
                    elevation: 0,
                  ),
                ),
              ],
            ),
          ),

          const Divider(
            height: 1,
          ),

          if (assignments.isEmpty)
            _buildEmptyState()
          else
            LayoutBuilder(
              builder: (
                context,
                constraints,
              ) {
                if (constraints
                        .maxWidth <
                    800) {
                  return ListView.separated(
                    shrinkWrap: true,

                    physics:
                        const NeverScrollableScrollPhysics(),

                    itemCount:
                        assignments.length,

                    separatorBuilder:
                        (
                      context,
                      index,
                    ) =>
                            const Divider(
                      height: 1,
                    ),

                    itemBuilder: (
                      context,
                      index,
                    ) {
                      return _buildMobileAssignmentCard(
                        assignments[
                            index],
                      );
                    },
                  );
                }

                return Column(
                  children: [
                    _buildAssignmentTableHeader(),

                    const Divider(
                      height: 1,
                    ),

                    ListView.separated(
                      shrinkWrap:
                          true,

                      physics:
                          const NeverScrollableScrollPhysics(),

                      itemCount:
                          assignments.length,

                      separatorBuilder:
                          (
                        context,
                        index,
                      ) =>
                              const Divider(
                        height: 1,
                      ),

                      itemBuilder: (
                        context,
                        index,
                      ) {
                        return _buildDesktopAssignmentRow(
                          assignments[
                              index],
                        );
                      },
                    ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }

  // =========================================================
  // TABLE HEADER
  // =========================================================

  Widget _buildAssignmentTableHeader() {
    return const Padding(
      padding:
          EdgeInsets.symmetric(
        horizontal: 25,
        vertical: 16,
      ),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Text(
              'ASSIGNMENT',
              style: TextStyle(
                fontSize: 12,
                fontWeight:
                    FontWeight.w700,
                color: greyText,
              ),
            ),
          ),

          Expanded(
            flex: 2,
            child: Text(
              'DEADLINE',
              style: TextStyle(
                fontSize: 12,
                fontWeight:
                    FontWeight.w700,
                color: greyText,
              ),
            ),
          ),

          Expanded(
            flex: 2,
            child: Text(
              'STATUS',
              style: TextStyle(
                fontSize: 12,
                fontWeight:
                    FontWeight.w700,
                color: greyText,
              ),
            ),
          ),

          Expanded(
            flex: 3,
            child: Text(
              'PROGRESS',
              style: TextStyle(
                fontSize: 12,
                fontWeight:
                    FontWeight.w700,
                color: greyText,
              ),
            ),
          ),

          SizedBox(
            width: 145,
            child: Text(
              'ACTIONS',
              style: TextStyle(
                fontSize: 12,
                fontWeight:
                    FontWeight.w700,
                color: greyText,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // DESKTOP ROW
  // =========================================================

  Widget _buildDesktopAssignmentRow(
    QueryDocumentSnapshot<Map<String, dynamic>>
        document,
  ) {
    final Map<String, dynamic> data =
        document.data();

    final String title =
        (data['title'] ?? 'Untitled')
            .toString();

    final String courseCode =
        (data['courseCode'] ?? '-')
            .toString();

    final String priority =
        (data['priority'] ?? 'Medium')
            .toString();

    final String status =
        (data['status'] ?? 'Pending')
            .toString();

    final int progress =
        data['progress'] is num
            ? (data['progress']
                    as num)
                .toInt()
            : 0;

    final Timestamp? deadline =
        data['deadline']
            as Timestamp?;

    return Padding(
      padding:
          const EdgeInsets.symmetric(
        horizontal: 25,
        vertical: 20,
      ),

      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _buildCourseBadge(
                      courseCode,
                    ),
                    _buildPriorityBadge(
                      priority,
                    ),
                  ],
                ),

                const SizedBox(
                  height: 9,
                ),

                Text(
                  title,
                  maxLines: 2,
                  overflow:
                      TextOverflow.ellipsis,
                  style:
                      const TextStyle(
                    fontSize: 17,
                    fontWeight:
                        FontWeight.w700,
                    color: darkColor,
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            flex: 2,
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  _formatDate(
                    deadline,
                  ),
                  style:
                      const TextStyle(
                    fontWeight:
                        FontWeight.w600,
                    color: darkColor,
                  ),
                ),

                const SizedBox(
                  height: 4,
                ),

                Text(
                  _deadlineMessage(
                    deadline,
                  ),
                  style: TextStyle(
                    fontSize: 12,
                    color:
                        _deadlineColor(
                      deadline,
                      status,
                    ),
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            flex: 2,
            child: Align(
              alignment:
                  Alignment.centerLeft,
              child:
                  _buildStatusBadge(
                status,
              ),
            ),
          ),

          Expanded(
            flex: 3,
            child: Padding(
              padding:
                  const EdgeInsets.only(
                right: 25,
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment:
                        MainAxisAlignment
                            .spaceBetween,
                    children: [
                      const Text(
                        'Progress',
                        style:
                            TextStyle(
                          fontSize: 12,
                          color:
                              greyText,
                        ),
                      ),
                      Text(
                        '$progress%',
                        style:
                            const TextStyle(
                          fontWeight:
                              FontWeight
                                  .w700,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(
                    height: 7,
                  ),

                  LinearProgressIndicator(
                    value:
                        progress / 100,
                    minHeight: 8,
                    borderRadius:
                        BorderRadius
                            .circular(
                      20,
                    ),
                    backgroundColor:
                        const Color(
                      0xFFEAE7DF,
                    ),
                    color:
                        progress >= 100
                            ? Colors.green
                            : yellowColor,
                  ),
                ],
              ),
            ),
          ),

          SizedBox(
            width: 145,
            child: Row(
              children: [
                _actionButton(
                  icon:
                      Icons.visibility_outlined,
                  tooltip: 'View',
                  onPressed: () {
                    _viewAssignment(
                      document,
                    );
                  },
                ),

                const SizedBox(
                  width: 8,
                ),

                _actionButton(
                  icon:
                      Icons.edit_outlined,
                  tooltip: 'Edit',
                  onPressed: () {
                    _editAssignment(
                      document,
                    );
                  },
                ),

                const SizedBox(
                  width: 8,
                ),

                _actionButton(
                  icon:
                      Icons.delete_outline,
                  tooltip: 'Delete',
                  onPressed: () {
                    _deleteAssignment(
                      document,
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // MOBILE CARD
  // =========================================================

  Widget _buildMobileAssignmentCard(
    QueryDocumentSnapshot<Map<String, dynamic>>
        document,
  ) {
    final Map<String, dynamic> data =
        document.data();

    final String title =
        (data['title'] ?? 'Untitled')
            .toString();

    final String courseCode =
        (data['courseCode'] ?? '-')
            .toString();

    final String priority =
        (data['priority'] ?? 'Medium')
            .toString();

    final String status =
        (data['status'] ?? 'Pending')
            .toString();

    final int progress =
        data['progress'] is num
            ? (data['progress']
                    as num)
                .toInt()
            : 0;

    final Timestamp? deadline =
        data['deadline']
            as Timestamp?;

    return Padding(
      padding:
          const EdgeInsets.all(
        22,
      ),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildCourseBadge(
                courseCode,
              ),
              _buildPriorityBadge(
                priority,
              ),
              _buildStatusBadge(
                status,
              ),
            ],
          ),

          const SizedBox(
            height: 12,
          ),

          Text(
            title,
            style:
                const TextStyle(
              fontSize: 18,
              fontWeight:
                  FontWeight.w700,
              color: darkColor,
            ),
          ),

          const SizedBox(
            height: 12,
          ),

          Text(
            'Deadline: ${_formatDate(deadline)}',
            style:
                const TextStyle(
              fontWeight:
                  FontWeight.w600,
            ),
          ),

          const SizedBox(
            height: 4,
          ),

          Text(
            _deadlineMessage(
              deadline,
            ),
            style: TextStyle(
              color:
                  _deadlineColor(
                deadline,
                status,
              ),
              fontSize: 12,
            ),
          ),

          const SizedBox(
            height: 20,
          ),

          Row(
            mainAxisAlignment:
                MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Progress',
                style: TextStyle(
                  color: greyText,
                ),
              ),
              Text(
                '$progress%',
                style:
                    const TextStyle(
                  fontWeight:
                      FontWeight.w700,
                ),
              ),
            ],
          ),

          const SizedBox(
            height: 8,
          ),

          LinearProgressIndicator(
            value:
                progress / 100,
            minHeight: 8,
            borderRadius:
                BorderRadius.circular(
              20,
            ),
            backgroundColor:
                const Color(
              0xFFEAE7DF,
            ),
            color:
                progress >= 100
                    ? Colors.green
                    : yellowColor,
          ),

          const SizedBox(
            height: 18,
          ),

          Row(
            mainAxisAlignment:
                MainAxisAlignment.end,
            children: [
              _actionButton(
                icon:
                    Icons.visibility_outlined,
                tooltip: 'View',
                onPressed: () {
                  _viewAssignment(
                    document,
                  );
                },
              ),

              const SizedBox(
                width: 8,
              ),

              _actionButton(
                icon:
                    Icons.edit_outlined,
                tooltip: 'Edit',
                onPressed: () {
                  _editAssignment(
                    document,
                  );
                },
              ),

              const SizedBox(
                width: 8,
              ),

              _actionButton(
                icon:
                    Icons.delete_outline,
                tooltip: 'Delete',
                onPressed: () {
                  _deleteAssignment(
                    document,
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  // =========================================================
  // BADGES
  // =========================================================

  Widget _buildCourseBadge(
    String courseCode,
  ) {
    return Container(
      padding:
          const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 5,
      ),
      decoration:
          BoxDecoration(
        color: softYellow,
        borderRadius:
            BorderRadius.circular(
          10,
        ),
      ),
      child: Text(
        courseCode,
        style:
            const TextStyle(
          fontSize: 12,
          fontWeight:
              FontWeight.w700,
          color: darkColor,
        ),
      ),
    );
  }

  Widget _buildStatusBadge(
    String status,
  ) {
    Color background;

    if (status ==
        'Completed') {
      background =
          const Color(
        0xFFD6F5E6,
      );
    } else if (status ==
        'In Progress') {
      background =
          const Color(
        0xFFFFE8A3,
      );
    } else {
      background =
          const Color(
        0xFFF0F0F0,
      );
    }

    return Container(
      padding:
          const EdgeInsets.symmetric(
        horizontal: 13,
        vertical: 7,
      ),
      decoration:
          BoxDecoration(
        color: background,
        borderRadius:
            BorderRadius.circular(
          20,
        ),
      ),
      child: Text(
        status,
        style:
            const TextStyle(
          fontSize: 12,
          fontWeight:
              FontWeight.w600,
          color: darkColor,
        ),
      ),
    );
  }

  Widget _buildPriorityBadge(
    String priority,
  ) {
    Color background;

    if (priority ==
        'High') {
      background =
          const Color(
        0xFFFFE2E2,
      );
    } else if (priority ==
        'Low') {
      background =
          const Color(
        0xFFDFF5E6,
      );
    } else {
      background =
          softYellow;
    }

    return Container(
      padding:
          const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 5,
      ),
      decoration:
          BoxDecoration(
        color: background,
        borderRadius:
            BorderRadius.circular(
          10,
        ),
      ),
      child: Text(
        priority,
        style:
            const TextStyle(
          fontSize: 11,
          fontWeight:
              FontWeight.w600,
          color: darkColor,
        ),
      ),
    );
  }

  // =========================================================
  // ACTION BUTTON
  // =========================================================

  Widget _actionButton({
    required IconData icon,
    required VoidCallback onPressed,
    required String tooltip,
  }) {
    return Material(
      color:
          Colors.transparent,
      child: Tooltip(
        message: tooltip,
        child: Ink(
          width: 40,
          height: 40,
          decoration:
              BoxDecoration(
            color:
                const Color(
              0xFFFAF9F5,
            ),
            shape:
                BoxShape.circle,
            border:
                Border.all(
              color:
                  const Color(
                0xFFE4E0D6,
              ),
            ),
          ),
          child: IconButton(
            onPressed:
                onPressed,
            tooltip: tooltip,
            padding:
                EdgeInsets.zero,
            splashRadius: 20,
            icon: Icon(
              icon,
              size: 19,
              color: darkColor,
            ),
          ),
        ),
      ),
    );
  }

  // =========================================================
  // EMPTY STATE
  // =========================================================

  Widget _buildEmptyState() {
    return Padding(
      padding:
          const EdgeInsets.symmetric(
        horizontal: 25,
        vertical: 60,
      ),
      child: Center(
        child: Column(
          children: [
            Container(
              width: 85,
              height: 85,
              decoration:
                  const BoxDecoration(
                color:
                    softYellow,
                shape:
                    BoxShape.circle,
              ),
              child: const Icon(
                Icons.assignment_outlined,
                size: 40,
                color: darkColor,
              ),
            ),

            const SizedBox(
              height: 20,
            ),

            const Text(
              'No assignments found',
              style:
                  TextStyle(
                fontSize: 22,
                fontWeight:
                    FontWeight.w700,
                color: darkColor,
              ),
            ),

            const SizedBox(
              height: 8,
            ),

            const Text(
              'Add an assignment to start tracking your progress.',
              textAlign:
                  TextAlign.center,
              style:
                  TextStyle(
                color: greyText,
              ),
            ),

            const SizedBox(
              height: 24,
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
                elevation: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // CALENDAR VIEW
  // =========================================================

  Widget _buildCalendarView(
    List<
            QueryDocumentSnapshot<
                Map<String, dynamic>>>
        assignments,
  ) {
    final int daysInMonth =
        DateTime(
      _focusedMonth.year,
      _focusedMonth.month + 1,
      0,
    ).day;

    final DateTime firstDay =
        DateTime(
      _focusedMonth.year,
      _focusedMonth.month,
      1,
    );

    // Monday = index 0.
    final int startingOffset =
        firstDay.weekday - 1;

    final int totalCells =
        startingOffset +
            daysInMonth;

    final int rowCount =
        (totalCells / 7)
            .ceil();

    // How many (visible) assignments are due in this month.
    final int dueThisMonth =
        assignments.where(
      (
        assignment,
      ) {
        final dynamic deadline =
            assignment
                .data()['deadline'];

        if (deadline
            is! Timestamp) {
          return false;
        }

        final DateTime date =
            deadline.toDate();

        return date.year ==
                _focusedMonth.year &&
            date.month ==
                _focusedMonth.month;
      },
    ).length;

    return Container(
      width:
          double.infinity,

      padding:
          const EdgeInsets.all(
        25,
      ),

      decoration:
          BoxDecoration(
        color: cardColor,
        borderRadius:
            BorderRadius.circular(
          22,
        ),
      ),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          // =====================================
          // CALENDAR HEADER
          // =====================================

          LayoutBuilder(
            builder: (
              context,
              constraints,
            ) {
              final bool small =
                  constraints
                          .maxWidth <
                      600;

              final Widget monthTitle =
                  Row(
                mainAxisSize:
                    MainAxisSize.min,
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration:
                        BoxDecoration(
                      color:
                          softYellow,
                      borderRadius:
                          BorderRadius
                              .circular(
                        14,
                      ),
                    ),
                    child:
                        const Icon(
                      Icons
                          .calendar_month_outlined,
                      color:
                          darkColor,
                      size: 24,
                    ),
                  ),

                  const SizedBox(
                    width: 14,
                  ),

                  Flexible(
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment
                              .start,
                      children: [
                        Text(
                          '${_calendarMonthName(_focusedMonth.month)} '
                          '${_focusedMonth.year}',
                          style:
                              const TextStyle(
                            fontSize:
                                24,
                            fontWeight:
                                FontWeight
                                    .w800,
                            color:
                                darkColor,
                          ),
                        ),

                        const SizedBox(
                          height: 2,
                        ),

                        Text(
                          dueThisMonth ==
                                  0
                              ? 'No assignments due this month'
                              : '$dueThisMonth assignment'
                                  '${dueThisMonth == 1 ? '' : 's'} '
                                  'due this month',
                          style:
                              const TextStyle(
                            color:
                                greyText,
                            fontSize:
                                13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );

              final Widget navigation =
                  Container(
                padding:
                    const EdgeInsets.all(
                  4,
                ),
                decoration:
                    BoxDecoration(
                  color:
                      lightGrey,
                  borderRadius:
                      BorderRadius
                          .circular(
                    30,
                  ),
                  border:
                      Border.all(
                    color:
                        const Color(
                      0xFFEFE8D2,
                    ),
                  ),
                ),
                child: Row(
                  mainAxisSize:
                      MainAxisSize.min,
                  children: [
                    _calendarNavButton(
                      icon: Icons
                          .chevron_left_rounded,
                      tooltip:
                          'Previous month',
                      onTap: () {
                        _changeCalendarMonth(
                          -1,
                        );
                      },
                    ),

                    const SizedBox(
                      width: 4,
                    ),

                    Material(
                      color:
                          yellowColor,
                      borderRadius:
                          BorderRadius
                              .circular(
                        20,
                      ),
                      child: InkWell(
                        onTap:
                            _goToCalendarToday,
                        borderRadius:
                            BorderRadius
                                .circular(
                          20,
                        ),
                        child:
                            const Padding(
                          padding:
                              EdgeInsets
                                  .symmetric(
                            horizontal:
                                16,
                            vertical: 9,
                          ),
                          child: Text(
                            'Today',
                            style:
                                TextStyle(
                              fontWeight:
                                  FontWeight
                                      .w700,
                              color:
                                  darkColor,
                              fontSize:
                                  13,
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(
                      width: 4,
                    ),

                    _calendarNavButton(
                      icon: Icons
                          .chevron_right_rounded,
                      tooltip:
                          'Next month',
                      onTap: () {
                        _changeCalendarMonth(
                          1,
                        );
                      },
                    ),
                  ],
                ),
              );

              if (small) {
                return Column(
                  crossAxisAlignment:
                      CrossAxisAlignment
                          .start,
                  children: [
                    monthTitle,

                    const SizedBox(
                      height: 14,
                    ),

                    navigation,
                  ],
                );
              }

              return Row(
                children: [
                  Expanded(
                    child:
                        monthTitle,
                  ),

                  navigation,
                ],
              );
            },
          ),

          const SizedBox(
            height: 18,
          ),

          // =====================================
          // COLOUR LEGEND
          // =====================================

          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              _calendarLegendItem(
                const Color(
                  0xFFB7E4C7,
                ),
                'Completed',
              ),
              _calendarLegendItem(
                const Color(
                  0xFFFFB4AB,
                ),
                'High priority',
              ),
              _calendarLegendItem(
                const Color(
                  0xFFFFD966,
                ),
                'In progress',
              ),
              _calendarLegendItem(
                const Color(
                  0xFFFFEFB5,
                ),
                'Pending',
              ),
            ],
          ),

          const SizedBox(
            height: 20,
          ),

          // =================================================
          // CALENDAR GRID
          //
          // IMPORTANT (crash fix - do not remove):
          // The grid is ALWAYS inside a SizedBox with a real
          // finite width. This fixes:
          // "Cannot hit test a render box with no size."
          //
          // - Wide screen  : width = full card width
          //                  (no empty space on the right)
          // - Small screen : width = 820, scroll sideways
          // =================================================

          LayoutBuilder(
            builder: (
              context,
              constraints,
            ) {
              final double gridWidth =
                  constraints.maxWidth <
                          820
                      ? 820
                      : constraints
                          .maxWidth;

              return SingleChildScrollView(
                scrollDirection:
                    Axis.horizontal,

                child: SizedBox(
                  width: gridWidth,

                  child: Column(
                    children: [
                      // =====================================
                      // WEEK DAYS
                      // =====================================

                      Container(
                        decoration:
                            BoxDecoration(
                          color:
                              lightGrey,
                          borderRadius:
                              BorderRadius
                                  .circular(
                            12,
                          ),
                        ),
                        child:
                            const Row(
                          children: [
                            Expanded(
                              child:
                                  _CalendarDayLabel(
                                'Mon',
                              ),
                            ),
                            Expanded(
                              child:
                                  _CalendarDayLabel(
                                'Tue',
                              ),
                            ),
                            Expanded(
                              child:
                                  _CalendarDayLabel(
                                'Wed',
                              ),
                            ),
                            Expanded(
                              child:
                                  _CalendarDayLabel(
                                'Thu',
                              ),
                            ),
                            Expanded(
                              child:
                                  _CalendarDayLabel(
                                'Fri',
                              ),
                            ),
                            Expanded(
                              child:
                                  _CalendarDayLabel(
                                'Sat',
                                weekend:
                                    true,
                              ),
                            ),
                            Expanded(
                              child:
                                  _CalendarDayLabel(
                                'Sun',
                                weekend:
                                    true,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(
                        height: 8,
                      ),

                      // =====================================
                      // DATE ROWS
                      // =====================================

                      for (int row = 0;
                          row < rowCount;
                          row++)
                        Row(
                          crossAxisAlignment:
                              CrossAxisAlignment
                                  .start,

                          children: [
                            for (int column =
                                    0;
                                column < 7;
                                column++)
                              Expanded(
                                child:
                                    _buildCalendarCell(
                                  row * 7 +
                                      column,
                                  startingOffset,
                                  daysInMonth,
                                  assignments,
                                ),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
              );
            },
          ),

          const SizedBox(
            height: 30,
          ),

          const Divider(),

          const SizedBox(
            height: 20,
          ),

          // =====================================
          // TASK LIST FOR SELECTED DATE
          // =====================================

          _buildSelectedDateTasks(
            assignments,
          ),
        ],
      ),
    );
  }

  // =========================================================
  // CALENDAR NAVIGATION HELPERS
  // =========================================================

  void _changeCalendarMonth(
    int delta,
  ) {
    final DateTime newMonth =
        DateTime(
      _focusedMonth.year,
      _focusedMonth.month +
          delta,
    );

    setState(() {
      _focusedMonth =
          newMonth;

      _selectedCalendarDate =
          DateTime(
        newMonth.year,
        newMonth.month,
        1,
      );
    });
  }

  void _goToCalendarToday() {
    final DateTime now =
        DateTime.now();

    setState(() {
      _focusedMonth =
          DateTime(
        now.year,
        now.month,
      );

      _selectedCalendarDate =
          DateTime(
        now.year,
        now.month,
        now.day,
      );
    });
  }

  Widget _calendarNavButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          customBorder:
              const CircleBorder(),
          hoverColor: softYellow,
          child: SizedBox(
            width: 36,
            height: 36,
            child: Icon(
              icon,
              color: darkColor,
              size: 24,
            ),
          ),
        ),
      ),
    );
  }

  Widget _calendarLegendItem(
    Color color,
    String label,
  ) {
    return Row(
      mainAxisSize:
          MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration:
              BoxDecoration(
            color: color,
            borderRadius:
                BorderRadius.circular(
              4,
            ),
          ),
        ),

        const SizedBox(
          width: 6,
        ),

        Text(
          label,
          style:
              const TextStyle(
            fontSize: 12,
            color: greyText,
            fontWeight:
                FontWeight.w600,
          ),
        ),
      ],
    );
  }

  // =========================================================
  // CALENDAR CELL
  // =========================================================

  Widget _buildCalendarCell(
    int cellIndex,
    int startingOffset,
    int daysInMonth,
    List<
            QueryDocumentSnapshot<
                Map<String, dynamic>>>
        assignments,
  ) {
    final int day =
        cellIndex -
            startingOffset +
            1;

    // Column 5 = Saturday, column 6 = Sunday.
    final bool isWeekend =
        cellIndex % 7 >= 5;

    // =====================================================
    // DAYS FROM PREVIOUS / NEXT MONTH (faded, not clickable)
    // =====================================================

    if (day < 1 ||
        day > daysInMonth) {
      // DateTime handles overflow automatically,
      // e.g. day 0 = last day of previous month.
      final DateTime outsideDate =
          DateTime(
        _focusedMonth.year,
        _focusedMonth.month,
        day,
      );

      return Container(
        height: 112,
        margin:
            const EdgeInsets.all(
          3,
        ),
        padding:
            const EdgeInsets.all(
          10,
        ),
        decoration:
            BoxDecoration(
          color:
              const Color(
            0xFFFBFAF6,
          ),
          borderRadius:
              BorderRadius.circular(
            14,
          ),
        ),
        alignment:
            Alignment.topLeft,
        child: Text(
          '${outsideDate.day}',
          style:
              const TextStyle(
            fontWeight:
                FontWeight.w500,
            color:
                Color(
              0xFFC9C5BA,
            ),
          ),
        ),
      );
    }

    final DateTime cellDate =
        DateTime(
      _focusedMonth.year,
      _focusedMonth.month,
      day,
    );

    final bool isToday =
        _sameDate(
      cellDate,
      DateTime.now(),
    );

    final bool isSelected =
        _sameDate(
      cellDate,
      _selectedCalendarDate,
    );

    final List<
            QueryDocumentSnapshot<
                Map<String, dynamic>>>
        dayAssignments =
        assignments.where(
      (
        assignment,
      ) {
        final dynamic deadline =
            assignment
                .data()['deadline'];

        if (deadline
            is! Timestamp) {
          return false;
        }

        return _sameDate(
          deadline.toDate(),
          cellDate,
        );
      },
    ).toList();

    Color cellColor =
        Colors.white;

    if (isWeekend) {
      cellColor =
          const Color(
        0xFFFCFBF7,
      );
    }

    if (isSelected) {
      cellColor =
          softYellow;
    }

    return Padding(
      padding:
          const EdgeInsets.all(
        3,
      ),
      // Cell colour is on the Material so the hover
      // highlight is visible above it.
      child: Material(
        color: cellColor,
        borderRadius:
            BorderRadius.circular(
          14,
        ),
        child: InkWell(
          // =====================================================
          // CLICK DATE
          //
          // 1. Select date.
          // 2. Rebuild task list.
          // 3. Smooth scroll to list.
          // 4. DOES NOT open Assignment Detail automatically.
          // =====================================================

          onTap: () {
            setState(() {
              _selectedCalendarDate =
                  cellDate;
            });

            WidgetsBinding.instance
                .addPostFrameCallback(
              (_) {
                final BuildContext?
                    targetContext =
                    _selectedTasksKey
                        .currentContext;

                if (targetContext ==
                    null) {
                  return;
                }

                Scrollable.ensureVisible(
                  targetContext,
                  duration:
                      const Duration(
                    milliseconds: 500,
                  ),
                  curve:
                      Curves.easeInOutCubic,
                  alignment: 0.08,
                );
              },
            );
          },

          borderRadius:
              BorderRadius.circular(
            14,
          ),

          hoverColor:
              softYellow.withValues(
            alpha: 0.6,
          ),

          child: AnimatedContainer(
            duration:
                const Duration(
              milliseconds: 180,
            ),

            height: 112,

            padding:
                const EdgeInsets.all(
              8,
            ),

            decoration:
                BoxDecoration(
              borderRadius:
                  BorderRadius.circular(
                14,
              ),

              border:
                  Border.all(
                color:
                    isSelected
                        ? yellowColor
                        : const Color(
                            0xFFEFEBE0,
                          ),
                width:
                    isSelected
                        ? 2
                        : 1,
              ),
            ),

            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      alignment:
                          Alignment.center,

                      decoration:
                          BoxDecoration(
                        color:
                            isToday
                                ? yellowColor
                                : Colors
                                    .transparent,

                        shape:
                            BoxShape.circle,
                      ),

                      child: Text(
                        '$day',
                        style:
                            TextStyle(
                          fontWeight:
                              isToday
                                  ? FontWeight
                                      .w800
                                  : FontWeight
                                      .w600,
                          color:
                              isWeekend &&
                                      !isToday
                                  ? greyText
                                  : darkColor,
                        ),
                      ),
                    ),

                    const Spacer(),

                    if (dayAssignments
                        .isNotEmpty)
                      Container(
                        constraints:
                            const BoxConstraints(
                          minWidth: 20,
                        ),
                        height: 20,
                        alignment:
                            Alignment.center,
                        padding:
                            const EdgeInsets
                                .symmetric(
                          horizontal: 6,
                        ),
                        decoration:
                            BoxDecoration(
                          color:
                              darkColor,
                          borderRadius:
                              BorderRadius
                                  .circular(
                            20,
                          ),
                        ),
                        child: Text(
                          '${dayAssignments.length}',
                          style:
                              const TextStyle(
                            fontSize: 11,
                            fontWeight:
                                FontWeight
                                    .w800,
                            color:
                                Colors.white,
                          ),
                        ),
                      ),
                  ],
                ),

                const SizedBox(
                  height: 6,
                ),

                for (final assignment
                    in dayAssignments.take(
                  2,
                ))
                  Padding(
                    padding:
                        const EdgeInsets.only(
                      bottom: 4,
                    ),

                    child: Container(
                      width:
                          double.infinity,

                      padding:
                          const EdgeInsets
                              .symmetric(
                        horizontal: 7,
                        vertical: 4,
                      ),

                      decoration:
                          BoxDecoration(
                        color:
                            _calendarTaskColor(
                          assignment.data(),
                        ),

                        borderRadius:
                            BorderRadius
                                .circular(
                          7,
                        ),
                      ),

                      child: Text(
                        (assignment
                                    .data()[
                                'title'] ??
                                'Assignment')
                            .toString(),

                        maxLines: 1,

                        overflow:
                            TextOverflow
                                .ellipsis,

                        style:
                            const TextStyle(
                          fontSize: 11,
                          fontWeight:
                              FontWeight
                                  .w600,
                          color:
                              darkColor,
                        ),
                      ),
                    ),
                  ),

                if (dayAssignments.length >
                    2)
                  Text(
                    '+${dayAssignments.length - 2} more',
                    style:
                        const TextStyle(
                      fontSize: 11,
                      color: greyText,
                      fontWeight:
                          FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // =========================================================
  // SELECTED DATE TASKS
  // =========================================================

  Widget _buildSelectedDateTasks(
    List<
            QueryDocumentSnapshot<
                Map<String, dynamic>>>
        assignments,
  ) {
    final List<
            QueryDocumentSnapshot<
                Map<String, dynamic>>>
        selectedTasks =
        assignments.where(
      (
        assignment,
      ) {
        final dynamic value =
            assignment
                .data()['deadline'];

        if (value
            is! Timestamp) {
          return false;
        }

        return _sameDate(
          value.toDate(),
          _selectedCalendarDate,
        );
      },
    ).toList();

    final String dateKey =
        '${_selectedCalendarDate.year}-'
        '${_selectedCalendarDate.month}-'
        '${_selectedCalendarDate.day}';

    return Container(
      key:
          _selectedTasksKey,

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons
                    .event_note_outlined,
                color: darkColor,
              ),

              const SizedBox(
                width: 8,
              ),

              Expanded(
                child: Text(
                  'Tasks on '
                  '${_selectedCalendarDate.day} '
                  '${_calendarMonthName(_selectedCalendarDate.month)} '
                  '${_selectedCalendarDate.year}',
                  style:
                      const TextStyle(
                    fontSize: 18,
                    fontWeight:
                        FontWeight.w700,
                    color: darkColor,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(
            height: 15,
          ),

          // Smooth change when selected date changes.
          AnimatedSwitcher(
            duration:
                const Duration(
              milliseconds: 220,
            ),

            switchInCurve:
                Curves.easeOut,

            switchOutCurve:
                Curves.easeIn,

            child:
                selectedTasks.isEmpty
                    ? Container(
                        key:
                            ValueKey(
                          'empty-$dateKey',
                        ),

                        width:
                            double.infinity,

                        padding:
                            const EdgeInsets.all(
                          20,
                        ),

                        decoration:
                            BoxDecoration(
                          color:
                              lightGrey,
                          borderRadius:
                              BorderRadius
                                  .circular(
                            14,
                          ),
                        ),

                        child:
                            const Text(
                          'No assignments due on this date.',
                          style:
                              TextStyle(
                            color:
                                greyText,
                          ),
                        ),
                      )
                    : Column(
                        key:
                            ValueKey(
                          'tasks-$dateKey',
                        ),

                        children:
                            selectedTasks
                                .map(
                          (
                            assignment,
                          ) {
                            return _buildCalendarTaskCard(
                              assignment,
                            );
                          },
                        ).toList(),
                      ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // CALENDAR TASK CARD
  // =========================================================

  Widget _buildCalendarTaskCard(
    QueryDocumentSnapshot<Map<String, dynamic>>
        assignment,
  ) {
    final Map<String, dynamic> data =
        assignment.data();

    final String title =
        (data['title'] ??
                'Assignment')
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
        data['progress'] is num
            ? (data['progress']
                    as num)
                .toInt()
            : 0;

    return Padding(
      padding:
          const EdgeInsets.only(
        bottom: 10,
      ),

      child: InkWell(
        // Only task click opens detail page.
        onTap: () {
          _viewAssignment(
            assignment,
          );
        },

        borderRadius:
            BorderRadius.circular(
          14,
        ),

        child: Container(
          width:
              double.infinity,

          padding:
              const EdgeInsets.all(
            16,
          ),

          decoration:
              BoxDecoration(
            color:
                const Color(
              0xFFFFFBEC,
            ),

            borderRadius:
                BorderRadius.circular(
              14,
            ),

            border:
                Border.all(
              color:
                  const Color(
                0xFFE8E3D7,
              ),
            ),
          ),

          child: Row(
            children: [
              Container(
                width: 10,
                height: 48,
                decoration:
                    BoxDecoration(
                  color:
                      _calendarTaskColor(
                    data,
                  ),

                  borderRadius:
                      BorderRadius
                          .circular(
                    10,
                  ),
                ),
              ),

              const SizedBox(
                width: 14,
              ),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment
                          .start,
                  children: [
                    Text(
                      title,
                      style:
                          const TextStyle(
                        fontWeight:
                            FontWeight
                                .w700,
                        fontSize: 15,
                        color:
                            darkColor,
                      ),
                    ),

                    const SizedBox(
                      height: 4,
                    ),

                    Text(
                      '$courseCode • $status • $progress%',
                      style:
                          const TextStyle(
                        color:
                            greyText,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(
                width: 10,
              ),

              const Icon(
                Icons.chevron_right,
                color: greyText,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =========================================================
  // CALENDAR TASK COLOR
  // =========================================================

  Color _calendarTaskColor(
    Map<String, dynamic> data,
  ) {
    final String status =
        (data['status'] ?? '')
            .toString();

    final String priority =
        (data['priority'] ?? '')
            .toString();

    if (status ==
        'Completed') {
      return const Color(
        0xFFB7E4C7,
      );
    }

    if (priority == 'High') {
      return const Color(
        0xFFFFB4AB,
      );
    }

    if (status ==
        'In Progress') {
      return const Color(
        0xFFFFD966,
      );
    }

    return const Color(
      0xFFFFEFB5,
    );
  }
}

// ===========================================================
// CALENDAR DAY LABEL
// ===========================================================

class _CalendarDayLabel
    extends StatelessWidget {
  final String text;

  final bool weekend;

  const _CalendarDayLabel(
    this.text, {
    this.weekend = false,
  });

  @override
  Widget build(
    BuildContext context,
  ) {
    return Center(
      child: Padding(
        padding:
            const EdgeInsets.symmetric(
          vertical: 11,
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 12,
            fontWeight:
                FontWeight.w700,
            letterSpacing: 0.3,
            color: weekend
                ? const Color(
                    0xFF98A2B3,
                  )
                : const Color(
                    0xFF667085,
                  ),
          ),
        ),
      ),
    );
  }
}