import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../data/user_stats.dart';
import '../widgets/jimmy_top_bar.dart';

import 'add_assignment_page.dart';
import 'assignment_detail_page.dart';

part 'assignment_management/helpers.dart';
part 'assignment_management/sidebar.dart';
part 'assignment_management/assignment_list.dart';
part 'assignment_management/calendar.dart';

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
          const JimmyTopBar(
            current: JimmyNavPage.assignments,
          ),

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

  void _selectCalendarDate(
    DateTime date,
  ) {
    setState(() {
      _selectedCalendarDate =
          date;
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

}
