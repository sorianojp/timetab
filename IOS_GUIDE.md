# iPhone version: step-by-step guide

How to test TimeTab on iPhone and put it on the App Store, using a Mac. Updated on December 28, 2026.

Steps 1 to 6 are free. You pay Apple only at step 7.

**What was checked:** all the parts below were made on Windows with Flutter 3.50.4, and the app's own tests pass there. On December 28, 2026, GitHub's Mac built the app for a real iPhone (without signing) and opened it in the iPhone simulator, and it stayed open. Nobody has used it on a real iPhone yet, so scanning and reminders still need your test. That was an Intel Mac, so the scanner fix for the simulator on Apple-chip Macs (step 3) is not tested either.

GitHub does this again after each push that changes the app. See the **Actions** page of the project on GitHub.

## What is ready

| Part of the app | On iPhone |
|---|---|
| Classes, week grid, term dates, Week A/B, sharing, backup, dark mode | Same code. Should work, but test it. |
| Scanning a schedule | Ready, with the extra setting for the simulator. Test it with a real camera. |
| Reminders | Code is ready. Test them on a real iPhone. |
| Alarm that rings until you stop it | Android only. An iPhone shows a normal notification, and the Alarm choice is hidden. |
| Home screen widget | Android only. The button for it is hidden on iPhone. |
| App icon and opening screen | Ready, with the calendar character, for light and dark mode. |
| App Store screenshots | 5 are ready for iPhone, 1290 x 2796. |
| Privacy page and store texts | Ready, with iPhone words. |

The iPhone project is already in the `ios` folder. **Do not run `flutter create` again.** The app ID is `com.jps.timetab`, the same as on Android, and it needs iOS 15.5 or newer.

The app is made for iPhone only. An iPad can still open it, in a small iPhone-size window. A real iPad version can come later, but it needs its own testing and screenshots.

## Step 1. Prepare the Mac

1. Install **Xcode 26 or newer** from the Mac App Store. Open it once, and let it download the iOS part.
2. Install **Flutter 3.50.4 or newer**: https://docs.flutter.dev/platform-integration/ios/setup
3. Install **CocoaPods**, as that page says. TimeTab needs it for the scanner (Google ML Kit).
4. Check that everything is ready:

```bash
flutter doctor
```

Fix anything marked with a red X under Flutter and Xcode. You can ignore Android here.

## Step 2. Get the project

The iPhone version is on its own branch, called `ios-version`, so the Android version stays safe. Run these one by one in Terminal:

```bash
git clone -b ios-version https://github.com/sorianojp/timetab.git
cd timetab
flutter pub get
flutter analyze
flutter test
```

All tests must pass. `flutter analyze` lists 47 notes marked `info` with Flutter 3.50.4. They all say that `material.dart` moved to another package. That is not an error, and you can ignore it for now.

## Step 3. Run it in the iPhone simulator

```bash
open -a Simulator
flutter run
```

The first build takes long, because it downloads Google's scanner.

On Xcode 27, the simulator is called Device Hub, so use `open -a DeviceHub`.

Google's scanner does not support the newer simulators (iOS 26 and up) on Macs with an Apple chip. The two lines at the end of `ios/Podfile` fix that. If the simulator still gives trouble, skip it and go to step 4. A real iPhone does not need the fix.

Try every page: Today, Classes, Week and Settings. Look for:

- words hidden behind the camera area at the top, or the line at the bottom
- the floating bar sitting too low
- the swipe from the left edge to go back
- adding, changing and deleting a class
- saving a backup, and opening it again
- sharing the timetable as an image

The simulator has no camera. To test scanning there, drag a picture of a schedule into the simulator, then choose it from Photos.

## Step 4. Run it on your own iPhone (free)

1. Connect the iPhone to the Mac with a cable, and tap **Trust**.
2. On the iPhone, turn on **Settings > Privacy & Security > Developer Mode**.
3. Open the project in Xcode:

```bash
open ios/Runner.xcworkspace
```

