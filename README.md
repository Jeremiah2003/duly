# Duly

A minimalist monochrome task reminder app built with Flutter and Android local notifications.

## Features

- **Minimalist monochrome design** — Paper off-white light mode and obsidian dark mode with a quick theme toggle.
- **Due date & time reminders** — Quick schedule presets (`In 1 hour`, `Today 18:00`, `Tomorrow 09:00`, `Next Mon`), custom date & time pickers, and per-task notification toggle.
- **Reliable local notifications** — Timezone-aware Android scheduling (`flutter_local_notifications` + `flutter_timezone`), Android 13+ permission prompt, `inexactAllowWhileIdle` fallback when exact alarms aren't granted, and boot rescheduling receivers.
- **Fast task management** — Filter tabs (`Today`, `Upcoming`, `All`, `Done`), grouped overdue/today/upcoming/anytime sections, swipe-right to complete/restore, swipe-left to delete with Undo, and `Clear all` in Done.
- **Local persistence** — Tasks and theme preference saved offline via `SharedPreferences`.

## Download & Install (Android)

Open the latest release on the **Releases** page, download `duly-v1.0.0.apk`, and tap it on your Android device to install (allow **Install unknown apps** when prompted).

## Build from Source

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```
