import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/achievements.dart';
import '../data/user_stats.dart';
import '../data/weekly_challenges.dart';
import 'web_download.dart';
import 'auth_widgets.dart';
import 'hex_widgets.dart';

// =========================================================
// ACHIEVEMENT WIDGETS
// =========================================================
//
// - AchievementBadge        round badge (emoji + rarity ring)
// - RarityChip              "Rare" label in the rarity colour
// - AchievementShareCard    pretty card for sharing
// - showAchievementDetail   dialog: details, share, title,
//                           showcase
// - showShareAchievementDialog
//                           download the card as an image,
//                           share to WhatsApp, Telegram, X,
//                           Threads, Facebook, LinkedIn,
//                           Email or copy the text
// - maybeShowNewAchievements
//                           "Achievement unlocked!" pop-up
//                           with confetti
// - ConfettiBurst           falling confetti animation
// - WeeklyChallengesCard    this week's 3 challenges
// =========================================================

/// Jimmy's website link. Fill this in AFTER deployment
/// (e.g. 'https://jimmy-fyp.web.app'). When empty, the
/// Facebook and LinkedIn buttons are hidden because they
/// can only share a link.
const String jimmyWebsiteUrl = '';

const Color _darkColor =
    Color(0xFF161925);

const Color _greyText =
    Color(0xFF667085);

const Color _yellowColor =
    Color.fromARGB(255, 255, 219, 56);

const Color _softYellow =
    Color.fromARGB(255, 255, 244, 197);

String formatAchievementDate(
  DateTime? date,
) {
  if (date == null) {
    return '';
  }

  return '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/'
      '${date.year}';
}

// =========================================================
// BADGE
// =========================================================

class AchievementBadge extends StatelessWidget {
  final Achievement achievement;
  final bool unlocked;
  final double size;

  const AchievementBadge({
    super.key,
    required this.achievement,
    required this.unlocked,
    this.size = 56,
  });

  /// Black and white, for badges that are still locked.
  static const ColorFilter _greyscale =
      ColorFilter.matrix(
    <double>[
      0.2126, 0.7152, 0.0722, 0, 0,
      0.2126, 0.7152, 0.0722, 0, 0,
      0.2126, 0.7152, 0.0722, 0, 0,
      0, 0, 0, 1, 0,
    ],
  );

  @override
  Widget build(
    BuildContext context,
  ) {
    final bool hidden =
        achievement.secret && !unlocked;

    // Badge artwork (assets/images/badges/<id>.png).
    // Hidden + locked -> the "?" lock badge.
    Widget image = Image.asset(
      hidden
          ? hiddenAchievementImage
          : achievementImage(
              achievement,
            ),
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      // No picture yet -> emoji in a hexagon.
      errorBuilder: (context, error, stack) {
        return _emojiBadge();
      },
    );

    if (!unlocked && !hidden) {
      image = Opacity(
        opacity: 0.55,
        child: ColorFiltered(
          colorFilter: _greyscale,
          child: image,
        ),
      );
    }

    return SizedBox(
      width: size,
      height: size,
      child: image,
    );
  }

  /// Old emoji badge (used if a picture is missing).
  Widget _emojiBadge() {
    final RarityInfo rarity =
        rarityInfo(
      achievement.rarity,
    );

    final bool hidden =
        achievement.secret && !unlocked;

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: ShapeDecoration(
        gradient: unlocked
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  rarity.softColor,
                  Colors.white,
                ],
              )
            : null,
        color: unlocked
            ? null
            : const Color(0xFFF1F0EC),
        shape: HexagonBorder(
          side: BorderSide(
            color: unlocked
                ? rarity.color
                : const Color(0xFFD9D6CC),
            width: size > 70 ? 4 : 3,
          ),
        ),
      ),
      child: hidden
          ? Icon(
              Icons.question_mark_rounded,
              size: size * 0.45,
              color: const Color(0xFFA8A496),
            )
          : Opacity(
              opacity: unlocked ? 1 : 0.35,
              child: Text(
                achievement.emoji,
                style: TextStyle(
                  fontSize: size * 0.46,
                ),
              ),
            ),
    );
  }
}

// =========================================================
// HOW TO UNLOCK (shown on every badge)
// =========================================================
//
// Tells the student exactly what to do. Hidden badges keep
// their name and picture secret, but the task is still shown.
// =========================================================

class HowToUnlockBox extends StatelessWidget {
  final Achievement achievement;

  final bool unlocked;

  /// Smaller text for the library tiles.
  final bool compact;

  const HowToUnlockBox({
    super.key,
    required this.achievement,
    required this.unlocked,
    this.compact = false,
  });

