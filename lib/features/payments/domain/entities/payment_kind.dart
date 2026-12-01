/// Tipos de pago. `id` coincide con el valor que usa el backend.
enum PaymentKind {
  servicePayment('service_payment'),
  recharge('recharge');

  const PaymentKind(this.id);

  final String id;

  /// Los teléfonos de Guatemala tienen 8 dígitos.
  static const phoneDigits = 8;

  /// Montos permitidos para una recarga móvil.
  static const minRecharge = 5.0;
  static const maxRecharge = 500.0;

  bool get isRecharge => this == recharge;

  /// Quita espacios y guiones; en teléfonos también el prefijo +502.
  String normalizeReference(String value) {
    if (!isRecharge) return value.trim();
    final digits = value.replaceAll(RegExp(r'\D'), '');
    return digits.length == phoneDigits + 3 && digits.startsWith('502')
        ? digits.substring(3)
        : digits;
  }

  /// Teléfono de 8 dígitos (recargas) o contrato/contador de 3 a 30 caracteres (servicios).
  bool isValidReference(String normalized) {
    return isRecharge
        ? normalized.length == phoneDigits
        : RegExp(r'^[A-Za-z0-9-]{3,30}$').hasMatch(normalized);
  }

  /// Las recargas solo admiten un rango de montos; los servicios, cualquiera positivo.
  bool isValidAmount(double amount) {
    if (amount <= 0) return false;
    return !isRecharge || (amount >= minRecharge && amount <= maxRecharge);
  }

  static PaymentKind? fromId(String? id) {
    for (final kind in values) {
      if (kind.id == id) return kind;
    }
    return null;
  }
}
