class TransferReceiptEntity {
  const TransferReceiptEntity({
    required this.transferId,
    required this.amount,
    required this.currency,
    required this.fromBalance,
    required this.favoriteSaved,
  });

  final String transferId;
  final double amount;
  final String currency;
  final double fromBalance;
  final bool favoriteSaved;

  /// Código corto para mostrar al usuario.
  String get reference =>
      transferId.replaceAll('-', '').substring(0, 8).toUpperCase();
}
