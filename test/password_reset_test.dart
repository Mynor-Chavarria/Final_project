import 'package:banca_app/core/errors/app_error.dart';
import 'package:banca_app/core/errors/app_exception.dart';
import 'package:banca_app/features/auth/domain/entities/auth_session.dart';
import 'package:banca_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:banca_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:banca_app/features/auth/presentation/widgets/forgot_password_dialog.dart';
import 'package:banca_app/l10n/app_localizations.dart';
import 'package:banca_app/l10n/app_localizations_es.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAuthRepository implements AuthRepository {
  final sentTo = <String>[];

  /// Si no es nulo, el envío falla con este error.
  AppException? failure;

  @override
  Future<void> sendPasswordReset({required String email}) async {
    sentTo.add(email);
    if (failure != null) throw failure!;
  }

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
}

ProviderContainer _container(_FakeAuthRepository repository) {
  final container = ProviderContainer(
    overrides: [authRepositoryProvider.overrideWithValue(repository)],
  );
  addTearDown(container.dispose);
  container.listen(passwordResetNotifierProvider, (_, __) {});
  return container;
}

void main() {
  final l10n = AppLocalizationsEs();

  group('PasswordResetNotifier', () {
    test('valida el correo antes de enviar', () async {
      final repository = _FakeAuthRepository();
      final container = _container(repository);
      final notifier = container.read(passwordResetNotifierProvider.notifier);

      await notifier.send(email: '  ', l10n: l10n);
      expect(
        container.read(passwordResetNotifierProvider).errorMessage,
        l10n.emailRequired,
      );

      await notifier.send(email: 'no-es-un-correo', l10n: l10n);
      expect(
        container.read(passwordResetNotifierProvider).errorMessage,
        l10n.emailInvalid,
      );
      expect(repository.sentTo, isEmpty);
    });

    test('envía el correo sin espacios y marca el envío como hecho', () async {
      final repository = _FakeAuthRepository();
      final container = _container(repository);

      await container
          .read(passwordResetNotifierProvider.notifier)
          .send(email: ' ana@correo.com ', l10n: l10n);

      expect(repository.sentTo, ['ana@correo.com']);
      final state = container.read(passwordResetNotifierProvider);
      expect(state.sent, isTrue);
      expect(state.isSending, isFalse);
      expect(state.errorMessage, isNull);
    });

    test(
      'muestra los errores útiles y oculta el detalle de los demás',
      () async {
        final repository = _FakeAuthRepository();
        final container = _container(repository);
        final notifier = container.read(passwordResetNotifierProvider.notifier);

        repository.failure = const AppException(
          AppError(
            type: AppErrorType.noConnection,
            message: 'Sin conexion a internet.',
          ),
        );
        await notifier.send(email: 'ana@correo.com', l10n: l10n);
        expect(
          container.read(passwordResetNotifierProvider).errorMessage,
          'Sin conexion a internet.',
        );

        repository.failure = const AppException(
          AppError(type: AppErrorType.unknown, message: 'detalle interno'),
        );
        await notifier.send(email: 'ana@correo.com', l10n: l10n);
        final state = container.read(passwordResetNotifierProvider);
        expect(state.errorMessage, l10n.forgotPasswordFailed);
        expect(state.sent, isFalse);
      },
    );
  });

  testWidgets('el diálogo se rellena con el correo, envía y confirma', (
    tester,
  ) async {
    final repository = _FakeAuthRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(repository)],
        child: const MaterialApp(
          locale: Locale('es'),
          localizationsDelegates: [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ForgotPasswordDialog(initialEmail: 'ana@correo.com'),
          ),
        ),
      ),
    );

    expect(find.text('ana@correo.com'), findsOneWidget);
    expect(find.text(l10n.forgotPasswordSent), findsNothing);

    await tester.tap(find.text(l10n.forgotPasswordSend));
    await tester.pumpAndSettle();

    expect(repository.sentTo, ['ana@correo.com']);
    expect(find.text(l10n.forgotPasswordSent), findsOneWidget);
    expect(find.text(l10n.accept), findsOneWidget);
  });
}
