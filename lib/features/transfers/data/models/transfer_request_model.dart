import '../../domain/entities/transfer_kind.dart';
import '../../domain/entities/transfer_request_entity.dart';

class TransferRequestModel {
  const TransferRequestModel(this._request);

  factory TransferRequestModel.fromEntity(TransferRequestEntity request) {
    return TransferRequestModel(request);
  }

  final TransferRequestEntity _request;

  Map<String, dynamic> toJson() {
    final request = _request;
    final note = request.note?.trim();
    final alias = request.favoriteAlias?.trim();

    return {
      'requestId': request.requestId,
      'kind': request.kind.id,
      'fromAccountId': request.fromAccountId,
      'amount': request.amount,
      if (note != null && note.isNotEmpty) 'note': note,
      if (request.kind == TransferKind.own)
        'toAccountId': request.toAccountId
      else
        'accountNumber': request.accountNumber,
      if (request.kind == TransferKind.ach) ...{
        'bankId': request.bankId,
        'holderName': request.holderName?.trim(),
        'accountType': request.accountType?.id,
      },
      if (request.kind.supportsFavorites && alias != null && alias.isNotEmpty)
        'saveFavorite': {'alias': alias},
    };
  }
}
