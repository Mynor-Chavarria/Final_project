import '../../models/account_lookup_model.dart';
import '../../models/bank_model.dart';
import '../../models/favorite_model.dart';
import '../../models/transfer_receipt_model.dart';
import '../../models/transfer_request_model.dart';

/// Servicio remoto de transferencias: catálogo de bancos, favoritos, validación de cuentas y ejecución.
abstract class TransferRemoteDataSource {
  Future<List<BankModel>> getBanks();

  Future<List<FavoriteModel>> getFavorites();

  Future<void> deleteFavorite(String favoriteId);

  Future<AccountLookupModel> lookupAccount(String accountNumber);

  Future<TransferReceiptModel> createTransfer(TransferRequestModel request);
}