4. Click **Runner**, then **Signing & Capabilities**. Turn on **Automatically manage signing**, and choose your own Apple Account as the team. The project already has a team saved in it. If that one is not yours, change it.
5. Run the app with `flutter run --release`, and choose your iPhone. Without `--release`, the app cannot be opened again from the home screen.
6. If the iPhone says the developer is not trusted, open **Settings > General > VPN & Device Management** and trust your account.

With a free account, the app stops opening after 7 days. Run it again to renew it. **Save a backup in the app first**, in case you have to install it again.

If Xcode says the app ID is not available, use a test one for now, such as `com.jps.timetab.test`. Change it back before step 7.

## Step 5. Test the parts that are different on iPhone

### 5a. Reminders

1. Add a class that starts in 10 minutes, with a 5-minute reminder. Allow notifications when the app asks.
2. Lock the iPhone and wait. The reminder must show, with its sound.
3. Try it again with the app open.
4. Tap a reminder. The app must open on that class.
5. Set a holiday for that day. The reminder must not come.

An iPhone keeps only 64 waiting notifications for each app. TimeTab sets 60 at most:

- A normal class with no term dates or holidays uses 1, and it repeats every week.
- With term dates, holidays or Week A/B, each reminder is set one by one, for the next 28 days. The app adds more each time you open it.

So a student with many classes and term dates should open the app at least every two weeks, or the reminders can run out. This is the same on Android.

### 5b. Scanning

Scan a real printed schedule with the camera, then one from Photos. Check that the iPhone asks for the camera, and that the subjects, days and times are right.

### 5c. Alarm and widget (optional, for a later version)

You can release the first iPhone version without these two.

- **Alarm:** iOS 26 and newer have **AlarmKit**, which shows a real alarm. It is written in Swift and needs `NSAlarmKitUsageDescription` in `Info.plist`, or no alarm can be set. On older iPhones, no app can open a full-screen alarm. The Android one is in `android/app/src/main/kotlin/com/jps/timetab/ClassAlarms.kt`, and `lib/services/class_alarm_service.dart` is where the app calls it.
- **Widget:** it must be made again in Swift, as a widget extension in Xcode with an App Group. The `home_widget` package already in the app supports this. The app side is `lib/services/home_widget_service.dart`.

## Step 6. Check the words

Everything here is made already. Look at it once on the iPhone:

- **Privacy page** in Settings: iOS, iCloud and App Store, and no names of other phones. Apple does not allow those in the app or on its store page (guideline 2.3.10).
- **Store page:** `store/STORE_LISTING.md` has its own App Store description and "What's new", without the widget and the alarm.

After changing the screens or the texts:

```bash
flutter analyze
flutter test
```

If the design changed, make the screenshots again. This makes the Android ones again too:

```bash
flutter test tool/store_screenshots_test.dart --update-goldens
```

## Step 7. Put it on the App Store (this part costs money)

**Cost:** the Apple Developer Program is 99 US dollars every year. If you stop paying, the app leaves the App Store. One membership covers both TimeTab and Nay, Ano Ulam.

**Apple's share:** 30% of each sale, or 15% if you join the App Store Small Business Program. Join it before you start selling.

1. Join at https://developer.apple.com/programs/
2. In App Store Connect, open **Business**, accept the **Paid Apps** agreement, and add your bank and tax details. You need this to sell the app, even at ₱49.
3. Create the app with the ID `com.jps.timetab`. Do this early, because the app name must not be taken. "TimeTab" is short, so have a second name ready, such as "TimeTab: Class Timetable".
4. Set the price. Google Play has ₱49 in the Philippines, with local prices in other countries.
5. Say if you are a **trader** under European Union law. Apple asks everyone, even if you do not sell there. A trader's address, phone and email show on the EU store page.
6. Fill in the store page:
   - **Texts:** the App Store ones in `store/STORE_LISTING.md`
   - **Privacy policy link:** https://sorianojp.github.io/timetab/ (merge `ios-version` into `main` first, see "Save your work")
   - **Support link:** a page where people can contact you
   - **Screenshots:** the 5 pictures in `store/screenshots/ios`. Do not use the Android ones.
   - **Age rating:** answer Apple's questions. The app has no violence, sexual content, gambling or chat.
   - **Review notes:** ready in `store/STORE_LISTING.md`
