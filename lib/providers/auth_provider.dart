import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' show User;
import 'package:flutter/foundation.dart';

import '../core/exceptions.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';

/// Oturum durumunu tutar ve değişince ekranlara haber verir.
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._auth, this._firestore) {
    _subscription = _auth.userChanges.listen((user) {
      if (user?.uid != _user?.uid) _watchAvatar(user?.uid);
      _user = user;
      _isReady = true;
      notifyListeners();
    });
  }

  final AuthService _auth;
  final FirestoreService _firestore;
  late final StreamSubscription<User?> _subscription;
  StreamSubscription<String?>? _avatarSubscription;

  User? _user;
  String? _avatar;
  bool _isReady = false;
  bool _isLoading = false;
  String? _error;

  User? get currentUser => _user;

  /// Kayıtlı oturum okunana kadar false.
  bool get isReady => _isReady;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Doğrulanmamış hesap gruplara giremez (AuthGate ve firestore.rules).
  bool get isEmailVerified => _user?.emailVerified ?? false;

  String get uid => _user?.uid ?? '';
  String get userName => switch (_user?.displayName) {
    final name? when name.isNotEmpty => name,
    _ => 'İsimsiz',
  };

  /// Seçilen avatarın ismi, seçilmediyse null.
  String? get avatar => _avatar;

  // Aşağıdaki işlemler başarılıysa true döner, değilse mesaj [error]'dadır.

  Future<bool> register(String name, String email, String password) =>
      _run(() async {
        await _auth.register(name, email, password);
        await _ensureProfile(name);
        await _sendFirstVerification();
      });

  Future<bool> login(String email, String password) => _run(() async {
    await _auth.login(email, password);
    await _ensureProfile(_auth.currentUser?.displayName ?? 'İsimsiz');
  });

  Future<bool> sendVerificationEmail() => _run(_auth.sendVerificationEmail);

  /// Bağlantı açıldıysa true döner ve AuthGate grupları gösterir.
  Future<bool> checkEmailVerified() async {
    final ok = await _run(() async {
      await _auth.refreshUser();
      _user = _auth.currentUser;
    });
    return ok && isEmailVerified;
  }

  Future<bool> resetPassword(String email) =>
      _run(() => _auth.resetPassword(email));

  Future<bool> updateName(String name) => _run(() async {
    await _ensureProfile(name);
    await _firestore.updateUserName(uid, name);
    await _auth.updateName(name);
  });

  Future<bool> updateAvatar(String avatar) => _run(() async {
    await _ensureProfile(userName);
    await _firestore.updateUserAvatar(uid, avatar);
  });

  Future<bool> logout() => _run(_auth.logout);

  void clearError() {
    if (_error == null) return;
    _error = null;
    notifyListeners();
  }

  void _watchAvatar(String? uid) {
    _avatarSubscription?.cancel();
    _avatar = null;
    if (uid == null) return;
    _avatarSubscription = _firestore.watchAvatar(uid).listen((avatar) {
      _avatar = avatar;
      notifyListeners();
      // Okunamazsa id'den gelen avatar gösterilir, ekranda hata gerekmez.
    }, onError: (Object e) => debugPrint('Avatar okunamadı: $e'));
  }

  /// Hesap açıldıysa profil belgesi yazılamasa bile giriş engellenmez,
  /// belge bir sonraki girişte yeniden denenir.
  Future<void> _ensureProfile(String name) async {
    final user = _auth.currentUser;
    if (user == null) return;
    try {
      await _firestore.ensureUser(user.uid, name, user.email ?? '');
    } on AppException catch (e) {
      debugPrint('Profil belgesi yazılamadı: $e');
    }
  }

  /// Hesap açıldıysa e-posta gönderilemese bile kayıt başarılı sayılır,
  /// doğrulama ekranından yeniden gönderilebilir.
  Future<void> _sendFirstVerification() async {
    try {
      await _auth.sendVerificationEmail();
    } on AppException catch (e) {
      debugPrint('Doğrulama e-postası gönderilemedi: $e');
    }
  }

  Future<bool> _run(Future<void> Function() action) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      await action();
      return true;
    } on AppException catch (e) {
      _error = e.message;
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _subscription.cancel();
    _avatarSubscription?.cancel();
    super.dispose();
  }
}
