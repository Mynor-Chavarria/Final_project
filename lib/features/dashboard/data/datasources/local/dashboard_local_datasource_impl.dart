import '../../models/dashboard_account_model.dart';
import 'dashboard_local_datasource.dart';

class DashboardLocalDataSourceImpl implements DashboardLocalDataSource {
  const DashboardLocalDataSourceImpl();

  @override
  Future<List<DashboardAccountModel>> getMyAccounts() async {
    return const [
      DashboardAccountModel(
        id: '0101223344556677',
        productType: 3,
        accountName: 'accountMonetary',
        accountNumber: '3344556677',
        accountHolderName: '',
        currency: 'GTQ',
        availableBalance: 8425.50,
        currentBalance: 8425.50,
        status: 'active',
      ),
      DashboardAccountModel(
        id: '0101998877665544',
        productType: 4,
        accountName: 'accountSaving',
        accountNumber: '8877665544',
        accountHolderName: '',
        currency: 'GTQ',
        availableBalance: 15230.00,
        currentBalance: 15230.00,
        status: 'active',
      ),
    ];
  }
}
