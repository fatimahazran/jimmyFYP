import 'dart:math' as math;

import 'checkin_replies.dart';

// =========================================================
// JIMMY MOTIVATION + DAILY CHECK-IN QUESTIONS
// =========================================================
//
// 1. Motivation message
//    - 30 messages. A RANDOM one is picked every time
//      Jimmy is opened (new browser tab / refresh / login).
//    - The same message is used everywhere while Jimmy is
//      open: the dialog, the Daily check-in card and the
//      notifications.
//
// 2. Daily check-in
//    - Question 1 is ALWAYS the mood question.
//    - Questions 2 and 3 depend on the DAY OF THE WEEK.
//      Monday always has the Monday questions, Tuesday the
//      Tuesday questions, and so on.
//    - Every question has 4 choices (tap one, no typing).
//
// 3. After saving the check-in, Jimmy replies with ONE
//    sentence written for that exact combination of
//    answers: day x Question 2 x Question 3 x mood
//    = 560 sentences (lib/data/checkin_replies.dart).
// =========================================================

// ---------------------------------------------------------
// MOTIVATION (30 messages)
// ---------------------------------------------------------

const List<String> motivationMessages = [
  'Small progress is still progress. Update one assignment today!',
  'Start with just 5%. Getting started is the hardest part.',
  'Future you will thank you for finishing early.',
  'One task at a time. You\'ve got this!',
  'Finish before the deadline to earn a +30 bonus.',
  'Consistency beats last-minute stress.',
  'Break big assignments into small steps.',
  'A little work every day keeps the deadline panic away.',
  'Every level you reach earns points. Keep going!',
  'Done is better than perfect. Keep moving forward.',
  'You don\'t have to be fast. You just have to keep going.',
  'Take a deep breath. Then take the first small step.',
  'Your effort today builds the result you want tomorrow.',
  'Rest is part of the work. Take breaks, then come back strong.',
  'Open your assignment for 10 minutes. You might just keep going.',
  'Busy bees build sweet results. Keep buzzing!',
  'You have finished hard things before. You can do it again.',
  'Progress, not perfection.',
  'The best time to start was yesterday. The next best time is now.',
  'A clear plan makes a calm mind. Check your deadlines today.',
  'Celebrate small wins. They add up to big ones.',
  'Focus on what you can do today, not everything at once.',
  'Every percent you update moves you closer to done.',
  'Your streak is waiting for you. Keep it alive today!',
  'Hard work today, free time tomorrow.',
  'Believe in yourself. Jimmy believes in you!',
  'Stuck? Ask a friend or your lecturer. Asking is a strength.',
  'Turn off distractions for 25 minutes and see what you can do.',
  'You are closer to your goal than you were yesterday.',
  'Finishing early feels amazing. Give yourself that feeling.',
];

// Picked once each time Jimmy is opened.
int? _sessionMotivationIndex;

/// The motivation message for this visit.
/// A new random message every time Jimmy is opened,
/// and the same message while the app stays open.
String sessionMotivation() {
  _sessionMotivationIndex ??= math.Random().nextInt(
    motivationMessages.length,
  );

  return motivationMessages[_sessionMotivationIndex!];
}

/// "Good morning" / "Good afternoon" / "Good evening"
String greetingForTime(
  DateTime time,
) {
  if (time.hour < 12) {
    return 'Good morning';
  }

  if (time.hour < 18) {
    return 'Good afternoon';
  }

  return 'Good evening';
}

// ---------------------------------------------------------
// MOOD (Question 1)
// ---------------------------------------------------------

class MoodOption {
  final int value;
  final String emoji;
  final String label;

  const MoodOption({
    required this.value,
    required this.emoji,
    required this.label,
  });
}

const List<MoodOption> moodOptions = [
  MoodOption(value: 1, emoji: '😢', label: 'Low'),
  MoodOption(value: 2, emoji: '😕', label: 'Meh'),
  MoodOption(value: 3, emoji: '🙂', label: 'Okay'),
  MoodOption(value: 4, emoji: '😊', label: 'Good'),
  MoodOption(value: 5, emoji: '🤩', label: 'Great'),
];

