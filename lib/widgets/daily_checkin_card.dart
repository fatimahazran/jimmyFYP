import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../data/leaderboard_service.dart';
import '../data/motivation.dart';
import '../data/user_stats.dart';
import '../pages/journal_page.dart';

// =========================================================
// DAILY CHECK-IN (Dashboard card) + DAILY MOTIVATION DIALOG
// =========================================================
//
// DAILY CHECK-IN
//   Question 1: mood (always)
//   Question 2 + 3: by day of the week, 4 choices each
//                   (lib/data/motivation.dart)
//   + "Dear diary" free writing (optional)
//   Saved PRIVATELY to users/{uid}/journal/{yyyy-mm-dd}
//   (one entry per day, can be edited the same day).
//   After saving, Jimmy replies with a personal message.
//
// MOTIVATION DIALOG
//   Shown every time Jimmy is opened, with a random
//   message (only if Settings > Daily Motivation is ON).
//   Not shown again when going back to the Dashboard.
// =========================================================

const Color _darkColor =
    Color(0xFF161925);

const Color _greyText =
    Color(0xFF667085);

const Color _yellowColor =
    Color.fromARGB(255, 255, 219, 56);

const Color _softYellow =
    Color.fromARGB(255, 255, 244, 197);

const Color _fieldColor =
    Color(0xFFFFFCF0);

const Color _borderColor =
    Color(0xFFEDE7D3);

const List<String> _weekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

const List<String> _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// "Tuesday, 17 Nov 2026"
String friendlyDate(
  DateTime date,
) {
  return '${_weekdays[date.weekday - 1]}, '
      '${date.day} ${_months[date.month - 1]} ${date.year}';
}

// =========================================================
// DAILY MOTIVATION DIALOG
// =========================================================

// Shown once each time Jimmy is opened.
bool _motivationShownThisVisit = false;

