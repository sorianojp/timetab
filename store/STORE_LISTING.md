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
| Price | Free |
| Contains ads | No |
| In-app purchases | No |
| Privacy policy URL | _host `PRIVACY.md` and paste the link here_ |

## Short description (Google Play, max 80 characters)

> Scan your class schedule, see what's next, and get reminded before class.

(73 characters)

## Promotional text (App Store, max 170 characters)

> Snap a photo of your registration form and TimeTab builds your weekly timetable. See your next class at a glance and get a reminder before it starts.

## Full description (both stores)

> TimeTab is a simple class timetable for students. Add your classes once and always know where you need to be next.
>
> **Scan your schedule**
> Take a photo of your registration form or printed schedule and TimeTab reads it for you: subjects, days, times, rooms and teachers. Review the classes, fix anything, and import them in one tap. Scanning happens on your phone.
>
> **Know what's next**
> The dashboard shows the class happening now, how long is left, and what comes after, with today's classes at a glance. Add the home screen widget (Android) to see your next class without opening the app.
>
> **Reminders that fit your term**
> Get a notification before each class, from 5 minutes to an hour ahead. Set your term dates and holidays so reminders stop on days off and after finals. Classes that alternate weeks (Week A / Week B) are supported too.
>
> **Your week, your way**
> - List view by day, and a weekly grid you can tap to add a class
> - Add a class to several days at once
> - Clash warnings when two classes overlap
> - Colour-code your subjects
> - Dark mode, and 12- or 24-hour time to match your phone
>
> **Share and keep it safe**
> Share your timetable as an image in your class group chat. Back up your timetable to a file and restore it on a new phone.
>
> **Private by design**
> No account, no sign-up, no ads. Your timetable stays on your device.

## Keywords (App Store, max 100 characters)

> timetable,class schedule,school,student,college,reminder,planner,ocr,scan,semester,lecture,widget

(95 characters)

## What's new (first release)

> First release of TimeTab: scan your schedule, reminders, term dates and holidays, Week A/B classes, home screen widget, and backups.

---

## Google Play: Data safety form

| Question | Answer |
|---|---|
| Does your app collect or share any of the required user data types? | **No.** Everything the user enters stays on the device. TimeTab has no servers. |
| Is all user data encrypted in transit? | Not applicable (no data is transmitted by the app). |
| Do you provide a way for users to request that their data be deleted? | Data is stored only on the device; uninstalling the app deletes it. |

Notes for the reviewer:
- **Camera / photos** are used only to scan a schedule on the device (Google ML Kit, on-device). Images are not uploaded or kept.
- Google ML Kit may send Google limited diagnostics; this is covered by Google's own terms and is not collected by the developer. If you want to be conservative, declare **App info and performance → Diagnostics, collected, not shared, used for analytics** with a note that it comes from Google ML Kit.

### Permissions to justify

| Permission | Why |
|---|---|
| Camera (via the system picker) | Scan a printed class schedule |
| `POST_NOTIFICATIONS` | Class reminders |
| `SCHEDULE_EXACT_ALARM` | Deliver class reminders at the time the user chose (Play Console: **Alarms & reminders** declaration — the app is a timetable with user-set reminders) |
| `RECEIVE_BOOT_COMPLETED` | Restore reminders and the widget after a restart |

### Content rating questionnaire

Category **Utility, Productivity, Communication, or Other**. No violence, sexual content, gambling, user-generated content sharing, or location. Expected rating: **Everyone / PEGI 3**.

### Target audience

Ages 13+ (students). If you select under-13 age groups, Google's Families policy applies; the app has no ads or data collection, so it should comply, but you'd need to confirm ML Kit's diagnostics meet the Families requirements.

---

## App Store: App Privacy ("nutrition label")

| Question | Answer |
|---|---|
| Do you or your third-party partners collect data from this app? | **No**, if you treat ML Kit diagnostics as not collected by you. Conservative alternative: **Diagnostics → Performance Data**, not linked to the user, not used for tracking. |
| Tracking | No |

### Usage descriptions already in `Info.plist`

- `NSCameraUsageDescription`: "TimeTab uses the camera to scan your class schedule."
- `NSPhotoLibraryUsageDescription`: "TimeTab reads a photo of your class schedule to import your classes."

### Review notes (App Store Connect → App Review Information)

> TimeTab works without an account. To try scanning, photograph any printed class schedule that lists days (e.g. MWF) and times (e.g. 8:00–9:00 AM). To try reminders, add a class starting a few minutes from now with a 5-minute reminder.

### Screenshots

- iPhone 6.7": `store/screenshots/ios/` (1290 × 2796)
- Google Play phone: `store/screenshots/android/` (1080 × 1920)
