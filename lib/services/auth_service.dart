import 'package:firebase_auth/firebase_auth.dart';

import '../core/exceptions.dart';

/// Firebase Authentication işlemleri. Firebase hatalarını [AuthException]'a çevirir.
class AuthService {
  AuthService({FirebaseAuth? auth}) : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  User? get currentUser => _auth.currentUser;

  /// Giriş, çıkış ve isim değişikliğinde haber verir. Firebase oturumu cihazda
  /// sakladığı için uygulama yeniden açıldığında kullanıcı buradan geri gelir.
  Stream<User?> get userChanges => _auth.userChanges();

  Future<void> register(String name, String email, String password) =>
      _guard(() async {
        final credential = await _auth.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
        await credential.user!.updateDisplayName(name);
      });

  /// Hesaba doğrulama bağlantısı içeren e-posta gönderir.
  Future<void> sendVerificationEmail() =>
      _guard(() => _auth.currentUser!.sendEmailVerification());

  /// Kullanıcı bağlantıyı açtıktan sonra güncel bilgiyi Firebase'den alır.
  /// Önce token yenilenir: güvenlik kuralları `email_verified` değerini
  /// token'dan okur, ekran değiştiğinde yeni token hazır olmalı.
  Future<void> refreshUser() => _guard(() async {
    await _auth.currentUser!.getIdToken(true);
    await _auth.currentUser!.reload();
  });

  Future<void> login(String email, String password) => _guard(
    () => _auth.signInWithEmailAndPassword(email: email, password: password),
  );

  Future<void> logout() => _guard(_auth.signOut);

  Future<void> resetPassword(String email) =>
      _guard(() => _auth.sendPasswordResetEmail(email: email));

  Future<void> updateName(String name) =>
      _guard(() => _auth.currentUser!.updateDisplayName(name));

  /// Sunucuya gönderilen kimlik kartı. Süresi dolduysa Firebase kendisi yeniler,
  /// bu yüzden ayrıca bir yerde saklamıyoruz.
  Future<String?> getIdToken() =>
      _guard(() async => _auth.currentUser?.getIdToken());

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FirebaseAuthException catch (e) {
      throw AuthException.fromCode(e.code);
    }
  }
}
