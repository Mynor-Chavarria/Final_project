import '../repositories/transfer_repository.dart';

class DeleteFavoriteUseCase {
  const DeleteFavoriteUseCase(this._repository);

  final TransferRepository _repository;

  Future<void> call(String favoriteId) =>
      _repository.deleteFavorite(favoriteId);
}
