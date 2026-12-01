class PaymentReceiptEntity {
  const PaymentReceiptEntity({
    required this.paymentId,
    required this.amount,
    required this.currency,
    required this.fromBalance,
    required this.favoriteSaved,
  });

  final String paymentId;
  final double amount;
  final String currency;
  final double fromBalance;
  final bool favoriteSaved;

  /// Código corto para mostrar al usuario.
  String get reference =>
      paymentId.replaceAll('-', '').substring(0, 8).toUpperCase();
}
