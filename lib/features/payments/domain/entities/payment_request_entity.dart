import 'payment_kind.dart';

class PaymentRequestEntity {
  const PaymentRequestEntity({
    required this.requestId,
    required this.kind,
    required this.fromAccountId,
    required this.providerId,
    required this.reference,
    required this.amount,
    this.favoriteAlias,
  });

  /// Identificador de idempotencia: reenviar la misma solicitud nunca cobra dos veces.
  final String requestId;
  final PaymentKind kind;
  final String fromAccountId;
  final String providerId;
  final String reference;
  final double amount;

  /// Si no es nulo, el servicio o teléfono se guarda como favorito con este alias.
  final String? favoriteAlias;
}
