import 'package:intl/intl.dart';

final _number = NumberFormat('#,##0.00', 'tr_TR');
final _date = DateFormat('dd.MM.yyyy');

/// 1250.5, 'TRY' -> "1.250,50 ₺"
String formatMoney(double amount, [String currency = 'TRY']) =>
    '${_number.format(amount)} ${currency == 'TRY' ? '₺' : currency}';

String formatDate(DateTime date) => _date.format(date);

/// Kullanıcının yazdığı tutarı sayıya çevirir, geçersizse null döner.
/// Türkçe yazımı destekler: "12,50" -> 12.5, "1.250" -> 1250, "1.250,75" -> 1250.75
double? parseAmount(String input) {
  final text = input.trim();
  if (RegExp(r'^\d{1,3}(\.\d{3})+(,\d{1,2})?$').hasMatch(text)) {
    return double.parse(text.replaceAll('.', '').replaceAll(',', '.'));
  }
  if (RegExp(r'^\d+([.,]\d{1,2})?$').hasMatch(text)) {
    return double.parse(text.replaceAll(',', '.'));
  }
  return null;
}
