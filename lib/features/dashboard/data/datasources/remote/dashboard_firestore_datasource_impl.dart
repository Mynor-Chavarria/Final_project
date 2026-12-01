import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../../core/errors/app_error.dart';
import '../../../../../core/errors/app_exception.dart';
import '../../../../../core/firebase/firestore_paths.dart';
import '../../models/dashboard_account_model.dart';
import 'dashboard_firestore_datasource.dart';

class DashboardFirestoreDataSourceImpl implements DashboardFirestoreDataSource {
  const DashboardFirestoreDataSourceImpl(this._firestore);

  final FirebaseFirestore _firestore;

  @override
  Future<List<DashboardAccountModel>> getAccounts({required String uid}) async {
    try {
      final snapshot = await _accountsQuery(uid).get();
      return _accountsFrom(snapshot);
    } on FirebaseException catch (error) {
      throw _exception(error, action: 'leer las cuentas');
    }
  }

  @override
  Stream<List<DashboardAccountModel>> watchAccounts({required String uid}) {
    return _watch(
      _accountsQuery(uid).snapshots().map(_accountsFrom),
      action: 'leer las cuentas',
    );
  }

  @override
  Future<List<DashboardAccountModel>> getCreditCards({
    required String uid,
  }) async {
    try {
      final snapshot =
          await _firestore.collection(FirestorePaths.userCards(uid)).get();
      return _creditCardsFrom(snapshot);
    } on FirebaseException catch (error) {
      throw _exception(error, action: 'leer las tarjetas');
    }
  }

  @override
  Stream<List<DashboardAccountModel>> watchCreditCards({required String uid}) {
    return _watch(
      _firestore
          .collection(FirestorePaths.userCards(uid))
          .snapshots()
          .map(_creditCardsFrom),
      action: 'leer las tarjetas',
    );
  }

  Query<Map<String, dynamic>> _accountsQuery(String uid) {
    return _firestore
        .collection(FirestorePaths.userAccounts(uid))
        .orderBy('productType');
  }

  List<DashboardAccountModel> _accountsFrom(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) {
    return snapshot.docs
        .map(
          (doc) =>
              DashboardAccountModel.fromJson({'id': doc.id, ...doc.data()}),
        )
        .toList(growable: false);
  }

  /// Las tarjetas de débito no tienen saldo propio y no se listan aquí.
  List<DashboardAccountModel> _creditCardsFrom(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) {
    return snapshot.docs
        .where((doc) => (doc.data()['productType'] as num?)?.toInt() == 20)
        .map(
          (doc) =>
              DashboardAccountModel.fromJson({'id': doc.id, ...doc.data()}),
        )
        .toList(growable: false);
  }

  Stream<T> _watch<T>(Stream<T> source, {required String action}) {
    return source.transform(
      StreamTransformer<T, T>.fromHandlers(
        handleError: (error, stackTrace, sink) {
          sink.addError(
            error is FirebaseException
                ? _exception(error, action: action)
                : error,
            stackTrace,
          );
        },
      ),
    );
  }

  AppException _exception(FirebaseException error, {required String action}) {
    return AppException(
      AppError(
        type: AppErrorType.unknown,
        message: _messageFromFirestoreError(error, action: action),
        details: error,
      ),
    );
  }

  @override
  Future<void> seedAccounts({
    required String uid,
    required List<DashboardAccountModel> accounts,
  }) async {
    try {
      final batch = _firestore.batch();
      for (final account in accounts) {
        final reference = _firestore.doc(
          FirestorePaths.userAccount(uid, account.id),
        );
        batch.set(reference, {
          ...account.toFirestore(),
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      await batch.commit();
    } on FirebaseException catch (error) {
      throw AppException(
        AppError(
          type: AppErrorType.unknown,
          message: _messageFromFirestoreError(
            error,
            action: 'crear las cuentas',
          ),
          details: error,
        ),
      );
    }
  }

  String _messageFromFirestoreError(
    FirebaseException error, {
    required String action,
  }) {
    final detail = error.message?.trim();
    final suffix =
        detail == null || detail.isEmpty
            ? error.code
            : '${error.code}: $detail';

    return 'No fue posible $action en Firestore. ($suffix)';
  }
}
