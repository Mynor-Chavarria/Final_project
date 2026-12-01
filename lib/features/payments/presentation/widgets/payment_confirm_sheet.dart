import 'package:banca_app/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/operation_confirm_sheet.dart';
import '../../domain/entities/payment_kind.dart';
import '../providers/payments_notifier_provider.dart';

/// Resumen del pago con el botón que pide biometría y lo ejecuta.
class PaymentConfirmSheet extends ConsumerWidget {
  const PaymentConfirmSheet({
    required this.kind,
    required this.rows,
    required this.onConfirm,
    super.key,
  });

  final PaymentKind kind;

  /// Pares etiqueta / valor del resumen.
  final List<(String, String)> rows;

  /// Devuelve `true` si el pago se ejecutó.
  final Future<bool> Function() onConfirm;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(paymentFormNotifierProvider(kind));

    return OperationConfirmSheet(
      title: l10n.paymentConfirmTitle,
      rows: rows,
      isSubmitting: state.isSubmitting,
      errorText: switch (state.submitError) {
        null => null,
        'unknown' => l10n.actionFailed,
        'biometric' => l10n.biometricFailed,
        final message => message,
      },
      confirmLabel: l10n.transferConfirmAction,
      cancelLabel: l10n.cancel,
      onConfirm: onConfirm,
    );
  }
}
