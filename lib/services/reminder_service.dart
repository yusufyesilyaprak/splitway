import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

import '../models/group.dart';
import '../models/settlement.dart';
import '../utils/formatters.dart';

/// Borcu olan kullanıcıya telefonunda hatırlatma bildirimi kurar.
///
/// Bildirimleri sunucu göndermez, telefon kendisi zamanlar. Böylece ücretsiz
/// sunucu uykudayken ve internet yokken de gelirler.
class ReminderService {
  ReminderService([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  late final Future<void> _ready = _initialize();

  /// Süren iş. Yenisi onun bitmesini bekler, yoksa aynı anda gelen iki borç
  /// birbirinin bildirimlerini bozabilir.
  Future<void> _queue = Future.value();

  static const _keyPrefix = 'reminder_';
  static const _titles = [
    'Küçük bir hatırlatma 🧳',
    'Gezi hesabı sizi bekliyor ✈️',
    'Dostluk baki, hesap açık 😊',
  ];

  bool get _isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// Borç hesaplandıktan 1, 6 ve 24 saat sonrası. Gece 22:00 ile sabah 10:00
  /// arasına düşenler 10:00'a kayar, aynı saate denk gelenler teke iner.
  static List<DateTime> timesFrom(DateTime now) => {
    for (final hours in [1, 6, 24])
      _avoidNight(now.add(Duration(hours: hours))),
  }.toList();

  static DateTime _avoidNight(DateTime time) {
    if (time.hour >= 22) {
      return DateTime(time.year, time.month, time.day + 1, 10);
    }
    if (time.hour < 10) return DateTime(time.year, time.month, time.day, 10);
    return time;
  }

  Future<void> _initialize() => _plugin.initialize(
    settings: const InitializationSettings(
      android: AndroidInitializationSettings('ic_notification'),
      // İzin açılışta değil, ilk borç oluşunca istenir.
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    ),
  );

  /// [uid] kişisinin bu gruptaki borcuna göre hatırlatmaları kurar veya siler.
  /// Borç değişmediyse dokunmaz, yoksa her açılışta süre baştan başlardı.
  Future<void> update(Group group, String uid, Settlement settlement) =>
      _enqueue(() => _update(group, settlement.debtOf(uid)));

  Future<void> _update(Group group, double debt) async {
    final prefs = await SharedPreferences.getInstance();
    final key = '$_keyPrefix${group.id}';
    if (debt == (prefs.getDouble(key) ?? 0)) return;

    await _cancel(group.id);
    if (debt == 0) {
      await prefs.remove(key);
      return;
    }
    await _requestPermission();
    final body =
        '"${group.name}" grubunda ${formatMoney(debt)} borcunuz var. '
        'Arkadaşlarınıza ödemeyi unutmayın!';
    for (final (i, time) in timesFrom(DateTime.now()).indexed) {
      await _plugin.zonedSchedule(
        id: _notificationId(group.id, i),
        title: _titles[i],
        body: body,
        scheduledDate: tz.TZDateTime.from(time, tz.UTC),
        // Birkaç dakika oynayabilir, karşılığında özel alarm izni istemez.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            'debts',
            'Borç hatırlatmaları',
            importance: Importance.high,
            priority: Priority.high,
            // Genişletilince metnin tamamı görünsün.
            styleInformation: BigTextStyleInformation(body),
          ),
          iOS: const DarwinNotificationDetails(),
        ),
      );
    }
    await prefs.setDouble(key, debt);
  }

  /// Grubun bekleyen hatırlatmalarını iptal eder. Kayıtlı borç kalır, bu yüzden
  /// borç değişmedikçe yeniden kurulmazlar.
  Future<void> stop(String groupId) => _enqueue(() => _cancel(groupId));

  /// Silinen veya çıkılan grupların hatırlatmalarını kaldırır.
  Future<void> keepOnly(Set<String> groupIds) => _enqueue(() async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in prefs.getKeys()) {
      if (!key.startsWith(_keyPrefix)) continue;
      final groupId = key.substring(_keyPrefix.length);
      if (groupIds.contains(groupId)) continue;
      await _cancel(groupId);
      await prefs.remove(key);
    }
  });

  Future<void> _enqueue(Future<void> Function() task) async {
    if (!_isSupported) return;
    final previous = _queue;
    final current = Completer<void>();
    _queue = current.future;
    await previous;
    try {
      await task();
    } finally {
      current.complete();
    }
  }

  Future<void> _cancel(String groupId) async {
    await _ready;
    for (var i = 0; i < _titles.length; i++) {
      await _plugin.cancel(id: _notificationId(groupId, i));
    }
  }

  /// Çıkış yapılınca çağrılır: telefonu kullanan sonraki kişiye gitmesinler.
  Future<void> clear() => _enqueue(() async {
    await _ready;
    await _plugin.cancelAll();
    final prefs = await SharedPreferences.getInstance();
    for (final key in prefs.getKeys()) {
      if (key.startsWith(_keyPrefix)) await prefs.remove(key);
    }
  });

  Future<void> _requestPermission() async {
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
    await _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, sound: true);
  }

  /// Bildirim id'si 32 bitlik sayı olmalı ve uygulama yeniden açılınca da aynı
  /// çıkmalı, bu yüzden grup id'sinden hesaplanır.
  static int _notificationId(String groupId, int index) {
    final hash = groupId.codeUnits.fold(
      0,
      (value, unit) => (value * 31 + unit) & 0x0FFFFFFF,
    );
    return hash * 4 + index;
  }
}
