import '../../domain/entities/account_lookup_entity.dart';
import '../../domain/entities/bank_entity.dart';
import '../../domain/entities/favorite_entity.dart';
import '../../domain/entities/transfer_receipt_entity.dart';

class TransferFormState {
  const TransferFormState({
    required this.requestId,
    this.isLoadingData = false,
    this.loadFailed = false,
    this.banks = const [],
    this.favorites = const [],
    this.isLookingUp = false,
    this.lookup,
    this.lookupError,
    this.isSubmitting = false,
    this.submitError,
    this.receipt,
  });

  /// Se mantiene mientras el formulario siga abierto: reintentar tras un fallo de red no duplica la transferencia.
  final String requestId;
  final bool isLoadingData;
  final bool loadFailed;
  final List<BankEntity> banks;
  final List<FavoriteEntity> favorites;
  final bool isLookingUp;
  final AccountLookupEntity? lookup;
  final String? lookupError;
  final bool isSubmitting;

  /// Mensaje del backend, `biometric` o `unknown`.
  final String? submitError;
  final TransferReceiptEntity? receipt;

  TransferFormState copyWith({
    bool? isLoadingData,
    bool? loadFailed,
    List<BankEntity>? banks,
    List<FavoriteEntity>? favorites,
    bool? isLookingUp,
    Object? lookup = _noChange,
    Object? lookupError = _noChange,
    bool? isSubmitting,
    Object? submitError = _noChange,
    Object? receipt = _noChange,
  }) {
    return TransferFormState(
      requestId: requestId,
      isLoadingData: isLoadingData ?? this.isLoadingData,
      loadFailed: loadFailed ?? this.loadFailed,
      banks: banks ?? this.banks,
      favorites: favorites ?? this.favorites,
      isLookingUp: isLookingUp ?? this.isLookingUp,
      lookup:
          identical(lookup, _noChange)
              ? this.lookup
              : lookup as AccountLookupEntity?,
      lookupError:
          identical(lookupError, _noChange)
              ? this.lookupError
              : lookupError as String?,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      submitError:
          identical(submitError, _noChange)
              ? this.submitError
              : submitError as String?,
      receipt:
          identical(receipt, _noChange)
              ? this.receipt
              : receipt as TransferReceiptEntity?,
    );
  }
}

const _noChange = Object();
