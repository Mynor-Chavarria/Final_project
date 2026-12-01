import '../../domain/entities/payment_receipt_entity.dart';

class PaymentReceiptModel {
  const PaymentReceiptModel({
    required this.paymentId,
    required this.amount,
    required this.currency,
    required this.fromBalance,
    required this.favoriteSaved,
  });

  factory PaymentReceiptModel.fromJson(Map<String, dynamic> json) {
    return PaymentReceiptModel(
      paymentId: json['transferId'] as String,
      amount: (json['amount'] as num).toDouble(),
      currency: json['currency'] as String? ?? 'GTQ',
      fromBalance: (json['fromBalance'] as num?)?.toDouble() ?? 0,
      favoriteSaved: json['favoriteSaved'] as bool? ?? false,
    );
  }

  final String paymentId;
  final double amount;
  final String currency;
  final double fromBalance;
  final bool favoriteSaved;

  PaymentReceiptEntity toEntity() {
    return PaymentReceiptEntity(
      paymentId: paymentId,
      amount: amount,
      currency: currency,
      fromBalance: fromBalance,
      favoriteSaved: favoriteSaved,
    );
  }
}
