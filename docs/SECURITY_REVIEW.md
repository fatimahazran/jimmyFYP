# Jimmy: Security Review

Review date: 4 December 2026
Scope: Firestore security rules (`firestore.rules`), login and auth gate (`lib/main.dart`), app code under `lib/`, and Firebase Hosting setup (`firebase.json`).

## 1. How the app is protected

Jimmy has no backend server of its own. The browser talks directly to Firebase, so **the Firestore security rules are the main line of defence**. The rules enforce the following:

| Data | Who can read | Who can write | Extra checks |
|---|---|---|---|
| `users/{uid}` (profile, points, stats) | Owner only | Owner only | Points can rise by at most 135 per write (one assignment save). A new profile cannot start with points. |
| `users/{uid}/pointHistory` | Owner only | Owner only (create) | At most +50 per record. Records can never be edited or deleted. |
| `users/{uid}/journal` | Owner only | Owner only | Journal is fully private. |
| `assignments/{id}` | Owner only (`userId`) | Owner only | The owner cannot change `userId` to another user. |
| `assignments/{id}/updates` | Owner only | Owner only (create, delete) | Progress history cannot be edited. |
| `leaderboard/{uid}` | Any signed-in user, **Top 15 only** (`limit <= 15`) | Owner only | Fixed list of allowed fields. Points must equal the points in `users/{uid}`. Message is at most 120 characters, title at most 40, showcase at most 3. |
| `usernames/{name}` | Single read, no login needed (for username login) | Create only, own uid and email | Cannot list all usernames. No update or delete. |
| Anything else | Nobody | Nobody | Default deny. |

**Auth gate** (`lib/main.dart`): when the app opens, it checks the Firebase login. Logged-in users go to the Dashboard and everyone else goes to the Login page. Every page reads and writes data using the logged-in user's `uid`, and the rules reject any request without a valid login. Because of this, opening a page directly does not expose data.

## 2. Findings

| # | Finding | Risk | Status |
|---|---|---|---|
| F1 | The evidence link was opened with any URL type. A `javascript:` or `file:` link could be saved through the API and opened from the View Assignment page. | Low (only the owner sees their own links) | **Fixed.** Only `http` and `https` links with a host are opened (`assignment_detail_page.dart`). Saving already required `http(s)://`. |
| F2 | The website had no browser security headers. | Low | **Fixed.** `firebase.json` adds `X-Frame-Options: DENY` (blocks clickjacking), `X-Content-Type-Options: nosniff`, `Referrer-Policy`, `Permissions-Policy` (no camera, mic or location) and HSTS. |
| F3 | The rules were copied into the Firebase Console by hand, so the copy in the repo could drift from the live rules. | Medium | **Fixed.** `firebase.json` now deploys `firestore.rules`, so the repo is the single source of truth. |
| F4 | Points, stats and achievements are calculated in the app (client side). The rules limit each write to +135 points, but a technical user could send many writes through the Firebase API and inflate their points. They could also mark achievements as unlocked in their own profile. | Medium (affects leaderboard fairness only, not privacy) | **Accepted for the FYP.** The full fix is to calculate points in Cloud Functions on the server. That needs the paid Blaze plan. Achievements are cosmetic and give no points. |
| F5 | `usernames/{name}` can be read without login (needed so students can log in with a username). The document holds the email, so someone who knows a username can find that student's email. | Low | **Accepted.** Usernames cannot be listed, only looked up one at a time. Fix: move username login to a Cloud Function, or keep only the `uid` in this document. |
| F6 | The Firebase web config (API key) is visible in the website. | Info | **By design.** Firebase web keys are not secrets; access is controlled by the rules. `lib/firebase_options.dart` is still kept out of git. |
| F7 | Email addresses are not verified at sign up. | Low | **Optional.** Could add `sendEmailVerification()` if required. |

## 3. Recommendations (future work)

1. Move the points calculation to **Cloud Functions** (fixes F4 and F5).
2. Turn on **Firebase App Check** (reCAPTCHA Enterprise for web), so only the real Jimmy website can call Firestore.
3. In Google Cloud Console, restrict the web API key to the `jimmy-fyp.web.app` and `jimmy-fyp.firebaseapp.com` domains.
4. Add email verification if the university requires real student emails.

## 4. Testing

Run `flutter test` to run the automated tests: 41 tests in `test/`. They cover:

- points rules
- achievement unlocking, including hidden badges, rank badges, the birthday badge and saved unlocks
- user statistics: early, on time and late; streaks; Clean Sweep; Speed Runner
- levels
- a check that every badge has a description and a picture

The rules are checked for errors before every deploy, and `firebase deploy --dry-run` compiles them without publishing.
