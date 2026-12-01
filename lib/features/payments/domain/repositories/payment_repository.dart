import '../entities/payment_favorite_entity.dart';
import '../entities/payment_kind.dart';
import '../entities/payment_receipt_entity.dart';
import '../entities/payment_request_entity.dart';
import '../entities/payment_type_entity.dart';
import '../entities/service_provider_entity.dart';

abstract class PaymentRepository {
  Future<List<PaymentTypeEntity>> getPaymentTypes();

  /// Servicios (luz, agua...) o operadores de recarga disponibles.
  Future<List<ServiceProviderEntity>> getProviders(PaymentKind kind);

  Future<List<PaymentFavoriteEntity>> getFavorites(PaymentKind kind);

  Future<void> deleteFavorite(String favoriteId);

  Future<PaymentReceiptEntity> createPayment(PaymentRequestEntity request);
}
