# TimeTab

TimeTab is a student-friendly Flutter timetable app for planning classes across the school week.

## Features

- Today: the class happening now or next, with its room, teacher and time.
- Classes: every day of the week, with clash warnings.
- Week: the whole week as a grid. Tap an empty hour to add a class.
- Scan a printed schedule with the camera (Android and iPhone).
- Reminders that respect term dates, holidays and Week A / Week B. Each class has a notification or, on Android, an alarm that rings until it is stopped.
- Home screen widget (Android), sharing as an image, backup and restore.

Everything is saved on the phone. It has the same design as Nay, Ano Ulam: see `lib/theme.dart`.

## Run and check

```sh
flutter run
flutter analyze
flutter test
```

## Release on Google Play

1. Set up signing once: `powershell -ExecutionPolicy Bypass -File tool\use-signing-key.ps1` uses `upload-keystore.jks` in the folder above this one. To make a new key instead, run `tool\make-signing-key.ps1`. Keep a copy of the key and its password somewhere safe.
2. Raise the number after `+` in `version` in `pubspec.yaml` for every upload.
3. Build: `flutter build appbundle`. The file is `build/app/outputs/bundle/release/app-release.aab`.

The texts, answers and pictures for the store are in `store/`. The privacy policy is `PRIVACY.md`, `docs/index.html` (for the web) and `lib/screens/privacy_page.dart` (in the app): change all three together.
