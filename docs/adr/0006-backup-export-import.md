# 0006 Backup: export and import of app data

Status: accepted (EIS-104), routes default open for the owner to confirm

## Context

All data lives only on the phone (ADR 0001). A reinstall with another
signing key or a new phone wipes it. The database is excluded from Android Auto Backup
(ADR 0005, EIS-111), because it holds health data and GPS routes. This
export is therefore the only backup path.

## Decision

- One JSON file `eisn-backup-<date>.json`, written through the system save
  dialog and read through the system open dialog (`file_picker`). No
  storage permission, no network, nothing leaves the phone by itself.
- Its own format version (`formatVersion`, now 1), independent from the
  Drift schema version. Adding a field keeps the version, readers ignore
  unknown fields. A new value of a stored name (session kind, outcome,
  pain level) is a change: an older reader refuses the file, so the
  version is raised when such a value is added. Changing or removing a field raises it and needs a
  reader for the old version. A file with a higher version is refused with
  a message to update the app.
- Content: training sessions, training logs, morning routine checks,
  settings, run records and, optionally, run route points.
  Not included: calendar events and `calendar.*` settings (EIS-19). They
  hold ids of this phone's calendar and would point at nothing on another
  phone. A restore leaves them as they are.
- Restore replaces the data. The file is read and checked completely
  (types, duplicates, references) before the database is touched, then
  deleted and re-inserted in one transaction. A bad, damaged or newer file
  changes nothing.
- The user sees a warning that the file holds health data before saving,
  and what the file holds (date, counts) before a restore replaces data.

## GPS routes

Routes are the largest part of the file: about 130 bytes per fix as JSON,
so a 30 minute run with one fix a second is roughly 230 kB, a year of
three runs a week roughly 35 MB. The whole file is built in memory and
passed through one platform call, which is fine at that size.

Decision: routes are **included by default** and the user can untick them
on the settings screen. Reason: the export is the only backup of the
routes. When they are left out, the runs are marked as having no route
(`routeDeletedAt`), so the restored app does not promise a map it does not
have. A restore of a file without routes removes the routes now on the
phone, and the confirmation dialog says so.

Open for the owner: if the default should be "off", or if the files get
too large in practice, switch to a compressed file (gzip) or to routes in
a separate file. Both fit the versioned format.

## Consequences

- The file is unencrypted health data. Encryption with a passphrase is a
  possible later step.
- Restore keeps the ids of the file, so run and session links stay valid.
