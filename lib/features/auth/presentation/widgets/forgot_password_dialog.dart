import 'package:banca_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../providers/auth_providers.dart';

/// Pide el correo y envía el enlace para restablecer la contraseña.
class ForgotPasswordDialog extends ConsumerStatefulWidget {
  const ForgotPasswordDialog({this.initialEmail = '', super.key});

  /// Se rellena con lo que el usuario ya escribió en el login.
  final String initialEmail;

  @override
  ConsumerState<ForgotPasswordDialog> createState() =>
      _ForgotPasswordDialogState();
}

class _ForgotPasswordDialogState extends ConsumerState<ForgotPasswordDialog> {
  late final TextEditingController _email;

  @override
  void initState() {
    super.initState();
    _email = TextEditingController(text: widget.initialEmail.trim());
  }

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _send(AppLocalizations l10n) {
    ref
        .read(passwordResetNotifierProvider.notifier)
        .send(email: _email.text, l10n: l10n);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(passwordResetNotifierProvider);

    return AlertDialog(
      title: Text(l10n.forgotPasswordTitle),
      content:
          state.sent
              ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.mark_email_read, color: AppColors.success),
                  const SizedBox(width: 12),
                  Expanded(child: Text(l10n.forgotPasswordSent)),
                ],
              )
              : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.forgotPasswordDescription),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _email,
                    enabled: !state.isSending,
                    autofocus: true,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.send,
                    autofillHints: const [AutofillHints.email],
                    onSubmitted: (_) => _send(l10n),
                    decoration: InputDecoration(
                      labelText: l10n.emailAddress,
                      border: const OutlineInputBorder(),
                      errorText: state.errorMessage,
                      errorMaxLines: 3,
                    ),
                  ),
                ],
              ),
      actions:
          state.sent
              ? [
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(l10n.accept),
                ),
              ]
              : [
                TextButton(
                  onPressed:
                      state.isSending
                          ? null
                          : () => Navigator.of(context).pop(),
                  child: Text(l10n.cancel),
                ),
                FilledButton(
                  onPressed: state.isSending ? null : () => _send(l10n),
                  child:
                      state.isSending
                          ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                          : Text(l10n.forgotPasswordSend),
                ),
              ],
    );
  }
}
