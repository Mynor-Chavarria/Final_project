import 'package:banca_app/core/errors/app_error.dart';
import 'package:banca_app/core/errors/app_exception.dart';
import 'package:banca_app/core/security/biometric_authenticator.dart';
import 'package:banca_app/core/security/biometric_providers.dart';
import 'package:banca_app/features/payments/data/models/payment_request_model.dart';
import 'package:banca_app/features/payments/domain/entities/payment_favorite_entity.dart';
import 'package:banca_app/features/payments/domain/entities/payment_kind.dart';
import 'package:banca_app/features/payments/domain/entities/payment_receipt_entity.dart';
import 'package:banca_app/features/payments/domain/entities/payment_request_entity.dart';
import 'package:banca_app/features/payments/domain/entities/payment_type_entity.dart';
import 'package:banca_app/features/payments/domain/entities/service_provider_entity.dart';
import 'package:banca_app/features/payments/domain/repositories/payment_repository.dart';
import 'package:banca_app/features/payments/presentation/providers/payments_notifier_provider.dart';
import 'package:banca_app/features/payments/presentation/providers/payments_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeBiometrics implements BiometricAuthenticator {
  _FakeBiometrics(this.result);
  final bool result;

  @override
  Future<bool> authenticate(String reason) async => result;
}

class _FakePaymentRepository implements PaymentRepository {
  final requests = <PaymentRequestEntity>[];
  final deleted = <String>[];

  /// Cuántos envíos fallan antes de que uno tenga éxito.
  int failures = 0;

  @override
  Future<List<PaymentTypeEntity>> getPaymentTypes() async => const [];

  @override
  Future<List<ServiceProviderEntity>> getProviders(PaymentKind kind) async {
    return kind.isRecharge
        ? const [
          ServiceProviderEntity(
            id: 'tigo',
            name: 'Tigo',
            category: 'telefonia',
          ),
        ]
        : const [
          ServiceProviderEntity(
            id: 'eegsa',
            name: 'EEGSA (Energía eléctrica)',
            category: 'energia',
          ),
        ];
  }

  @override
  Future<List<PaymentFavoriteEntity>> getFavorites(PaymentKind kind) async {
    return [
      PaymentFavoriteEntity(
        id: '${kind.id}-fav',
        kind: kind,
        alias: 'Mi favorito',
        providerId: kind.isRecharge ? 'tigo' : 'eegsa',
        providerName: kind.isRecharge ? 'Tigo' : 'EEGSA',
        reference: kind.isRecharge ? '55512345' : 'NIS-1234',
      ),
    ];
  }

  @override
  Future<void> deleteFavorite(String favoriteId) async =>
      deleted.add(favoriteId);

  @override
  Future<PaymentReceiptEntity> createPayment(
    PaymentRequestEntity request,
  ) async {
    requests.add(request);
    if (failures > 0) {
      failures--;
      throw const AppException(
        AppError(type: AppErrorType.noConnection, message: 'Sin conexion'),
      );
    }
    return PaymentReceiptEntity(
      paymentId: request.requestId,
      amount: request.amount,
      currency: 'GTQ',
      fromBalance: 100,
      favoriteSaved: request.favoriteAlias != null,
    );
  }
}

