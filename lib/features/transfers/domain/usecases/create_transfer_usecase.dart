import '../entities/transfer_entity.dart';
import '../entities/transfer_receipt_entity.dart';
import '../entities/transfer_request_entity.dart';
import '../repositories/transfer_repository.dart';

class GetTransferTypesUseCase {
  const GetTransferTypesUseCase(this._repository);

  final TransferRepository _repository;

  Future<List<TransferTypeEntity>> call() {
    return _repository.getTransferTypes();
  }
}

class CreateTransferUseCase {
  const CreateTransferUseCase(this._repository);

  final TransferRepository _repository;

  Future<TransferReceiptEntity> call(TransferRequestEntity request) {
    return _repository.createTransfer(request);
  }
}
