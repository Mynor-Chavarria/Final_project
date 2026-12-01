/// Número de cuenta BAM único y estable por usuario y tipo de producto: 10 dígitos.
///
/// La app siembra las cuentas de cada usuario nuevo: si todos recibieran el mismo número no se les
/// podría transferir por número de cuenta (terceros).
String generateAccountNumber(String uid, int productType) {
  final source = '$uid:$productType';
  var first = 7;
  var second = 13;
  for (final unit in source.codeUnits) {
    first = (first * 31 + unit) & 0xFFFFFFFF;
    second = (second * 37 + unit * 17) & 0xFFFFFFFF;
  }

  return (first % 100000).toString().padLeft(5, '0') +
      (second % 100000).toString().padLeft(5, '0');
}
