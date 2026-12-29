/// Tek bir ödeme: [from] kişisi [to] kişisine [amount] TL öder.
class Transfer {
  const Transfer({required this.from, required this.to, required this.amount});

  final String from;
  final String to;
  final double amount;

  factory Transfer.fromMap(Map<String, dynamic> map) => Transfer(
    from: map['from'] as String,
    to: map['to'] as String,
    amount: (map['amount'] as num).toDouble(),
  );
}

/// Grubun hesaplaşma sonucu.
class Settlement {
  const Settlement({
    required this.total,
    required this.perPerson,
    required this.transfers,
    this.paid = const {},
  });

  final double total;
  final double perPerson;
  final List<Transfer> transfers;

  /// Her üyenin ödediği toplam (TL).
  final Map<String, double> paid;

  /// Kişinin toplam borcu, yoksa 0.
  double debtOf(String uid) => transfers
      .where((transfer) => transfer.from == uid)
      .fold(0, (sum, transfer) => sum + transfer.amount);

  factory Settlement.fromMap(Map<String, dynamic> map) => Settlement(
    total: (map['total'] as num).toDouble(),
    perPerson: (map['perPerson'] as num).toDouble(),
    transfers: [
      for (final item in map['transfers'] as List)
        Transfer.fromMap(item as Map<String, dynamic>),
    ],
    paid: {
      for (final MapEntry(:key, :value)
          in (map['paid'] as Map<String, dynamic>? ?? const {}).entries)
        key: (value as num).toDouble(),
    },
  );
}
