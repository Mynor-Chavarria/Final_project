import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/backend_client_provider.dart';
import '../../data/assistant_api.dart';
import '../notifiers/assistant_notifier.dart';
import '../state/assistant_state.dart';

final assistantApiProvider = Provider<AssistantApi>((ref) {
  return AssistantApiImpl(ref.watch(backendClientProvider));
});

final assistantNotifierProvider =
    NotifierProvider<AssistantNotifier, AssistantState>(AssistantNotifier.new);
