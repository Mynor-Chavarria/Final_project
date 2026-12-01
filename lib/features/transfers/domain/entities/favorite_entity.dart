import 'transfer_kind.dart';

class FavoriteEntity {
  const FavoriteEntity({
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

  final String id;
  final TransferKind kind;
  final String alias;
  final String accountNumber;
  final String holderName;
  final DestinationAccountType accountType;
  final String currency;

  /// Solo ACH.
  final String? bankId;
  final String? bankName;
}
