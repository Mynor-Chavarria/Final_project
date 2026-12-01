import 'package:banca_app/core/errors/app_error.dart';
import 'package:banca_app/core/errors/app_exception.dart';
import 'package:banca_app/core/security/biometric_authenticator.dart';
import 'package:banca_app/core/security/biometric_providers.dart';
import 'package:banca_app/features/auth/domain/entities/auth_session.dart';
import 'package:banca_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:banca_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:banca_app/features/transfers/data/models/transfer_request_model.dart';
import 'package:banca_app/features/transfers/domain/entities/account_lookup_entity.dart';
import 'package:banca_app/features/transfers/domain/entities/bank_entity.dart';
import 'package:banca_app/features/transfers/domain/entities/favorite_entity.dart';
import 'package:banca_app/features/transfers/domain/entities/transfer_entity.dart';
import 'package:banca_app/features/transfers/domain/entities/transfer_kind.dart';
import 'package:banca_app/features/transfers/domain/entities/transfer_receipt_entity.dart';
import 'package:banca_app/features/transfers/domain/entities/transfer_request_entity.dart';
import 'package:banca_app/features/transfers/domain/repositories/transfer_repository.dart';
import 'package:banca_app/features/transfers/presentation/providers/transfers_notifier_provider.dart';
import 'package:banca_app/features/transfers/presentation/providers/transfers_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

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

class _FakeBiometrics implements BiometricAuthenticator {
  _FakeBiometrics(this.result);
  final bool result;

  @override
  Future<bool> authenticate(String reason) async => result;
}

class _FakeTransferRepository implements TransferRepository {
  final requests = <TransferRequestEntity>[];
  final deleted = <String>[];

  /// Cuántos envíos fallan antes de que uno tenga éxito.
  int failures = 0;

  @override
  Future<List<TransferTypeEntity>> getTransferTypes() async => const [];

  @override
  Future<List<BankEntity>> getBanks() async => const [
    BankEntity(id: 'banrural', name: 'Banrural', code: 'BANRURAL'),
  ];

  @override
  Future<List<FavoriteEntity>> getFavorites() async => const [
    FavoriteEntity(
      id: 'ach-banrural-123456789',
      kind: TransferKind.ach,
      alias: 'Luis',
      accountNumber: '123456789',
      holderName: 'Luis Mora',
      accountType: DestinationAccountType.ahorro,
      currency: 'GTQ',
      bankId: 'banrural',
      bankName: 'Banrural',
    ),
    FavoriteEntity(
      id: 'third_party-bam-7000111122223333',
      kind: TransferKind.thirdParty,
      alias: 'Ana',
      accountNumber: '7000111122223333',
      holderName: 'Ana López',
      accountType: DestinationAccountType.ahorro,
      currency: 'GTQ',
    ),
  ];

  @override
  Future<void> deleteFavorite(String favoriteId) async =>
      deleted.add(favoriteId);

  @override
  Future<AccountLookupEntity> lookupAccount(String accountNumber) async {
    if (accountNumber == '0000000000') {
      throw const AppException(
        AppError(
          type: AppErrorType.notFound,
          message: 'La cuenta no existe en BAM',
        ),
      );
    }
    return AccountLookupEntity(
      accountNumber: accountNumber,
      holderName: 'Ana López',
      accountType: DestinationAccountType.ahorro,
      currency: 'GTQ',
    );
  }

  @override
  Future<TransferReceiptEntity> createTransfer(
    TransferRequestEntity request,
  ) async {
    requests.add(request);
    if (failures > 0) {
      failures--;
      throw const AppException(
        AppError(type: AppErrorType.noConnection, message: 'Sin conexion'),
      );
    }
    return TransferReceiptEntity(
      transferId: request.requestId,
      amount: request.amount,
      currency: 'GTQ',
      fromBalance: 100,
      favoriteSaved: request.favoriteAlias != null,
    );
  }
}

