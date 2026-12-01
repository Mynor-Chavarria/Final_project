import '../../domain/assistant_models.dart';

class AssistantState {
  const AssistantState({
    this.messages = const [],
    this.isSending = false,
    this.actionStatus = const {},
    this.actionErrors = const {},
  });

  final List<ChatMessage> messages;
  final bool isSending;
  final Map<String, ActionStatus> actionStatus;
  final Map<String, String> actionErrors;

  AssistantState copyWith({
    List<ChatMessage>? messages,
    bool? isSending,
    Map<String, ActionStatus>? actionStatus,
    Map<String, String>? actionErrors,
  }) {
    return AssistantState(
      messages: messages ?? this.messages,
      isSending: isSending ?? this.isSending,
      actionStatus: actionStatus ?? this.actionStatus,
      actionErrors: actionErrors ?? this.actionErrors,
    );
  }
}
