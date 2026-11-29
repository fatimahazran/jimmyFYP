part of '../assignment_management_page.dart';

// Sidebar: upcoming deadlines, weekly goal and streak reminder.

extension _AssignmentSidebar on _AssignmentManagementPageState {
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
        color: _AssignmentManagementPageState.cardColor,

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
                    color: _AssignmentManagementPageState.darkColor,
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
                    color: _AssignmentManagementPageState.greyText,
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
                    color: _AssignmentManagementPageState.greyText,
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
          color: _AssignmentManagementPageState.softYellow,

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
                    _AssignmentManagementPageState.yellowColor,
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
                      color: _AssignmentManagementPageState.darkColor,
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
                            _AssignmentManagementPageState.greyText,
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
        color: _AssignmentManagementPageState.cardColor,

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
                color: _AssignmentManagementPageState.darkColor,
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
                  color: _AssignmentManagementPageState.darkColor,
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
                  color: _AssignmentManagementPageState.greyText,
                ),
              ),

              Text(
                '$completedThisWeek / $weeklyTarget',
                style:
                    const TextStyle(
                  fontWeight:
                      FontWeight.w700,
                  color: _AssignmentManagementPageState.darkColor,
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
                    : _AssignmentManagementPageState.yellowColor,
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
              color: _AssignmentManagementPageState.greyText,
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
              color: _AssignmentManagementPageState.softYellow,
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
                color: _AssignmentManagementPageState.darkColor,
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
              color: _AssignmentManagementPageState.greyText,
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
        color: _AssignmentManagementPageState.darkColor,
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
                color: _AssignmentManagementPageState.yellowColor,
              ),

              const SizedBox(
                width: 9,
              ),

              const Expanded(
                child: Text(
                  'KEEP THE STREAK',
                  style: TextStyle(
                    color:
                        _AssignmentManagementPageState.yellowColor,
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
                        _AssignmentManagementPageState.yellowColor,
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
                          _AssignmentManagementPageState.darkColor,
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
                    _AssignmentManagementPageState.yellowColor,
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
}
