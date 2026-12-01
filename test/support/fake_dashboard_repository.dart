import 'dart:async';

import 'package:banca_app/features/dashboard/domain/entities/dashboard_entity.dart';
import 'package:banca_app/features/dashboard/domain/repositories/dashboard_repository.dart';

/// Repositorio del panel para pruebas: permite emitir cuentas (y errores) a mano, como si Firestore cambiara.
class FakeDashboardRepository implements DashboardRepository {
  FakeDashboardRepository({this.initial});

  /// Se emite apenas alguien escucha.
  final List<DashboardEntity>? initial;

  final controller = StreamController<List<DashboardEntity>>.broadcast();

  /// Cuántas veces se empezó a escuchar (cada reintento cuenta una).
  int listens = 0;

  @override
  Future<List<DashboardEntity>> getMyAccounts() async => initial ?? const [];

  @override
  Stream<List<DashboardEntity>> watchMyAccounts() async* {
    listens++;
    if (initial != null) yield initial!;
    yield* controller.stream;
  }
}

DashboardEntity fakeAccount({
  String id = 'a1',
  double balance = 100,
  String status = 'active',
  int productType = 3,
}) {
  return DashboardEntity(
    id: id,
    productType: productType,
    accountName: 'accountMonetary',
    accountNumber: '3344556677',
    accountHolderName: 'Mynor',
    currency: 'GTQ',
    availableBalance: balance,
    status: status,
  );
}
