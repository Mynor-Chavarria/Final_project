import '../entities/dashboard_entity.dart';

abstract class DashboardRepository {
  Future<List<DashboardEntity>> getMyAccounts();

  /// Cuentas y tarjetas del usuario en tiempo real: emite de nuevo cada vez que cambian en la base de datos.
  Stream<List<DashboardEntity>> watchMyAccounts();
}
