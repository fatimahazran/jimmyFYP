part of '../assignment_management_page.dart';

// Calendar view: grid, cells and selected-date task list.

extension _AssignmentCalendar on _AssignmentManagementPageState {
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
        color: _AssignmentManagementPageState.cardColor,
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
                          _AssignmentManagementPageState.softYellow,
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
                          _AssignmentManagementPageState.darkColor,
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
                                _AssignmentManagementPageState.darkColor,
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
                                _AssignmentManagementPageState.greyText,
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
                      _AssignmentManagementPageState.lightGrey,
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
                          _AssignmentManagementPageState.yellowColor,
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
                                  _AssignmentManagementPageState.darkColor,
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
                              _AssignmentManagementPageState.lightGrey,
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
          hoverColor: _AssignmentManagementPageState.softYellow,
          child: SizedBox(
            width: 36,
            height: 36,
            child: Icon(
              icon,
              color: _AssignmentManagementPageState.darkColor,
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
            color: _AssignmentManagementPageState.greyText,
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
          _AssignmentManagementPageState.softYellow;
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
            _selectCalendarDate(
              cellDate,
            );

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
              _AssignmentManagementPageState.softYellow.withValues(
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
                        ? _AssignmentManagementPageState.yellowColor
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
                                ? _AssignmentManagementPageState.yellowColor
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
                                  ? _AssignmentManagementPageState.greyText
                                  : _AssignmentManagementPageState.darkColor,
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
                              _AssignmentManagementPageState.darkColor,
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
                              _AssignmentManagementPageState.darkColor,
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
                      color: _AssignmentManagementPageState.greyText,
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
                color: _AssignmentManagementPageState.darkColor,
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
                    color: _AssignmentManagementPageState.darkColor,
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
                              _AssignmentManagementPageState.lightGrey,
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
                                _AssignmentManagementPageState.greyText,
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
                            _AssignmentManagementPageState.darkColor,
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
                            _AssignmentManagementPageState.greyText,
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
                color: _AssignmentManagementPageState.greyText,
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
