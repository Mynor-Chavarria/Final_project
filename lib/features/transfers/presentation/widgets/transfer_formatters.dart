import 'package:banca_app/l10n/app_localizations.dart';

import '../../domain/entities/transfer_kind.dart';

String destinationTypeLabel(
  AppLocalizations l10n,
  DestinationAccountType type,
) {
  return switch (type) {
    DestinationAccountType.monetaria => l10n.transferTypeMonetary,
    DestinationAccountType.ahorro => l10n.transferTypeSaving,
  };
}

/// Traduce el error del notifier (mensaje del backend, `biometric` o `unknown`).
String transferErrorText(AppLocalizations l10n, String? error) {
  return switch (error) {
    null || 'unknown' => l10n.actionFailed,
    'biometric' => l10n.biometricFailed,
    final message => message,
  };
}
