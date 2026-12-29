import 'package:cloud_firestore/cloud_firestore.dart';

import 'expense_category.dart';

/// Grup harcaması (`groups/{groupId}/expenses/{id}`).
class Expense {
  const Expense({
    this.id = '',
    required this.title,
    this.shop = '',
    this.category = ExpenseCategory.other,
    required this.amount,
    required this.currency,
    required this.amountTry,
    required this.paidBy,
    this.placeId,
    required this.createdBy,
    required this.date,
  });

  /// Henüz kaydedilmemiş harcamalarda boştur.
  final String id;
  final String title;

  /// Alışveriş yapılan dükkân, hatıra olarak tutulur (isteğe bağlı).
  final String shop;
  final ExpenseCategory category;
  final double amount;
  final String currency;

  /// Kaydedildiği andaki kurla TL karşılığı. Kur sonradan değişse de sabit kalır.
  final double amountTry;
  final String paidBy;

  /// Hangi geziye ait olduğu (isteğe bağlı).
  final String? placeId;
  final String createdBy;
  final DateTime date;

  factory Expense.fromMap(String id, Map<String, dynamic> map) => Expense(
    id: id,
    title: map['title'] as String? ?? '',
    shop: map['shop'] as String? ?? '',
    category: ExpenseCategory.byName(map['category'] as String?),
    amount: (map['amount'] as num?)?.toDouble() ?? 0,
    currency: map['currency'] as String? ?? 'TRY',
    amountTry: (map['amountTry'] as num?)?.toDouble() ?? 0,
    paidBy: map['paidBy'] as String? ?? '',
    placeId: map['placeId'] as String?,
    createdBy: map['createdBy'] as String? ?? '',
    date: (map['date'] as Timestamp?)?.toDate() ?? DateTime(2000),
  );

  Map<String, dynamic> toMap() => {
    'title': title,
    'shop': shop,
    'category': category.name,
    'amount': amount,
    'currency': currency,
    'amountTry': amountTry,
    'paidBy': paidBy,
    'placeId': placeId,
    'createdBy': createdBy,
    'date': Timestamp.fromDate(date),
  };

  Expense copyWith({String? title, double? amount, double? amountTry}) =>
      Expense(
        id: id,
        title: title ?? this.title,
        shop: shop,
        category: category,
        amount: amount ?? this.amount,
        currency: currency,
        amountTry: amountTry ?? this.amountTry,
        paidBy: paidBy,
        placeId: placeId,
        createdBy: createdBy,
        date: date,
      );
}
