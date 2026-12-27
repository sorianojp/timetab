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
Project memory is an Obsidian vault at `~/Projects/vault/`, outside this repo.
- Before starting work, read `TimeTab/TimeTab - Status.md` and `TimeTab/TimeTab - Decisions.md` there. For how the app is built, read `TimeTab/TimeTab - Architecture.md`.
- Before changing the design, or releasing, read the notes in `Shared/`. Nay, Ano Ulam uses them too.
- After finishing work, write new decisions in the Decisions note as dated lines, bring the Status note up to date, and change `updated` at the top.
- Notes can be out of date. If a note and the code disagree, trust the code and fix the note.
- Never write passwords or keys in the vault.
