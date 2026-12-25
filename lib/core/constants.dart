import 'package:flutter/foundation.dart';

/// Android emülatöründe bilgisayarın kendisi 10.0.2.2 adresindedir.
final String localHost =
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android
    ? '10.0.2.2'
    : 'localhost';

const _apiBaseUrl = String.fromEnvironment('API_BASE_URL');

/// Express sunucusunun adresi. Varsayılan Render'daki sunucudur, emülatör
/// modunda ise yerel test sunucusu. Değiştirmek için:
/// `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000`
final String apiBaseUrl = _apiBaseUrl.isNotEmpty
    ? _apiBaseUrl
    : useEmulators
    ? 'http://$localHost:3001'
    : 'https://splitway-server.onrender.com';

/// Gerçek Firebase yerine yerel emülatörlere bağlanır:
/// `flutter run --dart-define=USE_EMULATORS=true`
const bool useEmulators = bool.fromEnvironment('USE_EMULATORS');

/// Harcamalarda seçilebilen para birimleri. Hepsini Frankfurter destekler.
const List<String> supportedCurrencies = [
  'TRY', 'EUR', 'USD', 'GBP', 'CHF', 'JPY', 'AUD', 'BRL', 'CAD', 'CNY',
  'CZK', 'DKK', 'HUF', 'IDR', 'INR', 'ISK', 'KRW', 'MXN', 'MYR', 'NOK',
  'PLN', 'RON', 'SEK', 'SGD', 'THB', 'ZAR', //
];
