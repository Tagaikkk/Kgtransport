import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kg_transport/core/network/api_client.dart';
import 'package:kg_transport/core/storage/token_storage.dart';

/// Мини-backend: принимает только актуальный access-токен, refresh одноразовый.
class _Backend implements HttpClientAdapter {
  String validAccess = 'access-2';
  String issuedAccess = 'access-2';
  int refreshCalls = 0;
  String refreshMode = 'ok'; // ok | revoked | offline
  final seenAuth = <String?>[];
  final seenLang = <String?>[];

  ResponseBody _json(int status, Object body) => ResponseBody.fromString(jsonEncode(body), status, headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      });

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    if (o.path == '/auth/refresh') {
      refreshCalls++;
      await Future<void>.delayed(const Duration(milliseconds: 20));
      return switch (refreshMode) {
        'revoked' => _json(401, {'code': 'REFRESH_INVALID', 'message': 'x'}),
        'offline' => throw DioException.connectionError(requestOptions: o, reason: 'offline'),
        _ => _json(200, {'access_token': issuedAccess, 'refresh_token': 'refresh-2', 'expires_in': 900}),
      };
    }
    final auth = o.headers['Authorization'] as String?;
    seenAuth.add(auth);
    seenLang.add(o.headers['Accept-Language'] as String?);
    if (auth != 'Bearer $validAccess') return _json(401, {'code': 'UNAUTHORIZED', 'message': 'x'});
    return _json(200, {'ok': true});
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late _Backend backend;
  late InMemoryTokenStorage storage;
  late int expired;
  late Dio dio;

  setUp(() {
    backend = _Backend();
    storage = InMemoryTokenStorage(const AuthTokens(accessToken: 'access-1', refreshToken: 'refresh-1'));
    expired = 0;
    dio = createApiClient(
      baseUrl: 'http://api.test',
      storage: storage,
      localeCode: () => 'ky',
      onSessionExpired: () => expired++,
      adapter: backend,
    );
  });

  test('параллельные 401 → ровно один refresh, все запросы повторены с новым токеном', () async {
    final results = await Future.wait([for (var i = 0; i < 3; i++) dio.get<dynamic>('/me')]);

    expect(results.map((r) => r.statusCode), everyElement(200));
    expect(backend.refreshCalls, 1);
    expect((await storage.read())!.refreshToken, 'refresh-2');
    expect(backend.seenAuth.where((a) => a == 'Bearer access-2'), hasLength(3));
    expect(backend.seenLang, everyElement('ky'));
    expect(expired, 0);
  });

  test('отозванный refresh → выход из аккаунта и очистка токенов', () async {
    backend.refreshMode = 'revoked';

    await expectLater(dio.get<dynamic>('/me'), throwsA(isA<DioException>()));
    expect(expired, 1);
    expect(await storage.read(), isNull);
  });

  test('нет сети при refresh → токены сохраняются (сессия не потеряна)', () async {
    backend.refreshMode = 'offline';

    await expectLater(dio.get<dynamic>('/me'), throwsA(isA<DioException>()));
    expect((await storage.read())!.refreshToken, 'refresh-1');
  });

  test('повтор только один: если и новый токен отклонён, ошибка уходит наверх (без цикла)', () async {
    backend.issuedAccess = 'stale';

    await expectLater(dio.get<dynamic>('/me'), throwsA(isA<DioException>()));
    expect(backend.refreshCalls, 1);
    expect(backend.seenAuth, ['Bearer access-1', 'Bearer stale']);
  });
}
