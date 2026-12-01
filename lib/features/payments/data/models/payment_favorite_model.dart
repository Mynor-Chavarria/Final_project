import '../../domain/entities/payment_favorite_entity.dart';
import '../../domain/entities/payment_kind.dart';

class PaymentFavoriteModel {
  const PaymentFavoriteModel({
    required this.id,
    required this.kind,
    required this.alias,
    required this.providerId,
    required this.providerName,
    required this.reference,
  });

  factory PaymentFavoriteModel.fromJson(Map<String, dynamic> json) {
    return PaymentFavoriteModel(
      id: json['id'] as String,
      kind:
          PaymentKind.fromId(json['kind'] as String?) ??
          PaymentKind.servicePayment,
      alias: json['alias'] as String? ?? '',
      providerId: json['providerId'] as String? ?? '',
      providerName: json['providerName'] as String? ?? '',
      reference: json['reference'] as String? ?? '',
    );
  }

  final String id;
  final PaymentKind kind;
  final String alias;
  final String providerId;
  final String providerName;
  final String reference;

  PaymentFavoriteEntity toEntity() {
    return PaymentFavoriteEntity(
      id: id,
      kind: kind,
      alias: alias,
      providerId: providerId,
      providerName: providerName,
      reference: reference,
    );
  }
}
