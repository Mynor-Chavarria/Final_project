import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'biometric_authenticator.dart';

final biometricAuthenticatorProvider = Provider<BiometricAuthenticator>((ref) {
  return LocalBiometricAuthenticator();
});
