import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Hoja inferior de confirmación: resumen de la operación y botón que la ejecuta.
/// No conoce el tipo de operación: quien la usa le pasa el estado de envío y el error.
class OperationConfirmSheet extends StatelessWidget {
  const OperationConfirmSheet({
    required this.title,
    required this.rows,
    required this.isSubmitting,
    required this.confirmLabel,
    required this.cancelLabel,
    required this.onConfirm,
    this.errorText,
    super.key,
  });

  final String title;

  /// Pares etiqueta / valor del resumen.
  final List<(String, String)> rows;
  final bool isSubmitting;
  final String confirmLabel;
  final String cancelLabel;
  final String? errorText;

  /// Devuelve `true` si la operación se ejecutó; entonces la hoja se cierra con `true`.
  final Future<bool> Function() onConfirm;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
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
            if (errorText != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  errorText!,
                  style: const TextStyle(color: AppColors.error),
                ),
              ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed:
                        isSubmitting
                            ? null
                            : () => Navigator.of(context).pop(false),
                    child: Text(cancelLabel),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed:
                        isSubmitting
                            ? null
                            : () async {
                              final navigator = Navigator.of(context);
                              if (await onConfirm()) navigator.pop(true);
                            },
                    child:
                        isSubmitting
                            ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                            : Text(confirmLabel),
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
