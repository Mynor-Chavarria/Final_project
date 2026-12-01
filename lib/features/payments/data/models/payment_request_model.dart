import '../../domain/entities/payment_request_entity.dart';

class PaymentRequestModel {
  const PaymentRequestModel(this._request);

  factory PaymentRequestModel.fromEntity(PaymentRequestEntity request) {
    return PaymentRequestModel(request);
  }

  final PaymentRequestEntity _request;

  Map<String, dynamic> toJson() {
    final request = _request;
    final alias = request.favoriteAlias?.trim();

    return {
      'requestId': request.requestId,
      'kind': request.kind.id,
      'fromAccountId': request.fromAccountId,
      'providerId': request.providerId,
      'reference': request.reference,
      'amount': request.amount,
      if (alias != null && alias.isNotEmpty) 'saveFavorite': {'alias': alias},
    };
  }
}
