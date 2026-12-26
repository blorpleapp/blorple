import 'package:flutter/material.dart';

import '../../design_system/design_system.dart';
import '../../l10n/app_localizations.dart';
import '../../services/external_navigation_service.dart';
import '../../services/intent_action_service.dart';

/// Opens the Phone Control app, or its page on GitHub when it is not
/// installed. It is an app of its own because Google Play does not allow what
/// it does, so nothing in the Google Play build may lead here.
Future<void> openPhoneControl(BuildContext context) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final opened =
      await PlatformIntentActionService().openApp('app.blorple.control');
  if (opened != AppOpened.none || !context.mounted) return;
  if (!await showAppConfirm(
    context: context,
    title: l10n.phoneControlTitle,
    message: l10n.phoneControlAbout,
    confirmLabel: l10n.phoneControlGet,
    cancelLabel: l10n.cancel,
  )) {
    return;
  }
  try {
    await ExternalNavigationService().openHttpUrl(
      Uri.https(
        'github.com',
        '/blorpleapp/blorple/releases/tag/phone-control',
      ),
      trigger: 'phone_control_app',
    );
  } catch (error) {
    messenger.showSnackBar(SnackBar(content: Text('$error')));
  }
}
