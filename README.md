# Habit+

Flutter implementation of the [Habit+ Figma prototype](https://www.figma.com/proto/kwZ1dHuYQXDqozzxzwuxmw/Untitled?node-id=49-1420&starting-point-node-id=13%3A72).

## Overview

Habit+ is a Flutter habit tracker for iOS and Android. It supports scheduled habits, daily check-ins, statistics and streaks, local reminders, and profile preferences. The signed-in app uses a Laravel API with Sanctum authentication and PostgreSQL.

## Repositories and prerequisites

This repository contains the mobile app. The companion [Habit+ API](https://github.com/ThornSareyRothana/habit-plus-backend) provides authentication, habit data, statistics and an admin dashboard; its README describes backend setup, endpoints and tests.

Install the Flutter SDK and the toolchain for your target: Xcode and CocoaPods for iOS, or the Android SDK and an emulator for Android. The API requires PHP, Composer and PostgreSQL. For a fresh backend checkout, follow its README to configure the database and run migrations. Keep environment files and credentials private.

## Run

On this Mac, place `habit_tracker_app` and `habit_tracker_api` side by side and open two terminals from their common parent. The API's `./dev` helper starts the configured local PostgreSQL cluster and server. For a fresh checkout or another machine, use the backend README's setup instructions instead.

```sh
cd habit_tracker_api
./dev
```

```sh
cd habit_tracker_app
flutter pub get
flutter run
```

Use **Register** with an email and a password of at least eight characters. A new account starts empty. The default debug API address is `http://127.0.0.1:8000/api/v1` in the iOS simulator and `http://10.0.2.2:8000/api/v1` in the Android emulator. A physical device needs a reachable server. Pass its full API address with `flutter run --dart-define=API_URL=https://your-host.example/api/v1`. Profile and release builds require HTTPS.

A Sanctum bearer token is stored in secure device storage. The app reads the profile and habits on sign-in or session restoration. Use **Profile → Refresh from server** to see changes from another device. Online changes require a connection and are applied after the server confirms them. **Log out** revokes the current token.

Use `flutter run --dart-define=DEMO=true` for the original local demo with simulated sign-in and `flutter run --dart-define=GREEN=true` for the separate green preview. These modes use their existing SharedPreferences data and never upload it to accounts.

## API integration

The signed-in app uses the versioned `/api/v1` API. Registration and login issue a Sanctum token; authenticated routes cover the profile (`/me`), habits, dated completions and statistics. See the API README for methods, request bodies and response details.

If sign-in or sync fails, check that the API is running and that `/up` responds on the host. Verify that `API_URL` is reachable from the simulator, emulator or device, and use HTTPS for profile and release builds. Online changes are applied after the server confirms them.

## Project structure

Start in `lib/main.dart` for startup or open a feature folder to work on a screen.

```text
lib/
  main.dart
  app/                  App configuration, routes and tab navigation
  core/
    context_extensions.dart
    api/                  HTTP client and token storage
    localization/       Translations
    models/             Habit data and schedule rules
    state/              Account state, demo persistence and session
    theme/              Colors, typography and Flutter theme
    utils/              Date helpers
    widgets/            Components shared across features
  features/
    auth/               Splash, login and registration
    habits/             Today, new habit, habit list and notes
    analytics/          Streaks, trends and weekly chart
    settings/           Profile, languages and privacy
    data_export/        Export screen and file generation
assets/
  fonts/
  images/
test/
  app/                  Navigation and screen flows
  core/                 Tracker behavior and persistence
  features/             Feature-specific tests
```

Use `*_screen.dart` for screens. Keep widgets used by one feature in that feature’s `widgets/` folder. Both color variants live alongside each other in the relevant feature folders.

## Interactions

- **Today** shows habits scheduled for this day. Tap a card to check it off or undo it. Long-press to read the reminder time and schedule or edit a note. Online accounts can also edit habit details or delete the habit after confirmation. **See all** includes habits scheduled for other days.
- **Add** saves a habit, its category, icon, reminder time and selected days. The local demo starts with four of six habits checked off.
- **Status** shows the past seven days by weekday and current streaks in scheduled days. The purple highlight indicates today.
- **Profile** opens Settings. Tap the pencil beside the avatar to edit your display name or choose a photo. Save updates Profile and Today. Reset photo restores the default avatar. Change water units, switch between English, Khmer, Korean, Chinese and Japanese, or open Privacy & Security. The sign-in screen remembers the last account language on this device. The green preview also supports all five languages. Names, notes and export file fields keep their original text.
- **Export My Data** creates a CSV, JSON or PDF for the chosen range. Water intake is counted as check-ins on habits with “water” in their name. Use CSV or JSON for non-Latin text. The export stays in memory until you leave the screen, save it or share it.
- **Delete account** permanently removes the account, profile, habits, history and access tokens after confirmation. In demo mode it clears only local preview data. It does not delete any files previously exported.

For the regular app with a Laravel account, use **Profile → Daily Notifications** and allow system alerts. Reminders repeat at the selected local time on scheduled days. Checking in early skips today’s alert. Undoing the check-in restores it if the time is still ahead. To skip just one occurrence, the app queues the next eight alerts for that weekday and keeps the other weekdays recurring. Opening the app on another day restores the usual schedule. Device limits apply. Quiet Hours skips reminders from 10 PM until 7 AM. If Android reports that reminders may be delayed, choose **Allow precise alarms**. Returning from the background refreshes habits and account settings from Laravel after unlocking. If the server is offline, the app keeps the last loaded data. You can also use **Refresh from server**. Logging out cancels this device’s reminders.

**Profile → Privacy & Security → App Lock** requires device verification when enabled or disabled, on session restoration and when returning from the background. Set up a device passcode or biometrics first. App Lock also hides habit names in notifications. If you cannot verify, use **Log out** on the lock screen. Offline recovery clears the saved login on this device. The server token may remain valid until revoked. Usage analytics is a preference only. The separate DEMO and GREEN modes do not connect to device authentication or notifications.

## Recent fixes

Habit details list each selected weekday individually (for example, Mon, Wed) rather than implying a continuous range.

Export shows an in-progress indicator and prevents duplicate Save or Share requests while the native dialog is open. Done is disabled until the dialog resolves.

Verified on the iPhone simulator with a Mon/Wed habit and Save/Share dialog cancellation. `flutter test` passed and `flutter analyze` reported no issues.

## Checks

```sh
flutter analyze
flutter test
# With the API running on a disposable simulator or emulator
flutter test integration_test/account_test.dart
# On a disposable iOS simulator only
flutter test integration_test/reminders_test.dart
```

Use a fresh simulator for the integration test. Flutter may uninstall the app after the test and remove that simulator’s local demo data. The test creates a temporary account and deletes it at the end.

The widget tests cover the primary flow, small-screen layouts and the green variant. Other checks cover local storage, day changes and the three file formats.

The bundled Inter and Inria Serif fonts have licenses in `assets/fonts`. The profile photo comes from the linked design.
