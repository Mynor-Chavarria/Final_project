import '../entities/dashboard_entity.dart';
import '../repositories/dashboard_repository.dart';

class WatchDashboardUseCase {
  const WatchDashboardUseCase(this._repository);

  final DashboardRepository _repository;

  Stream<List<DashboardEntity>> call() {
    return _repository.watchMyAccounts();
  }
}
