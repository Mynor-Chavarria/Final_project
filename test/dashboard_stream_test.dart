import 'dart:async';

import 'package:banca_app/core/errors/app_error.dart';
import 'package:banca_app/core/errors/app_exception.dart';
import 'package:banca_app/core/utils/stream_utils.dart';
import 'package:banca_app/features/auth/domain/entities/auth_session.dart';
import 'package:banca_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:banca_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:banca_app/features/dashboard/presentation/providers/dashboard_notifier_provider.dart';
import 'package:banca_app/features/dashboard/presentation/providers/dashboard_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_dashboard_repository.dart';

class _FakeAuthRepository implements AuthRepository {
  @override
  Future<AuthSession?> getPersistedSession() async => null;

  @override
  Future<AuthSession> login({
    required String username,
    required String password,
  }) => throw UnimplementedError();

  @override
  Future<AuthSession> register({
    required String fullName,
    required String email,
    required String gender,
    required String password,
  }) => throw UnimplementedError();

  @override
  Future<void> logout() async {}

  @override
  Future<void> sendPasswordReset({required String email}) async {}
}

ProviderContainer _container(FakeDashboardRepository repository) {
  final container = ProviderContainer(
    overrides: [
      authRepositoryProvider.overrideWithValue(_FakeAuthRepository()),
      dashboardRepositoryProvider.overrideWithValue(repository),
    ],
  );
  addTearDown(container.dispose);
  container.listen(dashboardNotifierProvider, (_, __) {});
  return container;
}

void main() {
  group('DashboardNotifier (tiempo real)', () {
    test('muestra carga y se actualiza solo cuando cambian los datos', () async {
      final repository = FakeDashboardRepository();
      final container = _container(repository);

      expect(container.read(dashboardNotifierProvider).isLoading, isTrue);
      await pumpEventQueue();

      repository.controller.add([fakeAccount(balance: 8000)]);
      await pumpEventQueue();
      var state = container.read(dashboardNotifierProvider);
      expect(state.isLoading, isFalse);
      expect(state.accounts.single.availableBalance, 8000);

      // Otra operación (transferencia recibida, pago del asistente) cambia el saldo: sin recargar nada.
      repository.controller.add([fakeAccount(balance: 8425.5)]);
      await pumpEventQueue();
      state = container.read(dashboardNotifierProvider);
      expect(state.accounts.single.availableBalance, 8425.5);

      repository.controller.add([
        fakeAccount(balance: 8425.5, status: 'blocked'),
      ]);
      await pumpEventQueue();
      expect(
        container.read(dashboardNotifierProvider).accounts.single.status,
        'blocked',
      );
    });

    test('un error muestra el mensaje y retry vuelve a escuchar', () async {
      final repository = FakeDashboardRepository();
      final container = _container(repository);
      await pumpEventQueue();

      repository.controller.addError(
        const AppException(
          AppError(type: AppErrorType.unknown, message: 'Sin permisos'),
        ),
      );
      await pumpEventQueue();
      expect(
        container.read(dashboardNotifierProvider).errorMessage,
        'Sin permisos',
      );
      expect(container.read(dashboardNotifierProvider).accounts, isEmpty);

      container.read(dashboardNotifierProvider.notifier).retry();
      await pumpEventQueue();
      expect(repository.listens, 2);

      repository.controller.add([fakeAccount()]);
      await pumpEventQueue();
      final state = container.read(dashboardNotifierProvider);
      expect(state.errorMessage, isNull);
      expect(state.accounts, hasLength(1));
    });

    test('al destruirse deja de escuchar', () async {
      final repository = FakeDashboardRepository();
      final container = _container(repository);
      await pumpEventQueue();
      expect(repository.controller.hasListener, isTrue);

      container.dispose();
      await pumpEventQueue();
      expect(repository.controller.hasListener, isFalse);
    });
  });

  group('combineLatest2', () {
    test(
      'emite cuando ambos tienen valor y con cada cambio posterior',
      () async {
        final a = StreamController<int>();
        final b = StreamController<String>();
        final values = <String>[];
        final subscription = combineLatest2(
          a.stream,
          b.stream,
          (x, y) => '$x$y',
        ).listen(values.add);

        a.add(1);
        await pumpEventQueue();
        expect(values, isEmpty);

        b.add('a');
        await pumpEventQueue();
        b.add('b');
        await pumpEventQueue();
        a.add(2);
        await pumpEventQueue();
        expect(values, ['1a', '1b', '2b']);

        await subscription.cancel();
        expect(a.hasListener, isFalse);
        expect(b.hasListener, isFalse);
        await a.close();
        await b.close();
      },
    );

    test('reenvía errores y termina cuando terminan ambos', () async {
      final a = StreamController<int>();
      final b = StreamController<int>();
      final errors = <Object>[];
      var done = false;
      combineLatest2(
        a.stream,
        b.stream,
        (x, y) => x + y,
      ).listen((_) {}, onError: errors.add, onDone: () => done = true);

      a.addError('falló');
      await a.close();
      await pumpEventQueue();
      expect(errors, ['falló']);
      expect(done, isFalse);

      await b.close();
      await pumpEventQueue();
      expect(done, isTrue);
    });
  });
}
