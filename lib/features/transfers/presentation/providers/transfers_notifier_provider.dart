import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/transfer_kind.dart';
import '../notifiers/transfer_form_notifier.dart';
import '../notifiers/transfers_notifier.dart';
import '../state/transfer_form_state.dart';
import '../state/transfers_state.dart';

final transfersNotifierProvider =
    NotifierProvider<TransfersNotifier, TransfersState>(TransfersNotifier.new);

final transferFormNotifierProvider = NotifierProvider.autoDispose
    .family<TransferFormNotifier, TransferFormState, TransferKind>(
      TransferFormNotifier.new,
    );
