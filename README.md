# Duly

A minimalist monochrome task reminder app built with Flutter and Android local notifications.

## Features

- **Minimalist monochrome design** — Paper off-white light mode and obsidian dark mode with a quick theme toggle.
- **Due date & time reminders** — Quick schedule presets (`In 1 hour`, `Today 18:00`, `Tomorrow 09:00`, `Next Mon`), custom date & time pickers, and per-task notification toggle.
- **Reliable local notifications** — Timezone-aware Android scheduling (`flutter_local_notifications` + `flutter_timezone`), Android 13+ permission prompt, `inexactAllowWhileIdle` fallback when exact alarms aren't granted, and boot rescheduling receivers.
- **Fast task management** — Filter tabs (`Today`, `Upcoming`, `All`, `Done`), grouped overdue/today/upcoming/anytime sections, swipe-right to complete/restore, swipe-left to delete with Undo, and `Clear all` in Done.
- **Local persistence** — Tasks and theme preference saved offline via `SharedPreferences`.

## Download & Install (Android)

Download the APK matching your device and tap it to install (allow **Install unknown apps** when prompted, then allow notification permission so reminders fire on time):

- **Modern Android phones (recommended):** [duly-v1.0.0-arm64-v8a.apk](https://github.com/Jeremiah2003/duly/raw/releases/duly-v1.0.0-arm64-v8a.apk) (18.5 MB)
- **Older 32-bit Android phones:** [duly-v1.0.0-armeabi-v7a.apk](https://github.com/Jeremiah2003/duly/raw/releases/duly-v1.0.0-armeabi-v7a.apk) (16.2 MB)
- **Emulators / x86 devices:** [duly-v1.0.0-x86_64.apk](https://github.com/Jeremiah2003/duly/raw/releases/duly-v1.0.0-x86_64.apk) (19.8 MB)

## Build from Source

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```
