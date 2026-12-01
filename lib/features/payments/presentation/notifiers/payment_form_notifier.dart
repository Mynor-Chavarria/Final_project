import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/security/biometric_providers.dart';
import '../../domain/entities/payment_kind.dart';
import '../../domain/entities/payment_request_entity.dart';
import '../providers/payments_providers.dart';
import '../state/payment_form_state.dart';

class PaymentFormNotifier
    extends AutoDisposeFamilyNotifier<PaymentFormState, PaymentKind> {
  @override
  PaymentFormState build(PaymentKind arg) {
    return PaymentFormState(requestId: _newRequestId());
  }

  /// Carga el catálogo de servicios u operadores y los favoritos del tipo de pago.
  Future<void> load() async {
    if (state.isLoadingData) return;
    state = state.copyWith(isLoadingData: true, loadFailed: false);

    try {
      final providers = await ref.read(getProvidersUseCaseProvider)(arg);
      final favorites = await ref.read(getPaymentFavoritesUseCaseProvider)(arg);
      state = state.copyWith(
        isLoadingData: false,
        providers: providers,
        favorites: favorites,
      );
    } catch (_) {
      state = state.copyWith(isLoadingData: false, loadFailed: true);
    }
  }

  Future<void> deleteFavorite(String favoriteId) async {
    try {
      await ref.read(deletePaymentFavoriteUseCaseProvider)(favoriteId);
      state = state.copyWith(
        favorites: [
          for (final favorite in state.favorites)
            if (favorite.id != favoriteId) favorite,
        ],
      );
    } catch (_) {
      // La lista no cambia si no se pudo eliminar.
    }
  }

  /// Pide biometría y solo entonces envía el pago al backend.
  /// Devuelve `true` si se ejecutó.
  Future<bool> submit({
    required String biometricReason,
    required String fromAccountId,
    required String providerId,
    required String reference,
    required double amount,
    String? favoriteAlias,
  }) async {
    if (state.isSubmitting) return false;
    state = state.copyWith(isSubmitting: true, submitError: null);

    final confirmed = await ref
        .read(biometricAuthenticatorProvider)
        .authenticate(biometricReason);
    if (!confirmed) {
      state = state.copyWith(isSubmitting: false, submitError: 'biometric');
      return false;
    }

    try {
      final receipt = await ref.read(createPaymentUseCaseProvider)(
        PaymentRequestEntity(
          requestId: state.requestId,
          kind: arg,
          fromAccountId: fromAccountId,
          providerId: providerId,
          reference: reference,
          amount: amount,
          favoriteAlias: favoriteAlias,
        ),
      );
      state = state.copyWith(isSubmitting: false, receipt: receipt);
      return true;
    } on AppException catch (error) {
      state = state.copyWith(
        isSubmitting: false,
        submitError: error.error.message,
      );
    } catch (_) {
      state = state.copyWith(isSubmitting: false, submitError: 'unknown');
    }
    return false;
  }

  static String _newRequestId() {
    final random = Random.secure();
    return List.generate(
      32,
      (_) => random.nextInt(16).toRadixString(16),
    ).join();
  }
}
