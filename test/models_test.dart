import 'package:flutter_test/flutter_test.dart';
import 'package:splitway/models/expense.dart';
import 'package:splitway/models/expense_category.dart';
import 'package:splitway/models/group.dart';
import 'package:splitway/widgets/avatar.dart';

void main() {
  test('Expense toMap ve fromMap birbirinin tersidir', () {
    final expense = Expense(
      id: 'e1',
      title: 'Yemek',
      shop: 'Taverna',
      category: ExpenseCategory.food,
      amount: 20,
      currency: 'EUR',
      amountTry: 1103.81,
      paidBy: 'ali',
      createdBy: 'ayse',
      date: DateTime(2026, 12, 26),
    );
    final copy = Expense.fromMap('e1', expense.toMap());
    expect(copy.toMap(), expense.toMap());
    expect(copy.id, 'e1');
  });

  test('seçilen avatar gösterilir, seçmeyenlere başkasınınki verilmez', () {
    Group group(Map<String, String> avatars) => Group.fromMap('g', {
      'memberIds': ['ali', 'ayse', 'can'],
      'memberAvatars': avatars,
    });
    final taken = Avatar.of('ali');
    final chosen = group({'can': taken.name});
    expect(chosen.toMap()['memberAvatars'], {'can': taken.name});
    expect(Avatar.inGroup(chosen, 'can'), taken);
    expect({
      for (final id in chosen.memberIds) Avatar.inGroup(chosen, id),
    }, hasLength(3));
    // Tanınmayan isim uygulamayı bozmaz.
    expect(Avatar.inGroup(group({'ali': 'yok'}), 'ali'), taken);
    expect(group({}).toMap().containsKey('memberAvatars'), isFalse);
  });

  test('eksik alanlara varsayılan değer atanır', () {
    expect(Expense.fromMap('e', {}).currency, 'TRY');
    expect(Expense.fromMap('e', {}).category, ExpenseCategory.other);
    expect(Group.fromMap('g', {}).memberIds, isEmpty);
    expect(Group.fromMap('g', {}).nameOf('x'), 'Eski üye');
  });
}
