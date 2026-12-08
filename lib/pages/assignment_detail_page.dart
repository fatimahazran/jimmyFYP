import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../widgets/auth_widgets.dart';
import '../widgets/jimmy_card.dart';
import '../widgets/jimmy_top_bar.dart';

import 'add_assignment_page.dart';
import '../widgets/hex_widgets.dart';

class AssignmentDetailPage extends StatelessWidget {
  final String assignmentId;

  const AssignmentDetailPage({
    super.key,
    required this.assignmentId,
  });

  static const Color backgroundColor =
      Color(0xFFFFF9EC);

  static const Color darkColor =
      Color(0xFF161925);

  static const Color greyText =
      Color(0xFF667085);

  static const Color yellowColor =
      Color.fromARGB(255, 255, 219, 56);

  static const Color softYellow =
      Color.fromARGB(255, 255, 247, 214);

  // =========================================================
  // DATE
  // =========================================================

  String _formatTimestamp(
    dynamic value,
  ) {
    if (value is! Timestamp) {
      return '-';
    }

    final DateTime date =
        value.toDate();

    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  String _formatDateTime(
    dynamic value,
  ) {
    if (value is! Timestamp) {
      return 'Just now';
    }

    final DateTime date =
        value.toDate();

    final int hour =
        date.hour;

    final int displayHour =
        hour == 0
            ? 12
            : hour > 12
                ? hour - 12
                : hour;

    final String period =
        hour >= 12
            ? 'PM'
            : 'AM';

    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year} '
        '$displayHour:'
        '${date.minute.toString().padLeft(2, '0')} '
        '$period';
  }

  // =========================================================
  // OPEN LINK
  // =========================================================

  Future<void> _openEvidenceLink(
    BuildContext context,
    String link,
  ) async {
    final Uri? parsed =
        Uri.tryParse(link.trim());

    // SECURITY: only open normal web links
    // (blocks javascript:, file:, data: ...).
    final Uri? uri =
        parsed != null &&
                (parsed.scheme == 'https' ||
                    parsed.scheme == 'http') &&
                parsed.host.isNotEmpty
            ? parsed
            : null;

    if (uri == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content:
              Text(
            'Invalid evidence link.',
          ),
        ),
      );

