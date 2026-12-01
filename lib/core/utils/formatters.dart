import 'package:intl/intl.dart';

/// Solo dígitos: los números de cuenta o de teléfono pueden escribirse con espacios o guiones.
String digitsOf(String value) => value.replaceAll(RegExp(r'\D'), '');

String formatMoney(String currency, double amount) {
  final symbol = currency == 'USD' ? r'$' : 'Q';
  return '$symbol ${NumberFormat('#,##0.00', 'en_US').format(amount)}';
}

/// Acepta "425.50" o "425,50".
double? parseAmount(String text) {
  return double.tryParse(text.trim().replaceAll(',', '.'));
}
