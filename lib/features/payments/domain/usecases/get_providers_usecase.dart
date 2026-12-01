import '../entities/payment_kind.dart';
import '../entities/service_provider_entity.dart';
import '../repositories/payment_repository.dart';

class GetProvidersUseCase {
  const GetProvidersUseCase(this._repository);

  final PaymentRepository _repository;

  Future<List<ServiceProviderEntity>> call(PaymentKind kind) {
    return _repository.getProviders(kind);
  }
}
