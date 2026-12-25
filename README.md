# Flowly

**Sab kuch ek flow mein** — an open-source, offline-first personal productivity Android app built with Flutter.

[![Build & Release APK](https://github.com/op9379519-dev/flowly/actions/workflows/build-apk.yml/badge.svg)](https://github.com/op9379519-dev/flowly/actions/workflows/build-apk.yml)
[![Latest Release](https://img.shields.io/github/v/release/op9379519-dev/flowly?color=6C5CE7)](https://github.com/op9379519-dev/flowly/releases/latest)
[![License: MIT](https://img.shields.io/badge/License-MIT-00D1B2.svg)](LICENSE)
![Platform: Android](https://img.shields.io/badge/Platform-Android-3DDC84)
![Flutter](https://img.shields.io/badge/Flutter-3.50-02569B)

Single user, no login, no ads, no paid services, 100% local SQLite storage with Drift.

## Download APK

Grab the latest build from [**GitHub Releases**](https://github.com/op9379519-dev/flowly/releases/latest):

- [**`app-arm64-v8a-release.apk`**](https://github.com/op9379519-dev/flowly/releases/download/v1.0.3/app-arm64-v8a-release.apk) — Recommended for most modern Android phones (25 MB)
- [**`app-armeabi-v7a-release.apk`**](https://github.com/op9379519-dev/flowly/releases/download/v1.0.3/app-armeabi-v7a-release.apk) — Older 32-bit Android phones (23 MB)
- [**`app-x86_64-release.apk`**](https://github.com/op9379519-dev/flowly/releases/download/v1.0.3/app-x86_64-release.apk) — Emulators / Chromebooks (26 MB)

### Install & Update on Android
1. Download `app-arm64-v8a-release.apk` onto your phone.
2. Open it from **Files / Downloads**, allow **Install unknown apps** if prompted, and tap **Install**.
3. Open **Flowly** and allow **Notifications** & **Alarms & reminders** when prompted.
4. **Automatic In-Place Updates (v1.0.3+):** All releases starting from `v1.0.3` are signed with a single permanent release keystore. When a newer GitHub Release is published, Flowly alerts you on startup, downloads the matching APK for your device ABI, and updates in-place **without uninstalling or deleting your data**.

> Upgrading from `v1.0.1` / `v1.0.2` to `v1.0.3` only: export a `.flowly` backup in **Settings → Export Full Backup** first, install `v1.0.3`, then tap **Import Backup File**.

## Features
1. **Today** — Greeting, active timer banner, today's spend, pending client payments, daily habits strip, today's tasks, meetings, reminders
2. **Tasks** — Priority, due date, subtasks, To do / Doing / Done board + list view, swipe complete/delete with Undo
3. **Reminders** — One-time and repeating (daily, weekly, monthly, yearly with month-end/leap-year clamping), snooze, exact alarms + reboot rescheduling
4. **Expenses & Income (Money)** — Categories, UPI/Cash/Card/Bank, bill photos & file attachments (PDF, docs, spreadsheets, etc.), monthly budget with 80%/100% alerts, `fl_chart` donut & 6-month bar charts, monthly PDF & CSV reports
5. **Notes** — Folders, tags, privacy-safe search, checklists, voice notes (`record` + `audioplayers`), lockable notes (`local_auth`)
6. **Meetings** — Calendar view, meeting links, early alerts, notes & action items that convert to tasks
7. **Clients & Projects** — Contact info, status, deadlines, payments received/pending synced to Money, GST-ready PDF invoices
8. **Lead Tracker** — Business name, phone, website yes/no, 7 statuses, follow-up guard (`Not interested` disables follow-ups), manual prefilled WhatsApp launcher
9. **Time Tracker** — Persistent start/stop timer per project + manual logs & project totals
10. **Subscriptions** — Domain, hosting, SSL, and SaaS renewal countdowns & alerts
11. **Habits & Goals** — Daily streaks, 7-day grid, monthly income target
12. **Quick Add** — Rule-based Hinglish & English parser (e.g. `"kal 5 baje client call"`, `"200 chai"`) with live preview before saving
13. **Settings, Backup & Updates** — Light/dark/system theme, biometric/PIN App Lock, full `.flowly` ZIP backup/restore (DB + bill photos + voice notes), CSV export, automatic in-app GitHub Release update checker & installer

## Tech Stack
- **Flutter** 3.50.0 (Dart 3.14.0, `material_ui`, bundled offline Plus Jakarta Sans)
- **State:** `flutter_riverpod`
- **Navigation:** `go_router`
- **Database:** `drift` (SQLite, 20 tables, integer paise currency math)
- **Notifications:** `flutter_local_notifications` (exact alarms + boot receiver + `res/raw/keep.xml`)
- **Security / Charts / PDF:** `local_auth`, `fl_chart`, `pdf`, `share_plus`

## Run Locally
```bash
git clone https://github.com/op9379519-dev/flowly.git
cd flowly
flutter pub get
dart run build_runner build
flutter analyze
flutter test
flutter run
```

To build compact split release APKs:
```bash
flutter build apk --release --split-per-abi
```

## Contributing
Issues, bug reports (please include phone model & Android version), and pull requests are welcome! Feel free to fork the repo and open a PR with tests.

## License
Released under the [MIT License](LICENSE).
