# Agri Smart Guide

Agri Smart Guide is a Flutter mobile application that helps home gardeners, small farmers and family farms (OPGs) organize their plots, crops and everyday agricultural activities, and gives rule-based advice based on weather and soil data.

Developed by **Geta Software**, a five-member student team, as part of the *Analiza i razvoj programa* course at the Faculty of Organization and Informatics (FOI).

## Features

### Implemented

- **User accounts**: registration, login, logout, persistent session, password change
- **Profile and settings**: personal data, farm location, application preferences
- **Plots**: create, edit and view garden plots / parcels
- **Crop catalog**: crops stored in Cloud Firestore, with images served from Firebase Hosting
- **Planting records**: record planted crops per plot and track their growth stage and status
- **Tasks and activity calendar**: farm tasks stored in Firebase Realtime Database, monthly calendar view
- **Notes**: notes that can be linked to a crop
- **Weather**: daily forecast from the Open-Meteo API for the farm location
- **Weather recommendations**: rules for frost, irrigation, spraying and field work
- **Soil records**: pH and moisture measurements per plot with history
- **Soil recommendations**: fertilization and irrigation advice based on the latest soil record

### Planned

- Reminders and notifications
- Harvest records and crop rotation planning
- Illustrative vegetation / NDVI insights using demo data

## Technology

| Area | Technology |
| --- | --- |
| Mobile app | Flutter / Dart (Android) |
| Authentication | Firebase Authentication |
| Application data | Cloud Firestore |
| Tasks | Firebase Realtime Database |
| Crop images | Firebase Hosting |
| Weather data | Open-Meteo API (no API key required) |
| Tests | `flutter_test`, `integration_test`, `fake_cloud_firestore`, `@firebase/rules-unit-testing` |

Android is the primary target platform.

## Architecture

The code in `lib/` is organized by feature, and every feature is split into layers:

```
lib/
├── app/            # app entry widget, routes, theme, Firebase setup, dependency container
├── features/
│   └── <feature>/
│       ├── data/          # implementations backed by Firebase / HTTP
│       ├── domain/        # repository interfaces, models, validators, business rules
│       └── presentation/  # screens and widgets
├── shared/         # models, formatters and widgets used by several features
└── main.dart       # creates concrete implementations and starts the app
```

Screens depend only on the interfaces from the `domain` layer. Concrete implementations (for example `FirestorePlotRepository` or `OpenMeteoWeatherRepository`) are created once in `main.dart` and passed to the app through `AppDependencies`. Tests replace them with fakes.

Weather and soil recommendations are built from independent rule classes (`WeatherRecommendationRule`, `SoilRecommendationRule`), so a new rule can be added without changing the existing ones.

## Getting started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) 3.35 or newer (Dart 3.9+)
- Android Studio with an Android emulator, or a physical Android device

### Run the app

```bash
git clone <repository-url>
cd agri-smart-guide
flutter pub get
flutter run
```

The Firebase configuration for the team's project (`android/app/google-services.json` and `lib/firebase_options.dart`) is included in the repository, so no extra Firebase setup is needed to run the app. Create an account on the registration screen to start using it.

## Testing

### Unit and widget tests

These tests use fakes and need no Firebase connection:

```bash
flutter test
```

### Security rules tests

The Firestore and Realtime Database security rules are tested against the Firebase emulators. These tests need [Node.js](https://nodejs.org/) 20+ and Java (JDK 21+) for the emulators:

```bash
cd test/firestore_rules
npm install
npm test                 # Firestore rules (firestore.rules)
npm run test:database    # Realtime Database rules (database.rules.json)
```

### Integration tests

The authentication flow integration test runs the app on a device or emulator against the Firebase Auth and Realtime Database emulators.

1. Start the emulators from the project root:

   ```bash
   npx --prefix test/firestore_rules firebase emulators:start --config firebase.auth-test.json --project demo-agri-smart-guide
   ```

2. In another terminal, with an Android emulator running:

   ```bash
   flutter test integration_test --dart-define=USE_AUTH_EMULATOR=true
   ```

   On an Android emulator the app reaches the host machine at `10.0.2.2`. On a physical device, pass your computer's IP address with `--dart-define=AUTH_EMULATOR_HOST=<ip>`.

## Seeding the crop catalog

The crop catalog is already loaded into the team's Firestore database. To load it into another Firebase project or into the local emulator, see [tool/seed_crops/README.md](tool/seed_crops/README.md).

## Team

Geta Software, a student development team at FOI.
