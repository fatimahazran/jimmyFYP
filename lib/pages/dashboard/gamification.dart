part of '../dashboard_page.dart';

// Gamification: your stats, ranking card and achievements preview.

extension _DashboardGamification on _DashboardPageState {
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
                  _DashboardPageState.greyText,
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
                    _DashboardPageState.yellowColor,

                foregroundColor:
                    _DashboardPageState.darkColor,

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
                  _DashboardPageState.darkColor,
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
                  _DashboardPageState.greyText,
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
                    _DashboardPageState.softYellow,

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
                      _DashboardPageState.darkColor,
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
                  _DashboardPageState.softYellow,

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
                              _DashboardPageState.greyText,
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
                              _DashboardPageState.darkColor,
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
                        _DashboardPageState.darkColor,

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
                  _DashboardPageState.greyText,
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
                                        _DashboardPageState.darkColor,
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
                                  _DashboardPageState.greyText,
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
                                  _DashboardPageState.yellowColor,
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
                            _DashboardPageState.greyText,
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
                  _DashboardPageState.darkColor,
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
                _DashboardPageState.darkColor,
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
                  _DashboardPageState.greyText,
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
                          : _DashboardPageState.greyText,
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
}
