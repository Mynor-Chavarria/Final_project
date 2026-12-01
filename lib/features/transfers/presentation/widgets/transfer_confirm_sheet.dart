import 'package:banca_app/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/operation_confirm_sheet.dart';
import '../../domain/entities/transfer_kind.dart';
import '../providers/transfers_notifier_provider.dart';
import 'transfer_formatters.dart';

/// Resumen de la transferencia con el botón que pide biometría y la ejecuta.
class TransferConfirmSheet extends ConsumerWidget {
  const TransferConfirmSheet({
    required this.kind,
    required this.rows,
    required this.onConfirm,
    super.key,
  });

  final TransferKind kind;

  /// Pares etiqueta / valor del resumen.
  final List<(String, String)> rows;

  /// Devuelve `true` si la transferencia se ejecutó.
  final Future<bool> Function() onConfirm;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(transferFormNotifierProvider(kind));

    return OperationConfirmSheet(
      title: l10n.transferConfirmTitle,
      rows: rows,
      isSubmitting: state.isSubmitting,
      errorText:
          state.submitError == null
              ? null
              : transferErrorText(l10n, state.submitError),
      confirmLabel: l10n.transferConfirmAction,
      cancelLabel: l10n.cancel,
      onConfirm: onConfirm,
    );
  }
}