  @override
  Widget build(
    BuildContext context,
  ) {
    final bool hidden =
        achievement.secret && !unlocked;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(
        compact ? 10 : 14,
      ),
      decoration: BoxDecoration(
        color: unlocked
            ? const Color(0xFFE6F2E9)
            : const Color(0xFFFFFBEC),
        borderRadius: BorderRadius.circular(
          compact ? 12 : 14,
        ),
        border: Border.all(
          color: unlocked
              ? const Color(0xFFB9D9C2)
              : const Color(0xFFEDE3C8),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            unlocked
                ? '✅ HOW YOU UNLOCKED IT'
                : '🎯 HOW TO UNLOCK',
            style: TextStyle(
              fontSize: compact ? 9.5 : 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
              color: unlocked
                  ? const Color(0xFF3F7A52)
                  : const Color(0xFFC98B1C),
            ),
          ),

          const SizedBox(
            height: 4,
          ),

          Text(
            achievement.description,
            maxLines: compact ? 5 : null,
            overflow: compact ? TextOverflow.ellipsis : null,
            style: TextStyle(
              fontSize: compact ? 12 : 13.5,
              fontWeight: FontWeight.w600,
              color: _darkColor,
              height: 1.35,
            ),
          ),

          if (hidden &&
              achievement.secretHint.isNotEmpty) ...[
            const SizedBox(
              height: 4,
            ),
            Text(
              '🔮 ${achievement.secretHint}',
              maxLines: compact ? 2 : null,
              overflow: compact ? TextOverflow.ellipsis : null,
              style: TextStyle(
                fontSize: compact ? 11 : 12,
                fontStyle: FontStyle.italic,
                color: _greyText,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// =========================================================
// RARITY CHIP
// =========================================================

class RarityChip extends StatelessWidget {
  final AchievementRarity rarity;
  final bool small;

  const RarityChip({
    super.key,
    required this.rarity,
    this.small = false,
  });

  @override
  Widget build(
    BuildContext context,
  ) {
    final RarityInfo info =
        rarityInfo(
      rarity,
    );

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: small ? 7 : 10,
        vertical: small ? 2 : 4,
      ),
      decoration: BoxDecoration(
        color: info.softColor,
        borderRadius: BorderRadius.circular(
          20,
        ),
      ),
      child: Text(
        info.label.toUpperCase(),
        style: TextStyle(
          color: info.color,
          fontSize: small ? 9 : 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}

// =========================================================
// SHARE CARD (looks good in a screenshot too)
// =========================================================

class AchievementShareCard extends StatelessWidget {
  final Achievement achievement;

  final DateTime? unlockedAt;

  const AchievementShareCard({
    super.key,
    required this.achievement,
    this.unlockedAt,
  });

  @override
  Widget build(
    BuildContext context,
  ) {
    final RarityInfo rarity =
        rarityInfo(
      achievement.rarity,
    );

    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(
          24,
        ),
        border: Border.all(
          color: rarity.color,
          width: 3,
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

          // Soft glow in the rarity colour behind the badge
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(
                    0,
                    -0.15,
                  ),
                  radius: 0.75,
                  colors: [
                    rarity.color.withValues(
                      alpha: 0.35,
                    ),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(
              20,
              18,
              20,
              18,
            ),
            child: Column(
              children: [
                // ---------- Brand + rarity ----------
                Row(
                  children: [
                    // Jimmy logo
                    Container(
                      width: 40,
                      height: 40,
                      padding: const EdgeInsets.all(
                        4,
                      ),
                      decoration: const ShapeDecoration(
                        color: _yellowColor,
                        shape: HexagonBorder(),
                      ),
                      child: Image.asset(
                        'assets/images/bee.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                    const SizedBox(
                      width: 10,
                    ),
                    Text(
                      'Jimmy',
                      style: GoogleFonts.fredoka(
                        color: _yellowColor,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    RarityChip(
                      rarity: achievement.rarity,
                      small: true,
                    ),
                  ],
                ),

                const SizedBox(
                  height: 18,
                ),

                const Text(
                  '✨  ACHIEVEMENT UNLOCKED  ✨',
                  style: TextStyle(
                    color: Color(0xFFD4D7E0),
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.4,
                  ),
                ),

                const SizedBox(
                  height: 14,
                ),

                AchievementBadge(
                  achievement: achievement,
                  unlocked: true,
                  size: 160,
                ),

                const SizedBox(
                  height: 14,
                ),

                Text(
                  achievement.name,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.fredoka(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    height: 1.1,
                  ),
                ),

                const SizedBox(
                  height: 6,
                ),

                Text(
                  achievement.description,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFFD0D2D8),
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),

                if (achievement.title != null) ...[
                  const SizedBox(
                    height: 12,
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: _yellowColor,
                      borderRadius: BorderRadius.circular(
                        20,
                      ),
                    ),
                    child: Text(
                      '🎖️ New title: ${achievement.title}',
                      style: const TextStyle(
                        color: _darkColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],

                const SizedBox(
                  height: 16,
                ),

                // ---------- Footer ----------
                Container(
                  padding: const EdgeInsets.only(
                    top: 12,
                  ),
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(
                        color: Colors.white.withValues(
                          alpha: 0.12,
                        ),
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          unlockedAt == null
                              ? 'Small progress. Big buzz.'
                              : 'Unlocked ${formatAchievementDate(unlockedAt)}',
                          style: const TextStyle(
                            color: Color(0xFF8A8D96),
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const Text(
                        '#JimmyApp',
                        style: TextStyle(
                          color: _yellowColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// =========================================================
// DETAIL DIALOG
// =========================================================

Future<void> showAchievementDetail(
  BuildContext context, {
  required AchievementProgress progress,
  required Map<String, dynamic> userData,
}) {
  return showDialog<void>(
    context: context,
    builder: (context) {
      return _AchievementDetailDialog(
        progress: progress,
        userData: userData,
      );
    },
  );
}

class _AchievementDetailDialog extends StatefulWidget {
  final AchievementProgress progress;
  final Map<String, dynamic> userData;

  const _AchievementDetailDialog({
    required this.progress,
    required this.userData,
  });

  @override
  State<_AchievementDetailDialog> createState() =>
      _AchievementDetailDialogState();
}

class _AchievementDetailDialogState
    extends State<_AchievementDetailDialog> {
  late String _equippedTitle;

  late List<String> _showcase;

  bool _saving = false;

  @override
  void initState() {
    super.initState();

    _equippedTitle =
        (widget.userData['equippedTitle'] ?? '')
            .toString();

    final dynamic raw =
        widget.userData['showcase'];

    _showcase = raw is List
        ? raw
            .map(
              (id) => id.toString(),
            )
            .toList()
        : [];
  }

  Achievement get _achievement =>
      widget.progress.achievement;

  Future<void> _toggleTitle() async {
    final bool using =
        _equippedTitle == _achievement.id;

    setState(() {
      _saving = true;
    });

    await saveEquippedTitle(
      using ? '' : _achievement.id,
    );

    await refreshUserStats();

    if (!mounted) return;

    setState(() {
      _saving = false;
      _equippedTitle =
          using ? '' : _achievement.id;
    });
  }

  Future<void> _toggleShowcase() async {
    final List<String> next =
        List<String>.from(
      _showcase,
    );

    if (next.contains(_achievement.id)) {
      next.remove(_achievement.id);
    } else {
      if (next.length >= showcaseSize) {
        ScaffoldMessenger.of(context)
            .showSnackBar(
          const SnackBar(
            content: Text(
              'Your showcase is full (3). Remove one first.',
            ),
          ),
        );

        return;
      }

      next.add(_achievement.id);
    }

    setState(() {
      _saving = true;
    });

    await saveShowcase(
      next,
    );

    await refreshUserStats();

    if (!mounted) return;

    setState(() {
      _saving = false;
      _showcase = next;
    });
  }

  @override
  Widget build(
    BuildContext context,
  ) {
    final AchievementProgress progress =
        widget.progress;

    final bool unlocked =
        progress.unlocked;

    final bool hidden =
        progress.isHidden;

    final RarityInfo rarity =
        rarityInfo(
      _achievement.rarity,
    );

    final bool inShowcase =
        _showcase.contains(
      _achievement.id,
    );

    final bool usingTitle =
        _equippedTitle == _achievement.id;

    return Dialog(
      backgroundColor: _cream,
      surfaceTintColor: _cream,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(
          26,
        ),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: 420,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(
            24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (unlocked) ...[
                AchievementShareCard(
                  achievement: _achievement,
                  unlockedAt: progress.unlockedAt,
                ),

                const SizedBox(
                  height: 12,
                ),

                HowToUnlockBox(
                  achievement: _achievement,
                  unlocked: true,
                ),
              ] else ...[
                AchievementBadge(
                  achievement: _achievement,
                  unlocked: false,
                  size: 130,
                ),

                const SizedBox(
                  height: 14,
                ),

                Text(
                  hidden
                      ? '??? Secret badge'
                      : _achievement.name,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.fredoka(fontSize: 24, fontWeight: FontWeight.w700, color: _darkColor),
                ),

                const SizedBox(
                  height: 6,
                ),

                RarityChip(
                  rarity: _achievement.rarity,
                ),

                const SizedBox(
                  height: 10,
                ),

                HowToUnlockBox(
                  achievement: _achievement,
                  unlocked: false,
                ),

                if (!hidden) ...[
                  const SizedBox(
                    height: 16,
                  ),

                  ClipRRect(
                    borderRadius: BorderRadius.circular(
                      10,
                    ),
                    child: LinearProgressIndicator(
                      value: progress.fraction,
                      minHeight: 10,
                      backgroundColor:
                          const Color(0xFFF1F0EC),
                      valueColor:
                          AlwaysStoppedAnimation<Color>(
                        rarity.color,
                      ),
                    ),
                  ),

                  const SizedBox(
                    height: 6,
                  ),

                  Text(
                    progress.progressText,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _darkColor,
                    ),
                  ),
                ],

                if (_achievement.title != null &&
                    !hidden) ...[
                  const SizedBox(
                    height: 12,
                  ),

                  Text(
                    '🎖️ Reward: the title "${_achievement.title}"',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: _darkColor,
                    ),
                  ),
                ],
              ],

              const SizedBox(
                height: 20,
              ),

              if (unlocked) ...[
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      showShareAchievementDialog(
                        context,
                        achievement: _achievement,
                        unlockedAt: progress.unlockedAt,
                      );
                    },
                    icon: const Icon(
                      Icons.share_rounded,
                    ),
                    label: const Text(
                      'Share achievement',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _yellowColor,
                      foregroundColor: _darkColor,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        vertical: 15,
                      ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: const BorderSide(color: _darkColor, width: 1.5),
                        ),
                    ),
                  ),
                ),

                const SizedBox(
                  height: 10,
                ),

                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _saving
                          ? null
                          : _toggleShowcase,
                      icon: Icon(
                        inShowcase
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        size: 18,
                      ),
                      label: Text(
                        inShowcase
                            ? 'In showcase'
                            : 'Add to showcase',
                      ),
                      style: OutlinedButton.styleFrom(
                      foregroundColor: _darkColor,
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: _honeyBorder, width: 1.5),
                    ),
                    ),

                    if (_achievement.title != null)
                      OutlinedButton.icon(
                        onPressed: _saving
                            ? null
                            : _toggleTitle,
                        icon: Icon(
                          usingTitle
                              ? Icons.check_circle
                              : Icons.military_tech_outlined,
                          size: 18,
                        ),
                        label: Text(
                          usingTitle
                              ? 'Using this title'
                              : 'Use title',
                        ),
                        style: OutlinedButton.styleFrom(
                      foregroundColor: _darkColor,
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: _honeyBorder, width: 1.5),
                    ),
                      ),
                  ],
                ),
              ],

              const SizedBox(
                height: 6,
              ),

              TextButton(
                onPressed: () {
                  Navigator.pop(
                    context,
                  );
                },
                child: const Text(
                  'Close',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =========================================================
// SHARE TO OTHER PLATFORMS
// =========================================================

String achievementShareText(
  Achievement achievement,
) {
  final RarityInfo rarity =
      rarityInfo(
    achievement.rarity,
  );

  final StringBuffer text = StringBuffer()
    ..writeln(
      '🏆 I just unlocked "${achievement.name}" '
      '(${rarity.label}) on Jimmy! 🐝',
    )
    ..writeln(
      '${achievement.emoji} ${achievement.description}.',
    );

  if (achievement.title != null) {
    text.writeln(
      '🎖️ New title: ${achievement.title}',
    );
  }

  text.write(
    '#JimmyApp #StudySmart #Gamification',
  );

  if (jimmyWebsiteUrl.isNotEmpty) {
    text.write(
      '\n$jimmyWebsiteUrl',
    );
  }

  return text.toString();
}

class _SharePlatform {
  final String name;
  final IconData icon;
  final Color color;

  /// Builds the share link (null = copy instead).
  final String? Function(String text)? link;

  const _SharePlatform({
    required this.name,
    required this.icon,
    required this.color,
    required this.link,
  });
}

List<_SharePlatform> _platforms() {
  final String site =
      Uri.encodeComponent(
    jimmyWebsiteUrl,
  );

  return [
    _SharePlatform(
      name: 'WhatsApp',
      icon: Icons.chat_rounded,
      color: const Color(0xFF25D366),
      link: (text) =>
          'https://wa.me/?text=${Uri.encodeComponent(text)}',
    ),
    _SharePlatform(
      name: 'Telegram',
      icon: Icons.send_rounded,
      color: const Color(0xFF229ED9),
      link: (text) => jimmyWebsiteUrl.isEmpty
          ? 'https://t.me/share/url?url=${Uri.encodeComponent(text)}'
          : 'https://t.me/share/url?url=$site&text=${Uri.encodeComponent(text)}',
    ),
    _SharePlatform(
      name: 'X',
      icon: Icons.tag_rounded,
      color: const Color(0xFF111111),
      link: (text) =>
          'https://x.com/intent/post?text=${Uri.encodeComponent(text)}',
    ),
    _SharePlatform(
      name: 'Threads',
      icon: Icons.alternate_email_rounded,
      color: const Color(0xFF333333),
      link: (text) =>
          'https://www.threads.net/intent/post?text=${Uri.encodeComponent(text)}',
    ),
    if (jimmyWebsiteUrl.isNotEmpty)
      _SharePlatform(
        name: 'Facebook',
        icon: Icons.facebook_rounded,
        color: const Color(0xFF1877F2),
        link: (text) =>
            'https://www.facebook.com/sharer/sharer.php?u=$site',
      ),
    if (jimmyWebsiteUrl.isNotEmpty)
      _SharePlatform(
        name: 'LinkedIn',
        icon: Icons.work_rounded,
        color: const Color(0xFF0A66C2),
        link: (text) =>
            'https://www.linkedin.com/sharing/share-offsite/?url=$site',
      ),
    _SharePlatform(
      name: 'Email',
      icon: Icons.email_rounded,
      color: const Color(0xFFD93025),
      link: (text) =>
          'mailto:?subject=${Uri.encodeComponent('I unlocked an achievement on Jimmy!')}'
          '&body=${Uri.encodeComponent(text)}',
    ),
    const _SharePlatform(
      name: 'Copy + image',
      icon: Icons.copy_rounded,
      color: Color(0xFF667085),
      link: null,
    ),
  ];
}

const Color _cream =
    Color(0xFFFFF9EC);

const Color _honeyBorder =
    Color(0xFFEDE3C8);

/// One share platform: coloured hexagon + name.
Widget _platformButton(
  _SharePlatform platform,
  VoidCallback onTap,
) {
  return SizedBox(
    width: 74,
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(
          14,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: 4,
          ),
          child: Column(
            children: [
              HexBadge(
                size: 50,
                color: platform.color,
                shadowColor: _darkColor.withValues(
                  alpha: 0.85,
                ),
                child: Icon(
                  platform.icon,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(
                height: 6,
              ),
              Text(
                platform.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: _darkColor,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Future<void> showShareAchievementDialog(
  BuildContext context, {
  required Achievement achievement,
  DateTime? unlockedAt,
}) {
  final String text =
      achievementShareText(
    achievement,
  );

  // Used to take a picture of the card.
  final GlobalKey cardKey =
      GlobalKey();

  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      final ScaffoldMessengerState messenger =
          ScaffoldMessenger.of(
        dialogContext,
      );

      // Take a picture of the card (PNG bytes).
      Future<Uint8List?> captureCard() async {
        try {
          final RenderObject? renderObject =
              cardKey.currentContext
                  ?.findRenderObject();

          if (renderObject
              is! RenderRepaintBoundary) {
            return null;
          }

          final ui.Image image =
              await renderObject.toImage(
            pixelRatio: 3,
          );

          final ByteData? data =
              await image.toByteData(
            format: ui.ImageByteFormat.png,
          );

          return data?.buffer.asUint8List();
        } catch (error) {
          debugPrint(
            'Unable to capture card: $error',
          );

          return null;
        }
      }

      final String fileName =
          'jimmy-${achievement.id}.png';

      // Save the card as a PNG image.
      Future<void> downloadCard() async {
        final Uint8List? bytes =
            await captureCard();

        if (bytes == null) {
          messenger.showSnackBar(
            const SnackBar(
              content: Text(
                'Unable to download the image. Try a screenshot instead.',
              ),
            ),
          );

          return;
        }

        downloadBytes(
          bytes,
          fileName: fileName,
        );

        messenger.showSnackBar(
          const SnackBar(
            content: Text(
              'Image downloaded! Post it on Instagram, TikTok or anywhere you like.',
            ),
          ),
        );

        // Count the share (Social achievements).
        await recordAchievementShare();

        refreshUserStats();
      }

      // Badge picture + caption together.
      // Phone: opens the share sheet (WhatsApp, Instagram...).
      // Laptop: downloads the picture and copies the caption.
      Future<void> shareImageAndCaption() async {
        final Uint8List? bytes =
            await captureCard();

        if (bytes == null) {
          messenger.showSnackBar(
            const SnackBar(
              content: Text(
                'Unable to make the image. Try a screenshot instead.',
              ),
            ),
          );

          return;
        }

        // Some apps (e.g. Instagram) drop the text,
        // so the caption is also ready to paste.
        await Clipboard.setData(
          ClipboardData(
            text: text,
          ),
        );

        final String result =
            await shareImageWithText(
          bytes,
          fileName: fileName,
          text: text,
          title: 'I unlocked an achievement on Jimmy!',
        );

        if (result == 'cancelled') {
          return;
        }

        if (result == 'unsupported') {
          downloadBytes(
            bytes,
            fileName: fileName,
          );

          messenger.showSnackBar(
            const SnackBar(
              duration: Duration(
                seconds: 6,
              ),
              content: Text(
                'Image downloaded and caption copied! Open your app, attach the image and paste the caption.',
              ),
            ),
          );
        }

        // Count the share (Social achievements).
        await recordAchievementShare();

        refreshUserStats();
      }

      Future<void> share(
        _SharePlatform platform,
      ) async {
        final String? link =
            platform.link?.call(text);

        if (link == null) {
          // "Copy text": caption + badge picture.
          final Uint8List? bytes =
              await captureCard();

          if (bytes != null) {
            downloadBytes(
              bytes,
              fileName: fileName,
            );
          }

          await Clipboard.setData(
            ClipboardData(
              text: text,
            ),
          );

          messenger.showSnackBar(
            const SnackBar(
              content: Text(
                'Caption copied and badge image downloaded! Post them together anywhere you like.',
              ),
            ),
          );
        } else {
          // Open first (browsers block late pop-ups),
          // caption is already inside the link.
          final bool opened =
              await launchUrl(
            Uri.parse(link),
            mode: LaunchMode.externalApplication,
          );

          if (!opened) {
            messenger.showSnackBar(
              SnackBar(
                content: Text(
                  'Unable to open ${platform.name}.',
                ),
              ),
            );

            return;
          }

          // Links can only carry text, so the badge
          // picture is saved for the student to attach.
          final Uint8List? bytes =
              await captureCard();

          if (bytes != null) {
            downloadBytes(
              bytes,
              fileName: fileName,
            );

            messenger.showSnackBar(
              SnackBar(
                duration: const Duration(
                  seconds: 6,
                ),
                content: Text(
                  'Caption added in ${platform.name}. Badge image downloaded, attach it to your post 📎',
                ),
              ),
            );
          }
        }

        // Count the share (Social achievements).
        await recordAchievementShare();

        refreshUserStats();
      }

      return Dialog(
          backgroundColor: _cream,
          surfaceTintColor: _cream,
          clipBehavior: Clip.antiAlias,
          insetPadding: const EdgeInsets.all(
            20,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(
              28,
            ),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 460,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ---------- Header (dark hive) ----------
                  Container(
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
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
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            20,
                            16,
                            8,
                            18,
                          ),
                          child: Row(
                            children: [
                              const FloatingBee(
                                child: HexBadge(
                                  size: 50,
                                  color: _yellowColor,
                                  child: Text(
                                    '📣',
                                    style: TextStyle(
                                      fontSize: 22,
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
                                      'Share your win!',
                                      style: GoogleFonts.fredoka(
                                        fontSize: 24,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const Text(
                                      '🔒 Only this achievement is shared. Your journal and assignments stay private.',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: Color(0xFFB8BCC8),
                                        height: 1.35,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Close',
                                onPressed: () {
                                  Navigator.pop(
                                    dialogContext,
                                  );
                                },
                                icon: const Icon(
                                  Icons.close_rounded,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // ---------- Body (cream, dotted) ----------
                  Stack(
                    children: [
                      const Positioned.fill(
                        child: CustomPaint(
                          painter: AuthDotsPainter(),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          20,
                          20,
                          20,
                          22,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // The card (also saved as the image)
                            AuthFadeIn(
                              child: RepaintBoundary(
                                key: cardKey,
                                child: AchievementShareCard(
                                  achievement: achievement,
                                  unlockedAt: unlockedAt,
                                ),
                              ),
                            ),

                            const SizedBox(
                              height: 16,
                            ),

                            // ---------- Download ----------
                            DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(
                                  14,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: _darkColor,
                                    offset: Offset(
                                      0,
                                      4,
                                    ),
                                  ),
                                ],
                              ),
                              child: SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  onPressed: shareImageAndCaption,
                                  icon: const Icon(
                                    Icons.ios_share_rounded,
                                  ),
                                  label: const Text(
                                    'Share image + caption',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: _yellowColor,
                                    foregroundColor: _darkColor,
                                    elevation: 0,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 15,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(
                                        14,
                                      ),
                                      side: const BorderSide(
                                        color: _darkColor,
                                        width: 1.5,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(
                              height: 8,
                            ),

                            Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    '📸 Your badge picture and caption are shared together. On a laptop, the image is downloaded and the caption copied.',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: _greyText,
                                      height: 1.35,
                                    ),
                                  ),
                                ),
                                TextButton.icon(
                                  onPressed: downloadCard,
                                  icon: const Icon(
                                    Icons.download_rounded,
                                    size: 16,
                                  ),
                                  label: const Text(
                                    'Image only',
                                  ),
                                  style: TextButton.styleFrom(
                                    foregroundColor: _darkColor,
                                    textStyle: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(
                              height: 18,
                            ),

                            // ---------- Platforms (hexagons) ----------
                            Text(
                              'Share to',
                              style: GoogleFonts.fredoka(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: _darkColor,
                              ),
                            ),

                            const SizedBox(
                              height: 10,
                            ),

                            Wrap(
                              spacing: 6,
                              runSpacing: 12,
                              children: [
                                for (final _SharePlatform platform
                                    in _platforms())
                                  _platformButton(
                                    platform,
                                    () {
                                      share(
                                        platform,
                                      );
                                    },
                                  ),
                              ],
                            ),

                            const SizedBox(
                              height: 18,
                            ),

                            // ---------- Caption ----------
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(
                                14,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(
                                  16,
                                ),
                                border: Border.all(
                                  color: _honeyBorder,
                                  width: 1.5,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: _honeyBorder,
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
                                  const Text(
                                    '💬 CAPTION',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1,
                                      color: Color(0xFFC98B1C),
                                    ),
                                  ),
                                  const SizedBox(
                                    height: 6,
                                  ),
                                  Text(
                                    text,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: _darkColor,
                                      height: 1.45,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(
                              height: 20,
                            ),

                            AuthPrimaryButton(
                              label: 'Done 🐝',
                              loading: false,
                              onPressed: () {
                                Navigator.pop(
                                  dialogContext,
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
    },
  );
}

// =========================================================
// "ACHIEVEMENT UNLOCKED!" POP-UP
// =========================================================

bool _unlockDialogOpen = false;

/// Call with the latest users/{uid} data (e.g. from the
/// Dashboard). Shows a pop-up for achievements unlocked
/// after users/{uid}.achievementsSeenAt.
Future<void> maybeShowNewAchievements(
  BuildContext context,
  Map<String, dynamic> userData,
) async {
  if (_unlockDialogOpen) {
    return;
  }

  final dynamic seenValue =
      userData['achievementsSeenAt'];

  // First time: start counting from now (no pop-up flood).
  if (seenValue is! Timestamp) {
    _unlockDialogOpen = true;

    await markAchievementsSeen();

    _unlockDialogOpen = false;

    return;
  }

  final DateTime seenAt =
      seenValue.toDate();

  final List<AchievementProgress> fresh =
      recentUnlocks(
    achievementProgressForUser(
      userData,
    ),
  )
          .where(
            (item) =>
                item.unlockedAt != null &&
                item.unlockedAt!.isAfter(
                  seenAt,
                ),
          )
          .toList();

  if (fresh.isEmpty ||
      !context.mounted) {
    return;
  }

  _unlockDialogOpen = true;

  // Mark as seen first, so it never shows twice.
  await markAchievementsSeen();

  if (!context.mounted) {
    _unlockDialogOpen = false;
    return;
  }

  // Show the rarest one big, list the rest.
  fresh.sort(
    (a, b) => b.achievement.rarity.index.compareTo(
      a.achievement.rarity.index,
    ),
  );

  final AchievementProgress main =
      fresh.first;

  final List<AchievementProgress> others =
      fresh.skip(1).toList();

  await showDialog<void>(
    context: context,
    builder: (dialogContext) {
      // Dialog + confetti falling on top of it.
      return Stack(
        children: [
          Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(
            26,
          ),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: 420,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(
              24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  '🎉 Achievement unlocked!',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: _darkColor,
                  ),
                ),

                const SizedBox(
                  height: 16,
                ),

                AchievementShareCard(
                  achievement: main.achievement,
                  unlockedAt: main.unlockedAt,
                ),

                if (others.isNotEmpty) ...[
                  const SizedBox(
                    height: 14,
                  ),

                  Text(
                    'You also unlocked ${others.length} more:',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _darkColor,
                    ),
                  ),

                  const SizedBox(
                    height: 8,
                  ),

                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      for (final AchievementProgress item
                          in others)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: _softYellow,
                            borderRadius:
                                BorderRadius.circular(
                              20,
                            ),
                          ),
                          child: Text(
                            '${item.achievement.emoji} ${item.achievement.name}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _darkColor,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],

                const SizedBox(
                  height: 20,
                ),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      showShareAchievementDialog(
                        dialogContext,
                        achievement: main.achievement,
                        unlockedAt: main.unlockedAt,
                      );
                    },
                    icon: const Icon(
                      Icons.share_rounded,
                    ),
                    label: const Text(
                      'Share it!',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _yellowColor,
                      foregroundColor: _darkColor,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        vertical: 15,
                      ),
                    ),
                  ),
                ),

                const SizedBox(
                  height: 6,
                ),

                TextButton(
                  onPressed: () {
                    Navigator.pop(
                      dialogContext,
                    );
                  },
                  child: const Text(
                    'Awesome!',
                  ),
                ),
              ],
            ),
          ),
        ),
          ),

          // Confetti (does not block taps).
          const Positioned.fill(
            child: IgnorePointer(
              child: ConfettiBurst(),
            ),
          ),
        ],
      );
    },
  );

  _unlockDialogOpen = false;
}

// =========================================================
// CONFETTI 🎊
// =========================================================

class ConfettiBurst extends StatefulWidget {
  const ConfettiBurst({
    super.key,
  });

  @override
  State<ConfettiBurst> createState() =>
      _ConfettiBurstState();
}

class _ConfettiPiece {
  final double x;
  final double delay;
  final double speed;
  final double sway;
  final double size;
  final double spin;
  final Color color;

  const _ConfettiPiece({
    required this.x,
    required this.delay,
    required this.speed,
    required this.sway,
    required this.size,
    required this.spin,
    required this.color,
  });
}

class _ConfettiBurstState extends State<ConfettiBurst>
    with SingleTickerProviderStateMixin {
  static const List<Color> _colors = [
    _yellowColor,
    Color(0xFF2F6FDB),
    Color(0xFF8A3FD1),
    Color(0xFF30A46C),
    Color(0xFFF0997B),
    Color(0xFFD99A00),
  ];

  late final AnimationController _controller;

  late final List<_ConfettiPiece> _pieces;

  @override
  void initState() {
    super.initState();

    final math.Random random =
        math.Random();

    _pieces = List.generate(
      90,
      (index) => _ConfettiPiece(
        x: random.nextDouble(),
        delay: random.nextDouble() * 0.35,
        speed: 0.7 + random.nextDouble() * 0.6,
        sway: 10 + random.nextDouble() * 30,
        size: 6 + random.nextDouble() * 6,
        spin: random.nextDouble() * 6,
        color: _colors[random.nextInt(_colors.length)],
      ),
    );

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(
        milliseconds: 3200,
      ),
    )..forward();
  }

  @override
  void dispose() {
    _controller.dispose();

    super.dispose();
  }

  @override
  Widget build(
    BuildContext context,
  ) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (
        context,
        child,
      ) {
        return CustomPaint(
          painter: _ConfettiPainter(
            pieces: _pieces,
            progress: _controller.value,
          ),
        );
      },
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  final List<_ConfettiPiece> pieces;
  final double progress;

  const _ConfettiPainter({
    required this.pieces,
    required this.progress,
  });

  @override
  void paint(
    Canvas canvas,
    Size size,
  ) {
    final Paint paint = Paint();

    for (final _ConfettiPiece piece in pieces) {
      final double t =
          ((progress - piece.delay) /
                  (1 - piece.delay))
              .clamp(0.0, 1.0)
              .toDouble();

      if (t <= 0 || t >= 1) {
        continue;
      }

      final double y =
          -20 + t * piece.speed * (size.height + 40);

      final double x =
          piece.x * size.width +
              math.sin(t * 10 + piece.spin) *
                  piece.sway;

      // Fade out at the end.
      paint.color = piece.color.withValues(
        alpha: t > 0.8 ? (1 - t) / 0.2 : 1,
      );

      canvas.save();

      canvas.translate(
        x,
        y,
      );

      canvas.rotate(
        t * 12 + piece.spin,
      );

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset.zero,
            width: piece.size,
            height: piece.size * 0.55,
          ),
          const Radius.circular(
            2,
          ),
        ),
        paint,
      );

      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(
    covariant _ConfettiPainter oldDelegate,
  ) {
    return oldDelegate.progress != progress;
  }
}

// =========================================================
// WEEKLY CHALLENGES CARD
// =========================================================

class WeeklyChallengesCard extends StatelessWidget {
  final Map<String, dynamic> userData;

  const WeeklyChallengesCard({
    super.key,
    required this.userData,
  });

  @override
  Widget build(
    BuildContext context,
  ) {
    final DateTime now =
        DateTime.now();

    final List<ChallengeProgress> items =
        challengeProgressForUser(
      userData,
      now: now,
    );

    final int done =
        items
            .where(
              (item) => item.done,
            )
            .length;

    final int daysLeft =
        daysLeftInWeek(
      now,
    );

    final int total =
        challengesCompletedCount(
      userData,
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(
        22,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(
          24,
        ),
        border: Border.all(
          color: const Color(0xFFEDE7D3),
        ),
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  '⚔️ Weekly challenges',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: _darkColor,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: done == items.length &&
                          items.isNotEmpty
                      ? const Color(0xFFE6F2E9)
                      : _softYellow,
                  borderRadius: BorderRadius.circular(
                    20,
                  ),
                ),
                child: Text(
                  '$done/${items.length} done',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: _darkColor,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(
            height: 4,
          ),

          Text(
            done == items.length &&
                    items.isNotEmpty
                ? 'All done this week! 🎉 New challenges on Monday.'
                : 'New challenges every Monday · '
                    '$daysLeft day${daysLeft == 1 ? '' : 's'} left',
            style: const TextStyle(
              fontSize: 12,
              color: _greyText,
            ),
          ),

          const SizedBox(
            height: 14,
          ),

          for (final ChallengeProgress item
              in items)
            Padding(
              padding: const EdgeInsets.only(
                bottom: 10,
              ),
              child: Container(
                padding: const EdgeInsets.all(
                  12,
                ),
                decoration: BoxDecoration(
                  color: item.done
                      ? const Color(0xFFE6F2E9)
                      : const Color(0xFFF8F6EE),
                  borderRadius: BorderRadius.circular(
                    14,
                  ),
                ),
                child: Row(
                  children: [
                    Text(
                      item.challenge.emoji,
                      style: const TextStyle(
                        fontSize: 24,
                      ),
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
                            item.challenge.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: _darkColor,
                            ),
                          ),
                          Text(
                            item.challenge.description,
                            style: const TextStyle(
                              fontSize: 12,
                              color: _greyText,
                            ),
                          ),
                          const SizedBox(
                            height: 6,
                          ),
                          ClipRRect(
                            borderRadius:
                                BorderRadius.circular(
                              8,
                            ),
                            child: LinearProgressIndicator(
                              value: item.fraction,
                              minHeight: 6,
                              backgroundColor:
                                  const Color(0xFFEAE7DF),
                              valueColor:
                                  AlwaysStoppedAnimation<
                                      Color>(
                                item.done
                                    ? const Color(0xFF30A46C)
                                    : _yellowColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(
                      width: 12,
                    ),

                    item.done
                        ? const Icon(
                            Icons.check_circle,
                            color: Color(0xFF30A46C),
                          )
                        : Text(
                            item.progressText,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: _greyText,
                            ),
                          ),
                  ],
                ),
              ),
            ),

          Text(
            '🏅 Challenges finished so far: $total',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: _darkColor,
            ),
          ),
        ],
      ),
    );
  }
}