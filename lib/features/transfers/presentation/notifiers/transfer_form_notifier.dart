import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/security/biometric_providers.dart';
import '../../domain/entities/transfer_kind.dart';
import '../../domain/entities/transfer_request_entity.dart';
import '../providers/transfers_providers.dart';
import '../state/transfer_form_state.dart';

class TransferFormNotifier
    extends AutoDisposeFamilyNotifier<TransferFormState, TransferKind> {
  @override
  TransferFormState build(TransferKind arg) {
    return TransferFormState(requestId: _newRequestId());
  }

  /// Carga el catálogo de bancos (ACH) y los favoritos (terceros y ACH).
  Future<void> load() async {
    if (arg == TransferKind.own || state.isLoadingData) return;
    state = state.copyWith(isLoadingData: true, loadFailed: false);

    try {
      final banks =
          arg == TransferKind.ach
              ? await ref.read(getBanksUseCaseProvider)()
              : state.banks;
      final favorites = await ref.read(getFavoritesUseCaseProvider)(arg);
      state = state.copyWith(
        isLoadingData: false,
        banks: banks,
        favorites: favorites,
      );
    } catch (_) {
      state = state.copyWith(isLoadingData: false, loadFailed: true);
    }
  }

  /// Valida una cuenta BAM de terceros y muestra su titular.
  Future<void> lookupAccount(String accountNumber) async {
    if (state.isLookingUp) return;
    state = state.copyWith(isLookingUp: true, lookup: null, lookupError: null);

    try {
      final lookup = await ref.read(lookupAccountUseCaseProvider)(
        accountNumber,
      );
      state = state.copyWith(isLookingUp: false, lookup: lookup);
    } on AppException catch (error) {
      state = state.copyWith(
        isLookingUp: false,
        lookupError: error.error.message,
      );
    } catch (_) {
      state = state.copyWith(isLookingUp: false, lookupError: 'unknown');
    }
  }

  void clearLookup() {
    if (state.lookup == null && state.lookupError == null) return;
    state = state.copyWith(lookup: null, lookupError: null);
  }

  Future<void> deleteFavorite(String favoriteId) async {
    try {
      await ref.read(deleteFavoriteUseCaseProvider)(favoriteId);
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

  /// Pide biometría y solo entonces envía la transferencia al backend.
  /// Devuelve `true` si se ejecutó.
  Future<bool> submit({
    required String biometricReason,
    required String fromAccountId,
    required double amount,
    String? note,
    String? toAccountId,
    String? accountNumber,
    String? bankId,
    String? holderName,
    DestinationAccountType? accountType,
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
      final receipt = await ref.read(createTransferUseCaseProvider)(
        TransferRequestEntity(
          requestId: state.requestId,
          kind: arg,
          fromAccountId: fromAccountId,
          amount: amount,
          note: note,
          toAccountId: toAccountId,
          accountNumber: accountNumber,
          bankId: bankId,
          holderName: holderName,
          accountType: accountType,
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
