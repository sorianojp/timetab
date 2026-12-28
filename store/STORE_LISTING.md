# TimeTab store listing

Copy for Google Play and the App Store, plus the answers to each store's privacy questions. Screenshots are in `store/screenshots/` (regenerate with `flutter test tool/store_screenshots_test.dart --update-goldens`).

---

## Basics

| Field | Value |
|---|---|
| App name | TimeTab |
| Subtitle (App Store, 30 chars) | Class timetable & reminders |
| Category | Education (Play) / Education (App Store) |
| Package / bundle ID | `com.jps.timetab` |
| Price | Paid: PHP 49 in the Philippines, local prices elsewhere |
| Contains ads | No |
| In-app purchases | No |
| Privacy policy URL | https://sorianojp.github.io/timetab/ (works after GitHub Pages is turned on for the `docs` folder) |

## Short description (Google Play, max 80 characters)

> Scan your class schedule, see what's next, and get reminded before class.

(73 characters)

## Promotional text (App Store, max 170 characters)

> Snap a photo of your registration form and TimeTab builds your weekly timetable. See your next class at a glance and get a reminder before it starts.

## Full description (Google Play)

> TimeTab is a simple class timetable for students. Add your classes once and always know where you need to be next.
>
> **Scan your schedule**
> Take a photo of your registration form or printed schedule and TimeTab reads it for you: subjects, days, times, rooms and teachers. Review the classes, fix anything, and import them in one tap. Scanning happens on your phone.
>
> **Know what's next**
> Today shows the class happening now, how long is left, and what comes after, with all of today's classes below. Add the home screen widget (Android) to see your next class without opening the app.
>
> **Reminders that fit your term**
> Get a notification before each class, from 5 minutes to an hour ahead. For the ones you must not miss, choose an alarm that rings until you stop it (Android). Set your term dates and holidays so reminders stop on days off and after finals. Classes that alternate weeks (Week A / Week B) are supported too.
>
> **Your week, your way**
> - Classes day by day, and a weekly grid you can tap to add a class
> - Add a class to several days at once
> - Clash warnings when two classes overlap
> - A color and picture for every subject
> - Dark mode, and 12- or 24-hour time to match your phone
>
> **Share and keep it safe**
> Share your timetable as an image in your class group chat. Back up your timetable to a file and restore it on a new phone.
>
> **Private by design**
> No account, no sign-up, no ads. Your classes and photos are not sent to us.

## Full description (App Store)

Apple does not allow the names of other phones, and the widget and the alarm are only on Android.

> TimeTab is a simple class timetable for students. Add your classes once and always know where you need to be next.
>
> **Scan your schedule**
> Take a photo of your registration form or printed schedule and TimeTab reads it for you: subjects, days, times, rooms and teachers. Review the classes, fix anything, and import them in one tap. Scanning happens on your phone.
>
> **Know what's next**
> Today shows the class happening now, how long is left, and what comes after, with all of today's classes below.
>
> **Reminders that fit your term**
> Get a notification before each class, from 5 minutes to an hour ahead. Set your term dates and holidays so reminders stop on days off and after finals. Classes that alternate weeks (Week A / Week B) are supported too.
>
> **Your week, your way**
> - Classes day by day, and a weekly grid you can tap to add a class
> - Add a class to several days at once
> - Clash warnings when two classes overlap
> - A color and picture for every subject
> - Dark mode, and 12- or 24-hour time to match your phone
>
> **Share and keep it safe**
> Share your timetable as an image in your class group chat. Back up your timetable to a file and restore it on a new phone.
>
> **Private by design**
> No account, no sign-up, no ads. Your classes and photos are not sent to us.

## Keywords (App Store, max 100 characters)

> timetable,class schedule,school,student,college,reminder,planner,ocr,scan,semester,lecture,exam

(95 characters)

## What's new (first release, Google Play)

