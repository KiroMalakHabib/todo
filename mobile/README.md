# Smart Task Manager — Mobile

Flutter mobile app for the Smart Task Manager, targeting **iOS** and **Android**.

## Features

- Google Sign-In via Firebase Authentication
- Task list with status filters (Todo, In Progress, Done, Archived)
- Create and edit tasks with title, description, priority slider, and due date
- Up to 3 file attachments per task (images, PDFs, audio files)
- In-app viewers for all attachment types (image viewer, PDF reader, audio player)
- Manual priority editing per task
- Push notifications via Firebase Cloud Messaging
- Settings screen:
  - Light / Dark / System theme with persistence
  - 8 primary color options
  - English and Arabic localization
  - Toggle push notifications, priority escalation, and auto-archiving
  - Clear all tasks
  - Delete account
- Clean Architecture (Domain / Data / Presentation layers)
- Riverpod state management

## Requirements

- Flutter 3.19+ with Dart 3.3+
- A running instance of the [backend API](../backend/README.md)
- A Firebase project configured for iOS and Android

## Firebase Setup

The Firebase credential files are not committed to the repository. You need to supply them before building:

| File | How to get it |
| --- | --- |
| `ios/Runner/GoogleService-Info.plist` | Firebase Console → Project Settings → iOS app |
| `android/app/google-services.json` | Firebase Console → Project Settings → Android app |
| `lib/firebase_options.dart` | Run `flutterfire configure --project=YOUR_PROJECT_ID` |

Example template files are provided with a `.example` suffix for reference.

## Running Locally

1. Install dependencies:

```bash
flutter pub get
```

1. Install iOS pods (first run or after adding native plugins):

```bash
cd ios && pod install && cd ..
```

1. Set the backend API URL in `lib/core/constants/api_endpoints.dart` if it differs from the default (`http://localhost:3000`).

1. Run the app:

```bash
flutter run
```

## Available Scripts

| Command | Description |
| --- | --- |
| `flutter run` | Run on connected device / simulator |
| `flutter build ios` | Build iOS release |
| `flutter build apk` | Build Android APK |
| `flutter test` | Run unit and widget tests |
| `flutter gen-l10n` | Regenerate localization files from ARB |

## Project Structure

```text
lib/
├── main.dart               # Entry point — Firebase init, ProviderScope
├── app.dart                # Root widget — theme, locale, router
├── core/
│   ├── constants/          # API endpoints, colors
│   ├── errors/             # Failure types
│   ├── network/            # Dio client and interceptors
│   ├── router/             # GoRouter configuration
│   ├── theme/              # Material 3 theme builder
│   └── utils/              # Sound player
├── features/
│   ├── auth/               # Login screen, auth provider
│   ├── tasks/
│   │   ├── data/           # Remote data source, models, repository impl
│   │   ├── domain/         # Entities, repository interface, use cases
│   │   └── presentation/   # Screens, widgets, Riverpod notifiers
│   ├── notifications/      # FCM token registration
│   └── settings/           # Settings screen
└── l10n/                   # ARB localization files (en, ar)
```

## Localization

The app supports **English** and **Arabic** (with RTL layout). Translations live in `lib/l10n/app_en.arb` and `lib/l10n/app_ar.arb`. After editing an ARB file, regenerate the Dart localization code:

```bash
flutter gen-l10n
```
