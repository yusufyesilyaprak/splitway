import '../models/expense.dart';
import '../models/settlement.dart';

/// Hesaplaşma algoritması (greedy). Normalde sunucu hesaplar
/// (`server/utils/settlement.js`), sunucuya ulaşılamazsa bu kullanılır.
///
/// Ondalık sayı hatalarından kaçınmak için bütün hesap tam sayı kuruşla yapılır.
Settlement calculateSettlement(List<String> memberIds, List<Expense> expenses) {
  // Sıralama sabit olmalı ki artan kuruşlar her hesapta aynı kişilere düşsün.
  final members = [...memberIds]..sort();
  if (members.isEmpty) {
    return const Settlement(total: 0, perPerson: 0, transfers: []);
  }

  // 1. Kim ne kadar ödedi?
  final paid = {for (final id in members) id: 0};
  for (final expense in expenses) {
    if (!paid.containsKey(expense.paidBy)) continue;
    paid[expense.paidBy] =
        paid[expense.paidBy]! + (expense.amountTry * 100).round();
  }
  final total = paid.values.fold(0, (a, b) => a + b);

  // 2. Kişi başı pay. Tam bölünmeyen kuruşlar ilk kişilere birer birer dağıtılır.
  final share = total ~/ members.length;
  final remainder = total % members.length;

  // 3. Bakiye = ödediği - payı. Artı ise alacaklı, eksi ise borçlu.
  final creditors = <_Balance>[];
  final debtors = <_Balance>[];
  for (final (i, id) in members.indexed) {
    final balance = paid[id]! - share - (i < remainder ? 1 : 0);
    if (balance > 0) creditors.add(_Balance(id, balance));
    if (balance < 0) debtors.add(_Balance(id, -balance));
  }
  creditors.sort(_Balance.largestFirst);
  debtors.sort(_Balance.largestFirst);

  // 4. En büyük borçlu en büyük alacaklıya öder, hesabı kapanan listeden düşer.
  final transfers = <Transfer>[];
  var c = 0;
  var d = 0;
  while (c < creditors.length && d < debtors.length) {
    final creditor = creditors[c];
    final debtor = debtors[d];
    final amount = creditor.left < debtor.left ? creditor.left : debtor.left;
    transfers.add(
      Transfer(from: debtor.id, to: creditor.id, amount: amount / 100),
    );
    creditor.left -= amount;
    debtor.left -= amount;
    if (creditor.left == 0) c++;
    if (debtor.left == 0) d++;
  }

  return Settlement(
    total: total / 100,
    perPerson: (total / members.length).round() / 100,
    transfers: transfers,
    paid: paid.map((id, amount) => MapEntry(id, amount / 100)),
  );
}

class _Balance {
  _Balance(this.id, this.left);
  final String id;
  int left;

  /// Tutarlar eşitse id'ye bakılır, böylece sonuç sunucuyla aynı çıkar.
  static int largestFirst(_Balance a, _Balance b) {
    final byAmount = b.left.compareTo(a.left);
    return byAmount != 0 ? byAmount : a.id.compareTo(b.id);
  }
}
