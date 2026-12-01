import 'package:banca_app/features/dashboard/data/account_number_generator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('el número de cuenta es estable, único por usuario y tiene formato', () {
    final a = generateAccountNumber('uid-a', 3);

    expect(generateAccountNumber('uid-a', 3), a);
    expect(a, matches(RegExp(r'^\d{10}$')));
    expect(generateAccountNumber('uid-a', 4), isNot(a));
    expect(generateAccountNumber('uid-b', 3), isNot(a));

    final numbers = {
      for (var i = 0; i < 500; i++) generateAccountNumber('user-$i', 3),
    };
    expect(numbers, hasLength(500));
  });
}
