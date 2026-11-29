part of '../dashboard_page.dart';

// Bottom section: notifications and quick actions.

extension _DashboardBottom on _DashboardPageState {
  // =========================================================
  // BOTTOM SECTION
  // =========================================================

  Widget _buildBottomSection(
    double width,
  ) {
    if (width >=
        900) {
      return Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          Expanded(
            flex:
                2,

            child:
                _buildNotifications(),
          ),

          const SizedBox(
            width:
                25,
          ),

          Expanded(
            child:
                _buildQuickActions(),
          ),
        ],
      );
    }

    return Column(
      children: [
        _buildNotifications(),

        const SizedBox(
          height:
              25,
        ),

        _buildQuickActions(),
      ],
    );
  }

  // =========================================================
  // NOTIFICATIONS
  // =========================================================
  //
  // Shows the SAME live notifications as the bell
  // (lib/widgets/jimmy_notifications.dart):
  // overdue, due soon, daily motivation and recent points.
  // =========================================================

  Widget _buildNotifications() {
    return JimmyNotificationsBuilder(
      builder: (
        context,
        data,
      ) {
        // Show up to 4 here. "View all" opens the bell panel.
        final List<JimmyNotification> preview =
            data.items
                .take(
                  4,
                )
                .toList();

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
              Row(
                children: [
                  const Text(
                    'Notifications',

                    style:
                        TextStyle(
                      fontSize:
                          22,

                      fontWeight:
                          FontWeight.w700,
                    ),
                  ),

                  // "3 new" chip
                  if (data.unreadCount >
                      0) ...[
                    const SizedBox(
                      width:
                          10,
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
                            const Color(
                          0xFFE5484D,
                        ),

                        borderRadius:
                            BorderRadius.circular(
                          20,
                        ),
                      ),

                      child:
                          Text(
                        '${data.unreadCount} new',

                        style:
                            const TextStyle(
                          color:
                              Colors.white,

                          fontSize:
                              12,

                          fontWeight:
                              FontWeight.w700,
                        ),
                      ),
                    ),
                  ],

                  const Spacer(),

                  if (data.items.length >
                      preview.length)
                    TextButton(
                      onPressed:
                          () {
                        showNotificationsPanel(
                          context,

                          previousLastSeen:
                              data.lastSeen,
                        );
                      },

                      style:
                          TextButton.styleFrom(
                        foregroundColor:
                            _DashboardPageState.darkColor,
                      ),

                      child:
                          Text(
                        'View all (${data.items.length})',

                        style:
                            const TextStyle(
                          fontWeight:
                              FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),

              const SizedBox(
                height:
                    8,
              ),

              const Text(
                'Reminders and updates to keep you on track.',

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

              if (preview.isEmpty) ...[
                const SizedBox(
                  height:
                      15,
                ),

                const Center(
                  child:
                      Text(
                    'No notifications yet.',

                    style:
                        TextStyle(
                      color:
                          _DashboardPageState.greyText,
                    ),
                  ),
                ),

                const SizedBox(
                  height:
                      30,
                ),
              ] else
                Container(
                  decoration:
                      BoxDecoration(
                    border:
                        Border.all(
                      color:
                          const Color(
                        0xFFEFEBE0,
                      ),
                    ),

                    borderRadius:
                        BorderRadius.circular(
                      14,
                    ),
                  ),

                  clipBehavior:
                      Clip.antiAlias,

                  child:
                      Column(
                    children: [
                      for (int i = 0;
                          i <
                              preview.length;
                          i++) ...[
                        NotificationTile(
                          item:
                              preview[i],

                          isNew:
                              data.isNew(
                            preview[i],
                          ),

                          onTap:
                              preview[i].assignmentId ==
                                      null
                                  ? null
                                  : () {
                                      _openAssignmentDetail(
                                        preview[i]
                                            .assignmentId!,
                                      );
                                    },
                        ),

                        if (i <
                            preview.length -
                                1)
                          const Divider(
                            height:
                                1,
                          ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  // =========================================================
  // QUICK ACTIONS
  // =========================================================

  Widget _buildQuickActions() {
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
            'Quick Actions',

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
                8,
          ),

          const Text(
            'Jump to common tasks.',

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

          _quickButton(
            icon:
                Icons.add_task,

            label:
                'Add Assignment',

            primary:
                true,

            onPressed:
                _openAddAssignmentPage,
          ),

          const SizedBox(
            height:
                12,
          ),

          _quickButton(
            icon:
                Icons.assignment_outlined,

            label:
                'Assignment Management',

            onPressed:
                _openAssignmentManagement,
          ),

          const SizedBox(
            height:
                12,
          ),

          _quickButton(
            icon:
                Icons.leaderboard_outlined,

            label:
                'Leaderboard',

            onPressed:
                _openLeaderboard,
          ),

          const SizedBox(
            height:
                12,
          ),

          _quickButton(
            icon:
                Icons.emoji_events_outlined,

            label:
                'Achievements',

            onPressed:
                _openAchievements,
          ),

          const SizedBox(
            height:
                12,
          ),

          _quickButton(
            icon:
                Icons.menu_book_outlined,

            label:
                'My Journal',

            onPressed:
                _openJournal,
          ),

          const SizedBox(
            height:
                12,
          ),

          _quickButton(
            icon:
                Icons.settings_outlined,

            label:
                'Settings',

            onPressed:
                _openSettings,
          ),
        ],
      ),
    );
  }

  Widget _quickButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
    bool primary = false,
  }) {
    return SizedBox(
      width:
          double.infinity,

      height:
          50,

      child:
          OutlinedButton.icon(
        onPressed:
            onPressed,

        icon:
            Icon(
          icon,
        ),

        label:
            Text(
          label,
        ),

        style:
            OutlinedButton.styleFrom(
          alignment:
              Alignment.centerLeft,

          backgroundColor:
              _DashboardPageState.softYellow,

          foregroundColor:
              _DashboardPageState.darkColor,

          side:
              const BorderSide(
            color:
                _DashboardPageState.yellowColor,
          ),

          shape:
              RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(
              13,
            ),
          ),
        ),
      ),
    );
  }
}
