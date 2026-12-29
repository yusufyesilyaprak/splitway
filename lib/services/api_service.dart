import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/exceptions.dart';
import '../models/country.dart';
import '../models/settlement.dart';

/// Kendi Express sunucumuza istek atar. Her isteğe Firebase ID token'ı ekler.
class ApiService {
  ApiService({
    required this.baseUrl,
    required this.getToken,
    http.Client? client,
  }) : _client = client ?? http.Client();

  final String baseUrl;
  final Future<String?> Function() getToken;
  final http.Client _client;

  /// Ücretsiz sunucu uykudaysa uyanması bir dakikayı bulabilir.
  static const _timeout = Duration(seconds: 70);

  /// Uykudaki sunucuyu uyandırır. Uygulama açılırken çağrılır, kullanıcı ilk
  /// işlemini yapana kadar sunucu hazır olsun diye. Sonucu önemli değildir.
  Future<void> wakeUp() async {
    try {
      await _client.get(Uri.parse('$baseUrl/api/health')).timeout(_timeout);
    } on Exception {
      // Sunucu gerçekten kapalıysa asıl istek kendi hatasını gösterir.
    }
  }

  /// Davet koduyla gruba katılır, grubun adını döner.
  Future<String> joinGroup(String code) async {
    final json = await _send('POST', '/api/groups/join', body: {'code': code});
    return _parse(() => (json as Map<String, dynamic>)['name'] as String);
  }

  Future<void> removeMember(String groupId, String uid) =>
      _send('DELETE', '/api/groups/$groupId/members/$uid');

  Future<void> deleteGroup(String groupId) =>
      _send('DELETE', '/api/groups/$groupId');

  /// Tutarı TL'ye çevirir.
  Future<double> convertToTry(double amount, String from) async {
    if (from == 'TRY') return amount;
    final json = await _send(
      'GET',
      '/api/convert',
      query: {'from': from, 'to': 'TRY', 'amount': '$amount'},
    );
    return _parse(
      () => ((json as Map<String, dynamic>)['result'] as num).toDouble(),
    );
  }

  Future<Settlement> getSettlement(String groupId) async {
    // Cevap gecikirse aynı hesap cihazda yapılır, uzun beklemeye gerek yok.
    final json = await _send(
      'GET',
      '/api/groups/$groupId/settlement',
      timeout: const Duration(seconds: 8),
    );
    return _parse(() => Settlement.fromMap(json as Map<String, dynamic>));
  }

  Future<List<Country>> searchCountries(String query) async {
    final json = await _send('GET', '/api/countries', query: {'q': query});
    return _parse(
      () => [
        for (final item in json as List)
          Country.fromMap(item as Map<String, dynamic>),
      ],
    );
  }

  // ---------- Ortak yardımcılar ----------

  Future<Map<String, String>> _headers() async => {
    'Authorization': 'Bearer ${await getToken() ?? ''}',
    'Content-Type': 'application/json',
  };

  Future<Object?> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, dynamic>? body,
    Duration timeout = _timeout,
  }) async {
    final uri = Uri.parse('$baseUrl$path').replace(queryParameters: query);
    final request = http.Request(method, uri)..headers.addAll(await _headers());
    if (body != null) request.body = jsonEncode(body);

    final http.Response response;
    try {
      response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(timeout);
    } on http.ClientException {
      throw const ApiException('Sunucuya ulaşılamadı');
    } on TimeoutException {
      throw const ApiException('Sunucu cevap vermedi, tekrar deneyin');
    }
    return _handle(response);
  }

  /// Durum kodunu kontrol eder: 2xx ise JSON'u, değilse hatayı döner.
  Object? _handle(http.Response response) {
    final code = response.statusCode;
    if (code == 204) return null;

    Object? json;
    try {
      json = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw ApiException('Sunucudan geçersiz cevap geldi', statusCode: code);
    }
    if (code >= 200 && code < 300) return json;

    final message = json is Map ? json['error'] : null;
    throw ApiException(
      message is String ? message : 'Sunucu hatası ($code)',
      statusCode: code,
    );
  }

  /// JSON beklenen biçimde değilse uygulama çökmesin, anlaşılır hata versin.
  T _parse<T>(T Function() read) {
    try {
      return read();
    } on TypeError {
      throw const ApiException('Sunucudan beklenmeyen veri geldi');
    }
  }
}
