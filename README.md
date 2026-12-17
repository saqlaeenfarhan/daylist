# Daylist

A calm, offline-first Flutter todo app with smart lists, subtasks, recurring schedules, local reminders, and portable JSON backup.

## Features
- **Smart Views & Lists:** Today (with Overdue + one-tap *Reschedule all to Today*), Upcoming (grouped by day), Inbox, custom lists with icons & colors, and a Completed archive with restore.
- **Task Details:** Due date & optional time, local reminders (at time / 10m / 30m / 1h before), priorities, subtasks checklist, and schedule-based Daily / Weekly / Monthly recurrence.
- **Fast Mobile Gestures:** Quick-Add bottom sheet, swipe right to reschedule, swipe left to delete with Undo.
- **Offline-First & Private:** Local storage on device plus JSON export/import in Settings, with System / Light / Dark themes.

## Running Locally
```bash
flutter pub get
flutter run --release          # Connected Android phone
flutter run -d chrome          # Web preview
flutter test                   # Unit & widget tests
```

## Installing on iPhone (from Windows via GitHub Actions)
1. Open the **Actions** tab in this repository and open the latest **Build iOS IPA** run.
2. Download the **Daylist-iOS-IPA** artifact and unzip it to get `Daylist-unsigned.ipa`.
3. Install `Daylist-unsigned.ipa` onto your iPhone from Windows using **Sideloadly** or **AltStore** with your Apple ID.
