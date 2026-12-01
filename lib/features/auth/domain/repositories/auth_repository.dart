import '../entities/auth_session.dart';

abstract class AuthRepository {
  Future<AuthSession> login({
    required String username,
    required String password,
  });

  Future<AuthSession> register({
    required String fullName,
    required String email,
    required String gender,
    required String password,
  });

  Future<void> logout();

  /// Envía por correo un enlace para restablecer la contraseña (Firebase Authentication).
  /// No revela si el correo está registrado.
  Future<void> sendPasswordReset({required String email});

  Future<AuthSession?> getPersistedSession();
}
