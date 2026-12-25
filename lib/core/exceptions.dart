/// Kullanıcıya gösterilebilecek Türkçe mesaj taşıyan hataların ortak sınıfı.
/// Ekranlar sadece bunu yakalar, Firebase veya HTTP ayrıntısını bilmez.
abstract class AppException implements Exception {
  const AppException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Giriş, kayıt ve oturum hataları.
class AuthException extends AppException {
  const AuthException(super.message);

  /// Firebase Auth hata kodunu Türkçe mesaja çevirir.
  factory AuthException.fromCode(String code) => AuthException(switch (code) {
    'invalid-credential' ||
    'wrong-password' ||
    'user-not-found' => 'E-posta veya şifre hatalı',
    'email-already-in-use' => 'Bu e-posta ile zaten bir hesap var',
    'invalid-email' => 'Geçersiz e-posta adresi',
    'weak-password' => 'Daha güçlü bir şifre seçin',
    'user-disabled' => 'Bu hesap devre dışı bırakılmış',
    'too-many-requests' =>
      'Çok fazla deneme yapıldı. Biraz bekleyip tekrar deneyin',
    'network-request-failed' => 'İnternet bağlantısı yok',
    'operation-not-allowed' =>
      'E-posta ile giriş Firebase konsolunda açılmamış',
    _ => 'Giriş işlemi başarısız oldu ($code)',
  });
}

/// Firestore okuma ve yazma hataları.
class DataException extends AppException {
  const DataException(super.message);

  factory DataException.fromCode(String code) => DataException(switch (code) {
    'permission-denied' => 'Bu işlem için yetkiniz yok',
    'unavailable' => 'İnternet bağlantısı yok',
    'not-found' => 'Kayıt bulunamadı',
    _ => 'Veri işlemi başarısız oldu ($code)',
  });
}

/// Kendi sunucumuzdan gelen hatalar. Sunucuya hiç ulaşılamadıysa
/// [statusCode] null olur.
class ApiException extends AppException {
  const ApiException(super.message, {this.statusCode});
  final int? statusCode;

  bool get isServerDown => statusCode == null || statusCode! >= 500;
}
