part of '../add_assignment_page.dart';

// Date section, deadline bonus note and priority picker.

extension _AddAssignmentDatePriority on _AddAssignmentPageState {
  // =========================================================
  // DATE SECTION
  // =========================================================

  /// "Today", "Tomorrow", "In 5 days", "2 days ago"
  String? _relativeDayText(
    DateTime? date,
  ) {
    if (date == null) {
      return null;
    }

    final DateTime now =
        DateTime.now();

    final int days =
        DateTime(
      date.year,
      date.month,
      date.day,
    )
            .difference(
              DateTime(
                now.year,
                now.month,
                now.day,
              ),
            )
            .inDays;

    if (days == 0) {
      return 'Today';
    }

    if (days == 1) {
      return 'Tomorrow';
    }

    if (days == -1) {
      return 'Yesterday';
    }

    if (days > 1) {
      return 'In $days days';
    }

    return '${days.abs()} days ago';
  }

  Widget _buildDateSection({
    required String title,
    required String helper,
    required DateTime? value,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    final String? relative =
        _relativeDayText(
      value,
    );

    final bool isPast =
        relative != null &&
            relative.endsWith('ago') ||
            relative == 'Yesterday';

    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,

      children: [
        _buildLabel(
          title,
          isRequired: true,
        ),

        const SizedBox(
          height: 8,
        ),

        Material(
          color:
              const Color(
            0xFFFFFCF0,
          ),

          borderRadius:
              BorderRadius.circular(
            14,
          ),

          child: InkWell(
            onTap:
                onTap,

            borderRadius:
                BorderRadius.circular(
              14,
            ),

            hoverColor:
                _AddAssignmentPageState.softYellow,

            child:
                Container(
              width:
                  double.infinity,

              padding:
                  const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 15,
              ),

              decoration:
                  BoxDecoration(
                borderRadius:
                    BorderRadius.circular(
                  14,
                ),
                border: Border.all(
                  color:
                      const Color(
                    0xFFEDE7D3,
                  ),
                ),
              ),

              child:
                  Row(
                children: [
                  Icon(
                    icon,
                    color: _AddAssignmentPageState.greyText,
                  ),

                  const SizedBox(
                    width: 12,
                  ),

                  Expanded(
                    child: Text(
                      _formatDate(
                        value,
                      ),
                      style: TextStyle(
                        fontWeight:
                            value == null
                                ? FontWeight
                                    .w400
                                : FontWeight
                                    .w700,
                        color: value == null
                            ? const Color(
                                0xFF98A2B3,
                              )
                            : _AddAssignmentPageState.darkColor,
                      ),
                    ),
                  ),

                  if (relative != null)
                    Container(
                      padding:
                          const EdgeInsets
                              .symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration:
                          BoxDecoration(
                        color: isPast
                            ? const Color(
                                0xFFFFE2E2,
                              )
                            : _AddAssignmentPageState.softYellow,
                        borderRadius:
                            BorderRadius
                                .circular(
                          20,
                        ),
                      ),
                      child: Text(
                        relative,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight:
                              FontWeight
                                  .w700,
                          color: isPast
                              ? const Color(
                                  0xFFB42318,
                                )
                              : _AddAssignmentPageState.darkColor,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),

        const SizedBox(
          height: 6,
        ),

        Text(
          helper,
          style:
              const TextStyle(
            fontSize: 12,
            color: _AddAssignmentPageState.greyText,
          ),
        ),
      ],
    );
  }

  // =========================================================
  // DEADLINE BONUS NOTE
  // =========================================================
  //
  // Shown only when the user moves the deadline LATER than
  // the original deadline (anti-cheat explanation).
  // =========================================================

  Widget _buildDeadlineBonusNote() {
    if (!widget.isEditMode ||
        _deadline == null ||
        _originalDeadline == null) {
      return const SizedBox.shrink();
    }

    final DateTime newDate =
        DateTime(
      _deadline!.year,
      _deadline!.month,
      _deadline!.day,
    );

    final DateTime originalDate =
        DateTime(
      _originalDeadline!.year,
      _originalDeadline!.month,
      _originalDeadline!.day,
    );

    if (!newDate.isAfter(
      originalDate,
    )) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding:
          const EdgeInsets.only(
        top: 12,
      ),
      child: Container(
        width:
            double.infinity,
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
            12,
          ),
        ),
        child: Row(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.info_outline,
              size: 18,
              color: _AddAssignmentPageState.greyText,
            ),

            const SizedBox(
              width: 8,
            ),

            Expanded(
              child: Text(
                'Deadline extended. The finish-early bonus is still based on '
                'your original deadline (${_formatDate(_originalDeadline)}).',
                style:
                    const TextStyle(
                  fontSize: 12,
                  color: _AddAssignmentPageState.greyText,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // PRIORITY
  // =========================================================

  static const Map<String, String> _priorityHints = {
    'Low':
        'Low: can wait, not many marks or plenty of time.',
    'Medium':
        'Medium: normal assignment, plan it into your week.',
    'High':
        'High: urgent or worth many marks. Do this first.',
  };

  Color _priorityColor(
    String value,
  ) {
    switch (value) {
      case 'High':
        return const Color(0xFFE5484D);
      case 'Low':
        return const Color(0xFF30A46C);
      default:
        return const Color(0xFFF5A524);
    }
  }

  Widget _buildPrioritySection() {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,

      children: [
        Row(
          children: [
            Expanded(
              child:
                  _priorityButton(
                'Low',
              ),
            ),

            const SizedBox(
              width: 10,
            ),

            Expanded(
              child:
                  _priorityButton(
                'Medium',
              ),
            ),

            const SizedBox(
              width: 10,
            ),

            Expanded(
              child:
                  _priorityButton(
                'High',
              ),
            ),
          ],
        ),

        const SizedBox(
          height: 10,
        ),

        Text(
          _priorityHints[_priority] ??
              '',
          style:
              const TextStyle(
            fontSize: 12,
            color: _AddAssignmentPageState.greyText,
          ),
        ),
      ],
    );
  }

  Widget _priorityButton(
    String value,
  ) {
    final bool selected =
        _priority ==
            value;

    final Color color =
        _priorityColor(
      value,
    );

    return Material(
      color: selected
          ? color.withValues(
              alpha: 0.12,
            )
          : Colors.white,

      borderRadius:
          BorderRadius.circular(
        14,
      ),

      child: InkWell(
        onTap: () {
          _setPriority(
            value,
          );
        },

        borderRadius:
            BorderRadius.circular(
          14,
        ),

        child: AnimatedContainer(
          duration:
              const Duration(
            milliseconds: 160,
          ),

          padding:
              const EdgeInsets.symmetric(
            vertical: 14,
          ),

          decoration:
              BoxDecoration(
            borderRadius:
                BorderRadius.circular(
              14,
            ),
            border: Border.all(
              color: selected
                  ? color
                  : const Color(
                      0xFFEDE7D3,
                    ),
              width:
                  selected ? 2 : 1,
            ),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: color,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : null,
          ),

          child: Row(
            mainAxisAlignment:
                MainAxisAlignment.center,
            children: [
              Container(
                width: 10,
                height: 10,
                decoration:
                    ShapeDecoration(color: color, shape: const HexagonBorder(),),
              ),

              const SizedBox(
                width: 8,
              ),

              Text(
                value,
                style: TextStyle(
                  fontWeight: selected
                      ? FontWeight.w800
                      : FontWeight.w600,
                  color: _AddAssignmentPageState.darkColor,
                ),
              ),

              if (selected) ...[
                const SizedBox(
                  width: 6,
                ),

                Icon(
                  Icons.check_circle,
                  size: 16,
                  color: color,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
