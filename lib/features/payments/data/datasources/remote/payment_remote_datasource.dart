import '../../../domain/entities/payment_kind.dart';
import '../../models/payment_favorite_model.dart';
import '../../models/payment_receipt_model.dart';
import '../../models/payment_request_model.dart';
import '../../models/service_provider_model.dart';

/// Servicio remoto de pagos: catálogo de servicios/operadores, favoritos y ejecución del pago.
abstract class PaymentRemoteDataSource {
  Future<List<ServiceProviderModel>> getProviders(PaymentKind kind);

  Future<List<PaymentFavoriteModel>> getFavorites(PaymentKind kind);

  Future<void> deleteFavorite(String favoriteId);

  Future<PaymentReceiptModel> createPayment(PaymentRequestModel request);
}