7. Fill in **App Privacy**. Do not copy Nay, Ano Ulam's answer here. TimeTab's scanner sends technical information to Google, so "Data Not Collected" is wrong:

| Question | Answer |
|---|---|
| Do you or your partners collect data? | Yes |
| Which data? | **Device ID**, and **Diagnostics** (performance data and other diagnostic data) |
| Usage data | **Product Interaction**: Google also counts events, such as each scan |
| What for? | Analytics |
| Linked to the user? | No |
| Used for tracking? | No |

   Google does not give the exact boxes to tick, so this is our reading of its page. Read that page again before you send: https://developers.google.com/ml-kit/ios-data-disclosure

8. Build the file:

```bash
flutter build ipa
```

   The file is in `build/ios/ipa`.

9. Upload it with Apple's free **Transporter** app. If Apple asks about encryption, the app uses only the normal secure connection (HTTPS) of Google's scanner.
10. Test it with **TestFlight** on a real iPhone. Test scanning and reminders again, because this is the real release build. Then send it for review.

For each new upload, raise the number after the `+` in `pubspec.yaml`.

**From April 2027**, Apple will ask for the iOS 27 SDK, so update Xcode if you upload after that. Apps made with the iOS 27.1 SDK or newer will also need screenshots for the iPhone Duo.

## Save your work

Stay on the `ios-version` branch while you test:

```bash
git status
git add ios lib test store docs PRIVACY.md IOS_GUIDE.md pubspec.lock
git commit -m "Fix the iPhone version"
git push
```

**Before you send the app to Apple:** Then ask Claude to merge `ios-version` into `main`, or do it on GitHub. The privacy page on the web follows `main`, and it must have the iPhone words before Apple reads it.

This repo is public. Never add passwords, certificates or `.p8`, `.p12` and `.mobileprovision` files. Git does not block these files in this project, so look at `git status` first.

## Using Claude Code on the Mac

Open the project folder in Claude Code, and start with this:

```text
Read IOS_GUIDE.md. Help me finish the iPhone version of this Flutter app.
Do one step at a time, then stop and tell me what to test.
Start with step 3. Do not change how the Android version works.
```

Rules that this app follows:

- Everything stays on the phone. No accounts, no ads, no server.
- It has the same design as Nay, Ano Ulam. See `lib/theme.dart`.
- No camera permission on Android. Photos are taken with the phone's own camera app.
- For ages 13 and older.
- The privacy policy is in three places. Change all three together.
- Commit and push only when asked.

The project notes (`vault`) are on the Windows computer and not in this repo, so Claude on the Mac cannot read them.

## Where the facts come from

- iOS setup: https://docs.flutter.dev/platform-integration/ios/setup
- Releasing with Flutter: https://docs.flutter.dev/deployment/ios
- Scanner on the simulator: https://pub.dev/packages/google_mlkit_commons
- What the scanner sends: https://developers.google.com/ml-kit/ios-data-disclosure
- Xcode rules for uploads: https://developer.apple.com/news/upcoming-requirements/
- Review rules: https://developer.apple.com/app-store/review/guidelines/
- Free account limits: https://developer.apple.com/support/compare-memberships/
- Developer Program: https://developer.apple.com/programs/whats-included/
- Small Business Program: https://developer.apple.com/app-store/small-business-program/
- Trader status: https://developer.apple.com/help/app-store-connect/manage-compliance-information/manage-european-union-digital-services-act-trader-requirements/
- Screenshot sizes: https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/
- AlarmKit: https://developer.apple.com/documentation/alarmkit

Apple changes its rules often. Check these pages again before you pay or upload.
