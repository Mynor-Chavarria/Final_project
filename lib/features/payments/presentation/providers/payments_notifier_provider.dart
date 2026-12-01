import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/payment_kind.dart';
import '../notifiers/payment_form_notifier.dart';
import '../notifiers/payments_notifier.dart';
import '../state/payment_form_state.dart';
import '../state/payments_state.dart';

final paymentsNotifierProvider =
    NotifierProvider<PaymentsNotifier, PaymentsState>(PaymentsNotifier.new);

final paymentFormNotifierProvider = NotifierProvider.autoDispose
    .family<PaymentFormNotifier, PaymentFormState, PaymentKind>(
      PaymentFormNotifier.new,
    );
