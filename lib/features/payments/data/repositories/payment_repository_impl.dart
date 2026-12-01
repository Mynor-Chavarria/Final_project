import '../../domain/entities/payment_favorite_entity.dart';
import '../../domain/entities/payment_kind.dart';
import '../../domain/entities/payment_receipt_entity.dart';
import '../../domain/entities/payment_request_entity.dart';
import '../../domain/entities/payment_type_entity.dart';
import '../../domain/entities/service_provider_entity.dart';
import '../../domain/repositories/payment_repository.dart';
import '../datasources/local/payment_local_datasource.dart';
import '../datasources/remote/payment_remote_datasource.dart';
import '../models/payment_request_model.dart';

class PaymentRepositoryImpl implements PaymentRepository {
  const PaymentRepositoryImpl({
    required PaymentLocalDataSource localDataSource,
    required PaymentRemoteDataSource remoteDataSource,
  }) : _localDataSource = localDataSource,
       _remoteDataSource = remoteDataSource;

  final PaymentLocalDataSource _localDataSource;
  final PaymentRemoteDataSource _remoteDataSource;

  @override
  Future<List<PaymentTypeEntity>> getPaymentTypes() async {
    final models = await _localDataSource.getPaymentTypes();
    return models.map((m) => m.toEntity()).toList(growable: false);
  }

  @override
  Future<List<ServiceProviderEntity>> getProviders(PaymentKind kind) async {
    final models = await _remoteDataSource.getProviders(kind);
    return models.map((m) => m.toEntity()).toList(growable: false);
  }

  @override
  Future<List<PaymentFavoriteEntity>> getFavorites(PaymentKind kind) async {
    final models = await _remoteDataSource.getFavorites(kind);
    return models.map((m) => m.toEntity()).toList(growable: false);
  }

  @override
  Future<void> deleteFavorite(String favoriteId) {
    return _remoteDataSource.deleteFavorite(favoriteId);
  }

  @override
  Future<PaymentReceiptEntity> createPayment(
    PaymentRequestEntity request,
  ) async {
    final model = await _remoteDataSource.createPayment(
      PaymentRequestModel.fromEntity(request),
    );
    return model.toEntity();
  }
}
