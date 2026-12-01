import '../repositories/payment_repository.dart';

class DeletePaymentFavoriteUseCase {
  const DeletePaymentFavoriteUseCase(this._repository);

  final PaymentRepository _repository;

  Future<void> call(String favoriteId) =>
      _repository.deleteFavorite(favoriteId);
}
