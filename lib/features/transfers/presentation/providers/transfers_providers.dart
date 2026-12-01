import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/backend_client_provider.dart';
import '../../data/datasources/local/transfer_local_datasource.dart';
import '../../data/datasources/local/transfer_local_datasource_impl.dart';
import '../../data/datasources/remote/transfer_remote_datasource.dart';
import '../../data/datasources/remote/transfer_remote_datasource_impl.dart';
import '../../data/repositories/transfer_repository_impl.dart';
import '../../domain/repositories/transfer_repository.dart';
import '../../domain/usecases/create_transfer_usecase.dart';
import '../../domain/usecases/delete_favorite_usecase.dart';
import '../../domain/usecases/get_banks_usecase.dart';
import '../../domain/usecases/get_favorites_usecase.dart';
import '../../domain/usecases/lookup_account_usecase.dart';

final transferLocalDataSourceProvider = Provider<TransferLocalDataSource>((
  ref,
) {
  return const TransferLocalDataSourceImpl();
});

final transferRemoteDataSourceProvider = Provider<TransferRemoteDataSource>((
  ref,
) {
  return TransferRemoteDataSourceImpl(ref.watch(backendClientProvider));
});

final transferRepositoryProvider = Provider<TransferRepository>((ref) {
  return TransferRepositoryImpl(
    localDataSource: ref.watch(transferLocalDataSourceProvider),
    remoteDataSource: ref.watch(transferRemoteDataSourceProvider),
  );
});

final getTransferTypesUseCaseProvider = Provider<GetTransferTypesUseCase>((
  ref,
) {
  return GetTransferTypesUseCase(ref.watch(transferRepositoryProvider));
});

final getBanksUseCaseProvider = Provider<GetBanksUseCase>((ref) {
  return GetBanksUseCase(ref.watch(transferRepositoryProvider));
});

final getFavoritesUseCaseProvider = Provider<GetFavoritesUseCase>((ref) {
  return GetFavoritesUseCase(ref.watch(transferRepositoryProvider));
});

final deleteFavoriteUseCaseProvider = Provider<DeleteFavoriteUseCase>((ref) {
  return DeleteFavoriteUseCase(ref.watch(transferRepositoryProvider));
});

final lookupAccountUseCaseProvider = Provider<LookupAccountUseCase>((ref) {
  return LookupAccountUseCase(ref.watch(transferRepositoryProvider));
});

final createTransferUseCaseProvider = Provider<CreateTransferUseCase>((ref) {
  return CreateTransferUseCase(ref.watch(transferRepositoryProvider));
});
