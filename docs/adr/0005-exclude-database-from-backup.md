# ADR 0005: Keep the database out of Android Auto Backup

- Status: accepted
- Date: 2026-12-21
- Issue: EIS-111

## Context

The drift database holds health data (training log, pain entries, weight,
sleep) and, since EIS-85, full GPS routes. Without backup rules Android
Auto Backup copies it to the owner's Google account. A route deleted on the
phone would stay in that backup until overwritten. This conflicts with
ADR 0001 (on-device first).

## Decision

- Exclude the database from cloud backup and from device-to-device
  transfer. `android:dataExtractionRules` (Android 12+) and
  `android:fullBackupContent` (older) point to
  `android/app/src/main/res/xml/`.
- The file is `app_flutter/eisn.sqlite` (drift_flutter default,
  `getApplicationDocumentsDirectory`). That directory is in the `root`
  domain, so the rules exclude `root/app_flutter`. The `database`, `file`
  and `sharedpref` domains are excluded as well, so a later store of
  health values cannot slip into a backup.
- The in-app export and import (EIS-104) is the backup path for the owner.
- `test/android_backup_rules_test.dart` parses the manifest and both rule
  files and fails if the database path is no longer excluded.

## Consequences

- After a reinstall or a new phone the app starts empty unless the owner
  imports an export.
- Anything new that must survive a restore has to be added to the export,
  not to the backup rules.
