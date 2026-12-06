import 'dart:async';

import 'package:dio/dio.dart';

import '../storage/token_storage.dart';

/// 1) Подставляет access-токен и язык.
/// 2) На 401 обновляет пару токенов ОДНИМ запросом, даже если упали сразу несколько запросов
///    (refresh-токен одноразовый: два параллельных refresh = отзыв сессии на backend).
/// 3) Повторяет исходный запрос; если refresh не удался — сообщает о выходе из аккаунта.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required this.dio,
    required this.storage,
    required this.refreshDio,
    required this.localeCode,
    required this.onSessionExpired,
  });

  final Dio dio;
  final TokenStorage storage;

  /// Отдельный клиент без этого интерцептора — для /auth/refresh.
  final Dio refreshDio;
  final String Function() localeCode;
  final void Function() onSessionExpired;

  Future<AuthTokens?>? _refreshing;

  static const _retriedKey = 'auth.retried';
  static bool _isAuthCall(RequestOptions o) => o.path.startsWith('/auth/');

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    options.headers['Accept-Language'] = localeCode();
    if (!_isAuthCall(options) || options.path == '/auth/logout') {
      final tokens = await storage.read();
      if (tokens != null) options.headers['Authorization'] = 'Bearer ${tokens.accessToken}';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final req = err.requestOptions;
    if (err.response?.statusCode != 401 || _isAuthCall(req) || req.extra[_retriedKey] == true) {
      return handler.next(err);
    }

    final tokens = await (_refreshing ??= _refresh().whenComplete(() => _refreshing = null));
    if (tokens == null) {
      onSessionExpired();
      return handler.next(err);
    }

    try {
      req.extra[_retriedKey] = true;
      req.headers['Authorization'] = 'Bearer ${tokens.accessToken}';
      handler.resolve(await dio.fetch<dynamic>(req));
    } on DioException catch (e) {
      handler.next(e);
    }
  }

  Future<AuthTokens?> _refresh() async {
    final current = await storage.read();
    if (current == null) return null;
    try {
      final res = await refreshDio.post<Map<String, dynamic>>('/auth/refresh', data: {'refresh_token': current.refreshToken});
      final next = AuthTokens.fromJson(res.data!);
      await storage.write(next);
      return next;
    } on DioException catch (e) {
      // сеть пропала — сессию не трогаем; 401/403 — сессия мертва
      if (e.response?.statusCode == 401 || e.response?.statusCode == 403) await storage.clear();
      return null;
    }
  }
}
