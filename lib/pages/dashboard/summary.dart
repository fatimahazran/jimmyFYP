part of '../dashboard_page.dart';

// Welcome message and summary cards.

extension _DashboardSummary on _DashboardPageState {
  // =========================================================
  // WELCOME HERO
  // =========================================================
  //
  // Dark hive banner (same style as Login):
  //   left  -> date, greeting, a smart line, quick buttons
  //   right -> level, points and progress to the next level
  // =========================================================

  Widget _buildWelcomeSection(
    double width,
    List<
            QueryDocumentSnapshot<
                Map<String, dynamic>>>
        assignments,
  ) {
    final bool wide =
        width >= 900;

    final DateTime now =
        DateTime.now();

    final String name =
        _isLoadingName
            ? ''
            : ', $_userName';

    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(
          28,
        ),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF232838),
            Color(0xFF12141D),
          ],
        ),
      ),
      child: Stack(
        children: [
          const Positioned.fill(
            child: CustomPaint(
              painter: HoneycombPainter(),
            ),
          ),

          // Big faded bee
          Positioned(
            right: wide ? 260 : -40,
            bottom: -60,
            child: Transform.rotate(
              angle: -0.3,
              child: ColorFiltered(
                colorFilter: ColorFilter.mode(
                  Colors.white.withValues(
                    alpha: 0.04,
                  ),
                  BlendMode.srcIn,
                ),
                child: Image.asset(
                  'assets/images/bee.png',
                  width: 240,
                  height: 240,
                ),
              ),
            ),
          ),

          Padding(
            padding: EdgeInsets.all(
              width < 600 ? 22 : 34,
            ),
            child: wide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: _heroText(
                          now,
                          name,
                          assignments,
                        ),
                      ),

                      const SizedBox(
                        width: 28,
                      ),

                      SizedBox(
                        width: 300,
                        child: _heroLevelCard(),
                      ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _heroText(
                        now,
                        name,
                        assignments,
                      ),

                      const SizedBox(
                        height: 24,
                      ),

                      _heroLevelCard(),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  /// One friendly line based on the student's assignments.
  String _heroLine(
    List<
            QueryDocumentSnapshot<
                Map<String, dynamic>>>
        assignments,
  ) {
    if (assignments.isEmpty) {
      return 'Add your first assignment to start earning points and climbing levels.';
    }

    final DateTime now =
        DateTime.now();

    final DateTime today =
        DateTime(
      now.year,
      now.month,
      now.day,
    );

    final DateTime inSevenDays =
        today.add(
      const Duration(
        days: 7,
      ),
    );

    int dueSoon = 0;
    int overdue = 0;

    for (final document in assignments) {
      final Map<String, dynamic> data =
          document.data();

      if (data['status'] == 'Completed') {
        continue;
      }

      final dynamic value =
          data['deadline'];

      if (value is! Timestamp) {
        continue;
      }

      final DateTime date =
          value.toDate();

      final DateTime day =
          DateTime(
        date.year,
        date.month,
        date.day,
      );

      if (day.isBefore(today)) {
        overdue++;
      } else if (!day.isAfter(inSevenDays)) {
        dueSoon++;
      }
    }

    if (overdue > 0) {
      return overdue == 1
          ? '1 assignment is past its deadline. Finish it to clear your hive!'
          : '$overdue assignments are past their deadline. One step at a time, you can do it!';
    }

    if (dueSoon > 0) {
      return dueSoon == 1
          ? 'You have 1 assignment due in the next 7 days. Keep buzzing!'
          : 'You have $dueSoon assignments due in the next 7 days. Keep buzzing!';
    }

    return 'No deadlines this week. A great time to get ahead and earn the early bonus!';
  }

  Widget _heroText(
    DateTime now,
    String name,
    List<
            QueryDocumentSnapshot<
                Map<String, dynamic>>>
        assignments,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Date chip
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 6,
          ),
          decoration: BoxDecoration(
            color: _DashboardPageState.yellowColor.withValues(
              alpha: 0.1,
            ),
            borderRadius: BorderRadius.circular(
              20,
            ),
            border: Border.all(
              color: _DashboardPageState.yellowColor.withValues(
                alpha: 0.4,
              ),
            ),
          ),
          child: Text(
            '📅 ${friendlyDate(now)}',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),

        const SizedBox(
          height: 16,
        ),

        Text(
          '${greetingForTime(now)}$name! 👋',
          style: GoogleFonts.fredoka(
            fontSize: 36,
            fontWeight: FontWeight.w700,
            height: 1.15,
            color: Colors.white,
          ),
        ),

        const SizedBox(
          height: 10,
        ),

        Text(
          _heroLine(
            assignments,
          ),
          style: const TextStyle(
            fontSize: 15,
            height: 1.5,
            color: Color(0xFFD4D7E0),
          ),
        ),

        const SizedBox(
          height: 22,
        ),

        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _heroButton(
              label: 'New assignment',
              icon: Icons.add_rounded,
              primary: true,
              onTap: _openAddAssignmentPage,
            ),
            _heroButton(
              label: 'View all assignments',
              icon: Icons.assignment_rounded,
              primary: false,
              onTap: _openAssignmentManagement,
            ),
          ],
        ),
      ],
    );
  }

  Widget _heroButton({
    required String label,
    required IconData icon,
    required bool primary,
    required VoidCallback onTap,
  }) {
    final Widget button = Material(
      color: primary
          ? _DashboardPageState.yellowColor
          : Colors.white.withValues(
              alpha: 0.06,
            ),
      borderRadius: BorderRadius.circular(
        14,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(
          14,
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 13,
          ),
          decoration: primary
              ? null
              : BoxDecoration(
                  borderRadius: BorderRadius.circular(
                    14,
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(
                      alpha: 0.25,
                    ),
                  ),
                ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 19,
                color: primary
                    ? _DashboardPageState.darkColor
                    : Colors.white,
              ),

              const SizedBox(
                width: 8,
              ),

              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: primary
                      ? _DashboardPageState.darkColor
                      : Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (!primary) {
      return button;
    }

    // Solid shadow, like the Login button.
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(
          14,
        ),
        boxShadow: const [
          BoxShadow(
            color: Colors.black,
            offset: Offset(
              0,
              4,
            ),
          ),
        ],
      ),
      child: button,
    );
  }

  /// Level, points and progress to the next level.
  Widget _heroLevelCard() {
    final LevelInfo info =
        levelForPoints(
      _points,
    );

    return Container(
      padding: const EdgeInsets.all(
        20,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(
          alpha: 0.06,
        ),
        borderRadius: BorderRadius.circular(
          20,
        ),
        border: Border.all(
          color: Colors.white.withValues(
            alpha: 0.1,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              FloatingBee(
                child: Container(
                  width: 50,
                  height: 50,
                  alignment: Alignment.center,
                  decoration: const ShapeDecoration(color: _DashboardPageState.yellowColor, shape: HexagonBorder(),),
                  child: Text(
                    info.current.emoji,
                    style: const TextStyle(
                      fontSize: 26,
                    ),
                  ),
                ),
              ),

              const SizedBox(
                width: 12,
              ),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Level ${info.current.level}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFB8BCC8),
                      ),
                    ),
                    Text(
                      info.current.name,
                      style: GoogleFonts.fredoka(
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(
            height: 16,
          ),

          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              TweenAnimationBuilder<int>(
                tween: IntTween(
                  begin: 0,
                  end: _points,
                ),
                duration: const Duration(
                  milliseconds: 1000,
                ),
                curve: Curves.easeOutCubic,
                builder: (context, value, _) {
                  return Text(
                    '$value',
                    style: GoogleFonts.fredoka(
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      color: _DashboardPageState.yellowColor,
                      height: 1,
                    ),
                  );
                },
              ),

              const SizedBox(
                width: 6,
              ),

              const Padding(
                padding: EdgeInsets.only(
                  bottom: 3,
                ),
                child: Text(
                  'points',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFFB8BCC8),
                  ),
                ),
              ),

              const Spacer(),

              if (_pointsToday > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF5BBF7A).withValues(
                      alpha: 0.18,
                    ),
                    borderRadius: BorderRadius.circular(
                      20,
                    ),
                  ),
                  child: Text(
                    '+$_pointsToday today',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF8EE0A8),
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(
            height: 14,
          ),

          ClipRRect(
            borderRadius: BorderRadius.circular(
              20,
            ),
            child: TweenAnimationBuilder<double>(
              tween: Tween(
                begin: 0,
                end: info.progress,
              ),
              duration: const Duration(
                milliseconds: 1200,
              ),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) {
                return LinearProgressIndicator(
                  value: value,
                  minHeight: 9,
                  backgroundColor: Colors.white.withValues(
                    alpha: 0.12,
                  ),
                  color: _DashboardPageState.yellowColor,
                );
              },
            ),
          ),

          const SizedBox(
            height: 8,
          ),

          Text(
            info.isMaxLevel
                ? 'Highest level reached 👑'
                : '${info.pointsToNext} points to ${info.next!.emoji} ${info.next!.name}',
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFFB8BCC8),
            ),
          ),
        ],
      ),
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
              accent:
                  const Color(0xFFF0997B),
      ),

      _summaryCard(
        title:
            'Completed',

        value:
            '$completed',

        icon:
            Icons.check_circle_outline,
              accent:
                  const Color(0xFF5BBF7A),
      ),

      _summaryCard(
        title:
            'Upcoming Deadlines',

        value:
            '$upcoming',

        icon:
            Icons.calendar_month_outlined,
              accent:
                  const Color(0xFF7BA7F0),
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

    // Phone: 2 x 2 grid of compact cards.
    Widget pair(Widget a, Widget b) {
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: a),
            const SizedBox(width: 12),
            Expanded(child: b),
          ],
        ),
      );
    }

    return Column(
      children: [
        pair(cards[0], cards[1]),
        const SizedBox(height: 12),
        pair(cards[2], cards[3]),
      ],
    );
  }

  Widget _summaryCard({
    required String title,
    required String value,
    required IconData icon,
    Color accent = _DashboardPageState.yellowColor,
  }) {
    final int? number =
        int.tryParse(
      value,
    );

    const Color border =
        Color(0xFFEDE3C8);

    // Phones show the cards 2 per row, stacked inside.
    final bool compact =
        MediaQuery.sizeOf(context).width < 700;

    final Widget numberText = number == null
        ? Text(
            value,
            style: GoogleFonts.fredoka(
              fontSize: compact ? 28 : 34,
              fontWeight: FontWeight.w700,
              color: _DashboardPageState.darkColor,
            ),
          )
        : TweenAnimationBuilder<int>(
            tween: IntTween(
              begin: 0,
              end: number,
            ),
            duration: const Duration(
              milliseconds: 900,
            ),
            curve: Curves.easeOutCubic,
            builder: (context, shown, _) {
              return Text(
                '$shown',
                style: GoogleFonts.fredoka(
                  fontSize: compact ? 28 : 34,
                  fontWeight: FontWeight.w700,
                  color: _DashboardPageState.darkColor,
                ),
              );
            },
          );

    if (compact) {
      return Container(
        padding: const EdgeInsets.all(
          14,
        ),
        decoration: BoxDecoration(
          color: _DashboardPageState.cardColor,
          borderRadius: BorderRadius.circular(
            18,
          ),
          border: Border.all(
            color: border,
            width: 1.5,
          ),
          boxShadow: const [
            BoxShadow(
              color: border,
              offset: Offset(
                0,
                4,
              ),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: accent.withValues(
                      alpha: 0.22,
                    ),
                    borderRadius: BorderRadius.circular(
                      12,
                    ),
                  ),
                  child: Icon(
                    icon,
                    color: _DashboardPageState.darkColor,
                    size: 20,
                  ),
                ),
                const Spacer(),
                Container(
                  width: 9,
                  height: 9,
                  decoration: ShapeDecoration(
                    color: accent,
                    shape: const HexagonBorder(),
                  ),
                ),
              ],
            ),
            const SizedBox(
              height: 10,
            ),
            numberText,
            Text(
              title,
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.25,
                color: _DashboardPageState.greyText,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      constraints: const BoxConstraints(
        minHeight: 118,
      ),
      padding: const EdgeInsets.all(
        22,
      ),
      decoration: BoxDecoration(
        color: _DashboardPageState.cardColor,
        borderRadius: BorderRadius.circular(
          20,
        ),
        border: Border.all(
          color: border,
          width: 1.5,
        ),
        // Solid "sticker" shadow, like the Login button.
        boxShadow: const [
          BoxShadow(
            color: border,
            offset: Offset(
              0,
              5,
            ),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: accent.withValues(
                alpha: 0.22,
              ),
              borderRadius: BorderRadius.circular(
                16,
              ),
            ),
            child: Icon(
              icon,
              color: _DashboardPageState.darkColor,
              size: 26,
            ),
          ),

          const SizedBox(
            width: 16,
          ),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    color: _DashboardPageState.greyText,
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(
                  height: 4,
                ),

                // Counts up when the Dashboard opens.
                numberText,
              ],
            ),
          ),

          // Small coloured dot as the card's accent.
          Container(
            width: 10,
            height: 10,
            decoration: ShapeDecoration(color: accent, shape: const HexagonBorder(),),
          ),
        ],
      ),
    );
  }
}
