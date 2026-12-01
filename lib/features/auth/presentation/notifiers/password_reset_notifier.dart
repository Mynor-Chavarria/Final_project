import 'package:banca_app/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_error.dart';
import '../../../../core/errors/app_exception.dart';
import '../providers/auth_providers.dart';
import '../state/password_reset_state.dart';

class PasswordResetNotifier extends AutoDisposeNotifier<PasswordResetState> {
  @override
  PasswordResetState build() => const PasswordResetState();

  Future<void> send({
    required String email,
    required AppLocalizations l10n,
  }) async {
    if (state.isSending) return;

    final value = email.trim();
    if (value.isEmpty) {
      state = state.copyWith(errorMessage: l10n.emailRequired);
      return;
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value)) {
      state = state.copyWith(errorMessage: l10n.emailInvalid);
      return;
    }

    state = state.copyWith(isSending: true, errorMessage: null);

    try {
      await ref.read(sendPasswordResetUseCaseProvider)(email: value);
      state = state.copyWith(isSending: false, sent: true);
    } on AppException catch (error) {
      // Solo se muestran los errores que ayudan al usuario; el resto, un mensaje genérico.
      final helpful = {
        AppErrorType.badRequest,
        AppErrorType.timeout,
        AppErrorType.noConnection,
      }.contains(error.error.type);
      state = state.copyWith(
        isSending: false,
        errorMessage: helpful ? error.error.message : l10n.forgotPasswordFailed,
      );
    } catch (_) {
      state = state.copyWith(
        isSending: false,
        errorMessage: l10n.forgotPasswordFailed,
      );
    }
  }
}
