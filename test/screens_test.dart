import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:splitway/models/expense.dart';
import 'package:splitway/models/expense_category.dart';
import 'package:splitway/widgets/avatar.dart';
import 'package:splitway/widgets/pop_in.dart';
import 'package:splitway/widgets/spending_chart.dart';

import 'fakes.dart';

Finder field(String label) => find.widgetWithText(TextFormField, label);

http.Response json(Object body) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), 200);

Future<void> openGroup(WidgetTester tester) async {
  await tester.pumpAndSettle();
  await tester.tap(find.text('İtalya turu'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('giriş: doğrulama, hatalı şifre, başarılı giriş ve çıkış', (
    tester,
  ) async {
    final reminders = FakeReminderService();
    await tester.pumpWidget(
      fakeApp(auth: FakeAuthService(), reminders: reminders),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Giriş yap'));
    await tester.pumpAndSettle();
    expect(find.text('E-posta boş bırakılamaz'), findsOneWidget);

    await tester.enterText(field('E-posta'), 'ali@test.com');
    await tester.enterText(field('Şifre'), 'yanlis');
    await tester.tap(find.text('Giriş yap'));
    await tester.pumpAndSettle();
    expect(find.text('E-posta veya şifre hatalı'), findsOneWidget);

    await tester.enterText(field('Şifre'), 'dogru-sifre');
    await tester.tap(find.text('Giriş yap'));
    await tester.pumpAndSettle();
    expect(find.text('İtalya turu'), findsOneWidget);

    await tester.tap(find.byTooltip('Profil'));
    await tester.pumpAndSettle();
    expect(reminders.cleared, isFalse);
    await tester.tap(find.text('Çıkış yap'));
    await tester.pumpAndSettle();
    expect(reminders.cleared, isTrue);
    expect(find.text('Giriş yap'), findsOneWidget);
  });

  testWidgets('e-posta doğrulanmadan gruplar açılmaz', (tester) async {
    final auth = FakeAuthService(signedIn: true, linkOpened: false);
    await tester.pumpWidget(fakeApp(auth: auth));
    await tester.pumpAndSettle();
    expect(find.text('E-postanızı doğrulayın'), findsOneWidget);
    expect(find.text('İtalya turu'), findsNothing);

    await tester.tap(find.text('Yeniden gönder'));
    await tester.pumpAndSettle();
    expect(auth.sentEmails, 1);

    await tester.tap(find.text('Doğruladım, devam et'));
    await tester.pumpAndSettle();
    expect(find.text('E-posta henüz doğrulanmamış'), findsOneWidget);

    auth.linkOpened = true;
    await tester.tap(find.text('Doğruladım, devam et'));
    await tester.pumpAndSettle();
    expect(find.text('İtalya turu'), findsOneWidget);
  });

  testWidgets('profilde avatar seçilir', (tester) async {
    Avatar shown() => tester.widget<AvatarView>(find.byType(AvatarView)).avatar;
    await tester.pumpWidget(fakeApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Profil'));
    await tester.pumpAndSettle();
    expect(shown(), Avatar.of('ali'));

    await tester.tap(find.text('Avatarı değiştir'));
    await tester.pumpAndSettle();
    expect(find.byType(AvatarView), findsNWidgets(1 + Avatar.values.length));
    await tester.tap(find.byKey(const ValueKey(Avatar.zeynep)));
    await tester.pumpAndSettle();
    expect(shown(), Avatar.zeynep);
    expect(find.text('Avatar güncellendi'), findsOneWidget);
  });

  testWidgets('yer: filtre, gidildi işareti ve ülke seçerek ekleme', (
    tester,
  ) async {
    final firestore = FakeFirestoreService();
    await tester.pumpWidget(
      fakeApp(
        firestore: firestore,
        api: (_) async => json([
          {'name': 'Fransa', 'code': 'FR', 'currency': 'EUR', 'flagUrl': ''},
        ]),
      ),
    );
    await openGroup(tester);

    await tester.tap(find.text('Gidildi'));
    await tester.pumpAndSettle();
    expect(find.text('Roma'), findsNothing);
    expect(find.text('Atina'), findsOneWidget);

    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    expect(firestore.savedPlaces.single.visited, isFalse);

    await tester.tap(find.text('Yer ekle'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Yer adı'), 'Paris');
    await tester.enterText(field('Ülke'), 'fra');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fransa'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Kaydet'));
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(firestore.savedPlaces.last.countryCode, 'FR');
    expect(firestore.savedPlaces.last.currency, 'EUR');
    expect(find.text('Yer kaydedildi'), findsOneWidget);
  });

  testWidgets('harcama: yer para birimini seçer, tutar TL\'ye çevrilir', (
    tester,
  ) async {
    final firestore = FakeFirestoreService();
    await tester.pumpWidget(
      fakeApp(firestore: firestore, api: (_) async => json({'result': 1103.8})),
    );
    await openGroup(tester);
    await tester.tap(find.text('Harcamalar'));
    await tester.pumpAndSettle();
    expect(find.text('17.457,15 ₺'), findsOneWidget);
    expect(find.text('Uffizi'), findsOneWidget);

    await tester.tap(find.text('Harcama ekle'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Başlık'), 'Yemek');
    await tester.tap(find.text('Yemek').last);
    await tester.enterText(field('Dükkân adı (isteğe bağlı)'), 'Trattoria');
    await tester.ensureVisible(find.text('Yer (isteğe bağlı)'));
    await tester.tap(find.text('Yer (isteğe bağlı)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Roma').last);
    await tester.pumpAndSettle();
    await tester.enterText(field('Tutar'), '20');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(find.text('≈ 1.103,80 ₺'), findsOneWidget);

    await tester.ensureVisible(find.text('Kaydet'));
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    final saved = firestore.savedExpenses.single;
    expect(saved.category, ExpenseCategory.food);
    expect(
      (saved.shop, saved.currency, saved.amountTry, saved.placeId),
      ('Trattoria', 'EUR', 1103.8, 'p1'),
    );
  });

  testWidgets('sunucu kapalıyken hesaplaşma cihazda yapılır', (tester) async {
    await tester.pumpWidget(fakeApp());
    await openGroup(tester);
    await tester.tap(find.text('Harcamalar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hesaplaş'));
    await tester.pumpAndSettle();
    expect(find.byType(SpendingChart), findsOneWidget);
    expect(find.text('16.557,15 ₺ · %95'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Can → Ali'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Can → Ali'), findsOneWidget);
    expect(find.textContaining('bu cihazda yapıldı'), findsOneWidget);
  });

  testWidgets('borçluya hatırlatma açılışta kurulur ve durdurulabilir', (
    tester,
  ) async {
    final firestore = FakeFirestoreService();
    // Sadece Ayşe ödemiş: 900 / 3 = Ali'nin borcu 300.
    firestore.expenses = [firestore.expenses.last];
    final reminders = FakeReminderService();
    await tester.pumpWidget(
      fakeApp(firestore: firestore, reminders: reminders),
    );
    await tester.pumpAndSettle();
    expect(reminders.debts, {'g1': 300});

    await openGroup(tester);
    // Harcamalar değişince hatırlatma da yeni borca göre güncellenmeli.
    reminders.debts.clear();
    await tester.tap(find.text('Harcamalar'));
    await tester.pumpAndSettle();
    expect(reminders.debts, {'g1': 300});
    await tester.tap(find.text('Hesaplaş'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ödedim, bana hatırlatma'));
    await tester.pumpAndSettle();
    expect(reminders.stopped, ['g1']);
  });

  testWidgets('sonradan eklenen harcama animasyonla gelir', (tester) async {
    final firestore = FakeFirestoreService();
    final first = firestore.expenses.first;
    final changes = StreamController<List<Expense>>();
    firestore.expenseChanges = changes.stream;
    await tester.pumpWidget(fakeApp(firestore: firestore));
    changes.add([first]);
    await openGroup(tester);
    await tester.tap(find.text('Harcamalar'));
    await tester.pumpAndSettle();
    final growing = find.descendant(
      of: find.byType(PopIn),
      matching: find.byType(Opacity),
    );
    expect(growing, findsNothing);

    changes.add(firestore.expenses);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(growing, findsOneWidget);
    expect(tester.widget<Opacity>(growing).opacity, lessThan(1));
    await tester.pumpAndSettle();
    expect(find.text('Müze'), findsOneWidget);
  });

  testWidgets('tablette liste iki sütun olur', (tester) async {
    tester.view.physicalSize = const Size(1024, 768);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(fakeApp());
    await openGroup(tester);
    expect(
      tester.getTopLeft(find.text('Roma')).dx,
      lessThan(tester.getTopLeft(find.text('Atina')).dx),
    );
  });
}
