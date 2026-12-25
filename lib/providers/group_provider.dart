import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/group.dart';
import '../services/firestore_service.dart';

/// Giriş yapan kullanıcının gruplarını canlı tutar.
class GroupProvider extends ChangeNotifier {
  GroupProvider(this._firestore);

  final FirestoreService _firestore;
  StreamSubscription<List<Group>>? _subscription;
  String _uid = '';

  List<Group> groups = const [];
  bool isLoading = true;
  String? error;

  /// Oturum değişince çağrılır (main.dart). Eski kullanıcının verisi temizlenir.
  void setUser(String uid) {
    if (uid == _uid) return;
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
          },
          onError: (Object e) {
            isLoading = false;
            error = '$e';
            notifyListeners();
          },
        );
  }

  /// Grup silindiyse veya kullanıcı çıkarıldıysa null döner.
  Group? byId(String id) => groups.where((group) => group.id == id).firstOrNull;

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
