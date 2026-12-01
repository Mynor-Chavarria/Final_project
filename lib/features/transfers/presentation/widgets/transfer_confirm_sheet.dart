import 'package:banca_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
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

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.transferConfirmTitle,
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            for (final (label, value) in rows)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: AppColors.outline),
                    ),
                    Text(value, style: Theme.of(context).textTheme.bodyLarge),
                  ],
                ),
              ),
            if (state.submitError != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  transferErrorText(l10n, state.submitError),
                  style: const TextStyle(color: AppColors.error),
                ),
              ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed:
                        state.isSubmitting
                            ? null
                            : () => Navigator.of(context).pop(false),
                    child: Text(l10n.cancel),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed:
                        state.isSubmitting
                            ? null
                            : () async {
                              final navigator = Navigator.of(context);
                              if (await onConfirm()) navigator.pop(true);
                            },
                    child:
                        state.isSubmitting
                            ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                            : Text(l10n.transferConfirmAction),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
