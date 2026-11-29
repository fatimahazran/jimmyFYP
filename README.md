# Jimmy 🐝

Jimmy is a gamified assignment management app for students, built with Flutter and Firebase. Students track their assignments and their progress, and earn points for working steadily and finishing before the deadline. The app uses a bee theme throughout, from 🥚 Bee Egg up to 👑 Queen Bee.

## Features

- **Assignment management**: add, edit and track assignments with deadlines and a progress percentage.
- **Points system**: points for creating an assignment, for reaching progress milestones (5%, 25%, 50%, 75%, 100%) and a bonus for finishing early. Each reward is given only once per assignment.
- **Levels**: 10 bee-themed levels based on total points.
- **Achievements**: unlockable badges, shown in an achievement library.
- **Weekly challenges**: new goals every week.
- **Leaderboard**: rank against other users. Users in the top 15 can share a short message.
- **Daily check-in and journal**: record how you feel and get a motivational reply.
- **Profile and settings**: choose an avatar and manage your account.

## Tech stack

| Part | Technology |
|---|---|
| App | Flutter (Dart) |
| Login | Firebase Authentication (email/password or username) |
| Database | Cloud Firestore |
| File storage | Firebase Storage |

## Project structure

```
lib/
├── main.dart        # App entry point and auth gate (auto-login)
├── data/            # Rules and logic: points, levels, achievements, challenges, leaderboard
├── pages/           # Screens: login, signup, dashboard, assignments, leaderboard, journal, settings
└── widgets/         # Reusable UI components
```

The point values and level thresholds are each defined in one place:
`lib/data/points_rules.dart` and `lib/data/level_rules.dart`.

## How to run

1. Install [Flutter](https://docs.flutter.dev/get-started/install) (Dart SDK 3.13 or newer).
2. Get the packages:
   ```bash
   flutter pub get
   ```
3. Run the app:
   ```bash
   flutter run
   ```

The app is connected to the Firebase project `jimmy-fyp`. To use your own Firebase project instead, run `flutterfire configure`.
