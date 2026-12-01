import '../entities/account_lookup_entity.dart';
import '../repositories/transfer_repository.dart';

class LookupAccountUseCase {
  const LookupAccountUseCase(this._repository);

  final TransferRepository _repository;

  Future<AccountLookupEntity> call(String accountNumber) {
    return _repository.lookupAccount(accountNumber);
  }
}
