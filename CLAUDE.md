# Timetab (time_tab)

## Stack
Flutter app `timetab` v1.0.0. Local: shared_preferences; ML Kit text recognition + image_picker (schedule scanning); flutter_local_notifications + timezone (class reminders); home_widget (home-screen widget — native code in android/ios); share_plus, file_picker. Code in `lib/` (screens, services, models, widgets, utils). Store listing in `store/`, privacy policy in PRIVACY.md.

## Commands
`flutter analyze` · `flutter test`

## Team for this project (shared team in ~/.claude/agents)
flutter-dev, qa (schedule parser/reminder tests), reviewer, mobile-release (only when asked), docs-writer (store text, privacy policy)

## Rules
- Never print or commit `.env` values, keys, or keystores.

## Notes
Write decisions and task summaries to `~/AIOffice/vault/time_tab/`.
