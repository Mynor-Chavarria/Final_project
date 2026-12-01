import '../entities/payment_receipt_entity.dart';
import '../entities/payment_request_entity.dart';
import '../repositories/payment_repository.dart';

class CreatePaymentUseCase {
  const CreatePaymentUseCase(this._repository);

  final PaymentRepository _repository;

  Future<PaymentReceiptEntity> call(PaymentRequestEntity request) {
    return _repository.createPayment(request);
  }
}
