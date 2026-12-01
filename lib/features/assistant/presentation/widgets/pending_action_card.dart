import 'package:banca_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/assistant_models.dart';

class PendingActionCard extends StatelessWidget {
  const PendingActionCard({
    required this.action,
    required this.status,
    required this.error,
    required this.onConfirm,
    required this.onReject,
    super.key,
  });

  final PendingAction action;
  final ActionStatus status;
  final String? error;
  final VoidCallback onConfirm;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final expired = status == ActionStatus.pending && action.isExpired;
    final busy = status == ActionStatus.processing;
    final canAct = status == ActionStatus.pending && !expired;

    final (IconData icon, String title) = switch (action.kind) {
      'travel_notice' => (Icons.flight_takeoff, l10n.actionTravelNotice),
      'service_payment' => (Icons.receipt_long, l10n.actionServicePayment),
      'card_block' => (Icons.credit_card_off, l10n.actionCardBlock),
      _ => (Icons.swap_horiz, l10n.actionDeposit),
    };

    final (String? statusText, Color statusColor) = switch (status) {
      ActionStatus.executed => (l10n.actionExecuted, AppColors.success),
      ActionStatus.rejected => (l10n.actionRejected, AppColors.outline),
      ActionStatus.failed => (_errorText(l10n), AppColors.error),
      _ when expired => (l10n.actionExpired, AppColors.error),
      ActionStatus.pending when error != null => (
        _errorText(l10n),
        AppColors.error,
      ),
      _ => (null, AppColors.outline),
    };

    return Card(
      margin: const EdgeInsets.only(top: 8),
      elevation: 0,
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Text(title, style: theme.textTheme.titleSmall),
              ],
            ),
            const SizedBox(height: 8),
            Text(action.summary, style: theme.textTheme.bodyMedium),
            if (statusText != null) ...[
              const SizedBox(height: 8),
              Text(
                statusText,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: statusColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            if (canAct || busy) ...[
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: busy ? null : onReject,
                    child: Text(l10n.rejectAction),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: busy ? null : onConfirm,
                    icon: const Icon(Icons.fingerprint),
                    label: Text(l10n.confirmWithBiometrics),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _errorText(AppLocalizations l10n) {
    return switch (error) {
      null || 'unknown' => l10n.actionFailed,
      'biometric' => l10n.biometricFailed,
      final message => message,
    };
  }
}
