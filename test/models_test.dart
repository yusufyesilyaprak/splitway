import 'package:flutter_test/flutter_test.dart';
import 'package:splitway/models/expense.dart';
import 'package:splitway/models/expense_category.dart';
import 'package:splitway/models/group.dart';
import 'package:splitway/models/place.dart';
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
      placeId: 'p1',
      createdBy: 'ayse',
      date: DateTime(2026, 12, 26),
    );
    final copy = Expense.fromMap('e1', expense.toMap());
    expect(copy.toMap(), expense.toMap());
    expect(copy.id, 'e1');
  });

  test('Place toMap ve fromMap birbirinin tersidir', () {
    const place = Place(name: 'Roma', country: 'İtalya', createdBy: 'ali');
    expect(Place.fromMap('', place.toMap()).toMap(), place.toMap());
    expect(place.copyWith(visited: true).visited, isTrue);
    expect(place.copyWith(visited: true).name, 'Roma');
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
    expect(Place.fromMap('p', {}).priority, 2);
    expect(Group.fromMap('g', {}).memberIds, isEmpty);
    expect(Group.fromMap('g', {}).nameOf('x'), 'Eski üye');
  });
}
