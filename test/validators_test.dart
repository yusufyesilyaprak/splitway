import 'package:flutter_test/flutter_test.dart';
import 'package:splitway/utils/formatters.dart';
import 'package:splitway/utils/validators.dart';

void main() {
  test('e-posta', () {
    expect(Validators.email(''), isNotNull);
    expect(Validators.email('abc'), isNotNull);
    expect(Validators.email('a@b.com'), isNull);
  });

  test('şifre en az 8 karakter', () {
    expect(Validators.password('1234567'), isNotNull);
    expect(Validators.password('12345678'), isNull);
  });

  test('tutar', () {
    for (final wrong in ['', 'abc', '0', '-5', '1,234', '99999999999']) {
      expect(Validators.amount(wrong), isNotNull, reason: wrong);
    }
    expect(Validators.amount('12,50'), isNull);
  });

  test('davet kodu 6 karakter', () {
    expect(Validators.inviteCode('K7P2Q'), isNotNull);
    expect(Validators.inviteCode('K7P2QX'), isNull);
  });

  test('Türkçe tutar yazımı', () {
    expect(parseAmount('12.5'), 12.5);
    expect(parseAmount('1.250'), 1250);
    expect(parseAmount('1.250,75'), 1250.75);
    expect(formatMoney(1250.5), '1.250,50 ₺');
  });
}
