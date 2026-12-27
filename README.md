# Daylist

A calm, offline-first Flutter todo app with smart lists, inline subtasks, flexible recurring schedules, local reminders, Private GitHub Gist Sync, native `.json` file backups, and an Android Today home screen widget.

## Features
- **Smart Views & Lists:** Today (with Overdue + one-tap *Reschedule all to Today*), Upcoming (grouped by day), Inbox, custom lists with icons & colors, and a Completed archive with restore.
- **Task Details:** Due date & optional time, local reminders (at time / 10m / 30m / 1h before), priorities, inline expandable subtasks, and schedule-based Daily / Weekdays (Mon–Fri) / Weekly / Monthly / Custom weekday recurrence.
- **iPhone ↔ Android Sync:** Optional Private GitHub Gist Sync using your own GitHub account (auto-discovers your private sync Gist across devices, with pull-to-refresh and auto-sync).
- **Android Home Screen Widget:** Live **Daylist Today** widget showing today's tasks and overdue count right on your Android home screen.
- **Portable Backups:** Export/import `.json` files via native Share Sheet / Files picker (plus clipboard copy/paste).
- **Automated Builds:** GitHub Actions automatically builds both `Daylist-unsigned.ipa` (iOS) and `Daylist-android.apk` (Android) on every push to `main`.

## Running Locally
```bash
flutter pub get
flutter run --release          # Connected Android phone
flutter run -d chrome          # Web preview
flutter test                   # Unit & widget tests
```
