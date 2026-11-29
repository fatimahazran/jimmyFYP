part of '../dashboard_page.dart';

// Welcome message and summary cards.

extension _DashboardSummary on _DashboardPageState {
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
                _DashboardPageState.darkColor,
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
            _DashboardPageState.cardColor,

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
                        _DashboardPageState.greyText,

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
                        _DashboardPageState.darkColor,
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
                  _DashboardPageState.yellowColor,

              borderRadius:
                  BorderRadius.circular(
                17,
              ),
            ),

            child:
                Icon(
              icon,

              color:
                  _DashboardPageState.darkColor,

              size:
                  28,
            ),
          ),
        ],
      ),
    );
  }
}
