import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../data/leaderboard_service.dart';
import '../data/motivation.dart';
import '../data/user_stats.dart';
import '../widgets/daily_checkin_card.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/jimmy_card.dart';
import '../widgets/jimmy_top_bar.dart';
import 'leaderboard_page.dart';
import '../widgets/hex_widgets.dart';

// =========================================================
// MY JOURNAL PAGE (private)
// =========================================================
//
// Shows every daily check-in saved in
//   users/{uid}/journal/{yyyy-mm-dd}
// Only the owner can read it (Firestore rules).
//
// Students in the Top 15 can share a short line from an
// entry on the leaderboard (they choose and edit the text;
// the full journal is never shared automatically).
// =========================================================

class JournalPage extends StatefulWidget {
  const JournalPage({
    super.key,
  });

  @override
  State<JournalPage> createState() =>
      _JournalPageState();
}

class _JournalPageState
    extends State<JournalPage> {
  static const Color backgroundColor =
      Color(0xFFFFF9EC);

  static const Color darkColor =
      Color(0xFF161925);

  static const Color greyText =
      Color(0xFF667085);

  static const Color yellowColor =
      Color.fromARGB(255, 255, 219, 56);

  static const Color softYellow =
      Color.fromARGB(255, 255, 244, 197);

  Stream<QuerySnapshot<Map<String, dynamic>>>?
      _journalStream;

  Stream<DocumentSnapshot<Map<String, dynamic>>>?
      _userStream;

  @override
  void initState() {
    super.initState();

    final User? user =
        FirebaseAuth.instance.currentUser;

    if (user != null) {
      final DocumentReference<Map<String, dynamic>>
          userRef =
          FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid);

      _userStream =
          userRef.snapshots();

      _journalStream =
          userRef
              .collection('journal')
              .orderBy(
                'date',
                descending: true,
              )
              .limit(60)
              .snapshots();
    }
  }

  DateTime? _parseKey(
    String key,
  ) {
    final List<String> parts =
        key.split('-');

    if (parts.length != 3) {
      return null;
    }

    final int? y =
        int.tryParse(parts[0]);

    final int? m =
        int.tryParse(parts[1]);

    final int? d =
        int.tryParse(parts[2]);

    if (y == null ||
        m == null ||
        d == null) {
      return null;
    }

    return DateTime(
      y,
      m,
      d,
    );
  }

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
          const JimmyTopBar(
            current: JimmyNavPage.journal,
          ),

          Expanded(
            child: StreamBuilder<
                DocumentSnapshot<
                    Map<String, dynamic>>>(
              stream: _userStream,
              builder: (
                context,
                userSnapshot,
              ) {
                final dynamic stats =
                    userSnapshot.data
                        ?.data()?['stats'];

                final int rank =
                    stats is Map &&
                            stats['rank'] is num
                        ? (stats['rank'] as num)
                            .toInt()
                        : 0;

                // Top 15 can share a message.
                final bool canShare =
                    rank > 0 &&
                        rank <=
                            leaderboardSize;

                return StreamBuilder<
                    QuerySnapshot<
                        Map<String, dynamic>>>(
                  stream: _journalStream,
                  builder: (
                    context,
                    snapshot,
                  ) {
                    if (snapshot.hasError) {
                      return const Center(
                        child: Padding(
                          padding:
                              EdgeInsets.all(
                            30,
                          ),
                          child: Text(
                            'Unable to load your journal. Check that the Firestore rules for "journal" are published.',
                            textAlign:
                                TextAlign.center,
                          ),
                        ),
                      );
                    }

                    if (!snapshot.hasData) {
                      return const Center(
                        child:
                            CircularProgressIndicator(),
                      );
                    }

                    return _buildContent(
                      snapshot.data!.docs,
                      canShare,
                      rank,
                    );
                  },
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

  Widget _buildContent(
    List<QueryDocumentSnapshot<Map<String, dynamic>>>
        docs,
    bool canShare,
    int rank,
  ) {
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
            maxWidth: 820,
          ),
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              _buildJournalHeader(
                docs.length,
              ),

              const SizedBox(
                height: 18,
              ),

              _buildJournalGuide(),

              const SizedBox(
                height: 22,
              ),

              _buildWeekStrip(
                docs,
              ),

              const SizedBox(
                height: 18,
              ),

              if (canShare)
                Container(
                  width:
                      double.infinity,
                  margin:
                      const EdgeInsets.only(
                    bottom: 18,
                  ),
                  padding:
                      const EdgeInsets.all(
                    14,
                  ),
                  decoration:
                      BoxDecoration(
                    color: softYellow,
                    borderRadius:
                        BorderRadius.circular(
                      16,
                    ),
                    border: Border.all(
                      color: yellowColor,
                      width: 1.5,
                    ),
                  ),
                  child: Text(
                    '🏅 You\'re #$rank on the leaderboard! You can share a short line '
                    'from any entry. Only the text you choose is shared.',
                    style:
                        const TextStyle(
                      fontSize: 13,
                      color: darkColor,
                      fontWeight:
                          FontWeight.w600,
                    ),
                  ),
                ),

              if (docs.isEmpty)
                Container(
                  width:
                      double.infinity,
                  padding:
                      const EdgeInsets.all(
                    30,
                  ),
                  decoration:
                      jimmyCardDecoration(),
                  child: const Column(
                    children: [
                      Text(
                        '📔',
                        style: TextStyle(
                          fontSize: 38,
                        ),
                      ),
                      SizedBox(
                        height: 8,
                      ),
                      Text(
                        'Start your first check-in',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight:
                              FontWeight.w800,
                        ),
                      ),
                      SizedBox(
                        height: 4,
                      ),
                      Text(
                        'Answer today\'s 3 questions on your Dashboard. Your entries will appear here.',
                        textAlign:
                            TextAlign.center,
                        style: TextStyle(
                          color: greyText,
                        ),
                      ),
                    ],
                  ),
                )
              else
                for (final QueryDocumentSnapshot<
                        Map<String, dynamic>> doc
                    in docs)
                  Padding(
                    padding:
                        const EdgeInsets.only(
                      bottom: 14,
                    ),
                    child: _buildEntry(
                      doc.data(),
                      canShare,
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------
  // HEADER (dark hive banner)
  // ---------------------------------------------------------

  Widget _buildJournalHeader(
    int entryCount,
  ) {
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

          LayoutBuilder(
            builder: (
              context,
              constraints,
            ) {
              final bool small =
                  constraints.maxWidth < 560;

              final Widget text = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: yellowColor.withValues(
                        alpha: 0.1,
                      ),
                      borderRadius: BorderRadius.circular(
                        20,
                      ),
                      border: Border.all(
                        color: yellowColor.withValues(
                          alpha: 0.4,
                        ),
                      ),
                    ),
                    child: const Text(
                      '🔒 Private • only you can see this',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),

                  const SizedBox(
                    height: 14,
                  ),

                  Text(
                    'My Journal',
                    style: GoogleFonts.fredoka(
                      fontSize: small ? 32 : 38,
                      fontWeight: FontWeight.w700,
                      height: 1.1,
                      color: Colors.white,
                    ),
                  ),

                  const SizedBox(
                    height: 8,
                  ),

                  Text(
                    entryCount == 0
                        ? 'Your daily check-ins will be collected here, one page per day.'
                        : 'You have $entryCount check-in${entryCount == 1 ? '' : 's'} saved. '
                            'Look back at how your days went.',
                    style: const TextStyle(
                      fontSize: 15,
                      height: 1.5,
                      color: Color(0xFFD4D7E0),
                    ),
                  ),
                ],
              );

              return Padding(
                padding: EdgeInsets.all(
                  small ? 22 : 30,
                ),
                child: small
                    ? text
                    : Row(
                        children: [
                          Expanded(
                            child: text,
                          ),

                          const SizedBox(
                            width: 20,
                          ),

                          FloatingBee(
                            child: Container(
                              width: 92,
                              height: 92,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: yellowColor,
                                borderRadius: BorderRadius.circular(
                                  26,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: yellowColor.withValues(
                                      alpha: 0.35,
                                    ),
                                    blurRadius: 24,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                              child: const Text(
                                '📔',
                                style: TextStyle(
                                  fontSize: 46,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
              );
            },
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------
  // WHAT IS THIS PAGE FOR? (guide card)
  // ---------------------------------------------------------

  Widget _buildJournalGuide() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(
        22,
      ),
      decoration: jimmyCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          jimmySectionTitle(
            emoji: '📖',
            title: 'What is My Journal?',
            subtitle: 'A private diary of how you feel while working on your assignments.',
            size: 20,
          ),

          const SizedBox(
            height: 18,
          ),

          LayoutBuilder(
            builder: (
              context,
              constraints,
            ) {
              final int columns =
                  constraints.maxWidth >= 640
                      ? 2
                      : 1;

              final double tileWidth =
                  (constraints.maxWidth - (columns - 1) * 12) /
                      columns;

              final List<Widget> tiles = [
                _guideTile(
                  '1',
                  '📝',
                  'Check in daily',
                  'Answer the Daily check-in on your Dashboard: '
                      'pick your mood, answer the quick questions and '
                      'write a note if you want.',
                ),
                _guideTile(
                  '2',
                  '📔',
                  'Saved here automatically',
                  'Each check-in becomes one journal entry for that day. '
                      'Newest entries are at the top.',
                ),
                _guideTile(
                  '3',
                  '😊',
                  'See your mood week',
                  'The 7-day strip shows your mood each day, so you '
                      'can notice stressful weeks early.',
                ),
                _guideTile(
                  '4',
                  '🏅',
                  'Private, with an optional share',
                  'Only you can read your journal. If you are in the '
                      'Top $leaderboardSize, you may share one short line on '
                      'the leaderboard.',
                ),
              ];

              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final Widget tile in tiles)
                    SizedBox(
                      width: tileWidth,
                      child: tile,
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _guideTile(
    String number,
    String emoji,
    String title,
    String text,
  ) {
    return Container(
      padding: const EdgeInsets.all(
        14,
      ),
      decoration: BoxDecoration(
        color: const Color(
          0xFFFFFBEC,
        ),
        borderRadius: BorderRadius.circular(
          16,
        ),
        border: Border.all(
          color: jimmyCardBorder,
          width: 1.5,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 44,
            height: 44,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(
                      12,
                    ),
                    border: Border.all(
                      color: jimmyCardBorder,
                    ),
                  ),
                  child: Text(
                    emoji,
                    style: const TextStyle(
                      fontSize: 19,
                    ),
                  ),
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 19,
                    height: 19,
                    alignment: Alignment.center,
                    decoration: ShapeDecoration(color: darkColor, shape: HexagonBorder(side: BorderSide(
                        color: Colors.white,
                        width: 1.5,
                      )),),
                    child: Text(
                      number,
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: yellowColor,
                      ),
                    ),
                  ),
                ),
              ],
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
                  title,
                  style: GoogleFonts.fredoka(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: darkColor,
                  ),
                ),
                const SizedBox(
                  height: 3,
                ),
                Text(
                  text,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: greyText,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------
  // LAST 7 DAYS MOOD STRIP
  // ---------------------------------------------------------

  Widget _buildWeekStrip(
    List<QueryDocumentSnapshot<Map<String, dynamic>>>
        docs,
  ) {
    final Map<String, int> moods = {};

    for (final QueryDocumentSnapshot<
            Map<String, dynamic>> doc
        in docs) {
      final dynamic mood =
          doc.data()['mood'];

      if (mood is num) {
        moods[doc.id] =
            mood.toInt();
      }
    }

    final DateTime today =
        DateTime.now();

    const List<String> shortDays = [
      'Mon',
      'Tue',
      'Wed',
      'Thu',
      'Fri',
      'Sat',
      'Sun',
    ];

    return Container(
      width:
          double.infinity,
      padding:
          const EdgeInsets.all(
        20,
      ),
      decoration:
          BoxDecoration(
        color: darkColor,
        borderRadius:
            BorderRadius.circular(
          22,
        ),
          boxShadow: const [BoxShadow(color: yellowColor, offset: Offset(0, 6))],
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Text(
                '😊 Your mood, last 7 days',
                style: GoogleFonts.fredoka(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 19,
                ),
          ),

          const SizedBox(
            height: 14,
          ),

          Row(
            children: [
              for (int i = 6;
                  i >= 0;
                  i--)
                Expanded(
                  child: Builder(
                    builder: (context) {
                      final DateTime day =
                          DateTime(
                        today.year,
                        today.month,
                        today.day - i,
                      );

                      final MoodOption? mood =
                          moodByValue(
                        moods[dayKey(day)],
                      );

                      return Column(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            alignment:
                                Alignment.center,
                            decoration:
                                BoxDecoration(
                              color: mood == null
                                  ? Colors.white
                                      .withValues(
                                      alpha: 0.08,
                                    )
                                  : yellowColor,
                              shape: BoxShape
                                  .circle,
                            ),
                            child: Text(
                              mood?.emoji ??
                                  '·',
                              style:
                                  TextStyle(
                                fontSize:
                                    mood == null
                                        ? 16
                                        : 20,
                                color: const Color(
                                  0xFF8A8D96,
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(
                            height: 6,
                          ),

                          Text(
                            i == 0
                                ? 'Today'
                                : shortDays[
                                    day.weekday -
                                        1],
                            style:
                                TextStyle(
                              fontSize: 11,
                              fontWeight: i == 0
                                  ? FontWeight
                                      .w800
                                  : FontWeight
                                      .w500,
                              color: i == 0
                                  ? yellowColor
                                  : const Color(
                                      0xFFB9BBC3,
                                    ),
                            ),
                          ),
                        ],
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

  // ---------------------------------------------------------
  // ONE ENTRY
  // ---------------------------------------------------------

  Widget _buildEntry(
    Map<String, dynamic> entry,
    bool canShare,
  ) {
    final DateTime? date =
        _parseKey(
      (entry['date'] ?? '').toString(),
    );

    final MoodOption? mood =
        moodByValue(
      entry['mood'] is num
          ? (entry['mood'] as num).toInt()
          : null,
    );

    final String diary =
        (entry['diary'] ?? '').toString();

    final String reply =
        (entry['motivation'] ?? '').toString();

    final dynamic rawQuestions =
        entry['questions'];

    final List<Map> questions =
        rawQuestions is List
            ? rawQuestions
                .whereType<Map>()
                .toList()
            : [];

    // Text suggested for sharing: diary, or first answer.
    String shareText = diary;

    if (shareText.isEmpty) {
      for (final Map q in questions) {
        final String answer =
            (q['answer'] ?? '').toString();

        if (answer.isNotEmpty) {
          shareText = answer;
          break;
        }
      }
    }

    return Container(
      width:
          double.infinity,
      padding:
          const EdgeInsets.all(
        22,
      ),
      decoration:
          jimmyCardDecoration(),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  date == null
                      ? (entry['date'] ?? '')
                          .toString()
                      : friendlyDate(date),
                  style:
                      GoogleFonts.fredoka(fontSize: 18, fontWeight: FontWeight.w700, color: darkColor),
                ),
              ),

              if (mood != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration:
                      BoxDecoration(
                    color: softYellow,
                    borderRadius:
                        BorderRadius.circular(
                      20,
                    ),
                  ),
                  child: Text(
                    '${mood.emoji} ${mood.label}',
                    style:
                        const TextStyle(
                      fontWeight:
                          FontWeight.w700,
                      color: darkColor,
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(
            height: 14,
          ),

          for (final Map q in questions)
            if ((q['answer'] ?? '')
                .toString()
                .isNotEmpty)
              Padding(
                padding:
                    const EdgeInsets.only(
                  bottom: 12,
                ),
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment
                          .start,
                  children: [
                    Text(
                      (q['question'] ?? '')
                          .toString(),
                      style:
                          const TextStyle(
                        fontSize: 12,
                        fontWeight:
                            FontWeight.w700,
                        color: greyText,
                      ),
                    ),

                    const SizedBox(
                      height: 3,
                    ),

                    Text(
                      (q['answer'] ?? '')
                          .toString(),
                      style:
                          const TextStyle(
                        color: darkColor,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),

          if (diary.isNotEmpty) ...[
            const Text(
              '📝 Dear diary',
              style: TextStyle(
                fontSize: 12,
                fontWeight:
                    FontWeight.w700,
                color: greyText,
              ),
            ),

            const SizedBox(
              height: 4,
            ),

            Container(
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
                  0xFFFFFCF0,
                ),
                borderRadius:
                    BorderRadius.circular(
                  12,
                ),
              ),
              child: Text(
                diary,
                style:
                    const TextStyle(
                  color: darkColor,
                  height: 1.45,
                ),
              ),
            ),

            const SizedBox(
              height: 12,
            ),
          ],

          if (reply.isNotEmpty)
            Container(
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
              child: Text(
                '🐝 Jimmy: $reply',
                style:
                    const TextStyle(
                  fontSize: 12,
                  color: greyText,
                  height: 1.45,
                ),
              ),
            ),

          if (canShare) ...[
            const SizedBox(
              height: 12,
            ),

            Align(
              alignment:
                  Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () {
                  showShareMessageDialog(
                    context,
                    initialText:
                        shareText,
                  );
                },
                icon: const Icon(
                  Icons.campaign_outlined,
                  size: 18,
                ),
                label: const Text(
                  'Share on leaderboard',
                ),
                style:
                    TextButton.styleFrom(
                  foregroundColor:
                      darkColor,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}