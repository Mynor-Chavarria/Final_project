import '../entities/payment_favorite_entity.dart';
import '../entities/payment_kind.dart';
import '../repositories/payment_repository.dart';

class GetPaymentFavoritesUseCase {
  const GetPaymentFavoritesUseCase(this._repository);

  final PaymentRepository _repository;

  Future<List<PaymentFavoriteEntity>> call(PaymentKind kind) {
    return _repository.getFavorites(kind);
  }
}
