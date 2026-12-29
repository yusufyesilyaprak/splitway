// Hesaplaşma algoritması (greedy). Aynısının Dart hali:
// lib/utils/settlement_calculator.dart
//
// Ondalık sayı hatalarından kaçınmak için bütün hesap tam sayı kuruşla yapılır.
function calculateSettlement(memberIds, expenses) {
  // Sıralama sabit olmalı ki artan kuruşlar her hesapta aynı kişilere düşsün.
  const members = [...memberIds].sort();
  if (members.length === 0) return { total: 0, perPerson: 0, transfers: [], paid: {} };

  // 1. Kim ne kadar ödedi?
  const paid = new Map(members.map((id) => [id, 0]));
  for (const { paidBy, amountTry } of expenses) {
    if (paid.has(paidBy)) paid.set(paidBy, paid.get(paidBy) + Math.round(amountTry * 100));
  }
  const total = [...paid.values()].reduce((a, b) => a + b, 0);

  // 2. Kişi başı pay. Tam bölünmeyen kuruşlar ilk kişilere birer birer dağıtılır.
  const share = Math.floor(total / members.length);
  const remainder = total % members.length;

  // 3. Bakiye = ödediği - payı. Artı ise alacaklı, eksi ise borçlu.
  const creditors = [];
  const debtors = [];
  members.forEach((id, i) => {
    const balance = paid.get(id) - share - (i < remainder ? 1 : 0);
    if (balance > 0) creditors.push({ id, left: balance });
    if (balance < 0) debtors.push({ id, left: -balance });
  });
  creditors.sort((a, b) => b.left - a.left);
  debtors.sort((a, b) => b.left - a.left);

  // 4. En büyük borçlu en büyük alacaklıya öder, hesabı kapanan listeden düşer.
  const transfers = [];
  let c = 0;
  let d = 0;
  while (c < creditors.length && d < debtors.length) {
    const amount = Math.min(creditors[c].left, debtors[d].left);
    transfers.push({ from: debtors[d].id, to: creditors[c].id, amount: amount / 100 });
    creditors[c].left -= amount;
    debtors[d].left -= amount;
    if (creditors[c].left === 0) c++;
    if (debtors[d].left === 0) d++;
  }

  return {
    total: total / 100,
    perPerson: Math.round(total / members.length) / 100,
    transfers,
    paid: Object.fromEntries([...paid].map(([id, amount]) => [id, amount / 100])),
  };
}

module.exports = { calculateSettlement };
