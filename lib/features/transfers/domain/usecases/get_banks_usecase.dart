import '../entities/bank_entity.dart';
import '../repositories/transfer_repository.dart';

class GetBanksUseCase {
  const GetBanksUseCase(this._repository);

  final TransferRepository _repository;

  Future<List<BankEntity>> call() => _repository.getBanks();
}
