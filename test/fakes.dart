import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' show User;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:splitway/core/exceptions.dart';
import 'package:splitway/main.dart';
import 'package:splitway/models/expense.dart';
import 'package:splitway/models/expense_category.dart';
import 'package:splitway/models/group.dart';
import 'package:splitway/models/place.dart';
import 'package:splitway/models/settlement.dart';
import 'package:splitway/services/api_service.dart';
import 'package:splitway/services/auth_service.dart';
import 'package:splitway/services/firestore_service.dart';
import 'package:splitway/services/reminder_service.dart';

/// Ekran testleri için Firebase'siz çalışan sahte servisler.
class FakeUser extends Fake implements User {
  FakeUser({this.emailVerified = true});

  @override
  final bool emailVerified;
  @override
  String get uid => 'ali';
  @override
  String get displayName => 'Ali';
  @override
  String get email => 'ali@test.com';
}

class FakeAuthService extends Fake implements AuthService {
  FakeAuthService({bool signedIn = false, this.linkOpened = true})
    : currentUser = signedIn ? FakeUser(emailVerified: linkOpened) : null;

  /// Kullanıcı e-postadaki doğrulama bağlantısını açtı mı?
  bool linkOpened;
  int sentEmails = 0;

  final _changes = StreamController<User?>.broadcast();

  @override
  User? currentUser;

  @override
  Stream<User?> get userChanges async* {
    yield currentUser;
    yield* _changes.stream;
  }

  @override
  Future<void> login(String email, String password) async {
    if (password != 'dogru-sifre') {
      throw AuthException.fromCode('invalid-credential');
    }
    _changes.add(currentUser = FakeUser());
  }

  @override
  Future<void> sendVerificationEmail() async => sentEmails++;

  @override
  Future<void> refreshUser() async =>
      currentUser = FakeUser(emailVerified: linkOpened);

  @override
  Future<void> logout() async => _changes.add(currentUser = null);
}

class FakeFirestoreService extends Fake implements FirestoreService {
  final group = const Group(
    id: 'g1',
    name: 'İtalya turu',
    ownerId: 'ali',
    inviteCode: 'K7P2QX',
    memberIds: ['ali', 'ayse', 'can'],
    memberNames: {'ali': 'Ali', 'ayse': 'Ayşe', 'can': 'Can'},
  );
  final places = [
    const Place(
      id: 'p1',
      name: 'Roma',
      country: 'İtalya',
      countryCode: 'IT',
      currency: 'EUR',
      note: 'Kolezyum biletini önceden al',
      priority: 3,
      createdBy: 'ali',
    ),
    const Place(
      id: 'p2',
      name: 'Atina',
      country: 'Yunanistan',
      visited: true,
      createdBy: 'ayse',
    ),
  ];
  var expenses = [
    Expense(
      id: 'e1',
      title: 'Otel',
      category: ExpenseCategory.lodging,
      amount: 300,
      currency: 'EUR',
      amountTry: 16557.15,
      paidBy: 'ali',
      createdBy: 'ali',
      date: DateTime(2026, 12, 20),
    ),
    Expense(
      id: 'e2',
      title: 'Müze',
      shop: 'Uffizi',
      category: ExpenseCategory.activity,
      amount: 900,
      currency: 'TRY',
      amountTry: 900,
      paidBy: 'ayse',
      createdBy: 'ayse',
      date: DateTime(2026, 12, 21),
    ),
  ];

  /// Verilirse harcamalar bu akıştan gelir.
  Stream<List<Expense>>? expenseChanges;
  final savedPlaces = <Place>[];
  final avatar = StreamController<String?>();
  final savedExpenses = <Expense>[];

  @override
  Future<void> ensureUser(String uid, String name, String email) async {}
  @override
  Stream<String?> watchAvatar(String uid) => avatar.stream;
  @override
  Future<void> updateUserAvatar(String uid, String name) async =>
      avatar.add(name);
  @override
  Stream<List<Group>> watchMyGroups(String uid) => Stream.value([group]);
  @override
  Stream<List<Place>> watchPlaces(String groupId) => Stream.value(places);
  @override
  Stream<List<Expense>> watchExpenses(String groupId) =>
      expenseChanges ?? Stream.value(expenses);
  @override
  Future<List<Expense>> getExpenses(String groupId) async => expenses;
  @override
  Future<void> savePlace(String groupId, Place place) async =>
      savedPlaces.add(place);
  @override
  Future<void> saveExpense(String groupId, Expense expense) async =>
      savedExpenses.add(expense);
}

/// Bildirim kurmaz, hangi grupta ne kadar borç geldiğini kaydeder.
class FakeReminderService extends Fake implements ReminderService {
  final debts = <String, double>{};
  final stopped = <String>[];
  bool cleared = false;

  @override
  Future<void> update(Group group, String uid, Settlement settlement) async =>
      debts[group.id] = settlement.debtOf(uid);
  @override
  Future<void> stop(String groupId) async => stopped.add(groupId);
  @override
  Future<void> keepOnly(Set<String> groupIds) async {}
  @override
  Future<void> clear() async => cleared = true;
}

/// Sunucu kapalıymış gibi davranan uygulama, [api] ile cevap verilebilir.
SplitwayApp fakeApp({
  FakeAuthService? auth,
  FakeFirestoreService? firestore,
  FakeReminderService? reminders,
  MockClientHandler? api,
}) => SplitwayApp(
  authService: auth ?? FakeAuthService(signedIn: true),
  firestoreService: firestore ?? FakeFirestoreService(),
  reminderService: reminders ?? FakeReminderService(),
  apiService: ApiService(
    baseUrl: 'http://test',
    getToken: () async => 'token',
    client: MockClient(api ?? (_) async => throw http.ClientException('yok')),
  ),
);