> First release of TimeTab: scan your schedule, reminders and alarms, term dates and holidays, Week A/B classes, home screen widget, and backups.

## What's new (first release, App Store)

> First release of TimeTab: scan your schedule, class reminders, term dates and holidays, Week A/B classes, and backups.

---

## Google Play: Data safety form

Google counts what a library inside the app sends, so ML Kit (the schedule scanner) has to be declared even though the developer never sees the data. Based on [Google's ML Kit page](https://developers.google.com/ml-kit/android-data-disclosure).

| Question | Answer |
|---|---|
| Does your app collect or share any of the required user data types? | **Yes** |
| Is all of the user data collected by your app encrypted in transit? | **Yes** |
| Can users create an account? | **No** |
| Can users request that their data is deleted? | **No** (the developer holds no data; uninstalling removes what is on the phone) |

Data types to tick, all because of ML Kit:

| Data type | Collected | Shared | Processed only for a moment | Required or optional | Why |
|---|---|---|---|---|---|
| App info and performance → **Diagnostics** | Yes | No | No | Required | Analytics |
| Device or other IDs → **Device or other IDs** | Yes | No | No | Required | Analytics |

Do not tick names, photos or files: the app uses them only on the phone, which Google does not count as collecting.

### Permissions

| Permission | Why |
|---|---|
| `POST_NOTIFICATIONS` | Class reminders |
| `SCHEDULE_EXACT_ALARM` | Class reminders at the minute the student chose. The student turns it on in the phone's settings. (Google asks for a declaration for `USE_EXACT_ALARM`, which this app does not use.) |
| `USE_FULL_SCREEN_INTENT` | Opens a class alarm on a locked phone. Play Console asks for a **Full-screen intent** declaration: the use is an alarm that the student sets for a class. If Google does not count TimeTab as an alarm app, the student allows it in the phone's settings; the app asks for that when a class gets an alarm |
| `RECEIVE_BOOT_COMPLETED` | Sets the reminders and the widget again after a restart |
| `INTERNET`, `ACCESS_NETWORK_STATE` | Added by ML Kit for its technical information |
| `VIBRATE`, `WAKE_LOCK`, `FOREGROUND_SERVICE` | Added by the notification and widget libraries |

There is no camera permission: photos are taken with the phone's own camera app.

### Content rating questionnaire

Category **Utility, Productivity, Communication, or Other**. No violence, sexual content, gambling, user-generated content sharing, or location. Expected rating: **Everyone / PEGI 3**.

### Target audience

Ages 13 and older (students). Do not select the under-13 groups: Google's Families policy would then apply, and it has rules for libraries such as ML Kit.

---

## App Store: App Privacy ("nutrition label")

| Question | Answer |
|---|---|
| Do you or your third-party partners collect data from this app? | **Yes**, because of ML Kit: **Diagnostics**, **Identifiers → Device ID** and **Usage Data → Product Interaction**, for analytics, not linked to the user and not used for tracking. Check this against ML Kit's own page for iOS before sending. |
| Tracking | No |

### Usage descriptions already in `Info.plist`

- `NSCameraUsageDescription`: "TimeTab uses the camera to scan your class schedule."
- `NSPhotoLibraryUsageDescription`: "TimeTab reads a photo of your class schedule to import your classes."

### Review notes (App Store Connect → App Review Information)

> TimeTab works without an account. To try scanning, photograph any printed class schedule that lists days (e.g. MWF) and times (e.g. 8:00–9:00 AM). To try reminders, add a class starting a few minutes from now with a 5-minute reminder.

### Screenshots

- iPhone 6.7": `store/screenshots/ios/` (1290 × 2796)
- Google Play phone: `store/screenshots/android/` (1080 × 1920)

### Google Play graphics

- App icon: `store/graphics/icon.png` (512 × 512)
- Feature graphic: `store/graphics/feature-graphic.png` (1024 × 500)
- Draw them again with `flutter test tool/app_icon_test.dart`