      return;
    }

    final bool success =
        await launchUrl(
      uri,
      mode:
          LaunchMode.externalApplication,
    );

    if (!success &&
        context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content:
              Text(
            'Unable to open evidence link.',
          ),
        ),
      );
    }
  }

  Future<void> _copyEvidenceLink(
    BuildContext context,
    String link,
  ) async {
    await Clipboard.setData(
      ClipboardData(
        text:
            link,
      ),
    );

    if (!context.mounted) {
      return;
    }

    ScaffoldMessenger.of(context)
        .showSnackBar(
      const SnackBar(
        content:
            Text(
          'Evidence link copied.',
        ),
      ),
    );
  }

  // =========================================================
  // BUILD
  // =========================================================

  @override
  Widget build(
    BuildContext context,
  ) {
    return Scaffold(
      backgroundColor:
          backgroundColor,

      body: Stack(
        fit: StackFit.expand,
        children: [
          const Positioned.fill(
            child: CustomPaint(
              painter: AuthDotsPainter(),
            ),
          ),

          Column(
        children: [
          // Shared top bar (lib/widgets/jimmy_top_bar.dart)
          const JimmyTopBar(
            current: JimmyNavPage.assignments,
            onSubPage: true,
          ),

          Expanded(
            child:
          StreamBuilder<
              DocumentSnapshot<
                  Map<String, dynamic>>>(
        stream:
            FirebaseFirestore
                .instance
                .collection(
                  'assignments',
                )
                .doc(
                  assignmentId,
                )
                .snapshots(),

        builder:
            (
          context,
          snapshot,
        ) {
          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child:
                  CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child:
                  Text(
                'Error: ${snapshot.error}',
              ),
            );
          }

          if (!snapshot.hasData ||
              !snapshot.data!.exists) {
            return const Center(
              child:
                  Text(
                'Assignment not found.',
              ),
            );
          }

          final Map<String, dynamic> data =
              snapshot.data!.data()!;

          final String title =
              (data['title'] ??
                      'Untitled')
                  .toString();

          final String courseCode =
              (data['courseCode'] ??
                      '-')
                  .toString();

          final String priority =
              (data['priority'] ??
                      'Medium')
                  .toString();

          final String status =
              (data['status'] ??
                      'Pending')
                  .toString();

          final String info =
              (data['info'] ??
                      '')
                  .toString();

          final String reflection =
              (data['reflection'] ??
                      '')
                  .toString();

          final String requirement =
              (data['requirement'] ??
                      '')
                  .toString();

          final String aiText =
              data['aiHelp'] is Map
                  ? ((data['aiHelp']
                              as Map)['text'] ??
                          '')
                      .toString()
                  : '';

          final String evidenceLink =
              (data['evidenceLink'] ??
                      '')
                  .toString();

          final int progress =
              data['progress'] is num
                  ? (data['progress']
                          as num)
                      .toInt()
                  : 0;

          // Total points earned from this assignment.
          final int assignmentPoints =
              data['pointsEarned'] is num
                  ? (data['pointsEarned']
                          as num)
                      .toInt()
                  : 0;

          return SingleChildScrollView(
            padding:
                const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 30,
            ),

            child: Center(
              child: ConstrainedBox(
                constraints:
                    const BoxConstraints(
                  maxWidth: 1100,
                ),

                child: Column(
                  children: [
                    // =========================================
                    // SUMMARY (title, progress, key facts,
                    // Update Progress button)
                    // =========================================

                    _buildSummaryCard(
                      context: context,
                      data: data,
                      title: title,
                      courseCode: courseCode,
                      priority: priority,
                      status: status,
                      progress: progress,
                      assignmentPoints:
                          assignmentPoints,
                    ),

                    const SizedBox(
                      height: 18,
                    ),

                    // =========================================
                    // DETAILS + HISTORY
                    // (side by side on wide screens)
                    // =========================================

                    LayoutBuilder(
                      builder: (
                        context,
                        constraints,
                      ) {
                        final Widget details =
                            Column(
                          children: [
                            _detailSection(
                              emoji: '📄',
                              title:
                                  'About this assignment',
                              child: _textBox(
                                info.isEmpty
                                    ? 'No additional information.'
                                    : info,
                              ),
                            ),

                            if (requirement
                                .isNotEmpty) ...[
                              const SizedBox(
                                height: 18,
                              ),
                              _detailSection(
                                emoji: '📋',
                                title:
                                    'Requirement',
                                child: _textBox(
                                  requirement,
                                ),
                              ),
                            ],

                            if (aiText
                                .isNotEmpty) ...[
                              const SizedBox(
                                height: 18,
                              ),
                              _detailSection(
                                emoji: '🐝',
                                title:
                                    'Jimmy AI explains',
                                child: _textBox(
                                  aiText,
                                ),
                              ),
                            ],

                            const SizedBox(
                              height: 18,
                            ),

                            _detailSection(
                              emoji: '✍️',
                              title:
                                  'Latest reflection',
                              child: _textBox(
                                reflection.isEmpty
                                    ? 'No reflection added for the latest update.'
                                    : reflection,
                              ),
                            ),

                            const SizedBox(
                              height: 18,
                            ),

                            _detailSection(
                              emoji: '🔗',
                              title:
                                  'Latest evidence',
                              child:
                                  evidenceLink.isEmpty
                                      ? _textBox(
                                          'No evidence link added for the latest update.',
                                        )
                                      : _evidenceLinkCard(
                                          context:
                                              context,
                                          link:
                                              evidenceLink,
                                        ),
                            ),
                          ],
                        );

                        if (constraints.maxWidth >=
                            900) {
                          return Row(
                            crossAxisAlignment:
                                CrossAxisAlignment
                                    .start,
                            children: [
                              Expanded(
                                flex: 5,
                                child: details,
                              ),

                              const SizedBox(
                                width: 18,
                              ),

                              Expanded(
                                flex: 6,
                                child:
                                    _buildProgressHistory(),
                              ),
                            ],
                          );
                        }

                        return Column(
                          children: [
                            details,

                            const SizedBox(
                              height: 18,
                            ),

                            _buildProgressHistory(),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
          ),
        ],
      ),
        ],
      ),
    );
  }

  // =========================================================
  // SUMMARY CARD
  // =========================================================

  /// Deadline text + colour, e.g. "In 3 days", "Overdue by 2 days".
  (String, Color) _deadlineStatus(
    dynamic deadline,
    String status,
  ) {
    if (status == 'Completed') {
      return (
        'Completed ✅',
        const Color(0xFF067647),
      );
    }

    if (deadline is! Timestamp) {
      return (
        'No deadline',
        greyText,
      );
    }

    final DateTime now =
        DateTime.now();

    final DateTime date =
        deadline.toDate();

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

    if (days < 0) {
      return (
        'Overdue by ${days.abs()} day${days.abs() == 1 ? '' : 's'}',
        const Color(0xFFB42318),
      );
    }

    if (days == 0) {
      return (
        'Due today',
        const Color(0xFFB42318),
      );
    }

    if (days == 1) {
      return (
        'Due tomorrow',
        const Color(0xFFB54708),
      );
    }

    return (
      'In $days days',
      days <= 3
          ? const Color(0xFFB54708)
          : greyText,
    );
  }

  String _progressMessage(
    int progress,
  ) {
    if (progress >= 100) {
      return 'Completed. Great work! 🎉';
    }

    if (progress >= 75) {
      return 'Almost done. Keep going! 🔥';
    }

    if (progress >= 50) {
      return 'Halfway there ⚡';
    }

    if (progress > 0) {
      return 'In progress. Update it whenever you work on it.';
    }

    return 'Not started yet. Tap "Update Progress" when you begin.';
  }

  Widget _buildSummaryCard({
    required BuildContext context,
    required Map<String, dynamic> data,
    required String title,
    required String courseCode,
    required String priority,
    required String status,
    required int progress,
    required int assignmentPoints,
  }) {
    final (String, Color) deadlineInfo =
        _deadlineStatus(
      data['deadline'],
      status,
    );

    final Widget updateButton =
        ElevatedButton.icon(
      onPressed: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (
              context,
            ) =>
                AddAssignmentPage(
              assignmentId:
                  assignmentId,
              initialData:
                  data,
            ),
          ),
        );
      },

      icon: const Icon(
        Icons.trending_up_rounded,
      ),

      label: const Text(
        'Update Progress',
        style: TextStyle(
          fontWeight:
              FontWeight.w800,
        ),
      ),

      style:
          ElevatedButton.styleFrom(
        backgroundColor:
            yellowColor,
        foregroundColor:
            darkColor,
        elevation: 0,
        padding:
            const EdgeInsets.symmetric(
          horizontal: 22,
          vertical: 16,
        ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: darkColor, width: 1.5),
              ),
      ),
    );

    return Container(
      width:
          double.infinity,

      padding:
          const EdgeInsets.all(
        28,
      ),

      decoration:
          jimmyCardDecoration(),

      child: LayoutBuilder(
        builder: (
          context,
          constraints,
        ) {
          final bool wide =
              constraints.maxWidth >=
                  650;

          return Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              // ---------- Badges + button ----------
              Row(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _badge(
                          courseCode,
                          softYellow,
                        ),

                        _badge(
                          '$priority priority',
                          _priorityColor(
                            priority,
                          ),
                        ),

                        _badge(
                          status,
                          _statusColor(
                            status,
                          ),
                        ),
                      ],
                    ),
                  ),

                  if (wide) updateButton,
                ],
              ),

              const SizedBox(
                height: 16,
              ),

              // ---------- Title ----------
              Text(
                title,
                style:
                    GoogleFonts.fredoka(fontSize: 34, fontWeight: FontWeight.w700, color: darkColor),
              ),

              const SizedBox(
                height: 20,
              ),

              // ---------- Progress ----------
              Row(
                children: [
                  Expanded(
                    child:
                        LinearProgressIndicator(
                      value:
                          progress / 100,
                      minHeight: 16,
                      borderRadius:
                          BorderRadius.circular(
                        20,
                      ),
                      backgroundColor:
                          const Color(0xFFF3EDDC),
                      color:
                          progress >= 100
                              ? Colors.green
                              : yellowColor,
                    ),
                  ),

                  const SizedBox(
                    width: 14,
                  ),

                  Text(
                    '$progress%',
                    style:
                        GoogleFonts.fredoka(fontSize: 26, fontWeight: FontWeight.w700, color: darkColor),
                  ),
                ],
              ),

              const SizedBox(
                height: 8,
              ),

              Text(
                _progressMessage(
                  progress,
                ),
                style:
                    const TextStyle(
                  color: greyText,
                  fontSize: 13,
                ),
              ),

              const SizedBox(
                height: 22,
              ),

              // ---------- Key facts ----------
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _factTile(
                    width: wide
                        ? (constraints.maxWidth -
                                36) /
                            4
                        : (constraints.maxWidth -
                                12) /
                            2,
                    emoji: '📅',
                    label: 'Deadline',
                    value:
                        _formatTimestamp(
                      data['deadline'],
                    ),
                    note:
                        deadlineInfo.$1,
                    noteColor:
                        deadlineInfo.$2,
                  ),

                  _factTile(
                    width: wide
                        ? (constraints.maxWidth -
                                36) /
                            4
                        : (constraints.maxWidth -
                                12) /
                            2,
                    emoji: '🎯',
                    label:
                        'Planned finish',
                    value:
                        _formatTimestamp(
                      data['estimatedCompletionDate'],
                    ),
                    note:
                        'Your own target',
                  ),

                  _factTile(
                    width: wide
                        ? (constraints.maxWidth -
                                36) /
                            4
                        : (constraints.maxWidth -
                                12) /
                            2,
                    emoji: '⭐',
                    label:
                        'Points earned',
                    value:
                        '$assignmentPoints points',
                    note:
                        'From this assignment',
                  ),

                  _factTile(
                    width: wide
                        ? (constraints.maxWidth -
                                36) /
                            4
                        : (constraints.maxWidth -
                                12) /
                            2,
                    emoji: '🕒',
                    label:
                        'Last updated',
                    value:
                        _formatTimestamp(
                      data['updatedAt'],
                    ),
                    note: status ==
                            'Completed'
                        ? 'Completed ${_formatTimestamp(data['completedAt'])}'
                        : 'Created ${_formatTimestamp(data['createdAt'])}',
                  ),
                ],
              ),

              // Full-width button on small screens
              if (!wide) ...[
                const SizedBox(
                  height: 20,
                ),

                SizedBox(
                  width:
                      double.infinity,
                  child: updateButton,
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _factTile({
    required double width,
    required String emoji,
    required String label,
    required String value,
    required String note,
    Color noteColor = greyText,
  }) {
    return Container(
      width: width,

      padding:
          const EdgeInsets.all(
        14,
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
        border: Border.all(color: jimmyCardBorder, width: 1.5),
      ),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Text(
            '$emoji  $label',
            style:
                const TextStyle(
              fontSize: 12,
              color: greyText,
              fontWeight:
                  FontWeight.w600,
            ),
          ),

          const SizedBox(
            height: 6,
          ),

          Text(
            value,
            style:
                GoogleFonts.fredoka(fontSize: 18, fontWeight: FontWeight.w700, color: darkColor),
          ),

          const SizedBox(
            height: 3,
          ),

          Text(
            note,
            maxLines: 1,
            overflow:
                TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight:
                  FontWeight.w600,
              color: noteColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailSection({
    required String emoji,
    required String title,
    required Widget child,
  }) {
    return Container(
      width:
          double.infinity,

      padding:
          const EdgeInsets.all(
        24,
      ),

      decoration:
          jimmyCardDecoration(),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                alignment:
                    Alignment.center,
                decoration:
                    BoxDecoration(
                  color: softYellow,
                  borderRadius:
                      BorderRadius.circular(
                    12,
                  ),
                ),
                child: Text(
                  emoji,
                  style:
                      const TextStyle(
                    fontSize: 17,
                  ),
                ),
              ),

              const SizedBox(
                width: 12,
              ),

              Text(
                title,
                style:
                    GoogleFonts.fredoka(fontSize: 19, fontWeight: FontWeight.w700, color: darkColor),
              ),
            ],
          ),

          const SizedBox(
            height: 14,
          ),

          child,
        ],
      ),
    );
  }

  // =========================================================
  // HISTORY
  // =========================================================

  Widget _buildProgressHistory() {
    return Container(
      width:
          double.infinity,

      padding:
          const EdgeInsets.all(
        24,
      ),

      decoration:
          jimmyCardDecoration(),

      child:
          Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                alignment:
                    Alignment.center,
                decoration:
                    BoxDecoration(
                  color: softYellow,
                  borderRadius:
                      BorderRadius.circular(
                    12,
                  ),
                ),
                child: const Text(
                  '🕑',
                  style: TextStyle(
                    fontSize: 17,
                  ),
                ),
              ),

              const SizedBox(
                width: 12,
              ),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment
                          .start,
                  children: [
                    Text(
                      'Progress History',
                      style: GoogleFonts.fredoka(fontSize: 19, fontWeight: FontWeight.w700, color: darkColor),
                    ),
                    Text(
                      'Every update you saved, newest first.',
                      style: TextStyle(
                        fontSize: 12,
                        color: greyText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(
            height:
                20,
          ),

          StreamBuilder<
              QuerySnapshot<
                  Map<String, dynamic>>>(
            stream:
                FirebaseFirestore
                    .instance
                    .collection(
                      'assignments',
                    )
                    .doc(
                      assignmentId,
                    )
                    .collection(
                      'updates',
                    )
                    .orderBy(
                      'updatedAt',
                      descending:
                          true,
                    )
                    .snapshots(),

            builder:
                (
              context,
              snapshot,
            ) {
              if (snapshot.connectionState ==
                  ConnectionState.waiting) {
                return const Center(
                  child:
                      CircularProgressIndicator(),
                );
              }

              if (snapshot.hasError) {
                return Text(
                  'Unable to load history: ${snapshot.error}',
                );
              }

              final updates =
                  snapshot.data?.docs ??
                      [];

              if (updates.isEmpty) {
                return const Text(
                  'No progress history yet.',
                );
              }

              return ListView.separated(
                shrinkWrap:
                    true,

                physics:
                    const NeverScrollableScrollPhysics(),

                itemCount:
                    updates.length,

                separatorBuilder:
                    (
                  context,
                  index,
                ) =>
                        const SizedBox(
                  height:
                      15,
                ),

                itemBuilder:
                    (
                  context,
                  index,
                ) {
                  return _historyCard(
                    context:
                        context,

                    data:
                        updates[index]
                            .data(),

                    isLatest:
                        index == 0,
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  // =========================================================
  // HISTORY CARD
  // =========================================================

  Widget _historyCard({
    required BuildContext context,
    required Map<String, dynamic> data,
    required bool isLatest,
  }) {
    final int progress =
        data['progress'] is num
            ? (data['progress']
                    as num)
                .toInt()
            : 0;

    final int previousProgress =
        data['previousProgress'] is num
            ? (data['previousProgress']
                    as num)
                .toInt()
            : 0;

    final String reflection =
        (data['reflection'] ??
                '')
            .toString();

    final String evidenceLink =
        (data['evidenceLink'] ??
                '')
            .toString();

    final String updateType =
        (data['updateType'] ??
                'Progress Update')
            .toString();

    final String status =
        (data['status'] ??
                'Pending')
            .toString();

    // Points earned in this update (saved since Points System).
    // null = older update created before points existed.
    final int? pointsEarned =
        data['pointsEarned'] is num
            ? (data['pointsEarned']
                    as num)
                .toInt()
            : null;

    return Container(
      padding:
          const EdgeInsets.all(
        20,
      ),

      decoration:
          BoxDecoration(
        color:
            isLatest
                ? const Color(
                    0xFFFFFBEC,
                  )
                : const Color(
                    0xFFFAF9F5,
                  ),

        borderRadius:
            BorderRadius.circular(
          18,
        ),

        border:
            Border.all(
          color:
              isLatest
                  ? yellowColor
                  : const Color(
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
                width:
                    50,

                height:
                    50,

                decoration:
                    ShapeDecoration(color:
                      progress >=
                              100
                          ? const Color(
                              0xFFD6F5E6,
                            )
                          : yellowColor, shape: const HexagonBorder(),),

                alignment:
                    Alignment.center,

                child:
                    Text(
                  '$progress%',

                  style:
                      const TextStyle(
                    fontWeight:
                        FontWeight.w800,
                  ),
                ),
              ),

              const SizedBox(
                width:
                    15,
              ),

              Expanded(
                child:
                    Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [
                    Row(
                      children: [
                        Text(
                          updateType,

                          style:
                              const TextStyle(
                            fontWeight:
                                FontWeight.w700,

                            fontSize:
                                16,
                          ),
                        ),

                        if (isLatest) ...[
                          const SizedBox(
                            width:
                                8,
                          ),

                          _badge(
                            'Latest',
                            yellowColor,
                          ),
                        ],
                      ],
                    ),

                    const SizedBox(
                      height:
                          5,
                    ),

                    Text(
                      _formatDateTime(
                        data['updatedAt'],
                      ),

                      style:
                          const TextStyle(
                        color:
                            greyText,

                        fontSize:
                            12,
                      ),
                    ),
                  ],
                ),
              ),

              _badge(
                status,
                _statusColor(
                  status,
                ),
              ),
            ],
          ),

          const SizedBox(
            height:
                18,
          ),

          Row(
            children: [
              Text(
                '$previousProgress%  →  $progress%',

                style:
                    const TextStyle(
                  fontWeight:
                      FontWeight.w700,
                ),
              ),

              const Spacer(),

              // Points earned in this update
              if (pointsEarned != null)
                _pointsBadge(
                  pointsEarned,
                ),
            ],
          ),

          const SizedBox(
            height:
                10,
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

            color:
                progress >=
                        100
                    ? Colors.green
                    : yellowColor,

            backgroundColor:
                const Color(
              0xFFEAE7DF,
            ),
          ),

          const SizedBox(
            height:
                18,
          ),

          const Text(
            'Reflection',

            style:
                TextStyle(
              color:
                  greyText,

              fontSize:
                  13,

              fontWeight:
                  FontWeight.w600,
            ),
          ),

          const SizedBox(
            height:
                6,
          ),

          Text(
            reflection.isEmpty
                ? 'No reflection was added for this update.'
                : reflection,
          ),

          // =================================================
          // EVIDENCE LINK IN HISTORY
          // =================================================

          if (evidenceLink.isNotEmpty) ...[
            const SizedBox(
              height:
                  18,
            ),

            const Text(
              'Evidence',

              style:
                  TextStyle(
                color:
                    greyText,

                fontSize:
                    13,

                fontWeight:
                    FontWeight.w600,
              ),
            ),

            const SizedBox(
              height:
                  8,
            ),

            _evidenceLinkCard(
              context:
                  context,

              link:
                  evidenceLink,
            ),
          ],
        ],
      ),
    );
  }

  // =========================================================
  // EVIDENCE LINK CARD
  // =========================================================

  Widget _evidenceLinkCard({
    required BuildContext context,
    required String link,
  }) {
    return Container(
      width:
          double.infinity,

      padding:
          const EdgeInsets.all(
        15,
      ),

      decoration:
          BoxDecoration(
        color:
            softYellow,

        borderRadius:
            BorderRadius.circular(
          14,
        ),
      ),

      child:
          Row(
        children: [
          const Icon(
            Icons.link,
          ),

          const SizedBox(
            width:
                10,
          ),

          Expanded(
            child:
                SelectableText(
              link,

              maxLines:
                  2,
            ),
          ),

          IconButton(
            onPressed:
                () {
              _copyEvidenceLink(
                context,
                link,
              );
            },

            tooltip:
                'Copy Link',

            icon:
                const Icon(
              Icons.copy_outlined,
            ),
          ),

          const SizedBox(
            width:
                5,
          ),

          ElevatedButton.icon(
            onPressed:
                () {
              _openEvidenceLink(
                context,
                link,
              );
            },

            icon:
                const Icon(
              Icons.open_in_new,
              size:
                  17,
            ),

            label:
                const Text(
              'Open Link',
            ),

            style:
                ElevatedButton.styleFrom(
              backgroundColor:
                  yellowColor,

              foregroundColor:
                  darkColor,

              elevation:
                  0,
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // HELPERS
  // =========================================================

  Widget _textBox(
    String text,
  ) {
    return Container(
      width:
          double.infinity,

      padding:
          const EdgeInsets.all(
        18,
      ),

      decoration:
          BoxDecoration(
        color:
            const Color(
          0xFFFFFBEC,
        ),

        borderRadius:
            BorderRadius.circular(
          15,
        ),
      ),

      child:
          Text(
        text,
      ),
    );
  }

  // =========================================================
  // POINTS BADGE (Progress History)
  // =========================================================

  Widget _pointsBadge(
    int points,
  ) {
    final bool earned =
        points > 0;

    return Tooltip(
      message: earned
          ? 'Points earned in this update'
          : 'No new points in this update',
      child: Container(
        padding:
            const EdgeInsets.symmetric(
          horizontal: 11,
          vertical: 6,
        ),

        decoration:
            BoxDecoration(
          color: earned
              ? yellowColor
              : const Color(
                  0xFFF0F0F0,
                ),

          borderRadius:
              BorderRadius.circular(
            20,
          ),
        ),

        child: Text(
          earned
              ? '⭐ +$points points'
              : '0 points',

          style:
              TextStyle(
            fontSize: 12,
            fontWeight:
                FontWeight.w800,
            color: earned
                ? darkColor
                : greyText,
          ),
        ),
      ),
    );
  }

  Widget _badge(
    String text,
    Color color,
  ) {
    return Container(
      padding:
          const EdgeInsets.symmetric(
        horizontal:
            12,

        vertical:
            7,
      ),

      decoration:
          BoxDecoration(
        color:
            color,

        borderRadius:
            BorderRadius.circular(
          20,
        ),
      ),

      child:
          Text(
        text,

        style:
            const TextStyle(
          fontSize:
              12,

          fontWeight:
              FontWeight.w700,

          color:
              darkColor,
        ),
      ),
    );
  }

  Color _statusColor(
    String status,
  ) {
    if (status ==
        'Completed') {
      return const Color(
        0xFFD6F5E6,
      );
    }

    if (status ==
        'In Progress') {
      return const Color(
        0xFFFFE8A3,
      );
    }

    return const Color(
      0xFFF0F0F0,
    );
  }

  Color _priorityColor(
    String priority,
  ) {
    if (priority ==
        'High') {
      return const Color(
        0xFFFFE2E2,
      );
    }

    if (priority ==
        'Low') {
      return const Color(
        0xFFDFF5E6,
      );
    }

    return softYellow;
  }
}