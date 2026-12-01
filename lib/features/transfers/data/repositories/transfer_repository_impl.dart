import '../../domain/entities/account_lookup_entity.dart';
import '../../domain/entities/bank_entity.dart';
import '../../domain/entities/favorite_entity.dart';
import '../../domain/entities/transfer_entity.dart';
import '../../domain/entities/transfer_receipt_entity.dart';
import '../../domain/entities/transfer_request_entity.dart';
import '../../domain/repositories/transfer_repository.dart';
import '../datasources/local/transfer_local_datasource.dart';
import '../datasources/remote/transfer_remote_datasource.dart';
import '../models/transfer_request_model.dart';

class TransferRepositoryImpl implements TransferRepository {
  const TransferRepositoryImpl({
    required TransferLocalDataSource localDataSource,
    required TransferRemoteDataSource remoteDataSource,
  }) : _localDataSource = localDataSource,
       _remoteDataSource = remoteDataSource;

  final TransferLocalDataSource _localDataSource;
  final TransferRemoteDataSource _remoteDataSource;

  @override
  Future<List<TransferTypeEntity>> getTransferTypes() async {
    final models = await _localDataSource.getTransferTypes();
    return models.map((m) => m.toEntity()).toList(growable: false);
  }

  @override
  Future<List<BankEntity>> getBanks() async {
    final models = await _remoteDataSource.getBanks();
    return models.map((m) => m.toEntity()).toList(growable: false);
  }

  @override
  Future<List<FavoriteEntity>> getFavorites() async {
    final models = await _remoteDataSource.getFavorites();
    return models.map((m) => m.toEntity()).toList(growable: false);
  }

  @override
  Future<void> deleteFavorite(String favoriteId) {
    return _remoteDataSource.deleteFavorite(favoriteId);
  }

  @override
  Future<AccountLookupEntity> lookupAccount(String accountNumber) async {
    final model = await _remoteDataSource.lookupAccount(accountNumber);
    return model.toEntity();
  }

  @override
  Future<TransferReceiptEntity> createTransfer(
    TransferRequestEntity request,
  ) async {
    final model = await _remoteDataSource.createTransfer(
      TransferRequestModel.fromEntity(request),
    );
    return model.toEntity();
  }
}
