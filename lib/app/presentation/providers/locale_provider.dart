import 'dart:ui';

import 'package:banca_app/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AppLocaleNotifier extends Notifier<Locale?> {
  @override
  Locale? build() => null;

  void setLanguageCode(String languageCode) {
    state = Locale(languageCode);
  }
}

final appLocaleProvider = NotifierProvider<AppLocaleNotifier, Locale?>(
  AppLocaleNotifier.new,
);

/// Idioma efectivo de la app: el elegido en Configuración o, si no eligió, el del dispositivo.
/// Si el del dispositivo no está soportado, el mismo que usa Flutter por defecto (el primero soportado).
final appLanguageCodeProvider = Provider<String>((ref) {
  const supported = AppLocalizations.supportedLocales;
  final code =
      ref.watch(appLocaleProvider)?.languageCode ??
      PlatformDispatcher.instance.locale.languageCode;
  return supported.any((locale) => locale.languageCode == code)
      ? code
      : supported.first.languageCode;
});