ProviderContainer _container(
  _FakePaymentRepository repository, {
  bool biometricOk = true,
}) {
  final container = ProviderContainer(
    overrides: [
      paymentRepositoryProvider.overrideWithValue(repository),
      biometricAuthenticatorProvider.overrideWithValue(
        _FakeBiometrics(biometricOk),
      ),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

Future<bool> _submit(ProviderContainer container, PaymentKind kind) {
  return container
      .read(paymentFormNotifierProvider(kind).notifier)
      .submit(
        biometricReason: 'confirma',
        fromAccountId: 'a1',
        providerId: 'tigo',
        reference: '55512345',
        amount: 30,
      );
}

void main() {
  test('carga el catálogo y los favoritos del tipo de pago', () async {
    final container = _container(_FakePaymentRepository());
    final provider = paymentFormNotifierProvider(PaymentKind.recharge);
    container.listen(provider, (_, __) {});

    await container.read(provider.notifier).load();

    final state = container.read(provider);
    expect(state.providers.map((p) => p.id), ['tigo']);
    expect(state.favorites.map((f) => f.alias), ['Mi favorito']);
    expect(state.loadFailed, isFalse);
  });

  test('sin biometría no se envía el pago', () async {
    final repository = _FakePaymentRepository();
    final container = _container(repository, biometricOk: false);
    final provider = paymentFormNotifierProvider(PaymentKind.recharge);
    container.listen(provider, (_, __) {});

    expect(await _submit(container, PaymentKind.recharge), isFalse);
    expect(repository.requests, isEmpty);
    expect(container.read(provider).submitError, 'biometric');
  });

  test('reintentar tras un fallo reutiliza el mismo requestId', () async {
    final repository = _FakePaymentRepository()..failures = 1;
    final container = _container(repository);
    final provider = paymentFormNotifierProvider(PaymentKind.recharge);
    container.listen(provider, (_, __) {});

    expect(await _submit(container, PaymentKind.recharge), isFalse);
    expect(container.read(provider).submitError, 'Sin conexion');
    expect(await _submit(container, PaymentKind.recharge), isTrue);

    expect(repository.requests, hasLength(2));
    expect(repository.requests[0].requestId, repository.requests[1].requestId);
    expect(repository.requests.last.kind, PaymentKind.recharge);
    expect(container.read(provider).receipt?.amount, 30);
  });

  test('eliminar un favorito lo quita de la lista', () async {
    final repository = _FakePaymentRepository();
    final container = _container(repository);
    final provider = paymentFormNotifierProvider(PaymentKind.servicePayment);
    container.listen(provider, (_, __) {});
    final notifier = container.read(provider.notifier);

    await notifier.load();
    await notifier.deleteFavorite('service_payment-fav');

    expect(repository.deleted, ['service_payment-fav']);
    expect(container.read(provider).favorites, isEmpty);
  });

  group('PaymentKind', () {
    test('normaliza teléfonos (con o sin +502) y valida las referencias', () {
      const recharge = PaymentKind.recharge;
      expect(recharge.normalizeReference('+502 5551-2345'), '55512345');
      expect(recharge.normalizeReference('5551 2345'), '55512345');
      expect(recharge.isValidReference('55512345'), isTrue);
      expect(recharge.isValidReference('555123'), isFalse);

      const service = PaymentKind.servicePayment;
      expect(service.normalizeReference(' NIS-778899 '), 'NIS-778899');
      expect(service.isValidReference('NIS-778899'), isTrue);
      expect(service.isValidReference('a b'), isFalse);
      expect(service.isValidReference('ab'), isFalse);
    });

    test(
      'las recargas admiten entre Q5 y Q500; los servicios, cualquier monto',
      () {
        expect(PaymentKind.recharge.isValidAmount(4.99), isFalse);
        expect(PaymentKind.recharge.isValidAmount(5), isTrue);
        expect(PaymentKind.recharge.isValidAmount(500), isTrue);
        expect(PaymentKind.recharge.isValidAmount(500.01), isFalse);
        expect(PaymentKind.servicePayment.isValidAmount(1200), isTrue);
        expect(PaymentKind.servicePayment.isValidAmount(0), isFalse);
      },
    );
  });

  test(
    'PaymentRequestModel envía el tipo, el proveedor y el favorito solo si hay alias',
    () {
      final json =
          PaymentRequestModel.fromEntity(
            const PaymentRequestEntity(
              requestId: 'abc',
              kind: PaymentKind.recharge,
              fromAccountId: 'a1',
              providerId: 'claro',
              reference: '55512345',
              amount: 20,
              favoriteAlias: ' Mi cel ',
            ),
          ).toJson();
      expect(json, {
        'requestId': 'abc',
        'kind': 'recharge',
        'fromAccountId': 'a1',
        'providerId': 'claro',
        'reference': '55512345',
        'amount': 20.0,
        'saveFavorite': {'alias': 'Mi cel'},
      });

      final plain =
          PaymentRequestModel.fromEntity(
            const PaymentRequestEntity(
              requestId: 'abc',
              kind: PaymentKind.servicePayment,
              fromAccountId: 'a1',
              providerId: 'eegsa',
              reference: 'NIS-1',
              amount: 100,
            ),
          ).toJson();
      expect(plain.containsKey('saveFavorite'), isFalse);
      expect(plain['kind'], 'service_payment');
    },
  );
}
