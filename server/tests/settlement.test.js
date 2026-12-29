const { calculateSettlement } = require('../utils/settlement');

const spent = (paidBy, amountTry) => ({ paidBy, amountTry });

test('herkes eşit ödediyse transfer yok', () => {
  const r = calculateSettlement(['a', 'b', 'c'], [spent('a', 50), spent('b', 50), spent('c', 50)]);
  expect(r).toEqual({ total: 150, perPerson: 50, transfers: [], paid: { a: 50, b: 50, c: 50 } });
});

test('tek kişi ödediyse diğer ikisi ona öder', () => {
  const r = calculateSettlement(['a', 'b', 'c'], [spent('a', 300)]);
  expect(r.transfers).toEqual([
    { from: 'b', to: 'a', amount: 100 },
    { from: 'c', to: 'a', amount: 100 },
  ]);
});

test('kuruşlar kaybolmaz', () => {
  const r = calculateSettlement(['a', 'b', 'c'], [spent('c', 100)]);
  expect(r.transfers.map((t) => t.amount)).toEqual([33.34, 33.33]);
});

test('harcama veya üye yoksa boş sonuç', () => {
  expect(calculateSettlement(['a'], []).transfers).toEqual([]);
  expect(calculateSettlement([], [])).toEqual({ total: 0, perPerson: 0, transfers: [], paid: {} });
});
