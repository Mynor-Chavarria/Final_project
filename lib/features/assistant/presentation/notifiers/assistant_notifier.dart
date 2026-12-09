import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/presentation/providers/locale_provider.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/security/biometric_providers.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../domain/assistant_models.dart';
import '../providers/assistant_providers.dart';
import '../state/assistant_state.dart';

class AssistantNotifier extends Notifier<AssistantState> {
  @override
  AssistantState build() {
    // Reinicia la conversación al cambiar de usuario.
    ref.watch(authNotifierProvider.select((s) => s.session?.uid));
    return const AssistantState();
  }

  Future<void> send(String text) async {
    final message = text.trim();
    if (message.isEmpty || state.isSending) return;

    final history = state.messages;
    state = state.copyWith(
      isSending: true,
      messages: [...history, ChatMessage(role: ChatRole.user, text: message)],
    );

    try {
      final reply = await ref
          .read(assistantApiProvider)
          .chat(
            message,
            history,
            languageCode: ref.read(appLanguageCodeProvider),
          );
      state = state.copyWith(
        isSending: false,
        messages: [
          ...state.messages,
          ChatMessage(
            role: ChatRole.assistant,
            text: reply.reply,
            actions: reply.pendingActions,
          ),
        ],
        actionStatus: {
          ...state.actionStatus,
          for (final a in reply.pendingActions) a.id: ActionStatus.pending,
        },
      );
    } catch (error) {
      // 503 = el proveedor de IA está saturado: el backend envía un mensaje claro en el idioma del usuario.
      // En cualquier otro fallo, un texto vacío con isError se muestra localizado en la vista.
      final busyMessage =
          error is AppException && error.error.statusCode == 503
              ? error.error.message
              : '';
      state = state.copyWith(
        isSending: false,
        messages: [
          ...state.messages,
          ChatMessage(
            role: ChatRole.assistant,
            text: busyMessage,
            isError: true,
          ),
        ],
      );
    }
  }

  /// Pide biometría y solo entonces aprueba la acción en el backend.
  Future<void> approve(PendingAction action, String biometricReason) async {
    if (state.actionStatus[action.id] != ActionStatus.pending) return;
    _setStatus(action.id, ActionStatus.processing);

    final confirmed = await ref
        .read(biometricAuthenticatorProvider)
        .authenticate(biometricReason);
    if (!confirmed) {
      _setStatus(action.id, ActionStatus.pending, error: 'biometric');
      return;
    }

    try {
      await ref.read(assistantApiProvider).approve(action.id);
      _setStatus(action.id, ActionStatus.executed);
    } on AppException catch (error) {
      _setStatus(action.id, ActionStatus.failed, error: error.error.message);
    } catch (_) {
      _setStatus(action.id, ActionStatus.failed, error: 'unknown');
    }
  }

  Future<void> reject(PendingAction action) async {
    if (state.actionStatus[action.id] != ActionStatus.pending) return;
    _setStatus(action.id, ActionStatus.processing);
    try {
      await ref.read(assistantApiProvider).reject(action.id);
      _setStatus(action.id, ActionStatus.rejected);
    } catch (_) {
      _setStatus(action.id, ActionStatus.pending, error: 'unknown');
    }
  }

  void _setStatus(String id, ActionStatus status, {String? error}) {
    final errors = {...state.actionErrors}..remove(id);
    if (error != null) errors[id] = error;
    state = state.copyWith(
      actionStatus: {...state.actionStatus, id: status},
      actionErrors: errors,
    );
  }
}
