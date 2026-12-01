import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/backend_client_provider.dart';
import '../../data/datasources/local/payment_local_datasource.dart';
import '../../data/datasources/local/payment_local_datasource_impl.dart';
import '../../data/datasources/remote/payment_remote_datasource.dart';
import '../../data/datasources/remote/payment_remote_datasource_impl.dart';
import '../../data/repositories/payment_repository_impl.dart';
import '../../domain/repositories/payment_repository.dart';
import '../../domain/usecases/create_payment_usecase.dart';
import '../../domain/usecases/delete_payment_favorite_usecase.dart';
import '../../domain/usecases/get_payment_favorites_usecase.dart';
import '../../domain/usecases/get_payment_types_usecase.dart';
import '../../domain/usecases/get_providers_usecase.dart';

final paymentLocalDataSourceProvider = Provider<PaymentLocalDataSource>((ref) {
  return const PaymentLocalDataSourceImpl();
});

final paymentRemoteDataSourceProvider = Provider<PaymentRemoteDataSource>((
  ref,
) {
  return PaymentRemoteDataSourceImpl(ref.watch(backendClientProvider));
});

final paymentRepositoryProvider = Provider<PaymentRepository>((ref) {
  return PaymentRepositoryImpl(
    localDataSource: ref.watch(paymentLocalDataSourceProvider),
    remoteDataSource: ref.watch(paymentRemoteDataSourceProvider),
  );
});

final getPaymentTypesUseCaseProvider = Provider<GetPaymentTypesUseCase>((ref) {
  return GetPaymentTypesUseCase(ref.watch(paymentRepositoryProvider));
});

final getProvidersUseCaseProvider = Provider<GetProvidersUseCase>((ref) {
  return GetProvidersUseCase(ref.watch(paymentRepositoryProvider));
});

final getPaymentFavoritesUseCaseProvider = Provider<GetPaymentFavoritesUseCase>(
  (ref) {
    return GetPaymentFavoritesUseCase(ref.watch(paymentRepositoryProvider));
  },
);

final deletePaymentFavoriteUseCaseProvider =
    Provider<DeletePaymentFavoriteUseCase>((ref) {
      return DeletePaymentFavoriteUseCase(ref.watch(paymentRepositoryProvider));
    });

final createPaymentUseCaseProvider = Provider<CreatePaymentUseCase>((ref) {
  return CreatePaymentUseCase(ref.watch(paymentRepositoryProvider));
});
