import 'transfer_kind.dart';

/// Cuenta BAM de un tercero ya validada (titular visible para confirmar el destino).
class AccountLookupEntity {
  const AccountLookupEntity({
    required this.accountNumber,
    required this.holderName,
    required this.accountType,
    required this.currency,
  });

  final String accountNumber;
  final String holderName;
  final DestinationAccountType accountType;
  final String currency;
}
