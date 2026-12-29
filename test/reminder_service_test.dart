import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:splitway/models/settlement.dart';
import 'package:splitway/services/reminder_service.dart';
import 'package:timezone/timezone.dart';

import 'fakes.dart';

/// Bekleyen bildirimleri telefon yerine bellekte tutar.
class FakePlugin extends Fake implements FlutterLocalNotificationsPlugin {
  final pending = <int, String>{};
  int scheduleCount = 0;

  @override
  Future<bool?> initialize({
    required InitializationSettings settings,
    DidReceiveNotificationResponseCallback? onDidReceiveNotificationResponse,
    DidReceiveBackgroundNotificationResponseCallback?
    onDidReceiveBackgroundNotificationResponse,
  }) async => true;

  @override
  T? resolvePlatformSpecificImplementation<
    T extends FlutterLocalNotificationsPlatform
  >() => null;

  @override
  Future<void> zonedSchedule({
    required int id,
    required TZDateTime scheduledDate,
    required NotificationDetails notificationDetails,
    required AndroidScheduleMode androidScheduleMode,
    String? title,
    String? body,
    String? payload,
    DateTimeComponents? matchDateTimeComponents,
  }) async {
    scheduleCount++;
    pending[id] = body!;
  }

  @override
  Future<void> cancel({required int id, String? tag}) async =>
      pending.remove(id);

  @override
  Future<void> cancelAll() async => pending.clear();
}

Settlement debt(double amount) => Settlement(
  total: 900,
  perPerson: 300,
  transfers: [
    if (amount > 0) Transfer(from: 'ali', to: 'ayse', amount: amount),
  ],
);

void main() {
  test('gündüz 1, 6 ve 24 saat sonrası seçilir', () {
    expect(ReminderService.timesFrom(DateTime(2026, 12, 20, 12)), [
      DateTime(2026, 12, 20, 13),
      DateTime(2026, 12, 20, 18),
      DateTime(2026, 12, 21, 12),
    ]);
  });

  test('geceye düşenler sabah 10:00\'a kayar ve tekrarlanmaz', () {
    expect(ReminderService.timesFrom(DateTime(2026, 12, 31, 21, 30)), [
      DateTime(2027, 1, 1, 10),
      DateTime(2027, 1, 1, 21, 30),
    ]);
  });

  test('borç değişmedikçe yeniden kurulmaz, bitince silinir', () async {
    SharedPreferences.setMockInitialValues({});
    final plugin = FakePlugin();
    final service = ReminderService(plugin);
    final group = FakeFirestoreService().group;

    await service.update(group, 'ayse', debt(300));
    expect(plugin.pending, isEmpty, reason: 'Ayşe alacaklı');

    await service.update(group, 'ali', debt(300));
    final count = plugin.scheduleCount;
    expect(count, greaterThanOrEqualTo(2));
    expect(plugin.pending.values.first, contains('300,00 ₺'));

    await service.stop(group.id);
    await service.update(group, 'ali', debt(300));
    expect(plugin.pending, isEmpty, reason: 'Durdurulan geri gelmemeli');
    expect(plugin.scheduleCount, count);

    await service.update(group, 'ali', debt(450));
    expect(plugin.pending.values.first, contains('450,00 ₺'));
    await service.update(group, 'ali', debt(0));
    expect(plugin.pending, isEmpty);

    // Aynı anda gelen iki borçtan sonuncusu geçerlidir.
    await Future.wait([
      service.update(group, 'ali', debt(100)),
      service.update(group, 'ali', debt(200)),
    ]);
    expect(plugin.pending.values, everyElement(contains('200,00 ₺')));
    await service.keepOnly({group.id});
    expect(plugin.pending, isNotEmpty);
    await service.keepOnly({});
    expect(plugin.pending, isEmpty, reason: 'Gruptan çıkıldı');

    await service.update(group, 'ali', debt(450));
    await service.clear();
    expect(plugin.pending, isEmpty);
  });
}
