import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// =========================================================
// JIMMY LEADERBOARD
// =========================================================
//
// Collection: leaderboard/{uid}
// Only SAFE public info (no email, no settings, no journal):
//   firstName, username, avatarId, points, level,
//   completedAssignments, currentStreak,
//   sharedMessage (optional, max 120 chars), sharedAt,
//   updatedAt
//
// - Written by refreshUserStats() (lib/data/user_stats.dart).
// - Only the TOP 15 can be read (Firestore rules check the
//   query limit is 15 or less).
// - Points tie = same rank (1, 2, 2, 4).
// =========================================================

const int leaderboardSize = 15;

const int sharedMessageMaxLength = 120;

class LeaderboardEntry {
  final String uid;
  final String firstName;
  final String username;
  final String? avatarId;
  final int points;
  final int level;
  final int completedAssignments;
  final int currentStreak;
  final String sharedMessage;
  final int rank;

  /// Title from the Achievement Library ('' = none).
  final String title;

  /// Up to 3 achievement ids chosen by the student.
  final List<String> showcase;

  const LeaderboardEntry({
    required this.uid,
    required this.firstName,
    required this.username,
    required this.avatarId,
    required this.points,
    required this.level,
    required this.completedAssignments,
    required this.currentStreak,
    required this.sharedMessage,
    required this.rank,
    this.title = '',
    this.showcase = const [],
  });

  /// Points shown on screen (never negative).
  int get displayPoints => points < 0 ? 0 : points;
}

int _num(
  dynamic value,
) {
  return value is num ? value.toInt() : 0;
}

/// Top 15 query (sorted by points, highest first).
Query<Map<String, dynamic>> topLeaderboardQuery() {
  return FirebaseFirestore.instance
      .collection('leaderboard')
      .orderBy(
        'points',
        descending: true,
      )
      .limit(
        leaderboardSize,
      );
}

/// Turns documents into ranked entries.
/// Same points = same rank (1, 2, 2, 4).
List<LeaderboardEntry> rankLeaderboard(
  List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
) {
  final List<LeaderboardEntry> entries = [];

  int previousPoints = -1;

  int previousRank = 0;

  for (int i = 0; i < docs.length; i++) {
    final Map<String, dynamic> data =
        docs[i].data();

    final int points =
        _num(data['points']);

    final int rank =
        i > 0 && points == previousPoints
            ? previousRank
            : i + 1;

    previousPoints = points;

    previousRank = rank;

    final String firstName =
        (data['firstName'] ?? '')
            .toString()
            .trim();

    final String username =
        (data['username'] ?? '')
            .toString()
            .trim();

    entries.add(
      LeaderboardEntry(
        uid: docs[i].id,
        firstName: firstName.isNotEmpty
            ? firstName
            : (username.isNotEmpty
                ? username
                : 'Student'),
        username: username,
        avatarId: data['avatarId']?.toString(),
        points: points,
        level: _num(data['level']) == 0
            ? 1
            : _num(data['level']),
        completedAssignments:
            _num(data['completedAssignments']),
        currentStreak:
            _num(data['currentStreak']),
        sharedMessage:
            (data['sharedMessage'] ?? '')
                .toString(),
        rank: rank,
        title: (data['title'] ?? '')
            .toString(),
        showcase: data['showcase'] is List
            ? (data['showcase'] as List)
                .map(
                  (id) => id.toString(),
                )
                .take(3)
                .toList()
            : const [],
      ),
    );
  }

  return entries;
}

/// My entry in the Top 15, or null if I'm not in it.
LeaderboardEntry? findMyEntry(
  List<LeaderboardEntry> entries,
) {
  final String? uid =
      FirebaseAuth.instance.currentUser?.uid;

  for (final LeaderboardEntry entry in entries) {
    if (entry.uid == uid) {
      return entry;
    }
  }

  return null;
}

/// Points needed to enter the Top 15 (0 if already in,
/// or if fewer than 15 students are on the board).
int pointsToEnterTop(
  List<LeaderboardEntry> entries,
  int myPoints,
) {
  if (findMyEntry(entries) != null ||
      entries.length < leaderboardSize) {
    return 0;
  }

  final int needed =
      entries.last.points - myPoints + 1;

  return needed < 1 ? 1 : needed;
}

/// First word of the full name (fallback: username).
String firstNameOf(
  String fullName,
  String username,
) {
  final String trimmed =
      fullName.trim();

  if (trimmed.isEmpty) {
    return username;
  }

  return trimmed.split(RegExp(r'\s+')).first;
}

// =========================================================
// SHARED MESSAGE (Top 15 only)
// =========================================================

Future<void> saveSharedMessage(
  String message,
) async {
  final User? user =
      FirebaseAuth.instance.currentUser;

  if (user == null) {
    return;
  }

  String text =
      message.trim();

  if (text.length > sharedMessageMaxLength) {
    text = text.substring(
      0,
      sharedMessageMaxLength,
    );
  }

  await FirebaseFirestore.instance
      .collection('leaderboard')
      .doc(user.uid)
      .set(
    {
      'sharedMessage': text,
      'sharedAt': FieldValue.serverTimestamp(),
    },
    SetOptions(
      merge: true,
    ),
  );
}

Future<void> removeSharedMessage() async {
  final User? user =
      FirebaseAuth.instance.currentUser;

  if (user == null) {
    return;
  }

  await FirebaseFirestore.instance
      .collection('leaderboard')
      .doc(user.uid)
      .set(
    {
      'sharedMessage': FieldValue.delete(),
      'sharedAt': FieldValue.delete(),
    },
    SetOptions(
      merge: true,
    ),
  );
}