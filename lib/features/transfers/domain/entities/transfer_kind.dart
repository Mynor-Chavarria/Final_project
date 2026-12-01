/// Tipos de transferencia. `id` coincide con el valor que usa el backend.
enum TransferKind {
  own('own'),
  thirdParty('third_party'),
  ach('ach');

  const TransferKind(this.id);

  final String id;

  /// Las cuentas BAM tienen exactamente 10 dígitos.
  static const bamAccountDigits = 10;

  /// Las cuentas de otros bancos (ACH) varían de longitud entre 6 y 20 dígitos.
  static const achMinAccountDigits = 6;
  static const achMaxAccountDigits = 20;

  /// Terceros y ACH permiten guardar el destino como favorito.
  bool get supportsFavorites => this != own;

  /// Valida el número de cuenta destino (solo dígitos) según el tipo de transferencia.
  bool isValidAccountNumber(String digits) {
    return switch (this) {
      own => true,
      thirdParty => digits.length == bamAccountDigits,
      ach =>
        digits.length >= achMinAccountDigits &&
            digits.length <= achMaxAccountDigits,
    };
  }

  static TransferKind? fromId(String? id) {
    for (final kind in values) {
      if (kind.id == id) return kind;
    }
    return null;
  }
}

enum DestinationAccountType {
  monetaria('monetaria'),
  ahorro('ahorro');

  const DestinationAccountType(this.id);

  final String id;

  static DestinationAccountType fromId(String? id) {
    return values.firstWhere(
      (type) => type.id == id,
      orElse: () => DestinationAccountType.monetaria,
    );
  }
}
