import '../../domain/entities/favorite_entity.dart';
import '../../domain/entities/transfer_kind.dart';

class FavoriteModel {
  const FavoriteModel({
    required this.id,
    required this.kind,
    required this.alias,
    required this.accountNumber,
    required this.holderName,
    required this.accountType,
    required this.currency,
    this.bankId,
    this.bankName,
  });

  factory FavoriteModel.fromJson(Map<String, dynamic> json) {
    return FavoriteModel(
      id: json['id'] as String,
      kind: TransferKind.fromId(json['kind'] as String?) ?? TransferKind.ach,
      alias: json['alias'] as String? ?? '',
      accountNumber: json['accountNumber'] as String? ?? '',
      holderName: json['holderName'] as String? ?? '',
      accountType: DestinationAccountType.fromId(
        json['accountType'] as String?,
      ),
      currency: json['currency'] as String? ?? 'GTQ',
      bankId: json['bankId'] as String?,
      bankName: json['bankName'] as String?,
    );
  }

  final String id;
  final TransferKind kind;
  final String alias;
  final String accountNumber;
  final String holderName;
  final DestinationAccountType accountType;
  final String currency;
  final String? bankId;
  final String? bankName;

  FavoriteEntity toEntity() {
    return FavoriteEntity(
      id: id,
      kind: kind,
      alias: alias,
      accountNumber: accountNumber,
      holderName: holderName,
      accountType: accountType,
      currency: currency,
      bankId: bankId,
      bankName: bankName,
    );
  }
}
