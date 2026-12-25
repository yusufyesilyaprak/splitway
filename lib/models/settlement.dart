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
  });

  final double total;
  final double perPerson;
  final List<Transfer> transfers;

  factory Settlement.fromMap(Map<String, dynamic> map) => Settlement(
    total: (map['total'] as num).toDouble(),
    perPerson: (map['perPerson'] as num).toDouble(),
    transfers: [
      for (final item in map['transfers'] as List)
        Transfer.fromMap(item as Map<String, dynamic>),
    ],
  );
}
