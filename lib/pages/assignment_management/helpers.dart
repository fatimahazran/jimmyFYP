part of '../assignment_management_page.dart';

// Date, deadline, weekly progress, streak and filter helpers.

extension _AssignmentHelpers on _AssignmentManagementPageState {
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
      return _AssignmentManagementPageState.greyText;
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

    return _AssignmentManagementPageState.greyText;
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
}
