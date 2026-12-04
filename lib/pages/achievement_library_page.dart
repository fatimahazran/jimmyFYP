import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../data/achievements.dart';
import '../data/user_stats.dart';
import '../widgets/achievement_widgets.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/jimmy_card.dart';
import '../widgets/jimmy_top_bar.dart';
import '../widgets/hex_widgets.dart';
import '../widgets/jimmy_dialog.dart';

// =========================================================
// ACHIEVEMENT LIBRARY PAGE
// =========================================================
//
// (Replaces lib/pages/milestones_page.dart)
//
// - Overview: unlocked / total, count per rarity
// - My title: pick a title from unlocked achievements
//   (shown on the leaderboard)
// - My showcase: pick up to 3 achievements
//   (shown on the leaderboard)
// - Weekly challenges (3 new ones every Monday)
// - Filters: All / Unlocked / Locked + rarity
// - Every achievement grouped by category.
//   Tap one to see details, share it, use its title or
//   add it to the showcase.
// Data: users/{uid} in realtime.
// =========================================================

class AchievementLibraryPage extends StatefulWidget {
  const AchievementLibraryPage({
    super.key,
  });

  @override
  State<AchievementLibraryPage> createState() =>
      _AchievementLibraryPageState();
}

class _AchievementLibraryPageState
    extends State<AchievementLibraryPage> {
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

  Stream<DocumentSnapshot<Map<String, dynamic>>>?
      _userStream;

  /// 'all', 'unlocked', 'locked'
  String _statusFilter = 'all';

  /// null = every rarity
  AchievementRarity? _rarityFilter;

  @override
  void initState() {
    super.initState();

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

  @override
  Widget build(
    BuildContext context,
  ) {
    return Scaffold(
      backgroundColor: backgroundColor,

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
            current: JimmyNavPage.achievements,
          ),

          Expanded(
            child: StreamBuilder<
                DocumentSnapshot<Map<String, dynamic>>>(
              stream: _userStream,
              builder: (
                context,
                snapshot,
              ) {
                if (!snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                final Map<String, dynamic> userData =
                    snapshot.data!.data() ?? {};

                final List<AchievementProgress> progress =
                    achievementProgressForUser(
                  userData,
                );

                return _buildContent(
                  userData,
                  progress,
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
    Map<String, dynamic> userData,
    List<AchievementProgress> progress,
  ) {
    final List<AchievementProgress> visible =
        progress
            .where(
              (item) {
                if (_statusFilter == 'unlocked' &&
                    !item.unlocked) {
                  return false;
                }

                if (_statusFilter == 'locked' &&
                    item.unlocked) {
                  return false;
                }

                if (_rarityFilter != null &&
                    item.achievement.rarity !=
                        _rarityFilter) {
                  return false;
                }

                return true;
              },
            )
            .toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 30,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: 1100,
          ),
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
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
                          'Achievement Library',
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
                          'Collect badges, earn titles and share your wins. '
                          'Rarer badges are harder to get!',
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

              LayoutBuilder(
                builder: (
                  context,
                  constraints,
                ) {
                  final bool wide =
                      constraints.maxWidth >= 860;

                  final Widget overview =
                      _buildOverview(
                    userData,
                    progress,
                  );

                  final Widget showcase =
                      _buildShowcase(
                    userData,
                    progress,
                  );

                  if (!wide) {
                    return Column(
                      children: [
                        overview,
                        const SizedBox(
                          height: 16,
                        ),
                        showcase,
                      ],
                    );
                  }

                  return IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment:
                          CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          flex: 3,
                          child: overview,
                        ),
                        const SizedBox(
                          width: 16,
                        ),
                        Expanded(
                          flex: 2,
                          child: showcase,
                        ),
                      ],
                    ),
                  );
                },
              ),

              const SizedBox(
                height: 16,
              ),

              WeeklyChallengesCard(
                userData: userData,
              ),

              const SizedBox(
                height: 24,
              ),

              _buildFilters(),

              const SizedBox(
                height: 8,
              ),

              if (visible.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 40,
                  ),
                  child: Center(
                    child: Text(
                      _statusFilter == 'unlocked'
                          ? 'No achievements here yet. Keep going! 🐝'
                          : 'Nothing to show for this filter.',
                      style: const TextStyle(
                        color: greyText,
                      ),
                    ),
                  ),
                ),

              for (final AchievementCategory category
                  in achievementCategories)
                _buildCategory(
                  category,
                  visible
                      .where(
                        (item) =>
                            item.achievement.category ==
                            category.id,
                      )
                      .toList(),
                  userData,
                ),
            ],
          ),
        ),
      ),
    );
  }

  // =========================================================
  // OVERVIEW (dark card)
  // =========================================================

  Widget _buildOverview(
    Map<String, dynamic> userData,
    List<AchievementProgress> progress,
  ) {
    final int total =
        progress.length;

    final int unlocked =
        progress
            .where(
              (item) => item.unlocked,
            )
            .length;

    final double percent =
        total == 0 ? 0 : unlocked / total;

    final String title =
        equippedTitleText(
      userData,
      progress,
    );

    return Container(
      padding: const EdgeInsets.all(
        24,
      ),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: darkColor,
        borderRadius: BorderRadius.circular(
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
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              HexProgress(
                    value: percent,
                    size: 92,
                    strokeWidth: 9,
                    color: yellowColor,
                    child: Text(
                      '${(percent * 100).round()}%',
                      style: GoogleFonts.fredoka(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),

              const SizedBox(
                width: 20,
              ),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$unlocked of $total unlocked',
                      style: GoogleFonts.fredoka(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                        ),
                    ),

                    const SizedBox(
                      height: 4,
                    ),

                    const Text(
                      'Tap any badge to see how to unlock it.',
                      style: TextStyle(
                        color: Color(0xFFB9BBC3),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(
            height: 18,
          ),

          // ---------- Count per rarity ----------
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final AchievementRarity rarity
                  in AchievementRarity.values)
                _rarityCount(
                  rarity,
                  progress,
                ),
            ],
          ),

          const SizedBox(
            height: 18,
          ),

          // ---------- My title ----------
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 10,
            ),
            decoration: BoxDecoration(
              color: Colors.white.withValues(
                alpha: 0.08,
              ),
              borderRadius: BorderRadius.circular(
                14,
              ),
            ),
            child: Row(
              children: [
                const Text(
                  '🎖️',
                  style: TextStyle(
                    fontSize: 20,
                  ),
                ),

                const SizedBox(
                  width: 10,
                ),

                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'MY TITLE',
                        style: TextStyle(
                          color: Color(0xFFB9BBC3),
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                      ),
                      Text(
                        title.isEmpty
                            ? 'No title yet'
                            : title,
                        style: const TextStyle(
                          color: yellowColor,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),

                TextButton(
                  onPressed: () {
                    _chooseTitle(
                      userData,
                      progress,
                    );
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white,
                  ),
                  child: const Text(
                    'Change',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
        ],
      ),
    );
  }

  Widget _rarityCount(
    AchievementRarity rarity,
    List<AchievementProgress> progress,
  ) {
    final RarityInfo info =
        rarityInfo(
      rarity,
    );

    final List<AchievementProgress> items =
        progress
            .where(
              (item) =>
                  item.achievement.rarity == rarity,
            )
            .toList();

    final int done =
        items
            .where(
              (item) => item.unlocked,
            )
            .length;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: info.color.withValues(
          alpha: 0.18,
        ),
        borderRadius: BorderRadius.circular(
          20,
        ),
        border: Border.all(
          color: info.color,
        ),
      ),
      child: Text(
        '${info.label}  $done/${items.length}',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  // =========================================================
  // SHOWCASE
  // =========================================================

  Widget _buildShowcase(
    Map<String, dynamic> userData,
    List<AchievementProgress> progress,
  ) {
    final List<String> ids =
        showcaseIds(
      userData,
      progress,
    );

    return Container(
      padding: const EdgeInsets.all(
        22,
      ),
      decoration: jimmyCardDecoration(),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: jimmySectionTitle(
                  emoji: '⭐',
                  title: 'My showcase',
                  size: 19,
                ),
              ),
              TextButton.icon(
                onPressed: () {
                  _editShowcase(
                    userData,
                    progress,
                  );
                },
                icon: const Icon(
                  Icons.edit_outlined,
                  size: 16,
                ),
                label: const Text(
                  'Edit',
                ),
                style: TextButton.styleFrom(
                  foregroundColor: darkColor,
                ),
              ),
            ],
          ),

          const Text(
            'Pick 3 favourite badges. Everyone can see them on the leaderboard.',
            style: TextStyle(
              fontSize: 12,
              color: greyText,
            ),
          ),

          const SizedBox(
            height: 16,
          ),

          Row(
            mainAxisAlignment:
                MainAxisAlignment.spaceEvenly,
            children: [
              for (int i = 0;
                  i < showcaseSize;
                  i++)
                _showcaseSlot(
                  i < ids.length
                      ? achievementById(ids[i])
                      : null,
                  () {
                    _editShowcase(
                      userData,
                      progress,
                    );
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _showcaseSlot(
    Achievement? achievement,
    VoidCallback onEmptyTap,
  ) {
    if (achievement == null) {
      return InkWell(
        onTap: onEmptyTap,
        customBorder: const HexagonBorder(),
        child: Container(
          width: 72,
          height: 72,
          decoration: ShapeDecoration(color: const Color(0xFFF8F6EE), shape: HexagonBorder(side: BorderSide(
              color: const Color(0xFFEDE7D3),
              width: 2,
            )),),
          child: const Icon(
            Icons.add_rounded,
            color: greyText,
          ),
        ),
      );
    }

    return Column(
      children: [
        AchievementBadge(
          achievement: achievement,
          unlocked: true,
          size: 72,
        ),
        const SizedBox(
          height: 6,
        ),
        SizedBox(
          width: 90,
          child: Text(
            achievement.name,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: darkColor,
            ),
          ),
        ),
      ],
    );
  }

  // =========================================================
  // FILTERS
  // =========================================================

  Widget _buildFilters() {
    Widget chip(
      String label,
      bool selected,
      VoidCallback onTap, {
      Color? color,
    }) {
      return ChoiceChip(
        label: Text(
          label,
        ),
        selected: selected,
        onSelected: (_) => onTap(),
        showCheckmark: false,
        selectedColor: color ?? darkColor,
        backgroundColor: Colors.white,
        labelStyle: TextStyle(
          color: selected
              ? Colors.white
              : darkColor,
          fontWeight: FontWeight.w700,
        ),
        side: BorderSide(
          color: color ?? const Color(0xFFEDE7D3),
        ),
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment:
          WrapCrossAlignment.center,
      children: [
        chip(
          'All',
          _statusFilter == 'all',
          () => setState(() => _statusFilter = 'all'),
        ),
        chip(
          'Unlocked',
          _statusFilter == 'unlocked',
          () => setState(
            () => _statusFilter = 'unlocked',
          ),
        ),
        chip(
          'Locked',
          _statusFilter == 'locked',
          () => setState(
            () => _statusFilter = 'locked',
          ),
        ),

        Container(
          width: 1,
          height: 24,
          margin: const EdgeInsets.symmetric(
            horizontal: 4,
          ),
          color: const Color(0xFFD9D6CC),
        ),

        for (final AchievementRarity rarity
            in AchievementRarity.values)
          chip(
            rarityInfo(rarity).label,
            _rarityFilter == rarity,
            () => setState(
              () => _rarityFilter =
                  _rarityFilter == rarity
                      ? null
                      : rarity,
            ),
            color: rarityInfo(rarity).color,
          ),
      ],
    );
  }

  // =========================================================
  // CATEGORY + TILES
  // =========================================================

  Widget _buildCategory(
    AchievementCategory category,
    List<AchievementProgress> items,
    Map<String, dynamic> userData,
  ) {
    if (items.isEmpty) {
      return const SizedBox.shrink();
    }

    final int done =
        items
            .where(
              (item) => item.unlocked,
            )
            .length;

    return Padding(
      padding: const EdgeInsets.only(
        top: 22,
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              HexBadge(
                size: 40,
                color: softYellow,
                borderColor: jimmyCardBorder,
                borderWidth: 1.5,
                child: Text(
                  category.emoji,
                  style: const TextStyle(
                    fontSize: 18,
                  ),
                ),
              ),
              const SizedBox(
                width: 10,
              ),
              Text(
                category.title,
                style: GoogleFonts.fredoka(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: darkColor,
                ),
              ),
              const SizedBox(
                width: 10,
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: softYellow,
                  borderRadius: BorderRadius.circular(
                    20,
                  ),
                ),
                child: Text(
                  '$done/${items.length}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: darkColor,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(
            height: 12,
          ),

          LayoutBuilder(
            builder: (
              context,
              constraints,
            ) {
              final double width =
                  constraints.maxWidth;

              final int columns =
                  width >= 900
                      ? 4
                      : width >= 640
                          ? 3
                          : width >= 420
                              ? 2
                              : 1;

              const double gap = 12;

              final double tileWidth =
                  (width - gap * (columns - 1)) /
                      columns;

              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final AchievementProgress item
                      in items)
                    SizedBox(
                      width: tileWidth,
                      // Same height for every card.
                      // Phone (1 column): shorter, side-by-side tile.
                      // Wider tiles need less height for the text.
                      height: columns == 1
                          ? 220
                          : tileWidth >= 240
                              ? 320
                              : 360,
                      child: _buildTile(
                        item,
                        userData,
                        horizontal: columns == 1,
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTile(
    AchievementProgress item,
    Map<String, dynamic> userData, {
    bool horizontal = false,
  }) {
    final Achievement achievement =
        item.achievement;

    final RarityInfo rarity =
        rarityInfo(
      achievement.rarity,
    );

    final bool hidden =
        item.isHidden;

    final List<Widget> tileDetails = [
              Text(
                hidden
                    ? '??? Secret badge'
                    : achievement.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.fredoka(
                  fontWeight: FontWeight.w700,
                  fontSize: 17,
                  color: darkColor,
                ),
              ),

              const SizedBox(
                height: 3,
              ),

              Expanded(
                child: HowToUnlockBox(
                  achievement: achievement,
                  unlocked: item.unlocked,
                  compact: true,
                ),
              ),

              if (achievement.title != null &&
                  !hidden) ...[
                const SizedBox(
                  height: 6,
                ),
                Text(
                  '🎖️ Title: ${achievement.title}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: darkColor,
                  ),
                ),
              ],

              const SizedBox(
                height: 10,
              ),

              if (item.unlocked)
                Row(
                  children: [
                    Icon(
                      Icons.check_circle,
                      size: 16,
                      color: rarity.color,
                    ),
                    const SizedBox(
                      width: 5,
                    ),
                    Expanded(
                      child: Text(
                        item.unlockedAt == null
                            ? 'Unlocked'
                            : 'Unlocked ${formatAchievementDate(item.unlockedAt)}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: rarity.color,
                        ),
                      ),
                    ),
                    // Share button on every unlocked badge
                    TextButton.icon(
                      onPressed: () {
                        showShareAchievementDialog(
                          context,
                          achievement: achievement,
                          unlockedAt: item.unlockedAt,
                        );
                      },
                      icon: const Icon(
                        Icons.share_rounded,
                        size: 16,
                      ),
                      label: const Text(
                        'Share',
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor: darkColor,
                        backgroundColor: softYellow,
                    side: const BorderSide(color: darkColor, width: 1.2),
                        visualDensity:
                            VisualDensity.compact,
                        padding:
                            const EdgeInsets.symmetric(
                          horizontal: 10,
                        ),
                      ),
                    ),
                  ],
                )
              else if (hidden)
                const Row(
                  children: [
                    Icon(
                      Icons.lock_outline,
                      size: 15,
                      color: greyText,
                    ),
                    SizedBox(
                      width: 5,
                    ),
                    Text(
                      'Secret',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: greyText,
                      ),
                    ),
                  ],
                )
              else ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(
                    8,
                  ),
                  child: LinearProgressIndicator(
                    value: item.fraction,
                    minHeight: 7,
                    backgroundColor:
                        const Color(0xFFF1F0EC),
                    valueColor:
                        AlwaysStoppedAnimation<Color>(
                      rarity.color,
                    ),
                  ),
                ),
                const SizedBox(
                  height: 5,
                ),
                Text(
                  item.progressText,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: greyText,
                  ),
                ),
              ],
    ];

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(
          20,
        ),
        boxShadow: [
          BoxShadow(
            color: item.unlocked
                ? rarity.color.withValues(
                    alpha: 0.55,
                  )
                : jimmyCardBorder,
            offset: const Offset(
              0,
              5,
            ),
          ),
        ],
      ),
      child: Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(
        20,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(
          20,
        ),
        onTap: () {
          showAchievementDetail(
            context,
            progress: item,
            userData: userData,
          );
        },
        child: Container(
          padding: const EdgeInsets.all(
            16,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(
              20,
            ),
            border: Border.all(
            color: item.unlocked
                ? rarity.color
                : jimmyCardBorder,
            width: item.unlocked ? 2 : 1.5,
          ),
          ),
          child: horizontal
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    Column(
                      children: [
                        AchievementBadge(
                          achievement: achievement,
                          unlocked: item.unlocked,
                          size: 72,
                        ),
                        const SizedBox(
                          height: 8,
                        ),
                        RarityChip(
                          rarity: achievement.rarity,
                          small: true,
                        ),
                      ],
                    ),
                    const SizedBox(
                      width: 14,
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: tileDetails,
                      ),
                    ),
                  ],
                )
              : Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  AchievementBadge(
                    achievement: achievement,
                    unlocked: item.unlocked,
                    size: 78,
                  ),
                  const Spacer(),
                  RarityChip(
                    rarity: achievement.rarity,
                    small: true,
                  ),
                ],
              ),

              const SizedBox(
                height: 10,
              ),

              ...tileDetails,
            ],
          ),
        ),
      ),
    ),
    );
  }

  // =========================================================
  // CHOOSE TITLE
  // =========================================================

  Future<void> _chooseTitle(
    Map<String, dynamic> userData,
    List<AchievementProgress> progress,
  ) async {
    final List<Achievement> titles =
        progress
            .where(
              (item) =>
                  item.unlocked &&
                  item.achievement.title != null,
            )
            .map(
              (item) => item.achievement,
            )
            .toList();

    final String current =
        (userData['equippedTitle'] ?? '')
            .toString();

    final String? chosen =
        await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return JimmyDialog(
          emoji: '🎖️',
          title: 'Choose your title',
          subtitle: 'Shown next to your name on the leaderboard.',
          actions: [
            JimmyDialogButton(
              label: 'Close',
              style: JimmyButtonStyle.plain,
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                );
              },
            ),
          ],
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (titles.isEmpty)
                const JimmyDialogMessage(
                  text: 'You have no titles yet.',
                  note: '🎖️ Unlock achievements with a title reward '
                      '(e.g. Early Bird) to use them here.',
                ),

              for (final Achievement a in titles)
                Padding(
                  padding: const EdgeInsets.only(
                    bottom: 10,
                  ),
                  child: Material(
                    color: current == a.id
                        ? softYellow
                        : Colors.white,
                    borderRadius: BorderRadius.circular(
                      16,
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(
                        16,
                      ),
                      onTap: () {
                        Navigator.pop(
                          dialogContext,
                          a.id,
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(
                            16,
                          ),
                          border: Border.all(
                            color: current == a.id
                                ? darkColor
                                : jimmyCardBorder,
                            width: current == a.id ? 2 : 1.5,
                          ),
                        ),
                        child: Row(
                          children: [
                            AchievementBadge(
                              achievement: a,
                              unlocked: true,
                              size: 44,
                            ),
                            const SizedBox(
                              width: 12,
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    a.title!,
                                    style: GoogleFonts.fredoka(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: darkColor,
                                    ),
                                  ),
                                  Text(
                                    'From: ${a.name}',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: greyText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            RarityChip(
                              rarity: a.rarity,
                              small: true,
                            ),
                            if (current == a.id) ...[
                              const SizedBox(
                                width: 8,
                              ),
                              const Icon(
                                Icons.check_circle,
                                size: 20,
                                color: Color(0xFF30A46C),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

              if (current.isNotEmpty)
                TextButton.icon(
                  onPressed: () {
                    Navigator.pop(
                      dialogContext,
                      '',
                    );
                  },
                  icon: const Icon(
                    Icons.remove_circle_outline,
                    size: 18,
                  ),
                  label: const Text(
                    'Remove my title',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFFB42318),
                  ),
                ),
            ],
          ),
        );
      },
    );

    if (chosen == null) {
      return;
    }

    await saveEquippedTitle(
      chosen,
    );

    // Update the leaderboard entry.
    await refreshUserStats();
  }

  // =========================================================
  // EDIT SHOWCASE
  // =========================================================

  Future<void> _editShowcase(
    Map<String, dynamic> userData,
    List<AchievementProgress> progress,
  ) async {
    final List<Achievement> unlocked =
        progress
            .where(
              (item) => item.unlocked,
            )
            .map(
              (item) => item.achievement,
            )
            .toList();

    final List<String> selected =
        showcaseIds(
      userData,
      progress,
    );

    final List<String>? result =
        await showDialog<List<String>>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (
            context,
            setDialogState,
          ) {
            return JimmyDialog(
              emoji: '⭐',
              title: 'Your showcase',
              subtitle: 'Choose up to $showcaseSize badges to show off '
                  '(${selected.length}/$showcaseSize chosen).',
              maxWidth: 480,
              actions: [
                JimmyDialogButton(
                  label: 'Cancel',
                  style: JimmyButtonStyle.plain,
                  onPressed: () {
                    Navigator.pop(
                      dialogContext,
                    );
                  },
                ),
                JimmyDialogButton(
                  label: 'Save showcase',
                  icon: Icons.check_rounded,
                  onPressed: unlocked.isEmpty
                      ? null
                      : () {
                          Navigator.pop(
                            dialogContext,
                            selected,
                          );
                        },
                ),
              ],
              child: unlocked.isEmpty
                  ? const JimmyDialogMessage(
                      text: 'Unlock your first achievement to add it here!',
                    )
                  : LayoutBuilder(
                      builder: (context, box) {
                        // Fill the row evenly: 3 per row, 2 on very
                        // small phones. The last row starts on the left.
                        final int perRow = box.maxWidth >= 340 ? 3 : 2;
                        final double tileWidth =
                            (box.maxWidth - 10 * (perRow - 1)) / perRow;
                        return Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        for (final Achievement a in unlocked)
                          GestureDetector(
                            onTap: () {
                              setDialogState(() {
                                if (selected.contains(
                                  a.id,
                                )) {
                                  selected.remove(
                                    a.id,
                                  );
                                } else if (selected.length <
                                    showcaseSize) {
                                  selected.add(
                                    a.id,
                                  );
                                }
                              });
                            },
                            child: AnimatedContainer(
                              duration: const Duration(
                                milliseconds: 180,
                              ),
                              width: tileWidth,
                              padding: const EdgeInsets.all(
                                10,
                              ),
                              decoration: BoxDecoration(
                                color: selected.contains(
                                  a.id,
                                )
                                    ? softYellow
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(
                                  16,
                                ),
                                border: Border.all(
                                  color: selected.contains(
                                    a.id,
                                  )
                                      ? darkColor
                                      : jimmyCardBorder,
                                  width: 2,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: selected.contains(
                                      a.id,
                                    )
                                        ? darkColor
                                        : jimmyCardBorder,
                                    offset: const Offset(
                                      0,
                                      4,
                                    ),
                                  ),
                                ],
                              ),
                              child: Column(
                                children: [
                                  Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      AchievementBadge(
                                        achievement: a,
                                        unlocked: true,
                                        size: 64,
                                      ),
                                      if (selected.contains(
                                        a.id,
                                      ))
                                        const Positioned(
                                          right: -6,
                                          top: -4,
                                          child: Icon(
                                            Icons.check_circle,
                                            size: 22,
                                            color: Color(0xFF30A46C),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(
                                    height: 6,
                                  ),
                                  Text(
                                    a.name,
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: darkColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    );
                      },
                    ),
            );
          },
        );
      },
    );

    if (result == null) {
      return;
    }

    await saveShowcase(
      result,
    );

    // Update the leaderboard entry.
    await refreshUserStats();
  }
}