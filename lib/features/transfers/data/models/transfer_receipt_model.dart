import '../../domain/entities/transfer_receipt_entity.dart';

class TransferReceiptModel {
  const TransferReceiptModel({
    required this.transferId,
    required this.amount,
    required this.currency,
    required this.fromBalance,
    required this.favoriteSaved,
  });

  factory TransferReceiptModel.fromJson(Map<String, dynamic> json) {
    return TransferReceiptModel(
      transferId: json['transferId'] as String,
      amount: (json['amount'] as num).toDouble(),
      currency: json['currency'] as String? ?? 'GTQ',
      fromBalance: (json['fromBalance'] as num?)?.toDouble() ?? 0,
      favoriteSaved: json['favoriteSaved'] as bool? ?? false,
    );
  }

  final String transferId;
  final double amount;
  final String currency;
  final double fromBalance;
  final bool favoriteSaved;

  TransferReceiptEntity toEntity() {
    return TransferReceiptEntity(
      transferId: transferId,
      amount: amount,
      currency: currency,
      fromBalance: fromBalance,
      favoriteSaved: favoriteSaved,
    );
  }
}
