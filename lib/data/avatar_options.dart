import 'package:flutter/material.dart';

// =========================================================
// 12 PRESET ANIMAL AVATARS (shared by all pages)
// =========================================================
//
// Firestore only stores:
//   users/{uid}.avatarId   e.g. "avatar_13"
//
// The character name (e.g. "Atan") is ONLY for avatar
// selection and tooltips. Always display the student's
// real name / username on Dashboard and Leaderboard.
//
// Removed avatars (old ids such as avatar_01) fall back
// to the default avatar below.
// =========================================================

/// Used when the student has not chosen an avatar yet.
const String defaultAvatarId = 'avatar_02';

class AvatarOption {
  final String id;
  final String emoji;
  final String name;
  final String species;
  final Color color;

  const AvatarOption({
    required this.id,
    required this.emoji,
    required this.name,
    required this.species,
    required this.color,
  });
}

const List<AvatarOption> avatarOptions = [
  AvatarOption(
    id: 'avatar_02',
    emoji: '🐜',
    name: 'Yi Yi',
    species: 'Ant',
    color: Color(0xFFE7E7E7),
  ),
  AvatarOption(
    id: 'avatar_03',
    emoji: '🦅',
    name: 'Jebat',
    species: 'Eagle',
    color: Color(0xFFFFD1A8),
  ),
  AvatarOption(
    id: 'avatar_04',
    emoji: '🐅',
    name: 'Tora',
    species: 'Tiger',
    color: Color(0xFFFFC970),
  ),
  AvatarOption(
    id: 'avatar_05',
    emoji: '🐈️',
    name: 'Oyen',
    species: 'Cat',
    color: Color(0xFFFFE7B3),
  ),
  AvatarOption(
    id: 'avatar_07',
    emoji: '🐧',
    name: 'Pingu',
    species: 'Penguin',
    color: Color(0xFFD9E8F5),
  ),
  AvatarOption(
    id: 'avatar_10',
    emoji: '🐇',
    name: 'Manja',
    species: 'Rabbit',
    color: Color(0xFFFFDCE7),
  ),
  AvatarOption(
    id: 'avatar_11',
    emoji: '🦌',
    name: 'Lola',
    species: 'Deer',
    color: Color(0xFFFFD88A),
  ),
  AvatarOption(
    id: 'avatar_12',
    emoji: '🦭',
    name: 'Coco',
    species: 'Seal',
    color: Color.fromARGB(255, 229, 238, 238),
  ),
  AvatarOption(
    id: 'avatar_13',
    emoji: '🐒',
    name: 'Atan',
    species: 'Monkey',
    color: Color(0xFFE7C59F),
  ),
  AvatarOption(
    id: 'avatar_15',
    emoji: '🐘',
    name: 'Ella',
    species: 'Elephant',
    color: Color(0xFFDDE3EA),
  ),
  AvatarOption(
    id: 'avatar_17',
    emoji: '🐢',
    name: 'Pokro',
    species: 'Turtle',
    color: Color(0xFFD6EFC7),
  ),
  AvatarOption(
    id: 'avatar_18',
    emoji: '🦒',
    name: 'Kwang So',
    species: 'Giraffe',
    color: Color(0xFFE5D4BF),
  ),
];

/// Returns the avatar for [id].
/// If the user has not chosen one yet (or the id is unknown),
/// returns the default avatar ([defaultAvatarId]).
AvatarOption getAvatarById(
  String? id,
) {
  for (final AvatarOption avatar in avatarOptions) {
    if (avatar.id == id) {
      return avatar;
    }
  }

  return avatarOptions.firstWhere(
    (avatar) => avatar.id == defaultAvatarId,
  );
}