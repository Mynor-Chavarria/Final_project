import '../entities/account_lookup_entity.dart';
import '../entities/bank_entity.dart';
import '../entities/favorite_entity.dart';
import '../entities/transfer_entity.dart';
import '../entities/transfer_receipt_entity.dart';
import '../entities/transfer_request_entity.dart';

abstract class TransferRepository {
  Future<List<TransferTypeEntity>> getTransferTypes();

  /// Catálogo de bancos disponibles para ACH.
  Future<List<BankEntity>> getBanks();

  Future<List<FavoriteEntity>> getFavorites();

  Future<void> deleteFavorite(String favoriteId);

  /// Valida una cuenta BAM de un tercero.
  Future<AccountLookupEntity> lookupAccount(String accountNumber);

  Future<TransferReceiptEntity> createTransfer(TransferRequestEntity request);
}
