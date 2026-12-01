import 'package:banca_app/l10n/app_localizations.dart';
import 'package:intl/intl.dart';

import '../../../dashboard/domain/entities/dashboard_entity.dart';
import '../../domain/entities/transfer_kind.dart';

/// Solo dígitos: los números de cuenta pueden escribirse con espacios o guiones.
String digitsOf(String value) => value.replaceAll(RegExp(r'\D'), '');

String formatMoney(String currency, double amount) {
  final symbol = currency == 'USD' ? r'$' : 'Q';
  return '$symbol ${NumberFormat('#,##0.00', 'en_US').format(amount)}';
}

/// Acepta "425.50" o "425,50".
double? parseAmount(String text) {
  return double.tryParse(text.trim().replaceAll(',', '.'));
}

String accountName(AppLocalizations l10n, DashboardEntity account) {
  return switch (account.accountName) {
    'accountMonetary' => l10n.accountMonetary,
    'accountSaving' => l10n.accountSaving,
    final other => other,
  };
}

/// Ej.: "Cuenta Monetaria · 0101 2233 4455 6677".
String accountTitle(AppLocalizations l10n, DashboardEntity account) {
  return '${accountName(l10n, account)} · ${account.accountNumber}';
}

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
