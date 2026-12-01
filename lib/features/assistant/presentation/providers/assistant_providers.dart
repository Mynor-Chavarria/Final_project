import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/environmet/env.dart';
import '../../../../core/network/network.dart';
import '../../data/assistant_api.dart';
import '../../data/biometric_authenticator.dart';
import '../notifiers/assistant_notifier.dart';
import '../state/assistant_state.dart';

final assistantApiProvider = Provider<AssistantApi>((ref) {
  final client = AppHttpClient(
    baseUrl: _resolveBaseUrl(Env.apiBaseUrl),
    receiveTimeout: const Duration(seconds: 60),
    tokenProvider: () async => FirebaseAuth.instance.currentUser?.getIdToken(),
    enableLogging: false,
  );
  return AssistantApiImpl(client);
});

final biometricAuthenticatorProvider = Provider<BiometricAuthenticator>((ref) {
  return LocalBiometricAuthenticator();
});

final assistantNotifierProvider =
    NotifierProvider<AssistantNotifier, AssistantState>(AssistantNotifier.new);

// El emulador de Android no alcanza el localhost del equipo; usa 10.0.2.2.
String _resolveBaseUrl(String url) {
  if (defaultTargetPlatform == TargetPlatform.android && !kIsWeb) {
    return url.replaceFirst('localhost', '10.0.2.2');
  }
  return url;
}
