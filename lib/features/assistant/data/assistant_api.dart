import '../../../core/network/network.dart';
import '../domain/assistant_models.dart';

abstract class AssistantApi {
  /// [languageCode] es el idioma elegido en la app (`es` o `en`): el agente responde en él.
  Future<ChatReply> chat(
    String message,
    List<ChatMessage> history, {
    required String languageCode,
  });
  Future<void> approve(String actionId);
  Future<void> reject(String actionId);
}

class AssistantApiImpl implements AssistantApi {
  const AssistantApiImpl(this._client);

  final AppHttpClient _client;

  @override
  Future<ChatReply> chat(
    String message,
    List<ChatMessage> history, {
    required String languageCode,
  }) async {
    final valid = history.where((m) => !m.isError).toList();
    final recent = valid.length > 20 ? valid.sublist(valid.length - 20) : valid;
    final response = await _client.post<Map<String, dynamic>>(
      '/chat',
      data: {
        'message': message,
        'locale': languageCode,
        'history': [
          for (final m in recent)
            {
              'role': m.role == ChatRole.user ? 'user' : 'assistant',
              'text': m.text,
            },
        ],
      },
    );
    return ChatReply.fromJson(response.data!);
  }

  @override
  Future<void> approve(String actionId) async {
    await _client.post<Map<String, dynamic>>('/actions/$actionId/approve');
  }

  @override
  Future<void> reject(String actionId) async {
    await _client.post<Map<String, dynamic>>('/actions/$actionId/reject');
  }
}
