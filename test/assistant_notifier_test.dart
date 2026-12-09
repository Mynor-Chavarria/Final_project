import 'package:banca_app/app/presentation/providers/locale_provider.dart';
import 'package:banca_app/core/errors/app_error.dart';
import 'package:banca_app/core/errors/app_exception.dart';
import 'package:banca_app/core/security/biometric_authenticator.dart';
import 'package:banca_app/core/security/biometric_providers.dart';
import 'package:banca_app/features/assistant/data/assistant_api.dart';
import 'package:banca_app/features/assistant/domain/assistant_models.dart';
import 'package:banca_app/features/assistant/presentation/providers/assistant_providers.dart';
import 'package:banca_app/features/auth/domain/entities/auth_session.dart';
import 'package:banca_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:banca_app/features/auth/presentation/providers/auth_providers.dart';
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

class _FakeApi implements AssistantApi {
  final approved = <String>[];
  final rejected = <String>[];

  /// Idioma recibido en cada mensaje enviado.
  final languages = <String>[];

  /// Si no es nulo, el chat falla con este error.
  Object? chatError;

  @override
  Future<ChatReply> chat(
    String message,
    List<ChatMessage> history, {
    required String languageCode,
  }) async {
    languages.add(languageCode);
    if (chatError != null) throw chatError!;
    return ChatReply(reply: 'Preparé el pago.', pendingActions: [_action]);
  }

  @override
  Future<void> approve(String actionId) async => approved.add(actionId);

  @override
  Future<void> reject(String actionId) async => rejected.add(actionId);
}

class _FakeBiometrics implements BiometricAuthenticator {
  _FakeBiometrics(this.result);
  final bool result;

  @override
  Future<bool> authenticate(String reason) async => result;
}

final _action = PendingAction(
  id: 'a1',
  kind: 'service_payment',
  summary: 'Pagar Q150.00 a Tigo',
  expiresAt: DateTime.now().add(const Duration(minutes: 5)),
);

ProviderContainer _container(_FakeApi api, {required bool biometricOk}) {
  final container = ProviderContainer(
    overrides: [
      authRepositoryProvider.overrideWithValue(_FakeAuthRepository()),
      assistantApiProvider.overrideWithValue(api),
      biometricAuthenticatorProvider.overrideWithValue(
        _FakeBiometrics(biometricOk),
      ),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test(
    'un 503 (asistente saturado) muestra el mensaje del backend; otro fallo, el genérico',
    () async {
      final api = _FakeApi();
      final container = _container(api, biometricOk: true);
      container.listen(assistantNotifierProvider, (_, __) {});
      final notifier = container.read(assistantNotifierProvider.notifier);

      api.chatError = const AppException(
        AppError(
          type: AppErrorType.server,
          message: 'El asistente tiene mucha demanda.',
          statusCode: 503,
        ),
      );
      await notifier.send('hola');
      var last = container.read(assistantNotifierProvider).messages.last;
      expect(last.isError, isTrue);
      expect(last.text, 'El asistente tiene mucha demanda.');

      api.chatError = Exception('boom');
      await notifier.send('hola otra vez');
      last = container.read(assistantNotifierProvider).messages.last;
      expect(last.isError, isTrue);
      expect(last.text, isEmpty);
    },
  );

  test(
    'el mensaje viaja con el idioma elegido en la app y cambia con él',
    () async {
      final api = _FakeApi();
      final container = _container(api, biometricOk: true);
      container.listen(assistantNotifierProvider, (_, __) {});
      final notifier = container.read(assistantNotifierProvider.notifier);

      container.read(appLocaleProvider.notifier).setLanguageCode('en');
      await notifier.send('hello');
      container.read(appLocaleProvider.notifier).setLanguageCode('es');
      await notifier.send('hola');

      expect(api.languages, ['en', 'es']);
    },
  );

  test('send guarda la respuesta y deja la acción pendiente', () async {
    final container = _container(_FakeApi(), biometricOk: true);
    final notifier = container.read(assistantNotifierProvider.notifier);

    await notifier.send('paga mi Tigo');

    final state = container.read(assistantNotifierProvider);
    expect(state.messages, hasLength(2));
    expect(state.messages.last.actions.single.id, 'a1');
    expect(state.actionStatus['a1'], ActionStatus.pending);
  });

  test('sin biometría no se llama a approve', () async {
    final api = _FakeApi();
    final container = _container(api, biometricOk: false);
    final notifier = container.read(assistantNotifierProvider.notifier);
    await notifier.send('paga mi Tigo');

    await notifier.approve(_action, 'confirma');

    expect(api.approved, isEmpty);
    final state = container.read(assistantNotifierProvider);
    expect(state.actionStatus['a1'], ActionStatus.pending);
    expect(state.actionErrors['a1'], 'biometric');
  });

  test('con biometría se aprueba una sola vez', () async {
    final api = _FakeApi();
    final container = _container(api, biometricOk: true);
    final notifier = container.read(assistantNotifierProvider.notifier);
    await notifier.send('paga mi Tigo');

    await notifier.approve(_action, 'confirma');
    await notifier.approve(_action, 'confirma');

    expect(api.approved, ['a1']);
    expect(
      container.read(assistantNotifierProvider).actionStatus['a1'],
      ActionStatus.executed,
    );
  });
}
