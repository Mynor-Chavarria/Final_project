import 'package:banca_app/l10n/app_localizations.dart';

import '../../domain/entities/dashboard_entity.dart';

String accountName(AppLocalizations l10n, DashboardEntity account) {
  return switch (account.accountName) {
    'accountMonetary' => l10n.accountMonetary,
    'accountSaving' => l10n.accountSaving,
    final other => other,
  };
}

/// Ej.: "Cuenta Monetaria · 3344556677".
String accountTitle(AppLocalizations l10n, DashboardEntity account) {
  return '${accountName(l10n, account)} · ${account.accountNumber}';
}
