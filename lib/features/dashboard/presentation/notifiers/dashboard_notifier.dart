import 'package:banca_app/core/errors/app_exception.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_providers.dart';
import '../../domain/entities/dashboard_entity.dart';
import '../providers/dashboard_providers.dart';
import '../state/dashboard_state.dart';

/// Cuentas y tarjetas en tiempo real: escucha la base de datos y se actualiza sola
/// (transferencias recibidas, pagos del asistente, bloqueo de una tarjeta...).
class DashboardNotifier extends Notifier<DashboardState> {
  @override
  DashboardState build() {
    // Al cambiar de usuario se descarta lo anterior y se vuelve a escuchar.
    ref.watch(authNotifierProvider.select((s) => s.session?.uid));

    final subscription = ref
        .read(watchDashboardUseCaseProvider)()
        .listen(_onAccounts, onError: _onError);
    ref.onDispose(subscription.cancel);

    return const DashboardState(isLoading: true);
  }

  /// Vuelve a escuchar tras un error (por ejemplo, sin conexión al abrir la app).
  void retry() => ref.invalidateSelf();

  void _onAccounts(List<DashboardEntity> accounts) {
    state = DashboardState(accounts: accounts);
  }

  void _onError(Object error) {
    final message =
        error is AppException
            ? error.error.message
            : 'No fue posible cargar las cuentas: $error';
    state = state.copyWith(isLoading: false, errorMessage: message);
  }
}
