import '../../../../../core/network/network.dart';
import '../../models/account_lookup_model.dart';
import '../../models/bank_model.dart';
import '../../models/favorite_model.dart';
import '../../models/transfer_receipt_model.dart';
import '../../models/transfer_request_model.dart';
import 'transfer_remote_datasource.dart';

class TransferRemoteDataSourceImpl implements TransferRemoteDataSource {
  const TransferRemoteDataSourceImpl(this._client);

  final AppHttpClient _client;

  @override
  Future<List<BankModel>> getBanks() async {
    final response = await _client.get<List<dynamic>>('/banks');
    return _asList(
      response.data,
    ).map(BankModel.fromJson).toList(growable: false);
  }

  @override
  Future<List<FavoriteModel>> getFavorites() async {
    final response = await _client.get<List<dynamic>>('/favorites');
    return _asList(
      response.data,
    ).map(FavoriteModel.fromJson).toList(growable: false);
  }

  @override
  Future<void> deleteFavorite(String favoriteId) async {
    await _client.delete<Map<String, dynamic>>(
      '/favorites/${Uri.encodeComponent(favoriteId)}',
    );
  }

  @override
  Future<AccountLookupModel> lookupAccount(String accountNumber) async {
    final response = await _client.get<Map<String, dynamic>>(
      '/transfers/lookup',
      queryParameters: {'accountNumber': accountNumber},
    );
    return AccountLookupModel.fromJson(response.data!);
  }

  @override
  Future<TransferReceiptModel> createTransfer(
    TransferRequestModel request,
  ) async {
    final response = await _client.post<Map<String, dynamic>>(
      '/transfers',
      data: request.toJson(),
    );
    return TransferReceiptModel.fromJson(response.data!);
  }

  List<Map<String, dynamic>> _asList(List<dynamic>? data) {
    return (data ?? const []).cast<Map<String, dynamic>>();
  }
}
