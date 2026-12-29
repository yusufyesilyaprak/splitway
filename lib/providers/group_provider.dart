import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/exceptions.dart';
import '../models/group.dart';
import '../services/firestore_service.dart';
import '../services/reminder_service.dart';
import '../utils/settlement_calculator.dart';

/// Giriş yapan kullanıcının gruplarını canlı tutar.
class GroupProvider extends ChangeNotifier {
  GroupProvider(this._firestore, this._reminders);

  final FirestoreService _firestore;
  final ReminderService _reminders;

  /// Bu oturumda borcuna bakılmış gruplar.
  final _checkedIds = <String>{};
  StreamSubscription<List<Group>>? _subscription;
  String _uid = '';

  List<Group> groups = const [];
  bool isLoading = true;
  String? error;

  /// Oturum değişince çağrılır (main.dart). Eski kullanıcının verisi temizlenir.
  void setUser(String uid) {
    if (uid == _uid) return;
    if (_uid.isNotEmpty) unawaited(_reminders.clear());
    _checkedIds.clear();
    _uid = uid;
    _listen();
  }

  /// Hata sonrası yeniden dener.
  void retry() {
    _listen();
    notifyListeners();
  }

  void _listen() {
    _subscription?.cancel();
    groups = const [];
    isLoading = true;
    error = null;
    if (_uid.isEmpty) return;

    _subscription = _firestore
        .watchMyGroups(_uid)
        .listen(
          (value) {
            groups = value;
            isLoading = false;
            error = null;
            notifyListeners();
            _checkDebts();
          },
          onError: (Object e) {
            isLoading = false;
            error = '$e';
            notifyListeners();
          },
        );
  }

  /// Uygulama açılınca her grupta bir kez borca bakar. Hesaplaşma ekranını hiç
  /// açmayan borçluya da hatırlatma böyle kurulur.
  Future<void> _checkDebts() async {
    final uid = _uid;
    await _reminders.keepOnly({for (final group in groups) group.id});
    for (final group in groups) {
      if (!_checkedIds.add(group.id)) continue;
      try {
        final expenses = await _firestore.getExpenses(group.id);
        // Beklerken çıkış yapıldıysa eski kullanıcı için kurma.
        if (uid != _uid) return;
        final settlement = calculateSettlement(group.memberIds, expenses);
        await _reminders.update(group, uid, settlement);
      } on AppException {
        // Hatırlatma ek bir özellik, okunamazsa ekranda hata gösterilmez.
        _checkedIds.remove(group.id);
      }
    }
  }

  /// Grup silindiyse veya kullanıcı çıkarıldıysa null döner.
  Group? byId(String id) => groups.where((group) => group.id == id).firstOrNull;

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