MoodOption? moodByValue(
  int? value,
) {
  for (final MoodOption mood in moodOptions) {
    if (mood.value == value) {
      return mood;
    }
  }

  return null;
}

const String moodQuestion =
    'How are you feeling today?';

// ---------------------------------------------------------
// QUESTIONS 2 & 3 (by day of the week)
// ---------------------------------------------------------

class CheckinChoice {
  final String id;
  final String emoji;
  final String label;

  /// Jimmy's tip when this choice is picked
  /// (added to Jimmy's reply after the check-in).
  final String tip;

  const CheckinChoice({
    required this.id,
    required this.emoji,
    required this.label,
    required this.tip,
  });

  /// "💪 Ready"
  String get display => '$emoji $label';
}

class CheckinQuestion {
  final String id;
  final String text;
  final List<CheckinChoice> choices;

  const CheckinQuestion({
    required this.id,
    required this.text,
    required this.choices,
  });
}

/// Key = DateTime.monday (1) ... DateTime.sunday (7).
const Map<int, List<CheckinQuestion>> weekdayQuestions = {
  // ---------------- MONDAY ----------------
  DateTime.monday: [
    CheckinQuestion(
      id: 'mon_week_feel',
      text: 'How do you feel about this week?',
      choices: [
        CheckinChoice(
          id: 'ready',
          emoji: '💪',
          label: 'Ready',
          tip: 'Love it! Pick your most important task and start strong.',
        ),
        CheckinChoice(
          id: 'okay',
          emoji: '🙂',
          label: 'Okay',
          tip: 'A calm start is a good start.',
        ),
        CheckinChoice(
          id: 'worried',
          emoji: '😰',
          label: 'A bit worried',
          tip: 'Write your deadlines down. A clear list makes it less scary.',
        ),
        CheckinChoice(
          id: 'sleepy',
          emoji: '😴',
          label: 'Still sleepy',
          tip: 'Start slow with something easy, then build up.',
        ),
      ],
    ),
    CheckinQuestion(
      id: 'mon_focus',
      text: 'What will you focus on today?',
      choices: [
        CheckinChoice(
          id: 'assignment',
          emoji: '📚',
          label: 'Assignment',
          tip: 'Open it now and update your progress when you finish a part.',
        ),
        CheckinChoice(
          id: 'study',
          emoji: '📝',
          label: 'Study',
          tip: 'Study in short blocks of 25 minutes with small breaks.',
        ),
        CheckinChoice(
          id: 'plan',
          emoji: '🗓️',
          label: 'Plan my week',
          tip: 'Check your calendar in Assignment Management and set your weekly goal.',
        ),
        CheckinChoice(
          id: 'rest',
          emoji: '🧘',
          label: 'Rest',
          tip: 'Rest well today so you can work better tomorrow.',
        ),
      ],
    ),
  ],

  // ---------------- TUESDAY ----------------
  DateTime.tuesday: [
    CheckinQuestion(
      id: 'tue_sleep',
      text: 'How did you sleep last night?',
      choices: [
        CheckinChoice(
          id: 'very_well',
          emoji: '😴',
          label: 'Very well',
          tip: 'Great sleep means great focus. Use it!',
        ),
        CheckinChoice(
          id: 'okay',
          emoji: '🙂',
          label: 'Okay',
          tip: 'Good enough to make some progress today.',
        ),
        CheckinChoice(
          id: 'not_enough',
          emoji: '🥱',
          label: 'Not enough',
          tip: 'Try to sleep a bit earlier tonight.',
        ),
        CheckinChoice(
          id: 'barely',
          emoji: '😵',
          label: 'Barely slept',
          tip: 'Be kind to yourself today and rest when you can.',
        ),
      ],
    ),
    CheckinQuestion(
      id: 'tue_amount',
      text: 'How much do you want to get done today?',
      choices: [
        CheckinChoice(
          id: 'a_lot',
          emoji: '🚀',
          label: 'A lot',
          tip: 'Go for it! Remember to take short breaks.',
        ),
        CheckinChoice(
          id: 'one_task',
          emoji: '✅',
          label: 'One task',
          tip: 'One finished task is a great day. Focus on just that.',
        ),
        CheckinChoice(
          id: 'a_little',
          emoji: '🐢',
          label: 'A little',
          tip: 'Slow and steady still wins. Even 5% counts.',
        ),
        CheckinChoice(
          id: 'easy',
          emoji: '🛌',
          label: 'Taking it easy',
          tip: 'That\'s okay. Rest now and come back stronger.',
        ),
      ],
    ),
  ],

  // ---------------- WEDNESDAY ----------------
  DateTime.wednesday: [
    CheckinQuestion(
      id: 'wed_stress',
      text: 'What is stressing you the most?',
      choices: [
        CheckinChoice(
          id: 'deadlines',
          emoji: '📅',
          label: 'Deadlines',
          tip: 'Start with the assignment that is due first.',
        ),
        CheckinChoice(
          id: 'too_many',
          emoji: '📚',
          label: 'Too many tasks',
          tip: 'Pick just one. You don\'t have to do everything today.',
        ),
        CheckinChoice(
          id: 'group',
          emoji: '👥',
          label: 'Group work',
          tip: 'A short message to your group can clear things up.',
        ),
        CheckinChoice(
          id: 'nothing',
          emoji: '😌',
          label: 'Nothing much',
          tip: 'Nice! A calm mind is perfect for getting ahead.',
        ),
      ],
    ),
    CheckinQuestion(
      id: 'wed_help',
      text: 'What will help you today?',
      choices: [
        CheckinChoice(
          id: 'timer',
          emoji: '⏱️',
          label: 'Focus timer',
          tip: 'Set a 25-minute timer and work until it rings.',
        ),
        CheckinChoice(
          id: 'music',
          emoji: '🎧',
          label: 'Music',
          tip: 'Put on your study playlist and start with 25 minutes!',
        ),
        CheckinChoice(
          id: 'break',
          emoji: '☕',
          label: 'A break',
          tip: 'Take a short break, then come back for one small task.',
        ),
        CheckinChoice(
          id: 'friend',
          emoji: '🤝',
          label: 'Ask a friend',
          tip: 'Asking for help is smart. Message a friend today.',
        ),
      ],
    ),
  ],

  // ---------------- THURSDAY ----------------
  DateTime.thursday: [
    CheckinQuestion(
      id: 'thu_energy',
      text: 'How is your energy today?',
      choices: [
        CheckinChoice(
          id: 'high',
          emoji: '⚡',
          label: 'High',
          tip: 'Use this energy on your hardest task first.',
        ),
        CheckinChoice(
          id: 'normal',
          emoji: '🙂',
          label: 'Normal',
          tip: 'A normal day is a good day to keep going.',
        ),
        CheckinChoice(
          id: 'low',
          emoji: '🔋',
          label: 'Low',
          tip: 'Drink some water and start with something easy.',
        ),
        CheckinChoice(
          id: 'empty',
          emoji: '🪫',
          label: 'Empty',
          tip: 'Rest first. Your health comes before your work.',
        ),
      ],
    ),
    CheckinQuestion(
      id: 'thu_place',
      text: 'Where will you study today?',
      choices: [
        CheckinChoice(
          id: 'home',
          emoji: '🏠',
          label: 'Home',
          tip: 'Find a quiet corner and keep your phone away.',
        ),
        CheckinChoice(
          id: 'library',
          emoji: '📚',
          label: 'Library',
          tip: 'The library is perfect for focus. Enjoy the quiet!',
        ),
        CheckinChoice(
          id: 'cafe',
          emoji: '☕',
          label: 'Café',
          tip: 'Grab a drink and work through one task.',
        ),
        CheckinChoice(
          id: 'campus',
          emoji: '🏫',
          label: 'Campus',
          tip: 'Use the time between classes for small tasks.',
        ),
      ],
    ),
  ],

  // ---------------- FRIDAY ----------------
  DateTime.friday: [
    CheckinQuestion(
      id: 'fri_grateful',
      text: 'What are you grateful for this week?',
      choices: [
        CheckinChoice(
          id: 'family',
          emoji: '👨‍👩‍👧',
          label: 'Family',
          tip: 'Maybe send your family a quick message today.',
        ),
        CheckinChoice(
          id: 'friends',
          emoji: '🧑‍🤝‍🧑',
          label: 'Friends',
          tip: 'Good friends make hard weeks easier.',
        ),
        CheckinChoice(
          id: 'health',
          emoji: '💪',
          label: 'Health',
          tip: 'Keep taking care of yourself.',
        ),
        CheckinChoice(
          id: 'progress',
          emoji: '🎯',
          label: 'My progress',
          tip: 'Be proud of how far you have come this week.',
        ),
      ],
    ),
    CheckinQuestion(
      id: 'fri_week',
      text: 'How was your week so far?',
      choices: [
        CheckinChoice(
          id: 'great',
          emoji: '🌟',
          label: 'Great',
          tip: 'Amazing week! Finish strong today.',
        ),
        CheckinChoice(
          id: 'good',
          emoji: '🙂',
          label: 'Good',
          tip: 'A good week. One more push before the weekend!',
        ),
        CheckinChoice(
          id: 'so_so',
          emoji: '😐',
          label: 'So-so',
          tip: 'Not every week is perfect. One small task today still counts.',
        ),
        CheckinChoice(
          id: 'tough',
          emoji: '😓',
          label: 'Tough',
          tip: 'You made it through a tough week. Rest well this weekend.',
        ),
      ],
    ),
  ],

  // ---------------- SATURDAY ----------------
  DateTime.saturday: [
    CheckinQuestion(
      id: 'sat_self_care',
      text: 'How will you take care of yourself today?',
      choices: [
        CheckinChoice(
          id: 'sleep_in',
          emoji: '😴',
          label: 'Sleep in',
          tip: 'Enjoy the extra sleep!',
        ),
        CheckinChoice(
          id: 'food',
          emoji: '🍜',
          label: 'Good food',
          tip: 'Treat yourself to something tasty.',
        ),
        CheckinChoice(
          id: 'outside',
          emoji: '🚶',
          label: 'Go outside',
          tip: 'Some fresh air is great for your mind.',
        ),
        CheckinChoice(
          id: 'talk',
          emoji: '📱',
          label: 'Talk to someone',
          tip: 'A good chat can lift your mood.',
        ),
      ],
    ),
    CheckinQuestion(
      id: 'sat_work',
      text: 'Will you do some work today?',
      choices: [
        CheckinChoice(
          id: 'a_little',
          emoji: '✅',
          label: 'Yes, a little',
          tip: 'A little weekend work makes Monday much easier.',
        ),
        CheckinChoice(
          id: 'review',
          emoji: '📖',
          label: 'Just review',
          tip: 'Reviewing your notes is a smart move.',
        ),
        CheckinChoice(
          id: 'plan',
          emoji: '🗓️',
          label: 'Plan next week',
          tip: 'Check your deadlines and set your weekly goal.',
        ),
        CheckinChoice(
          id: 'rest',
          emoji: '🛌',
          label: 'Full rest',
          tip: 'Enjoy your rest day. You deserve it!',
        ),
      ],
    ),
  ],

  // ---------------- SUNDAY ----------------
  DateTime.sunday: [
    CheckinQuestion(
      id: 'sun_ready',
      text: 'How ready are you for next week?',
      choices: [
        CheckinChoice(
          id: 'very_ready',
          emoji: '💪',
          label: 'Very ready',
          tip: 'Great! Next week is yours.',
        ),
        CheckinChoice(
          id: 'almost',
          emoji: '🙂',
          label: 'Almost',
          tip: 'A quick look at your deadlines will get you ready.',
        ),
        CheckinChoice(
          id: 'not_yet',
          emoji: '😕',
          label: 'Not yet',
          tip: 'Take 10 minutes to plan. It will make you feel better.',
        ),
        CheckinChoice(
          id: 'worried',
          emoji: '😰',
          label: 'Worried',
          tip: 'Write down what worries you, then plan one small step.',
        ),
      ],
    ),
    CheckinQuestion(
      id: 'sun_goal',
      text: 'What is your goal for next week?',
      choices: [
        CheckinChoice(
          id: 'finish_one',
          emoji: '✅',
          label: 'Finish 1 assignment',
          tip: 'Pick which assignment it will be and start on Monday.',
        ),
        CheckinChoice(
          id: 'finish_early',
          emoji: '🚀',
          label: 'Finish early',
          tip: 'Finishing early earns +30 bonus points!',
        ),
        CheckinChoice(
          id: 'streak',
          emoji: '📈',
          label: 'Keep my streak',
          tip: 'Update one assignment every day to keep your streak.',
        ),
        CheckinChoice(
          id: 'weekly_goal',
          emoji: '🎯',
          label: 'Reach weekly goal',
          tip: 'Check your weekly goal in Settings and go for it!',
        ),
      ],
    ),
  ],
};

