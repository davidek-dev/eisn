import 'package:material_ui/material_ui.dart';

import '../../../core/design/components/eisn_dialog.dart';
import '../../../l10n/app_localizations.dart';
import '../data/location_access.dart';

/// Makes sure a run may use the location, explaining before the system
/// dialog appears. Returns true when the run can start now.
///
/// Fine location while the app is in use is the only permission asked for.
/// Cases the app cannot fix itself (denied for good, location switched
/// off) explain what to do and open the right settings page.
Future<bool> ensureLocationForRun(
  BuildContext context,
  LocationAccess access,
) async {
  final l10n = AppLocalizations.of(context);
  var status = await access.status();
  if (status == LocationAccessStatus.granted) {
    await access.requestNotifications();
    return true;
  }

  if (status == LocationAccessStatus.denied) {
    if (!context.mounted) return false;
    final ok = await showEisnDialog(
      context: context,
      title: l10n.runLocationTitle,
      body: l10n.runLocationRationale,
      confirmLabel: l10n.runLocationContinue,
      cancelLabel: l10n.runLocationNotNow,
    );
    if (ok != true) return false;
    status = await access.request();
    if (status == LocationAccessStatus.granted) {
      await access.requestNotifications();
      return true;
    }
  }

  if (!context.mounted) return false;
  switch (status) {
    case LocationAccessStatus.granted:
      return true;
    case LocationAccessStatus.denied:
      // Dismissed in the system dialog: the user can try again later.
      return false;
    case LocationAccessStatus.deniedForever:
      final ok = await showEisnDialog(
        context: context,
        title: l10n.runLocationDeniedTitle,
        body: l10n.runLocationDeniedBody,
        confirmLabel: l10n.runLocationOpenSettings,
        cancelLabel: l10n.runLocationNotNow,
      );
      if (ok == true) await access.openAppSettings();
      return false;
    case LocationAccessStatus.serviceOff:
      final ok = await showEisnDialog(
        context: context,
        title: l10n.runLocationServiceOffTitle,
        body: l10n.runLocationServiceOffBody,
        confirmLabel: l10n.runLocationOpenSettings,
        cancelLabel: l10n.runLocationNotNow,
      );
      if (ok == true) await access.openLocationSettings();
      return false;
  }
}
