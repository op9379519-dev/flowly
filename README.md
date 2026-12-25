# Flowly

**Sab kuch ek flow mein** — an offline-first personal productivity Android app built with Flutter.

Single user, no login, no paid services, 100% local SQLite storage (Drift).

## Download APK

Go to the [**Releases**](../../releases) tab on GitHub and download:
- **`app-arm64-v8a-release.apk`** (recommended for almost all modern Android phones)
- **`app-armeabi-v7a-release.apk`** (older 32-bit Android phones)

### Install on Android
1. Download the `.apk` file onto your phone.
2. Open it from **Files / Downloads**.
3. If prompted, enable **Install unknown apps** for your browser or Files app.
4. Tap **Install**, then open **Flowly** and allow Notifications / Exact Alarms when prompted.

> Release builds are currently signed with the debug keystore in `android/app/build.gradle.kts` for easy direct sideloading (replace with your own upload keystore before publishing to Google Play).

## Features
1. **Today** — Greeting, active timer banner, today's spend, pending client payments, daily habits strip, today's tasks, meetings, reminders
2. **Tasks** — Priority, due date, subtasks, To do / Doing / Done board + list view, swipe complete/delete with Undo
3. **Reminders** — One-time and repeating (daily, weekly, monthly, yearly with month-end/leap-year clamping), snooze, exact alarms + reboot rescheduling
4. **Expenses & Income (Money)** — Categories, UPI/Cash/Card/Bank, bill photos, monthly budget with 80%/100% alerts, `fl_chart` donut & 6-month bar charts, monthly PDF & CSV reports
5. **Notes** — Folders, tags, privacy-safe search, checklists, voice notes (`record` + `audioplayers`), lockable notes (`local_auth`)
6. **Meetings** — Calendar view, meeting links, early alerts, notes & action items that convert to tasks
7. **Clients & Projects** — Contact info, status, deadlines, payments received/pending synced to Money, GST-ready PDF invoices
8. **Lead Tracker** — Business name, phone, website yes/no, 7 statuses, follow-up guard (`Not interested` disables follow-ups), manual prefilled WhatsApp launcher
9. **Time Tracker** — Persistent start/stop timer per project + manual logs & project totals
10. **Subscriptions** — Domain, hosting, SSL, and SaaS renewal countdowns & alerts
11. **Habits & Goals** — Daily streaks, 7-day grid, monthly income target
12. **Quick Add** — Rule-based Hinglish & English parser (e.g. `"kal 5 baje client call"`, `"200 chai"`) with live preview before saving
13. **Settings & Backup** — Light/dark/system theme, biometric/PIN App Lock, full `.flowly` ZIP backup/restore (DB + bill photos + voice notes), CSV export

## Tech Stack
- **Flutter** 3.50.0 (Dart 3.14.0, `material_ui`, Plus Jakarta Sans bundled offline)
- **State:** `flutter_riverpod`
- **Navigation:** `go_router`
- **Database:** `drift` (SQLite, 20 tables, integer paise currency storage)
- **Notifications:** `flutter_local_notifications` (exact alarms + boot receiver)
- **Auth / Charts / PDF:** `local_auth`, `fl_chart`, `pdf`, `share_plus`

## Run Locally
```bash
flutter pub get
dart run build_runner build
flutter test
flutter run
```

To rebuild compact release APKs:
```bash
flutter build apk --release --split-per-abi
```
