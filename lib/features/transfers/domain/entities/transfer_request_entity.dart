import 'transfer_kind.dart';

class TransferRequestEntity {
  const TransferRequestEntity({
    required this.requestId,
    required this.kind,
    required this.fromAccountId,
    required this.amount,
    this.note,
    this.toAccountId,
    this.accountNumber,
    this.bankId,
    this.holderName,
    this.accountType,
    this.favoriteAlias,
  });

  /// Identificador de idempotencia: reenviar la misma solicitud nunca duplica la transferencia.
  final String requestId;
  final TransferKind kind;
  final String fromAccountId;
  final double amount;
  final String? note;

  /// Solo propias.
  final String? toAccountId;

  /// Terceros y ACH.
  final String? accountNumber;

  /// Solo ACH.
  final String? bankId;
  final String? holderName;
  final DestinationAccountType? accountType;

  /// Si no es nulo, el destino se guarda como favorito con este alias.
  final String? favoriteAlias;
}
