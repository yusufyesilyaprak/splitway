import 'package:flutter/material.dart';

/// Harcama türü. Veritabanında ismi saklanır (`category: 'food'`).
/// Aynı liste `firestore.rules` içinde de var.
enum ExpenseCategory {
  food('Yemek', Icons.restaurant, Color(0xFFD9541E)),
  transport('Ulaşım', Icons.directions_bus, Color(0xFF1668A8)),
  lodging('Konaklama', Icons.hotel, Color(0xFF6A4CE2)),
  shopping('Alışveriş', Icons.shopping_bag, Color(0xFFC23B78)),
  activity('Gezi', Icons.confirmation_number, Color(0xFF0A7F5A)),
  other('Diğer', Icons.receipt_long, Color(0xFF5B6B7A));

  const ExpenseCategory(this.label, this.icon, this.color);

  final String label;
  final IconData icon;
  final Color color;

  /// Kategorisi olmayan eski kayıtlar "Diğer" sayılır.
  static ExpenseCategory byName(String? name) =>
      values.asNameMap()[name] ?? other;
}
