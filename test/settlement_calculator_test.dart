import 'package:flutter_test/flutter_test.dart';
import 'package:splitway/models/expense.dart';
import 'package:splitway/utils/settlement_calculator.dart';

Expense spent(String uid, double amountTry) => Expense(
  title: 'x',
  amount: amountTry,
  currency: 'TRY',
  amountTry: amountTry,
  paidBy: uid,
  createdBy: uid,
  date: DateTime(2026),
);

void main() {
  test('herkes eşit ödediyse transfer yok', () {
    final result = calculateSettlement(
      ['a', 'b', 'c'],
      [spent('a', 50), spent('b', 50), spent('c', 50)],
    );
    expect(result.transfers, isEmpty);
    expect(result.perPerson, 50);
    expect(result.paid, {'a': 50, 'b': 50, 'c': 50});
  });

  test('tek kişi ödediyse 2 transfer olur', () {
    final result = calculateSettlement(['a', 'b', 'c'], [spent('a', 300)]);
    expect(result.transfers.map((t) => (t.from, t.to, t.amount)), [
      ('b', 'a', 100.0),
      ('c', 'a', 100.0),
    ]);
  });

  test('kuruşlar kaybolmaz', () {
    final result = calculateSettlement(['a', 'b', 'c'], [spent('c', 100)]);
    expect(result.transfers.map((t) => t.amount), [33.34, 33.33]);
  });

  test('harcama veya üye yoksa boş sonuç', () {
    expect(calculateSettlement(['a'], []).transfers, isEmpty);
    expect(calculateSettlement([], []).total, 0);
  });
}
