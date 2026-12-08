import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../data/achievements.dart';
import '../data/avatar_options.dart';
import '../data/leaderboard_service.dart';
import '../data/level_rules.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/hex_widgets.dart';
import '../widgets/jimmy_card.dart';
import '../widgets/jimmy_top_bar.dart';

// =========================================================
// LEADERBOARD PAGE (Top 15 only)
// =========================================================
//
// - Podium for #1, #2, #3 (crown on #1)
// - Cards for #4 – #15
// - Shows the student's FIRST NAME (never the avatar name)
// - Students in the Top 15 can share a short message
//   (max 120 characters) that everyone can see here.
// - Students outside the Top 15 only see how many points
//   they need to enter the Top 15.
// =========================================================

class LeaderboardPage extends StatefulWidget {
  const LeaderboardPage({
    super.key,
  });

  @override
  State<LeaderboardPage> createState() =>
      _LeaderboardPageState();
}

class _LeaderboardPageState
    extends State<LeaderboardPage> {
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
      _topStream;

  Stream<DocumentSnapshot<Map<String, dynamic>>>?
      _userStream;

  @override
  void initState() {
    super.initState();

    _topStream =
        topLeaderboardQuery()
            .snapshots();

    final User? user =
        FirebaseAuth.instance.currentUser;

    if (user != null) {
      _userStream =
          FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .snapshots();
    }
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
          const JimmyTopBar(
            current: JimmyNavPage.leaderboard,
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
                final dynamic pointsValue =
                    userSnapshot.data
                        ?.data()?['points'];

                final int myPoints =
                    pointsValue is num
                        ? pointsValue.toInt()
                        : 0;

                return StreamBuilder<
                    QuerySnapshot<
                        Map<String, dynamic>>>(
                  stream: _topStream,
                  builder: (
                    context,
                    snapshot,
                  ) {
                    if (snapshot.hasError) {
                      return _buildMessage(
                        '⚠️',
                        'Unable to load the leaderboard.',
                        'Check that the Firestore rules for "leaderboard" are published.',
                      );
                    }

                    if (!snapshot.hasData) {
                      return const Center(
                        child:
                            CircularProgressIndicator(),
                      );
                    }

                    final List<LeaderboardEntry>
                        entries =
                        rankLeaderboard(
                      snapshot.data!.docs,
                    );

                    return _buildContent(
                      entries,
                      myPoints,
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

  Widget _buildMessage(
    String emoji,
    String title,
    String subtitle,
  ) {
    return Center(
      child: Padding(
        padding:
            const EdgeInsets.all(
          30,
        ),
        child: Column(
          mainAxisSize:
              MainAxisSize.min,
          children: [
            Text(
              emoji,
              style:
                  const TextStyle(
                fontSize: 40,
              ),
            ),

            const SizedBox(
              height: 10,
            ),

            Text(
              title,
              textAlign:
                  TextAlign.center,
              style:
                  const TextStyle(
                fontSize: 18,
                fontWeight:
                    FontWeight.w800,
                color: darkColor,
              ),
            ),

            const SizedBox(
              height: 6,
            ),

            Text(
              subtitle,
              textAlign:
                  TextAlign.center,
              style:
                  const TextStyle(
                color: greyText,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(
    List<LeaderboardEntry> entries,
    int myPoints,
  ) {
    final LeaderboardEntry? me =
        findMyEntry(
      entries,
    );

    final List<LeaderboardEntry> rest =
        entries.length > 3
            ? entries.sublist(3)
            : [];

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
              // ---------- Header ----------
              Row(
                children: [
                  const HexBadge(
                    size: 60,
                    color: yellowColor,
                    borderColor: darkColor,
                    shadowColor: darkColor,
                    child: Text(
                      '🏆',
                      style: TextStyle(
                        fontSize: 26,
                      ),
                    ),
                  ),

                  const SizedBox(
                    width: 16,
                  ),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Leaderboard',
                          style: GoogleFonts.fredoka(
                            fontSize: 36,
                            fontWeight: FontWeight.w700,
                            color: darkColor,
                            height: 1.1,
                          ),
                        ),
                        const SizedBox(
                          height: 4,
                        ),
                        const Text(
                          'The Top 15 busiest bees in the Jimmy hive. Updates live.',
                          style: TextStyle(
                            color: greyText,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(
                height: 22,
              ),

              if (entries.isEmpty)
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
                        '🏁',
                        style: TextStyle(
                          fontSize: 38,
                        ),
                      ),
                      SizedBox(
                        height: 8,
                      ),
                      Text(
                        'No one on the board yet',
                        style: TextStyle(
                          fontWeight:
                              FontWeight.w800,
                          fontSize: 17,
                        ),
                      ),
                      SizedBox(
                        height: 4,
                      ),
                      Text(
                        'Earn points by making progress on your assignments.',
                        textAlign:
                            TextAlign.center,
                        style: TextStyle(
                          color: greyText,
                        ),
                      ),
                    ],
                  ),
                )
              else ...[
                // ---------- Podium ----------
                _buildPodium(
                  entries,
                ),

                const SizedBox(
                  height: 16,
                ),

                // ---------- My status ----------
                _buildMyStatus(
                  me,
                  entries,
                  myPoints,
                ),

                const SizedBox(
                  height: 16,
                ),

                // ---------- #4 to #15 ----------
                for (final LeaderboardEntry entry
                    in rest)
                  Padding(
                    padding:
                        const EdgeInsets.only(
                      bottom: 10,
                    ),
                    child: _buildRow(
                      entry,
                      entry.uid ==
                          me?.uid,
                    ),
                  ),
              ],

              const SizedBox(
                height: 14,
              ),

              const Row(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.lock_outline,
                    size: 16,
                    color: greyText,
                  ),
                  SizedBox(
                    width: 8,
                  ),
                  Expanded(
                    child: Text(
                      'Only the Top 15 are shown, using first names. '
                      'Your journal is always private. Shared messages, titles and showcase badges can be seen by all Jimmy users.',
                      style: TextStyle(
                        fontSize: 12,
                        color: greyText,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =========================================================
  // PODIUM (#1, #2, #3)
  // =========================================================

  Widget _buildPodium(
    List<LeaderboardEntry> entries,
  ) {
    LeaderboardEntry? at(
      int index,
    ) {
      return index < entries.length
          ? entries[index]
          : null;
    }

    final String? myUid =
        FirebaseAuth.instance.currentUser?.uid;

    return Container(
      width:
          double.infinity,
      padding:
          const EdgeInsets.fromLTRB(
        16,
        24,
        16,
        0,
      ),
      clipBehavior: Clip.antiAlias,
      decoration:
          BoxDecoration(
        color: darkColor,
        borderRadius:
            BorderRadius.circular(
          26,
        ),
        boxShadow: const [BoxShadow(color: yellowColor, offset: Offset(0, 6))],
      ),
      child: Stack(
        children: [
          const Positioned.fill(
            child: CustomPaint(
              painter: HoneycombPainter(),
            ),
          ),

          Column(
        children: [
          Text(
                '🍯 Top of the hive',
                style: GoogleFonts.fredoka(
                  color: yellowColor,
                  fontWeight: FontWeight.w700,
                  fontSize: 20,
                ),
          ),

          const SizedBox(
            height: 18,
          ),

          Row(
            crossAxisAlignment:
                CrossAxisAlignment.end,
            children: [
              Expanded(
                child: _PodiumRise(
                  order: 1,
                  child: _podiumPlace(
                  at(1),
                  place: 2,
                  height: 92,
                  color:
                      const Color(
                    0xFFD3D1C7,
                  ),
                  isMe: at(1)?.uid ==
                      myUid,
                ),
                ),
              ),

              const SizedBox(
                width: 10,
              ),

              Expanded(
                child: _PodiumRise(
                  order: 2,
                  child: _podiumPlace(
                  at(0),
                  place: 1,
                  height: 128,
                  color: yellowColor,
                  isMe: at(0)?.uid ==
                      myUid,
                ),
                ),
              ),

              const SizedBox(
                width: 10,
              ),

              Expanded(
                child: _PodiumRise(
                  order: 0,
                  child: _podiumPlace(
                  at(2),
                  place: 3,
                  height: 70,
                  color:
                      const Color(
                    0xFFF0997B,
                  ),
                  isMe: at(2)?.uid ==
                      myUid,
                ),
                ),
              ),
            ],
          ),
        ],
      ),
        ],
      ),
    );
  }

  Widget _podiumPlace(
    LeaderboardEntry? entry, {
    required int place,
    required double height,
    required Color color,
    required bool isMe,
  }) {
    if (entry == null) {
      return Column(
        children: [
          const SizedBox(
            height: 60,
          ),

          Container(
            height: height,
            decoration:
                BoxDecoration(
              color: Colors.white
                  .withValues(
                alpha: 0.06,
              ),
              borderRadius:
                  const BorderRadius.vertical(
                top: Radius.circular(
                  14,
                ),
              ),
            ),
            alignment:
                Alignment.center,
            child: const Text(
              '—',
              style: TextStyle(
                color: Color(0xFF8A8D96),
              ),
            ),
          ),
        ],
      );
    }

    final AvatarOption avatar =
        getAvatarById(
      entry.avatarId,
    );

    final double avatarSize =
        place == 1 ? 66 : 54;

    return Column(
      children: [
        if (place == 1)
          const _BobbingCrown(),

        HexBadge(
            size: avatarSize,
            color: avatar.color,
            borderColor: isMe
                ? yellowColor
                : Colors.white,
            borderWidth: 3,
            // #1 glows a little.
            glowColor: place == 1
                ? yellowColor.withValues(
                    alpha: 0.6,
                  )
                : null,
            child: Text(
              avatar.emoji,
              style: TextStyle(
                fontSize: avatarSize * 0.45,
              ),
            ),
          ),

        const SizedBox(
          height: 8,
        ),

        Text(
          isMe
              ? '${entry.firstName} (You)'
              : entry.firstName,
          maxLines: 1,
          overflow:
              TextOverflow.ellipsis,
          style:
              const TextStyle(
            color: Colors.white,
            fontWeight:
                FontWeight.w800,
            fontSize: 15,
          ),
        ),

        Text(
          'Lv ${entry.level} · ${levelForPoints(entry.displayPoints).current.emoji}',
          style:
              const TextStyle(
            color: Color(0xFFB9BBC3),
            fontSize: 11,
          ),
        ),

        // Title from the Achievement Library
        if (entry.title.isNotEmpty)
          Padding(
            padding:
                const EdgeInsets.only(
              top: 4,
            ),
            child: Text(
              '🎖️ ${entry.title}',
              maxLines: 1,
              overflow:
                  TextOverflow.ellipsis,
              style:
                  const TextStyle(
                color: yellowColor,
                fontSize: 11,
                fontWeight:
                    FontWeight.w800,
              ),
            ),
          ),

        // Showcase badges
        if (entry.showcase.isNotEmpty)
          Padding(
            padding:
                const EdgeInsets.only(
              top: 4,
            ),
            child: Text(
              _showcaseEmojis(
                entry,
              ),
              style:
                  const TextStyle(
                fontSize: 15,
                letterSpacing: 2,
              ),
            ),
          ),

        // Shared message bubble
        if (entry.sharedMessage
            .isNotEmpty) ...[
          const SizedBox(
            height: 8,
          ),

          Container(
            padding:
                const EdgeInsets.symmetric(
              horizontal: 9,
              vertical: 6,
            ),
            decoration:
                BoxDecoration(
              color: Colors.white
                  .withValues(
                alpha: 0.1,
              ),
              borderRadius:
                  BorderRadius.circular(
                10,
              ),
            ),
            child: Text(
              '"${entry.sharedMessage}"',
              maxLines: 3,
              overflow:
                  TextOverflow.ellipsis,
              textAlign:
                  TextAlign.center,
              style:
                  const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontStyle:
                    FontStyle.italic,
                height: 1.35,
              ),
            ),
          ),
        ],

        const SizedBox(
          height: 10,
        ),

        Container(
          height: height,
          width:
              double.infinity,
          alignment:
              Alignment.topCenter,
          padding:
              const EdgeInsets.only(
            top: 12,
          ),
          decoration:
              BoxDecoration(
            color: color,
            borderRadius:
                const BorderRadius.vertical(
              top: Radius.circular(
                14,
              ),
            ),
          ),
          child: Column(
            children: [
              Text(
                '#${entry.rank}',
                style:
                    GoogleFonts.fredoka(fontSize: 26, fontWeight: FontWeight.w700, color: darkColor),
              ),
              Text(
                '${entry.displayPoints} pts',
                style:
                    const TextStyle(
                  fontSize: 12,
                  fontWeight:
                      FontWeight.w700,
                  color: darkColor,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // =========================================================
  // MY STATUS (rank + share message)
  // =========================================================

  Widget _buildMyStatus(
    LeaderboardEntry? me,
    List<LeaderboardEntry> entries,
    int myPoints,
  ) {
    if (me == null) {
      final int needed =
          pointsToEnterTop(
        entries,
        myPoints,
      );

      return Container(
        width:
            double.infinity,
        padding:
            const EdgeInsets.all(
          18,
        ),
        decoration:
            BoxDecoration(
          color: Colors.white,
          borderRadius:
              BorderRadius.circular(
            20,
          ),
          border: Border.all(
            color:
                jimmyCardBorder,
            width: 1.5,
          ),
          boxShadow: const [BoxShadow(color: jimmyCardBorder, offset: Offset(0, 5))],
        ),
        child: Row(
          children: [
            const Text(
              '🎯',
              style: TextStyle(
                fontSize: 28,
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
                  const Text(
                    'You\'re not in the Top 15 yet',
                    style: TextStyle(
                      fontWeight:
                          FontWeight.w800,
                      fontSize: 16,
                      color: darkColor,
                    ),
                  ),

                  const SizedBox(
                    height: 3,
                  ),

                  Text(
                    needed > 0
                        ? 'Earn $needed more point${needed == 1 ? '' : 's'} to enter the Top 15. You can do it!'
                        : 'Make progress on an assignment to join the board.',
                    style:
                        const TextStyle(
                      color: greyText,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      width:
          double.infinity,
      padding:
          const EdgeInsets.all(
        18,
      ),
      decoration:
          BoxDecoration(
        color: softYellow,
        borderRadius:
            BorderRadius.circular(
          20,
        ),
        border: Border.all(
          color: yellowColor,
          width: 2,
        ),
        boxShadow: const [BoxShadow(color: yellowColor, offset: Offset(0, 5))],
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                me.rank == 1
                    ? '👑'
                    : me.rank <= 3
                        ? '🏅'
                        : '🎉',
                style:
                    const TextStyle(
                  fontSize: 28,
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
                      'You\'re #${me.rank} on the leaderboard!',
                      style:
                          const TextStyle(
                        fontWeight:
                            FontWeight.w800,
                        fontSize: 16,
                        color: darkColor,
                      ),
                    ),
                    const Text(
                      'Top 15 students can share a short message with everyone.',
                      style: TextStyle(
                        color: greyText,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(
            height: 12,
          ),

          if (me.sharedMessage.isNotEmpty) ...[
            Container(
              width:
                  double.infinity,
              padding:
                  const EdgeInsets.all(
                12,
              ),
              decoration:
                  BoxDecoration(
                color: Colors.white,
                borderRadius:
                    BorderRadius.circular(
                  12,
                ),
              ),
              child: Text(
                '"${me.sharedMessage}"',
                style:
                    const TextStyle(
                  fontStyle:
                      FontStyle.italic,
                  color: darkColor,
                ),
              ),
            ),

            const SizedBox(
              height: 10,
            ),
          ],

          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ElevatedButton.icon(
                onPressed: () {
                  showShareMessageDialog(
                    context,
                    initialText:
                        me.sharedMessage,
                  );
                },
                icon: const Icon(
                  Icons.campaign_outlined,
                  size: 18,
                ),
                label: Text(
                  me.sharedMessage.isEmpty
                      ? 'Share a message'
                      : 'Edit message',
                ),
                style:
                    ElevatedButton.styleFrom(
                  backgroundColor:
                      darkColor,
                  foregroundColor:
                      Colors.white,
                  elevation: 0,
                ),
              ),

              if (me.sharedMessage
                  .isNotEmpty)
                OutlinedButton(
                  onPressed: () async {
                    await removeSharedMessage();
                  },
                  style:
                      OutlinedButton.styleFrom(
                    foregroundColor:
                        darkColor,
                  ),
                  child: const Text(
                    'Remove message',
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// "🐦🔥🎓" – emojis of the showcase achievements.
  String _showcaseEmojis(
    LeaderboardEntry entry,
  ) {
    return entry.showcase
        .map(
          (id) => achievementById(id)?.emoji ?? '',
        )
        .join();
  }

  // =========================================================
  // ROW (#4 – #15)
  // =========================================================

  Widget _buildRow(
    LeaderboardEntry entry,
    bool isMe,
  ) {
    final AvatarOption avatar =
        getAvatarById(
      entry.avatarId,
    );

    return Container(
      padding:
          const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 12,
      ),
      decoration:
          BoxDecoration(
        color: isMe
            ? softYellow
            : Colors.white,
        borderRadius:
            BorderRadius.circular(
          18,
        ),
        border: Border.all(
          color: isMe
              ? yellowColor
              : jimmyCardBorder,
          width: isMe ? 2 : 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: isMe
                ? yellowColor
                : jimmyCardBorder,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          HexBadge(
            size: 34,
            color: entry.rank <= 10
                ? softYellow
                : const Color(0xFFF8F6EE),
            borderColor: jimmyCardBorder,
            borderWidth: 1.5,
            child: Text(
              '${entry.rank}',
              style: GoogleFonts.fredoka(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: darkColor,
              ),
            ),
          ),

          const SizedBox(
            width: 12,
          ),

          HexBadge(
            size: 44,
            color: avatar.color,
            borderColor: Colors.white,
            borderWidth: 2,
            child: Text(
              avatar.emoji,
              style: const TextStyle(
                fontSize: 21,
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
                Text.rich(
                  TextSpan(
                    text: isMe
                        ? '${entry.firstName} (You)'
                        : entry.firstName,
                    style:
                        const TextStyle(
                      fontWeight:
                          FontWeight.w800,
                      color: darkColor,
                    ),
                    children: [
                      TextSpan(
                        text: entry.username
                                .isEmpty
                            ? '  · Lv ${entry.level}'
                            : '  @${entry.username} · Lv ${entry.level}',
                        style:
                            const TextStyle(
                          fontWeight:
                              FontWeight.w500,
                          fontSize: 12,
                          color: greyText,
                        ),
                      ),
                    ],
                  ),
                  maxLines: 1,
                  overflow:
                      TextOverflow.ellipsis,
                ),

                if (entry.title.isNotEmpty)
                  Padding(
                    padding:
                        const EdgeInsets.only(
                      top: 3,
                    ),
                    child: Text(
                      '🎖️ ${entry.title}',
                      style:
                          const TextStyle(
                        fontSize: 11,
                        fontWeight:
                            FontWeight.w800,
                        color: Color(0xFFB07A00),
                      ),
                    ),
                  ),

                if (entry.sharedMessage
                    .isNotEmpty)
                  Padding(
                    padding:
                        const EdgeInsets.only(
                      top: 3,
                    ),
                    child: Text(
                      '"${entry.sharedMessage}"',
                      maxLines: 2,
                      overflow:
                          TextOverflow.ellipsis,
                      style:
                          const TextStyle(
                        fontSize: 12,
                        fontStyle:
                            FontStyle.italic,
                        color: greyText,
                      ),
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(
            width: 10,
          ),

          // Showcase badges
          if (entry.showcase.isNotEmpty) ...[
            Text(
              _showcaseEmojis(
                entry,
              ),
              style:
                  const TextStyle(
                fontSize: 16,
                letterSpacing: 2,
              ),
            ),

            const SizedBox(
              width: 10,
            ),
          ],

          Container(
            padding:
                const EdgeInsets.symmetric(
              horizontal: 11,
              vertical: 6,
            ),
            decoration:
                BoxDecoration(
              color: softYellow,
              borderRadius:
                  BorderRadius.circular(
                20,
              ),
                border: Border.all(color: yellowColor, width: 1.5),
            ),
            child: Text(
              '${entry.displayPoints} pts',
              style:
                  GoogleFonts.fredoka(fontWeight: FontWeight.w700, fontSize: 14, color: darkColor),
            ),
          ),
        ],
      ),
    );
  }
}

// =========================================================
// SHARE MESSAGE DIALOG (also used by My Journal)
// =========================================================

Future<void> showShareMessageDialog(
  BuildContext context, {
  String initialText = '',
}) {
  return showDialog<void>(
    context: context,
    builder: (context) {
      return _ShareMessageDialog(
        initialText: initialText,
      );
    },
  );
}

class _ShareMessageDialog
    extends StatefulWidget {
  final String initialText;

  const _ShareMessageDialog({
    required this.initialText,
  });

  @override
  State<_ShareMessageDialog> createState() =>
      _ShareMessageDialogState();
}

class _ShareMessageDialogState
    extends State<_ShareMessageDialog> {
  late final TextEditingController _controller;

  bool _saving = false;

  String? _error;

  @override
  void initState() {
    super.initState();

    String text =
        widget.initialText.trim();

    if (text.length > sharedMessageMaxLength) {
      text = text.substring(
        0,
        sharedMessageMaxLength,
      );
    }

    _controller =
        TextEditingController(
      text: text,
    );
  }

  @override
  void dispose() {
    _controller.dispose();

    super.dispose();
  }

  Future<void> _share() async {
    final String text =
        _controller.text.trim();

    if (text.isEmpty) {
      setState(() {
        _error =
            'Write a short message first.';
      });

      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await saveSharedMessage(
        text,
      );

      if (!mounted) return;

      // Get the messenger BEFORE closing the dialog.
      final ScaffoldMessengerState messenger =
          ScaffoldMessenger.of(
        context,
      );

      Navigator.pop(
        context,
      );

      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Message shared on the leaderboard 🎉',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _saving = false;
        _error =
            'Unable to share. Only Top 15 students can share. Try again later.';
      });
    }
  }

  @override
  Widget build(
    BuildContext context,
  ) {
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      shape:
          RoundedRectangleBorder(
        borderRadius:
            BorderRadius.circular(
          22,
        ),
      ),
      child: ConstrainedBox(
        constraints:
            const BoxConstraints(
          maxWidth: 440,
        ),
        child: Padding(
          padding:
              const EdgeInsets.all(
            24,
          ),
          child: Column(
            mainAxisSize:
                MainAxisSize.min,
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              const Text(
                '📣 Share a message',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight:
                      FontWeight.w800,
                  color:
                      Color(0xFF161925),
                ),
              ),

              const SizedBox(
                height: 6,
              ),

              const Text(
                'Everyone can see this on the leaderboard while you are in the Top 15. '
                'Keep it kind and motivating. Don\'t share private information.',
                style: TextStyle(
                  fontSize: 13,
                  color:
                      Color(0xFF667085),
                  height: 1.4,
                ),
              ),

              const SizedBox(
                height: 16,
              ),

              TextField(
                controller:
                    _controller,
                maxLength:
                    sharedMessageMaxLength,
                maxLines: 3,
                decoration:
                    InputDecoration(
                  hintText:
                      'Example: Small steps every day. You can do it!',
                  filled: true,
                  fillColor:
                      const Color(
                    0xFFFFFCF0,
                  ),
                  errorText: _error,
                  border:
                      OutlineInputBorder(
                    borderRadius:
                        BorderRadius.circular(
                      14,
                    ),
                  ),
                ),
                onChanged: (_) {
                  if (_error != null) {
                    setState(() {
                      _error = null;
                    });
                  }
                },
              ),

              const SizedBox(
                height: 12,
              ),

              Row(
                mainAxisAlignment:
                    MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _saving
                        ? null
                        : () {
                            Navigator.pop(
                              context,
                            );
                          },
                    child: const Text(
                      'Cancel',
                    ),
                  ),

                  const SizedBox(
                    width: 8,
                  ),

                  ElevatedButton(
                    onPressed: _saving
                        ? null
                        : _share,
                    style:
                        ElevatedButton
                            .styleFrom(
                      backgroundColor:
                          const Color.fromARGB(
                        255,
                        255,
                        219,
                        56,
                      ),
                      foregroundColor:
                          const Color(
                        0xFF161925,
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      _saving
                          ? 'Sharing...'
                          : 'Share',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ===========================================================
// PODIUM ANIMATIONS
// ===========================================================

/// Slides a podium place up and fades it in.
/// order 0 = first to appear (3rd place), 2 = last (1st).
class _PodiumRise extends StatelessWidget {
  final int order;
  final Widget child;

  const _PodiumRise({
    required this.order,
    required this.child,
  });

  @override
  Widget build(
    BuildContext context,
  ) {
    final double start =
        order * 0.2;

    return TweenAnimationBuilder<double>(
      tween: Tween(
        begin: 0,
        end: 1,
      ),
      duration: const Duration(
        milliseconds: 1100,
      ),
      curve: Interval(
        start,
        (start + 0.6).clamp(0.0, 1.0),
        curve: Curves.easeOutBack,
      ),
      child: child,
      builder: (context, t, child) {
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(
              0,
              (1 - t) * 60,
            ),
            child: child,
          ),
        );
      },
    );
  }
}

/// The 1st place crown, gently floating up and down.
class _BobbingCrown extends StatefulWidget {
  const _BobbingCrown();

  @override
  State<_BobbingCrown> createState() =>
      _BobbingCrownState();
}

class _BobbingCrownState extends State<_BobbingCrown>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(
    vsync: this,
    duration: const Duration(
      milliseconds: 1400,
    ),
  )..repeat(
      reverse: true,
    );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(
    BuildContext context,
  ) {
    // RepaintBoundary: only the crown is redrawn each frame.
    return RepaintBoundary(
      child: AnimatedBuilder(
      animation: _controller,
      child: const Text(
        '👑',
        style: TextStyle(
          fontSize: 24,
        ),
      ),
      builder: (context, child) {
        final double t =
            Curves.easeInOut.transform(
          _controller.value,
        );

        return Transform.translate(
          offset: Offset(
            0,
            -4 * t,
          ),
          child: Transform.rotate(
            angle: (t - 0.5) * 0.12,
            child: child,
          ),
        );
      },
      ),
    );
  }
}
