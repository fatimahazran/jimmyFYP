part of '../assignment_management_page.dart';

// Assignment list: table rows, mobile cards, badges and empty state.

extension _AssignmentList on _AssignmentManagementPageState {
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
          jimmyCardDecoration(),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Padding(
            padding:
                EdgeInsets.all(
              jimmyCardPadding(context),
            ),

            child: JimmyHeaderRow(
              breakpoint: 380,
              title: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment
                            .start,
                    children: [
                      jimmySectionTitle(
                      emoji: '📋',
                      title: 'Your Assignments',
                      subtitle:
                          '${assignments.length} task${assignments.length == 1 ? '' : 's'} • sorted by deadline',
                    ),
                    ],
                  ),

                action: ElevatedButton.icon(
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
                        _AssignmentManagementPageState.yellowColor,
                    foregroundColor:
                        _AssignmentManagementPageState.darkColor,
                    elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                        textStyle: const TextStyle(fontWeight: FontWeight.w800),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: const BorderSide(color: _AssignmentManagementPageState.darkColor, width: 1.5),
                        ),
                  ),
                ),
            ),
          ),

          const Divider(height: 1, color: jimmyCardBorder),

          if (assignments.isEmpty)
            _buildEmptyState()
          else
            LayoutBuilder(
              builder: (
                context,
                constraints,
              ) {
                // Tablet: 2 cards per row.
                if (constraints.maxWidth >= 560 &&
                    constraints.maxWidth < 800) {
                  return Column(
                    children: [
                      for (int i = 0;
                          i < assignments.length;
                          i += 2) ...[
                        if (i > 0)
                          const Divider(
                            height: 1,
                            color: jimmyCardBorder,
                          ),
                        IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment:
                                CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: _buildMobileAssignmentCard(
                                  assignments[i],
                                ),
                              ),
                              const VerticalDivider(
                                width: 1,
                                color: jimmyCardBorder,
                              ),
                              Expanded(
                                child: i + 1 < assignments.length
                                    ? _buildMobileAssignmentCard(
                                        assignments[i + 1],
                                      )
                                    : const SizedBox(),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  );
                }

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
                            const Divider(height: 1, color: jimmyCardBorder),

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

                    const Divider(height: 1, color: jimmyCardBorder),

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
                              const Divider(height: 1, color: jimmyCardBorder),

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
    return Container(
      color: const Color(0xFFFFFBEC),
      child: const Padding(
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
                color: _AssignmentManagementPageState.greyText,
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
                color: _AssignmentManagementPageState.greyText,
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
                color: _AssignmentManagementPageState.greyText,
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
                color: _AssignmentManagementPageState.greyText,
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
                color: _AssignmentManagementPageState.greyText,
              ),
            ),
          ),
        ],
      ),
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

                Padding(
                  // Keeps long titles away from the deadline.
                  padding: const EdgeInsets.only(
                    right: 18,
                  ),
                  child: Text(
                  title,
                  maxLines: 2,
                  overflow:
                      TextOverflow.ellipsis,
                  style:
                      const TextStyle(
                    fontSize: 17,
                    fontWeight:
                        FontWeight.w700,
                    color: _AssignmentManagementPageState.darkColor,
                  ),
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
                    color: _AssignmentManagementPageState.darkColor,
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
                              _AssignmentManagementPageState.greyText,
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
                            : _AssignmentManagementPageState.yellowColor,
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
        18,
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
              color: _AssignmentManagementPageState.darkColor,
            ),
          ),

          const SizedBox(
            height: 12,
          ),

          // Deadline on the left, actions on the right.
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Deadline: ${_formatDate(deadline)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(
                      height: 3,
                    ),
                    Text(
                      _deadlineMessage(
                        deadline,
                      ),
                      style: TextStyle(
                        color: _deadlineColor(
                          deadline,
                          status,
                        ),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              _actionButton(
                icon: Icons.visibility_outlined,
                tooltip: 'View',
                onPressed: () {
                  _viewAssignment(
                    document,
                  );
                },
              ),
              const SizedBox(
                width: 6,
              ),
              _actionButton(
                icon: Icons.edit_outlined,
                tooltip: 'Edit',
                onPressed: () {
                  _editAssignment(
                    document,
                  );
                },
              ),
              const SizedBox(
                width: 6,
              ),
              _actionButton(
                icon: Icons.delete_outline,
                tooltip: 'Delete',
                onPressed: () {
                  _deleteAssignment(
                    document,
                  );
                },
              ),
            ],
          ),

          const SizedBox(
            height: 16,
          ),

          Row(
            mainAxisAlignment:
                MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Progress',
                style: TextStyle(
                  color: _AssignmentManagementPageState.greyText,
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
                    : _AssignmentManagementPageState.yellowColor,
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
        color: _AssignmentManagementPageState.softYellow,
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
          color: _AssignmentManagementPageState.darkColor,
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
          color: _AssignmentManagementPageState.darkColor,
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
          _AssignmentManagementPageState.softYellow;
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
          color: _AssignmentManagementPageState.darkColor,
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
              ShapeDecoration(color:
                const Color(
              0xFFFAF9F5,
            ), shape: HexagonBorder(side: BorderSide(
              color:
                  const Color(
                0xFFE4E0D6,
              ),
            )),),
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
              color: _AssignmentManagementPageState.darkColor,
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
                  const ShapeDecoration(color:
                    _AssignmentManagementPageState.softYellow, shape: HexagonBorder(),),
              child: const Icon(
                Icons.assignment_outlined,
                size: 40,
                color: _AssignmentManagementPageState.darkColor,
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
                color: _AssignmentManagementPageState.darkColor,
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
                color: _AssignmentManagementPageState.greyText,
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
                    _AssignmentManagementPageState.yellowColor,
                foregroundColor:
                    _AssignmentManagementPageState.darkColor,
                elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                        textStyle: const TextStyle(fontWeight: FontWeight.w800),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: const BorderSide(color: _AssignmentManagementPageState.darkColor, width: 1.5),
                        ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
