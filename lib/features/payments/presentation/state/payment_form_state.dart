import '../../domain/entities/payment_favorite_entity.dart';
import '../../domain/entities/payment_receipt_entity.dart';
import '../../domain/entities/service_provider_entity.dart';

class PaymentFormState {
  const PaymentFormState({
    required this.requestId,
    this.isLoadingData = false,
    this.loadFailed = false,
    this.providers = const [],
    this.favorites = const [],
    this.isSubmitting = false,
    this.submitError,
    this.receipt,
  });

  /// Se mantiene mientras el formulario siga abierto: reintentar tras un fallo de red no cobra dos veces.
  final String requestId;
  final bool isLoadingData;
  final bool loadFailed;
  final List<ServiceProviderEntity> providers;
  final List<PaymentFavoriteEntity> favorites;
  final bool isSubmitting;

  /// Mensaje del backend, `biometric` o `unknown`.
  final String? submitError;
  final PaymentReceiptEntity? receipt;

  PaymentFormState copyWith({
    bool? isLoadingData,
    bool? loadFailed,
    List<ServiceProviderEntity>? providers,
    List<PaymentFavoriteEntity>? favorites,
    bool? isSubmitting,
    Object? submitError = _noChange,
    Object? receipt = _noChange,
  }) {
    return PaymentFormState(
      requestId: requestId,
      isLoadingData: isLoadingData ?? this.isLoadingData,
      loadFailed: loadFailed ?? this.loadFailed,
      providers: providers ?? this.providers,
      favorites: favorites ?? this.favorites,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      submitError:
          identical(submitError, _noChange)
              ? this.submitError
              : submitError as String?,
      receipt:
          identical(receipt, _noChange)
              ? this.receipt
              : receipt as PaymentReceiptEntity?,
    );
  }
}

const _noChange = Object();