ProviderContainer _container(
  _FakeTransferRepository repository, {
  bool biometricOk = true,
}) {
  final container = ProviderContainer(
    overrides: [
      authRepositoryProvider.overrideWithValue(_FakeAuthRepository()),
      transferRepositoryProvider.overrideWithValue(repository),
      biometricAuthenticatorProvider.overrideWithValue(
        _FakeBiometrics(biometricOk),
      ),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

Future<bool> _submit(
  ProviderContainer container,
  TransferKind kind, {
  String? favoriteAlias,
}) {
  return container
      .read(transferFormNotifierProvider(kind).notifier)
      .submit(
        biometricReason: 'confirma',
        fromAccountId: '0101223344556677',
        amount: 50,
        accountNumber: '123456789',
        bankId: 'banrural',
        holderName: 'Luis Mora',
        accountType: DestinationAccountType.ahorro,
        favoriteAlias: favoriteAlias,
      );
}

void main() {
  test('carga banco y solo los favoritos del tipo de transferencia', () async {
    final container = _container(_FakeTransferRepository());
    final provider = transferFormNotifierProvider(TransferKind.ach);
    container.listen(provider, (_, __) {});

    await container.read(provider.notifier).load();

    final state = container.read(provider);
    expect(state.banks.map((b) => b.id), ['banrural']);
    expect(state.favorites.map((f) => f.alias), ['Luis']);
  });

  test('las transferencias propias no cargan catálogo ni favoritos', () async {
    final container = _container(_FakeTransferRepository());
    final provider = transferFormNotifierProvider(TransferKind.own);
    container.listen(provider, (_, __) {});

    await container.read(provider.notifier).load();

    expect(container.read(provider).banks, isEmpty);
    expect(container.read(provider).favorites, isEmpty);
  });

  test('sin biometría no se envía la transferencia', () async {
    final repository = _FakeTransferRepository();
    final container = _container(repository, biometricOk: false);
    final provider = transferFormNotifierProvider(TransferKind.ach);
    container.listen(provider, (_, __) {});

    final ok = await _submit(container, TransferKind.ach);

    expect(ok, isFalse);
    expect(repository.requests, isEmpty);
    expect(container.read(provider).submitError, 'biometric');
  });

  test('reintentar tras un fallo reutiliza el mismo requestId', () async {
    final repository = _FakeTransferRepository()..failures = 1;
    final container = _container(repository);
    final provider = transferFormNotifierProvider(TransferKind.ach);
    container.listen(provider, (_, __) {});

    expect(await _submit(container, TransferKind.ach), isFalse);
    expect(container.read(provider).submitError, 'Sin conexion');
    expect(await _submit(container, TransferKind.ach), isTrue);

    expect(repository.requests, hasLength(2));
    expect(repository.requests[0].requestId, repository.requests[1].requestId);
    expect(container.read(provider).receipt?.amount, 50);
  });

  test('valida la cuenta de terceros y muestra el error del backend', () async {
    final container = _container(_FakeTransferRepository());
    final provider = transferFormNotifierProvider(TransferKind.thirdParty);
    container.listen(provider, (_, __) {});
    final notifier = container.read(provider.notifier);

    await notifier.lookupAccount('7000111122223333');
    expect(container.read(provider).lookup?.holderName, 'Ana López');

    notifier.clearLookup();
    expect(container.read(provider).lookup, isNull);

    await notifier.lookupAccount('0000000000');
    expect(container.read(provider).lookupError, 'La cuenta no existe en BAM');
  });

  test('eliminar un favorito lo quita de la lista', () async {
    final repository = _FakeTransferRepository();
    final container = _container(repository);
    final provider = transferFormNotifierProvider(TransferKind.ach);
    container.listen(provider, (_, __) {});
    final notifier = container.read(provider.notifier);

    await notifier.load();
    await notifier.deleteFavorite('ach-banrural-123456789');

    expect(repository.deleted, ['ach-banrural-123456789']);
    expect(container.read(provider).favorites, isEmpty);
  });

  test('las cuentas BAM tienen 10 dígitos y las ACH entre 6 y 20', () {
    expect(TransferKind.thirdParty.isValidAccountNumber('3344556677'), isTrue);
    expect(TransferKind.thirdParty.isValidAccountNumber('334455667'), isFalse);
    expect(
      TransferKind.thirdParty.isValidAccountNumber('0101223344556677'),
      isFalse,
    );
    expect(TransferKind.ach.isValidAccountNumber('12345'), isFalse);
    expect(TransferKind.ach.isValidAccountNumber('123456789012'), isTrue);
    expect(TransferKind.ach.isValidAccountNumber('1' * 21), isFalse);
  });

  group('TransferRequestModel', () {
    test('ACH envía banco, titular y favorito; propias solo la cuenta', () {
      final ach =
          TransferRequestModel.fromEntity(
            const TransferRequestEntity(
              requestId: 'abc',
              kind: TransferKind.ach,
              fromAccountId: 'f1',
              amount: 25.5,
              note: ' renta ',
              accountNumber: '123 456',
              bankId: 'bi',
              holderName: ' Marta Díaz ',
              accountType: DestinationAccountType.monetaria,
              favoriteAlias: 'Marta',
            ),
          ).toJson();
      expect(ach, {
        'requestId': 'abc',
        'kind': 'ach',
        'fromAccountId': 'f1',
        'amount': 25.5,
        'note': 'renta',
        'accountNumber': '123 456',
        'bankId': 'bi',
        'holderName': 'Marta Díaz',
        'accountType': 'monetaria',
        'saveFavorite': {'alias': 'Marta'},
      });

      final own =
          TransferRequestModel.fromEntity(
            const TransferRequestEntity(
              requestId: 'abc',
              kind: TransferKind.own,
              fromAccountId: 'f1',
              amount: 10,
              toAccountId: 't1',
              favoriteAlias: 'ignorado',
            ),
          ).toJson();
      expect(own, {
        'requestId': 'abc',
        'kind': 'own',
        'fromAccountId': 'f1',
        'amount': 10.0,
        'toAccountId': 't1',
      });
    });
  });
}
