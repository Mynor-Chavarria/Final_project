import 'payment_kind.dart';

class PaymentFavoriteEntity {
  const PaymentFavoriteEntity({
    required this.id,
    required this.kind,
    required this.alias,
    required this.providerId,
    required this.providerName,
    required this.reference,
  });

  final String id;
  final PaymentKind kind;
  final String alias;
  final String providerId;
  final String providerName;

  /// Número de contrato o contador (servicios) o de teléfono (recargas).
  final String reference;
}