Future<void> maybeShowDailyMotivation(
  BuildContext context,
) async {
  final User? user =
      FirebaseAuth.instance.currentUser;

  if (user == null ||
      _motivationShownThisVisit) {
    return;
  }

  _motivationShownThisVisit = true;

  try {
    final DocumentReference<Map<String, dynamic>>
        userRef =
        FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid);

    final DocumentSnapshot<Map<String, dynamic>>
        userDoc =
        await userRef.get();

    final Map<String, dynamic> data =
        userDoc.data() ?? {};

    final dynamic settings =
        data['settings'];

    final bool enabled =
        !(settings is Map &&
            settings['dailyMotivation'] == false);

    if (!enabled) {
      return;
    }

    if (!context.mounted) {
      return;
    }

    final String firstName =
        firstNameOf(
      (data['fullName'] ?? '').toString(),
      (data['username'] ?? '').toString(),
    );

    await showDialog<void>(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor:
              Colors.white,
          surfaceTintColor:
              Colors.white,
          shape:
              RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(
              26,
            ),
          ),
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(
              maxWidth: 400,
            ),
            child: Padding(
              padding:
                  const EdgeInsets.all(
                28,
              ),
              child: Column(
                mainAxisSize:
                    MainAxisSize.min,
                children: [
                  Container(
                    width: 84,
                    height: 84,
                    padding:
                        const EdgeInsets.all(
                      12,
                    ),
                    decoration:
                        const BoxDecoration(
                      color: _softYellow,
                      shape:
                          BoxShape.circle,
                    ),
                    child: Image.asset(
                      'assets/images/bee.png',
                      fit: BoxFit.contain,
                    ),
                  ),

                  const SizedBox(
                    height: 16,
                  ),

                  Text(
                    '${greetingForTime(DateTime.now())}, $firstName!',
                    textAlign:
                        TextAlign.center,
                    style:
                        const TextStyle(
                      fontSize: 21,
                      fontWeight:
                          FontWeight.w800,
                      color: _darkColor,
                    ),
                  ),

                  const SizedBox(
                    height: 6,
                  ),

                  const Text(
                    'Jimmy\'s motivation for you',
                    style: TextStyle(
                      fontSize: 12,
                      color: _greyText,
                      fontWeight:
                          FontWeight.w600,
                    ),
                  ),

                  const SizedBox(
                    height: 14,
                  ),

                  Container(
                    width:
                        double.infinity,
                    padding:
                        const EdgeInsets.all(
                      16,
                    ),
                    decoration:
                        BoxDecoration(
                      color: _softYellow,
                      borderRadius:
                          BorderRadius.circular(
                        16,
                      ),
                    ),
                    child: Text(
                      '💪 ${sessionMotivation()}',
                      textAlign:
                          TextAlign.center,
                      style:
                          const TextStyle(
                        fontSize: 15,
                        fontWeight:
                            FontWeight.w700,
                        color: _darkColor,
                        height: 1.45,
                      ),
                    ),
                  ),

                  const SizedBox(
                    height: 14,
                  ),

                  const Text(
                    'Take 1 minute to do your Daily check-in. Just tap your answers!',
                    textAlign:
                        TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: _greyText,
                    ),
                  ),

                  const SizedBox(
                    height: 20,
                  ),

                  SizedBox(
                    width:
                        double.infinity,
                    child:
                        ElevatedButton(
                      onPressed: () {
                        Navigator.pop(
                          context,
                        );
                      },
                      style:
                          ElevatedButton
                              .styleFrom(
                        backgroundColor:
                            _yellowColor,
                        foregroundColor:
                            _darkColor,
                        elevation: 0,
                        padding:
                            const EdgeInsets
                                .symmetric(
                          vertical: 15,
                        ),
                      ),
                      child: const Text(
                        'Let\'s go!',
                        style: TextStyle(
                          fontWeight:
                              FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  } catch (error) {
    debugPrint(
      'Unable to show daily motivation: $error',
    );
  }
}

// =========================================================
// DAILY CHECK-IN CARD
// =========================================================

class DailyCheckinCard extends StatefulWidget {
  const DailyCheckinCard({
    super.key,
  });

  @override
  State<DailyCheckinCard> createState() =>
      _DailyCheckinCardState();
}

class _DailyCheckinCardState
    extends State<DailyCheckinCard> {
  Stream<DocumentSnapshot<Map<String, dynamic>>>?
      _entryStream;

  Stream<DocumentSnapshot<Map<String, dynamic>>>?
      _userStream;

  late final String _todayKey;

  late final DateTime _checkinDate;

  late final List<CheckinQuestion> _questions;

  /// Question id -> chosen choice id.
  final Map<String, String> _selected = {};

  final TextEditingController _diaryController =
      TextEditingController();

  int? _mood;

  bool _editing = false;

  bool _prefilled = false;

  bool _saving = false;

  String? _error;

  @override
  void initState() {
    super.initState();

    final DateTime now =
        DateTime.now();

    _checkinDate = now;

    _todayKey =
        dayKey(
      now,
    );

    final User? user =
        FirebaseAuth.instance.currentUser;

    _questions =
        questionsForDate(
      now,
    );

    if (user != null) {
      final DocumentReference<Map<String, dynamic>>
          userRef =
          FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid);

      _userStream =
          userRef.snapshots();

      _entryStream =
          userRef
              .collection('journal')
              .doc(_todayKey)
              .snapshots();
    }
  }

  @override
  void dispose() {
    _diaryController.dispose();

    super.dispose();
  }

  /// Fill the form with today's saved entry (once).
  void _prefill(
    Map<String, dynamic> entry,
  ) {
    if (_prefilled) {
      return;
    }

    _prefilled = true;

    final dynamic mood =
        entry['mood'];

    _mood =
        mood is num ? mood.toInt() : null;

    _diaryController.text =
        (entry['diary'] ?? '').toString();

    final dynamic questions =
        entry['questions'];

    if (questions is List) {
      for (final CheckinQuestion question
          in _questions) {
        for (final dynamic item in questions) {
          if (item is Map &&
              item['id'] == question.id) {
            final CheckinChoice? choice =
                choiceById(
              question,
              item['choiceId']?.toString(),
            );

            if (choice != null) {
              _selected[question.id] =
                  choice.id;
            }
          }
        }
      }
    }
  }

  Future<void> _save(
    String firstName,
    bool isNew,
  ) async {
    if (_mood == null) {
      setState(() {
        _error =
            'Choose how you feel today first.';
      });

      return;
    }

    for (int i = 0;
        i < _questions.length;
        i++) {
      if (_selected[_questions[i].id] == null) {
        setState(() {
          _error =
              'Please answer question ${i + 2}.';
        });

        return;
      }
    }

    final User? user =
        FirebaseAuth.instance.currentUser;

    if (user == null) {
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    // The form already has these values, so don't
    // prefill again when the saved entry comes back.
    _prefilled = true;

    final List<Map<String, String>> questionList = [];

    // Jimmy's reply depends on the answers to
    // Questions 2 and 3 (and the mood).
    final List<CheckinChoice> chosen = [];

    for (final CheckinQuestion question
        in _questions) {
      final CheckinChoice? choice =
          choiceById(
        question,
        _selected[question.id],
      );

      if (choice == null) {
        continue;
      }

      chosen.add(
        choice,
      );

      questionList.add(
        {
          'id': question.id,
          'question': question.text,
          'choiceId': choice.id,
          'answer': choice.display,
        },
      );
    }

    final MoodOption mood =
        moodByValue(_mood)!;

    final String reply =
        jimmyReply(
      date: _checkinDate,
      mood: mood.value,
      firstName: firstName,
      choices: chosen,
    );

    try {
      final DocumentReference<Map<String, dynamic>>
          userRef =
          FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid);

      final WriteBatch batch =
          FirebaseFirestore.instance.batch();

      final Map<String, dynamic> entry = {
        'date': _todayKey,
        'mood': mood.value,
        'moodLabel': mood.label,
        'moodEmoji': mood.emoji,
        'questions': questionList,
        'diary':
            _diaryController.text.trim(),
        'motivation': reply,
        'updatedAt':
            FieldValue.serverTimestamp(),
      };

      if (isNew) {
        entry['createdAt'] =
            FieldValue.serverTimestamp();
      }

      batch.set(
        userRef
            .collection('journal')
            .doc(_todayKey),
        entry,
        SetOptions(
          merge: true,
        ),
      );

      // Count check-in days (for Journal achievements).
      // diaryDays = days with something written in
      // "Dear diary" (for the hidden "Storyteller").
      batch.set(
        userRef,
        {
          'journalDays':
              FieldValue.arrayUnion(
            [
              _todayKey,
            ],
          ),
          if (_diaryController.text.trim().isNotEmpty)
            'diaryDays':
                FieldValue.arrayUnion(
              [
                _todayKey,
              ],
            ),
        },
        SetOptions(
          merge: true,
        ),
      );

      await batch.commit();

      // Achievements (e.g. "Hello, Jimmy").
      refreshUserStats();

      if (!mounted) return;

      setState(() {
        _saving = false;
        _editing = false;
      });

      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Check-in saved 💛 Only you can see it.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _saving = false;
        _error =
            'Unable to save. Check that the Firestore rules for "journal" are published.';
      });
    }
  }

  void _openJournal() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            const JournalPage(),
      ),
    );
  }

  @override
  Widget build(
    BuildContext context,
  ) {
    return StreamBuilder<
        DocumentSnapshot<Map<String, dynamic>>>(
      stream: _userStream,
      builder: (
        context,
        userSnapshot,
      ) {
        final Map<String, dynamic> userData =
            userSnapshot.data?.data() ?? {};

        final String firstName =
            firstNameOf(
          (userData['fullName'] ?? '').toString(),
          (userData['username'] ?? '').toString(),
        );

        return StreamBuilder<
            DocumentSnapshot<Map<String, dynamic>>>(
          stream: _entryStream,
          builder: (
            context,
            entrySnapshot,
          ) {
            // Wait for the first result, so the form is not
            // shown before we know if today is already saved.
            if (!entrySnapshot.hasData &&
                !entrySnapshot.hasError) {
              return Container(
                width:
                    double.infinity,
                height: 160,
                alignment:
                    Alignment.center,
                decoration:
                    BoxDecoration(
                  color: Colors.white,
                  borderRadius:
                      BorderRadius.circular(
                    24,
                  ),
                ),
                child:
                    const CircularProgressIndicator(),
              );
            }

            final Map<String, dynamic>? entry =
                entrySnapshot.data?.data();

            final bool hasEntry =
                entry != null;

            if (entry != null) {
              _prefill(
                entry,
              );
            }

            return Container(
              width:
                  double.infinity,
              padding:
                  const EdgeInsets.all(
                26,
              ),
              decoration:
                  BoxDecoration(
                color: Colors.white,
                borderRadius:
                    BorderRadius.circular(
                  24,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black
                        .withValues(
                      alpha: 0.04,
                    ),
                    blurRadius: 18,
                    offset:
                        const Offset(
                      0,
                      6,
                    ),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  _buildHeader(),

                  const SizedBox(
                    height: 16,
                  ),

                  _buildMotivationBanner(),

                  const SizedBox(
                    height: 20,
                  ),

                  if (entry != null &&
                      !_editing)
                    _buildDoneView(
                      entry,
                      firstName,
                    )
                  else
                    _buildForm(
                      firstName,
                      !hasEntry,
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildHeader() {
    return Row(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        Container(
          width: 48,
          height: 48,
          alignment:
              Alignment.center,
          decoration:
              BoxDecoration(
            color: _softYellow,
            borderRadius:
                BorderRadius.circular(
              15,
            ),
          ),
          child: const Text(
            '💛',
            style: TextStyle(
              fontSize: 22,
            ),
          ),
        ),

        const SizedBox(
          width: 14,
        ),

        Expanded(
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              const Text(
                'Daily check-in',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight:
                      FontWeight.w800,
                  color: _darkColor,
                ),
              ),

              const SizedBox(
                height: 2,
              ),

              Text(
                '${friendlyDate(DateTime.now())} · ${_weekdays[DateTime.now().weekday - 1]}\'s questions',
                style:
                    const TextStyle(
                  fontSize: 12,
                  color: _greyText,
                ),
              ),
            ],
          ),
        ),

        Container(
          padding:
              const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 5,
          ),
          decoration:
              BoxDecoration(
            color: const Color(
              0xFFF8F6EE,
            ),
            borderRadius:
                BorderRadius.circular(
              20,
            ),
          ),
          child: const Row(
            mainAxisSize:
                MainAxisSize.min,
            children: [
              Icon(
                Icons.lock_outline,
                size: 13,
                color: _greyText,
              ),
              SizedBox(
                width: 4,
              ),
              Text(
                'Private',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight:
                      FontWeight.w700,
                  color: _greyText,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMotivationBanner() {
    return Container(
      width:
          double.infinity,
      padding:
          const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 14,
      ),
      decoration:
          BoxDecoration(
        color: _darkColor,
        borderRadius:
            BorderRadius.circular(
          16,
        ),
      ),
      child: Row(
        children: [
          const Text(
            '💪',
            style: TextStyle(
              fontSize: 22,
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
                const Text(
                  'JIMMY\'S MOTIVATION',
                  style: TextStyle(
                    color: _yellowColor,
                    fontSize: 10,
                    fontWeight:
                        FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),

                const SizedBox(
                  height: 3,
                ),

                Text(
                  sessionMotivation(),
                  style:
                      const TextStyle(
                    color: Colors.white,
                    fontWeight:
                        FontWeight.w700,
                    height: 1.4,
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
  // AFTER SAVING: summary + Jimmy's reply
  // ---------------------------------------------------------

  Widget _buildDoneView(
    Map<String, dynamic> entry,
    String firstName,
  ) {
    final MoodOption? mood =
        moodByValue(
      entry['mood'] is num
          ? (entry['mood'] as num).toInt()
          : null,
    );

    final String reply =
        (entry['motivation'] ?? '').toString();

    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.check_circle,
              color: Color(0xFF30A46C),
            ),

            const SizedBox(
              width: 8,
            ),

            const Expanded(
              child: Text(
                'You checked in today',
                style: TextStyle(
                  fontWeight:
                      FontWeight.w800,
                  color: _darkColor,
                  fontSize: 16,
                ),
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
                  color: _softYellow,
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
                    color: _darkColor,
                  ),
                ),
              ),
          ],
        ),

        const SizedBox(
          height: 14,
        ),

        // Jimmy's personal reply
        Row(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              padding:
                  const EdgeInsets.all(
                5,
              ),
              decoration:
                  const BoxDecoration(
                color: _softYellow,
                shape: BoxShape.circle,
              ),
              child: Image.asset(
                'assets/images/bee.png',
                fit: BoxFit.contain,
              ),
            ),

            const SizedBox(
              width: 10,
            ),

            Expanded(
              child: Container(
                padding:
                    const EdgeInsets.all(
                  14,
                ),
                decoration:
                    BoxDecoration(
                  color: _fieldColor,
                  borderRadius:
                      const BorderRadius.only(
                    topRight:
                        Radius.circular(16),
                    bottomLeft:
                        Radius.circular(16),
                    bottomRight:
                        Radius.circular(16),
                  ),
                  border: Border.all(
                    color: _borderColor,
                  ),
                ),
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment
                          .start,
                  children: [
                    const Text(
                      'Jimmy says',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight:
                            FontWeight.w800,
                        color: _greyText,
                      ),
                    ),

                    const SizedBox(
                      height: 4,
                    ),

                    Text(
                      reply.isEmpty
                          ? 'Thanks for checking in! 🐝'
                          : reply,
                      style:
                          const TextStyle(
                        color: _darkColor,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),

        const SizedBox(
          height: 16,
        ),

        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: () {
                setState(() {
                  _editing = true;
                });
              },
              icon: const Icon(
                Icons.edit_outlined,
                size: 18,
              ),
              label: const Text(
                'Edit today',
              ),
              style:
                  OutlinedButton.styleFrom(
                foregroundColor:
                    _darkColor,
                side: const BorderSide(
                  color: _borderColor,
                ),
              ),
            ),

            ElevatedButton.icon(
              onPressed: _openJournal,
              icon: const Icon(
                Icons.menu_book_outlined,
                size: 18,
              ),
              label: const Text(
                'My journal',
              ),
              style:
                  ElevatedButton.styleFrom(
                backgroundColor:
                    _yellowColor,
                foregroundColor:
                    _darkColor,
                elevation: 0,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ---------------------------------------------------------
  // FORM: mood + 2 questions + diary
  // ---------------------------------------------------------

  Widget _buildForm(
    String firstName,
    bool isNew,
  ) {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        // ---------- Question 1: mood ----------
        _questionTitle(
          1,
          moodQuestion,
        ),

        const SizedBox(
          height: 10,
        ),

        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final MoodOption mood
                in moodOptions)
              _moodChip(
                mood,
              ),
          ],
        ),

        const SizedBox(
          height: 18,
        ),

        // ---------- Questions 2 & 3 ----------
        for (int i = 0;
            i < _questions.length;
            i++) ...[
          _questionTitle(
            i + 2,
            _questions[i].text,
          ),

          const SizedBox(
            height: 8,
          ),

          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final CheckinChoice choice
                  in _questions[i].choices)
                _choiceChip(
                  _questions[i],
                  choice,
                ),
            ],
          ),

          const SizedBox(
            height: 16,
          ),
        ],

        // ---------- Diary ----------
        const Text(
          '📝 Dear diary',
          style: TextStyle(
            fontWeight:
                FontWeight.w800,
            color: _darkColor,
          ),
        ),

        const SizedBox(
          height: 4,
        ),

        const Text(
          'Optional. Anything else on your mind? Only you can see this.',
          style: TextStyle(
            fontSize: 12,
            color: _greyText,
          ),
        ),

        const SizedBox(
          height: 8,
        ),

        _textField(
          controller:
              _diaryController,
          hint:
              'Today I feel...',
          maxLines: 4,
        ),

        if (_error != null) ...[
          const SizedBox(
            height: 10,
          ),

          Text(
            _error!,
            style:
                const TextStyle(
              color: Color(0xFFB42318),
              fontSize: 13,
              fontWeight:
                  FontWeight.w600,
            ),
          ),
        ],

        const SizedBox(
          height: 16,
        ),

        Row(
          children: [
            TextButton.icon(
              onPressed: _openJournal,
              icon: const Icon(
                Icons.menu_book_outlined,
                size: 18,
              ),
              label: const Text(
                'View my journal',
              ),
              style:
                  TextButton.styleFrom(
                foregroundColor:
                    _greyText,
              ),
            ),

            const Spacer(),

            if (!isNew)
              TextButton(
                onPressed: _saving
                    ? null
                    : () {
                        setState(() {
                          _editing = false;
                          _error = null;
                        });
                      },
                child: const Text(
                  'Cancel',
                ),
              ),

            const SizedBox(
              width: 6,
            ),

            ElevatedButton.icon(
              onPressed: _saving
                  ? null
                  : () {
                      _save(
                        firstName,
                        isNew,
                      );
                    },
              icon: const Icon(
                Icons.check_rounded,
              ),
              label: Text(
                _saving
                    ? 'Saving...'
                    : 'Save check-in',
                style:
                    const TextStyle(
                  fontWeight:
                      FontWeight.w800,
                ),
              ),
              style:
                  ElevatedButton.styleFrom(
                backgroundColor:
                    _yellowColor,
                foregroundColor:
                    _darkColor,
                elevation: 0,
                padding:
                    const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 15,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _questionTitle(
    int number,
    String text,
  ) {
    return Row(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        Container(
          width: 24,
          height: 24,
          alignment:
              Alignment.center,
          decoration:
              const BoxDecoration(
            color: _darkColor,
            shape: BoxShape.circle,
          ),
          child: Text(
            '$number',
            style:
                const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight:
                  FontWeight.w800,
            ),
          ),
        ),

        const SizedBox(
          width: 10,
        ),

        Expanded(
          child: Padding(
            padding:
                const EdgeInsets.only(
              top: 2,
            ),
            child: Text(
              text,
              style:
                  const TextStyle(
                fontWeight:
                    FontWeight.w800,
                color: _darkColor,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _moodChip(
    MoodOption mood,
  ) {
    final bool selected =
        _mood == mood.value;

    return Material(
      color: selected
          ? _yellowColor
          : _fieldColor,
      borderRadius:
          BorderRadius.circular(
        16,
      ),
      child: InkWell(
        onTap: () {
          setState(() {
            _mood = mood.value;
            _error = null;
          });
        },
        borderRadius:
            BorderRadius.circular(
          16,
        ),
        child: AnimatedContainer(
          duration:
              const Duration(
            milliseconds: 150,
          ),
          width: 74,
          padding:
              const EdgeInsets.symmetric(
            vertical: 10,
          ),
          decoration:
              BoxDecoration(
            borderRadius:
                BorderRadius.circular(
              16,
            ),
            border: Border.all(
              color: selected
                  ? _darkColor
                  : _borderColor,
              width:
                  selected ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              Text(
                mood.emoji,
                style:
                    TextStyle(
                  fontSize:
                      selected ? 28 : 24,
                ),
              ),

              const SizedBox(
                height: 4,
              ),

              Text(
                mood.label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected
                      ? FontWeight.w800
                      : FontWeight.w600,
                  color: _darkColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _choiceChip(
    CheckinQuestion question,
    CheckinChoice choice,
  ) {
    final bool selected =
        _selected[question.id] == choice.id;

    return Material(
      color: selected
          ? _yellowColor
          : _fieldColor,
      borderRadius:
          BorderRadius.circular(
        14,
      ),
      child: InkWell(
        onTap: () {
          setState(() {
            _selected[question.id] =
                choice.id;
            _error = null;
          });
        },
        borderRadius:
            BorderRadius.circular(
          14,
        ),
        child: AnimatedContainer(
          duration:
              const Duration(
            milliseconds: 150,
          ),
          padding:
              const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 11,
          ),
          decoration:
              BoxDecoration(
            borderRadius:
                BorderRadius.circular(
              14,
            ),
            border: Border.all(
              color: selected
                  ? _darkColor
                  : _borderColor,
              width:
                  selected ? 2 : 1,
            ),
          ),
          child: Row(
            mainAxisSize:
                MainAxisSize.min,
            children: [
              Text(
                choice.emoji,
                style:
                    const TextStyle(
                  fontSize: 18,
                ),
              ),

              const SizedBox(
                width: 8,
              ),

              Text(
                choice.label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected
                      ? FontWeight.w800
                      : FontWeight.w600,
                  color: _darkColor,
                ),
              ),

              if (selected) ...[
                const SizedBox(
                  width: 6,
                ),

                const Icon(
                  Icons.check_circle,
                  size: 16,
                  color: _darkColor,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _textField({
    required TextEditingController controller,
    required String hint,
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      decoration:
          InputDecoration(
        hintText: hint,
        hintStyle:
            const TextStyle(
          color: Color(0xFF98A2B3),
        ),
        filled: true,
        fillColor: _fieldColor,
        border:
            OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(
            14,
          ),
          borderSide:
              const BorderSide(
            color: _borderColor,
          ),
        ),
        enabledBorder:
            OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(
            14,
          ),
          borderSide:
              const BorderSide(
            color: _borderColor,
          ),
        ),
        focusedBorder:
            OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(
            14,
          ),
          borderSide:
              const BorderSide(
            color: _yellowColor,
            width: 2,
          ),
        ),
      ),
    );
  }
}