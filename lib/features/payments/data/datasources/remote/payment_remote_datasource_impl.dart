import '../../../../../core/network/network.dart';
import '../../../domain/entities/payment_kind.dart';
import '../../models/payment_favorite_model.dart';
import '../../models/payment_receipt_model.dart';
import '../../models/payment_request_model.dart';
import '../../models/service_provider_model.dart';
import 'payment_remote_datasource.dart';

class PaymentRemoteDataSourceImpl implements PaymentRemoteDataSource {
  const PaymentRemoteDataSourceImpl(this._client);

  final AppHttpClient _client;

  @override
  Future<List<ServiceProviderModel>> getProviders(PaymentKind kind) async {
    final response = await _client.get<List<dynamic>>(
      '/payments/providers',
      queryParameters: {'kind': kind.id},
    );
    return _asList(
      response.data,
    ).map(ServiceProviderModel.fromJson).toList(growable: false);
  }

  @override
  Future<List<PaymentFavoriteModel>> getFavorites(PaymentKind kind) async {
    final response = await _client.get<List<dynamic>>(
      '/payments/favorites',
      queryParameters: {'kind': kind.id},
    );
    return _asList(
      response.data,
    ).map(PaymentFavoriteModel.fromJson).toList(growable: false);
  }

  @override
  Future<void> deleteFavorite(String favoriteId) async {
    await _client.delete<Map<String, dynamic>>(
      '/payments/favorites/${Uri.encodeComponent(favoriteId)}',
    );
  }

  @override
  Future<PaymentReceiptModel> createPayment(PaymentRequestModel request) async {
    final response = await _client.post<Map<String, dynamic>>(
      '/payments',
      data: request.toJson(),
    );
    return PaymentReceiptModel.fromJson(response.data!);
  }

  List<Map<String, dynamic>> _asList(List<dynamic>? data) {
    return (data ?? const []).cast<Map<String, dynamic>>();
  }
}
