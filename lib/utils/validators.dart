import 'formatters.dart';

/// Form doğrulama fonksiyonları. Değer geçerliyse null, değilse hata mesajı döner.
/// `TextFormField.validator` bu imzayı bekler.
abstract final class Validators {
  static const double maxAmount = 10000000;

  static String? required(String? value) =>
      (value ?? '').trim().isEmpty ? 'Bu alan boş bırakılamaz' : null;

  static String? name(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return 'İsim boş bırakılamaz';
    if (text.length > 50) return 'İsim en fazla 50 karakter olabilir';
    return null;
  }

  static String? email(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return 'E-posta boş bırakılamaz';
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$').hasMatch(text)) {
      return 'Geçerli bir e-posta yazın';
    }
    return null;
  }

  static String? password(String? value) =>
      (value ?? '').length < 8 ? 'Şifre en az 8 karakter olmalı' : null;

  static String? amount(String? value) {
    final amount = parseAmount(value ?? '');
    if (amount == null) return 'Geçerli bir tutar yazın';
    if (amount <= 0) return 'Tutar sıfırdan büyük olmalı';
    if (amount > maxAmount) return 'Tutar çok büyük';
    return null;
  }

  static String? inviteCode(String? value) =>
      RegExp(r'^[A-Za-z0-9]{6}$').hasMatch((value ?? '').trim())
      ? null
      : 'Davet kodu 6 karakter olmalı';
}
