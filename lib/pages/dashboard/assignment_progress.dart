part of '../dashboard_page.dart';

// Assignment progress: list, cards and empty state.

extension _DashboardAssignments on _DashboardPageState {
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
            _DashboardPageState.cardColor,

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
                            _DashboardPageState.greyText,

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
                      _DashboardPageState.yellowColor,

                  foregroundColor:
                      _DashboardPageState.darkColor,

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
                    _DashboardPageState.darkColor,

                padding:
                    const EdgeInsets.symmetric(
                  vertical:
                      15,
                ),

                side:
                    const BorderSide(
                  color:
                      _DashboardPageState.yellowColor,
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
                    _DashboardPageState.yellowColor,

                shape:
                    BoxShape.circle,
              ),

              child:
                  const Icon(
                Icons.assignment_outlined,

                size:
                    35,

                color:
                    _DashboardPageState.darkColor,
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
                    _DashboardPageState.darkColor,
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
                    _DashboardPageState.greyText,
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
                    _DashboardPageState.yellowColor,

                foregroundColor:
                    _DashboardPageState.darkColor,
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
                        _DashboardPageState.yellowColor,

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
                          _DashboardPageState.darkColor,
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
                          _DashboardPageState.darkColor,
                    ),
                  ),
                ),

                const Spacer(),

                const Icon(
                  Icons.calendar_today_outlined,

                  size:
                      15,

                  color:
                      _DashboardPageState.greyText,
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
                        _DashboardPageState.greyText,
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
                    _DashboardPageState.darkColor,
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
                        _DashboardPageState.greyText,
                  ),
                ),

                Text(
                  '$progress%',

                  style:
                      const TextStyle(
                    fontWeight:
                        FontWeight.w700,

                    color:
                        _DashboardPageState.darkColor,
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
                      : _DashboardPageState.yellowColor,
            ),
          ],
        ),
      ),
    );
  }
}
