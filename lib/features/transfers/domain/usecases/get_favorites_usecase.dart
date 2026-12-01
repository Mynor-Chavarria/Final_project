import '../entities/favorite_entity.dart';
import '../entities/transfer_kind.dart';
import '../repositories/transfer_repository.dart';

class GetFavoritesUseCase {
  const GetFavoritesUseCase(this._repository);

  final TransferRepository _repository;

  /// Favoritos del tipo de transferencia indicado (terceros o ACH).
  Future<List<FavoriteEntity>> call(TransferKind kind) async {
    final all = await _repository.getFavorites();
    return all
        .where((favorite) => favorite.kind == kind)
        .toList(growable: false);
  }
}
