enum ChatRole { user, assistant }

class PendingAction {
  const PendingAction({
    required this.id,
    required this.kind,
    required this.summary,
    required this.expiresAt,
  });

  factory PendingAction.fromJson(Map<String, dynamic> json) {
    return PendingAction(
      id: json['id'] as String,
      kind: json['kind'] as String,
      summary: json['summary'] as String,
      expiresAt: DateTime.parse(json['expiresAt'] as String),
    );
  }

  final String id;
  final String kind;
  final String summary;
  final DateTime expiresAt;

  bool get isExpired => DateTime.now().isAfter(expiresAt);
}

enum ActionStatus { pending, processing, executed, rejected, failed }

class ChatMessage {
  const ChatMessage({
    required this.role,
    required this.text,
    this.actions = const [],
    this.isError = false,
  });

  final ChatRole role;
  final String text;
  final List<PendingAction> actions;
  final bool isError;
}

class ChatReply {
  const ChatReply({required this.reply, required this.pendingActions});

  factory ChatReply.fromJson(Map<String, dynamic> json) {
    return ChatReply(
      reply: json['reply'] as String? ?? '',
      pendingActions: (json['pendingActions'] as List<dynamic>? ?? [])
          .map((e) => PendingAction.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
    );
  }

  final String reply;
  final List<PendingAction> pendingActions;
}
