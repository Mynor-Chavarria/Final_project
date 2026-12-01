import '../../../../core/utils/stream_utils.dart';
import '../../../auth/domain/entities/auth_session.dart';
import '../../domain/entities/dashboard_entity.dart';
import '../../domain/repositories/dashboard_repository.dart';
import '../account_number_generator.dart';
import '../datasources/local/dashboard_local_datasource.dart';
import '../datasources/remote/dashboard_firestore_datasource.dart';
import '../models/dashboard_account_model.dart';

class DashboardRepositoryImpl implements DashboardRepository {
  const DashboardRepositoryImpl({
    required DashboardLocalDataSource localDataSource,
    required DashboardFirestoreDataSource firestoreDataSource,
    required AuthSession? Function() sessionProvider,
  }) : _localDataSource = localDataSource,
       _firestoreDataSource = firestoreDataSource,
       _sessionProvider = sessionProvider;

  final DashboardLocalDataSource _localDataSource;
  final DashboardFirestoreDataSource _firestoreDataSource;
  final AuthSession? Function() _sessionProvider;

  @override
  Future<List<DashboardEntity>> getMyAccounts() async {
    final session = _sessionProvider();
    if (session == null) {
      return [];
    }

    final accounts = await _accountsSeededIfEmpty(session);
    final cards = await _firestoreDataSource.getCreditCards(uid: session.uid);

    return _toEntities(session, [...accounts, ...cards]);
  }

  @override
  Stream<List<DashboardEntity>> watchMyAccounts() async* {
    final session = _sessionProvider();
    if (session == null) {
      yield const [];
      return;
    }

    // Un usuario nuevo no tiene cuentas todavía: se crean antes de escuchar los cambios.
    await _accountsSeededIfEmpty(session);

    yield* combineLatest2(
      _firestoreDataSource.watchAccounts(uid: session.uid),
      _firestoreDataSource.watchCreditCards(uid: session.uid),
      (accounts, cards) => _toEntities(session, [...accounts, ...cards]),
    );
  }

  Future<List<DashboardAccountModel>> _accountsSeededIfEmpty(
    AuthSession session,
  ) async {
    var accounts = await _firestoreDataSource.getAccounts(uid: session.uid);
    if (accounts.isEmpty) {
      final seedAccounts = await _localDataSource.getMyAccounts();
      await _firestoreDataSource.seedAccounts(
        uid: session.uid,
        accounts: seedAccounts
            .map(
              (account) => account.copyWith(
                accountHolderName: _resolveAccountHolderName(session),
                accountNumber: generateAccountNumber(
                  session.uid,
                  account.productType,
                ),
              ),
            )
            .toList(growable: false),
      );
      accounts = await _firestoreDataSource.getAccounts(uid: session.uid);
    }
    return accounts;
  }

  List<DashboardEntity> _toEntities(
    AuthSession session,
    List<DashboardAccountModel> models,
  ) {
    final accountHolderName = _resolveAccountHolderName(session);

    return models
        .map(
          (account) =>
              account
                  .copyWith(
                    accountHolderName:
                        accountHolderName.isEmpty
                            ? account.accountHolderName
                            : accountHolderName,
                  )
                  .toEntity(),
        )
        .toList(growable: false);
  }

  String _resolveAccountHolderName(AuthSession? session) {
    if (session == null) {
      return '';
    }

    final fullName = [session.firstName, session.lastName]
        .whereType<String>()
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .join(' ');

    if (fullName.isNotEmpty) {
      return fullName;
    }

    if (session.username.trim().isNotEmpty) {
      return session.username.trim();
    }

    return session.email.trim();
  }
}
