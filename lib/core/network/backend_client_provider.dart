import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../environmet/env.dart';
import 'network.dart';

/// Cliente HTTP del backend propio (asistente y transferencias), autenticado con el token de Firebase.
final backendClientProvider = Provider<AppHttpClient>((ref) {
  return AppHttpClient(
    baseUrl: _resolveBaseUrl(Env.apiBaseUrl),
    receiveTimeout: const Duration(seconds: 60),
    tokenProvider: () async => FirebaseAuth.instance.currentUser?.getIdToken(),
    enableLogging: false,
  );
});

// El emulador de Android no alcanza el localhost del equipo; usa 10.0.2.2.
String _resolveBaseUrl(String url) {
  if (defaultTargetPlatform == TargetPlatform.android && !kIsWeb) {
    return url.replaceFirst('localhost', '10.0.2.2');
  }
  return url;
}
