import '../../models/dashboard_account_model.dart';

abstract class DashboardFirestoreDataSource {
  Future<List<DashboardAccountModel>> getAccounts({required String uid});

  /// Cuentas en tiempo real (colección `accounts`).
  Stream<List<DashboardAccountModel>> watchAccounts({required String uid});

  /// Tarjetas de crédito (colección `cards`, escrita solo por el backend).
  Future<List<DashboardAccountModel>> getCreditCards({required String uid});

  /// Tarjetas de crédito en tiempo real.
  Stream<List<DashboardAccountModel>> watchCreditCards({required String uid});

  Future<void> seedAccounts({
    required String uid,
    required List<DashboardAccountModel> accounts,
  });
}
