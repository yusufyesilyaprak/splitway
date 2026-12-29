import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:splitway/core/exceptions.dart';
import 'package:splitway/services/api_service.dart';

ApiService service(MockClientHandler handler) => ApiService(
  baseUrl: 'http://test',
  getToken: () async => 'token123',
  client: MockClient(handler),
);

void main() {
  test('200: sonucu okur, token ve parametreleri gönderir', () async {
    late http.Request sent;
    final api = service((request) async {
      sent = request;
      return http.Response('{"result": 2759.5}', 200);
    });
    expect(await api.convertToTry(50, 'EUR'), 2759.5);
    expect(sent.headers['Authorization'], 'Bearer token123');
    expect(sent.url.queryParameters['from'], 'EUR');
  });

  test('TRY için istek atılmaz', () async {
    final api = service((_) async => fail('istek atılmamalıydı'));
    expect(await api.convertToTry(10, 'TRY'), 10);
  });

  test('uyandırma isteği hata olsa da sessizce biter', () async {
    final api = service((_) async => throw http.ClientException('yok'));
    await api.wakeUp();
  });

  test('401: sunucunun mesajıyla ApiException', () {
    final api = service(
      (_) async => http.Response('{"error": "Oturum yok"}', 401),
    );
    expect(
      api.joinGroup('K7P2QX'),
      throwsA(
        isA<ApiException>()
            .having((e) => e.statusCode, 'statusCode', 401)
            .having((e) => e.message, 'message', 'Oturum yok')
            .having((e) => e.isServerDown, 'isServerDown', isFalse),
      ),
    );
  });

  test('bozuk veya beklenmeyen JSON ApiException olur', () {
    final broken = service((_) async => http.Response('<html>', 200));
    expect(broken.getSettlement('g'), throwsA(isA<ApiException>()));
    final wrong = service((_) async => http.Response('{}', 200));
    expect(wrong.getSettlement('g'), throwsA(isA<ApiException>()));
  });

  test('bağlantı yoksa isServerDown', () {
    final api = service((_) async => throw http.ClientException('yok'));
    expect(
      api.getSettlement('g'),
      throwsA(
        isA<ApiException>().having((e) => e.isServerDown, 'down', isTrue),
      ),
    );
  });
}
