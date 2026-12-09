import 'package:banca_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/assistant_models.dart';
import '../providers/assistant_providers.dart';
import '../widgets/pending_action_card.dart';

class AssistantView extends ConsumerStatefulWidget {
  const AssistantView({super.key});

  @override
  ConsumerState<AssistantView> createState() => _AssistantViewState();
}

class _AssistantViewState extends ConsumerState<AssistantView> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send() {
    final text = _controller.text;
    if (text.trim().isEmpty) return;
    _controller.clear();
    ref.read(assistantNotifierProvider.notifier).send(text);
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(assistantNotifierProvider);
    ref.listen(assistantNotifierProvider, (_, __) => _scrollToEnd());

    return Column(
      children: [
        Expanded(
          child: ListView(
            controller: _scroll,
            padding: const EdgeInsets.all(16),
            children: [
              _Bubble(role: ChatRole.assistant, text: l10n.assistantWelcome),
              for (final message in state.messages)
                _Bubble(
                  role: message.role,
                  text:
                      message.isError && message.text.isEmpty
                          ? l10n.assistantError
                          : message.text,
                  isError: message.isError,
                  actions: [
                    for (final action in message.actions)
                      PendingActionCard(
                        key: ValueKey(action.id),
                        action: action,
                        status:
                            state.actionStatus[action.id] ??
                            ActionStatus.pending,
                        error: state.actionErrors[action.id],
                        onConfirm:
                            () => ref
                                .read(assistantNotifierProvider.notifier)
                                .approve(action, l10n.biometricReason),
                        onReject:
                            () => ref
                                .read(assistantNotifierProvider.notifier)
                                .reject(action),
                      ),
                  ],
                ),
              if (state.isSending)
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: EdgeInsets.all(8),
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                ),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    minLines: 1,
                    maxLines: 4,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _send(),
                    decoration: InputDecoration(
                      hintText: l10n.assistantHint,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: state.isSending ? null : _send,
                  icon: const Icon(Icons.send),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.role,
    required this.text,
    this.actions = const [],
    this.isError = false,
  });

  final ChatRole role;
  final String text;
  final List<Widget> actions;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final isUser = role == ChatRole.user;
    final scheme = Theme.of(context).colorScheme;
    final background =
        isUser
            ? scheme.primary
            : isError
            ? scheme.errorContainer
            : scheme.primaryContainer;
    final foreground = isUser ? scheme.onPrimary : AppColors.onSurface;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.85,
        ),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (text.isNotEmpty)
                Text(text, style: TextStyle(color: foreground)),
              ...actions,
            ],
          ),
        ),
      ),
    );
  }
}