/// Questions 2 and 3 for this day of the week.
List<CheckinQuestion> questionsForDate(
  DateTime date,
) {
  return weekdayQuestions[date.weekday] ??
      const [];
}

/// The choice with this id, or null.
CheckinChoice? choiceById(
  CheckinQuestion question,
  String? id,
) {
  for (final CheckinChoice choice
      in question.choices) {
    if (choice.id == id) {
      return choice;
    }
  }

  return null;
}

// ---------------------------------------------------------
// JIMMY'S REPLY AFTER THE CHECK-IN
// ---------------------------------------------------------

const List<String> _dayCodes = [
  'mon',
  'tue',
  'wed',
  'thu',
  'fri',
  'sat',
  'sun',
];

/// Jimmy's reply for this exact combination of answers
/// (lib/data/checkin_replies.dart).
/// [choices] = the choices for Question 2 and Question 3.
String jimmyReply({
  required DateTime date,
  required int mood,
  required String firstName,
  required List<CheckinChoice> choices,
}) {
  final String name =
      firstName.isEmpty ? 'friend' : firstName;

  final String key = [
    _dayCodes[date.weekday - 1],
    ...choices.map(
      (choice) => choice.id,
    ),
  ].join('|');

  final List<String>? sentences =
      checkinReplies[key];

  // Safety net: if a sentence is missing, use the tips.
  if (sentences == null ||
      mood < 1 ||
      mood > sentences.length) {
    return motivationForMood(
      mood: mood,
      firstName: firstName,
      tips: choices
          .map(
            (choice) => choice.tip,
          )
          .toList(),
    );
  }

  final String sentence =
      sentences[mood - 1].replaceAll(
    '{name}',
    name,
  );

  switch (mood) {
    case 1:
      // Low mood: always remind them that help is there.
      return '$sentence If you have felt low for a while, '
          'talking to a friend, family member or a counsellor '
          'can really help. 💛';
    case 2:
      return '$sentence 🌱';
    case 3:
      return '$sentence 🐝';
    case 4:
      return '$sentence ⚡';
    default:
      return '$sentence 🚀';
  }
}

/// Backup reply (mood + tips), used only if a sentence
/// is missing in checkin_replies.dart.

/// Jimmy's reply = message for the mood (Question 1)
///                + tip for Question 2 + tip for Question 3.
String motivationForMood({
  required int mood,
  required String firstName,
  List<String> tips = const [],
}) {
  final String name =
      firstName.isEmpty ? 'friend' : firstName;

  final String extra =
      tips
          .where(
            (tip) => tip.trim().isNotEmpty,
          )
          .map(
            (tip) => ' ${tip.trim()}',
          )
          .join();

  switch (mood) {
    case 1:
      return 'Thank you for being honest, $name. Tough days happen to everyone, '
          'so be gentle with yourself today.$extra '
          'If you have felt this way for a while, talking to a friend, family member '
          'or a counsellor can really help. 💛';
    case 2:
      return 'It\'s okay to feel "meh", $name. Small steps still count.$extra 🌱';
    case 3:
      return 'Steady and okay is a good place to be, $name.$extra 🐝';
    case 4:
      return 'Love that energy, $name!$extra ⚡';
    case 5:
      return 'Amazing, $name! 🤩$extra 🚀';
    default:
      return 'Thanks for checking in, $name! Keep going. 🐝';
  }
}