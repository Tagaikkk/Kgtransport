import 'package:dio/dio.dart';

import '../storage/token_storage.dart';
import 'auth_interceptor.dart';

Dio createApiClient({
  required String baseUrl,
  required TokenStorage storage,
  required String Function() localeCode,
  required void Function() onSessionExpired,
  HttpClientAdapter? adapter,
}) {
  BaseOptions options() => BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 20),
        contentType: Headers.jsonContentType,
      );

  final dio = Dio(options());
  final refreshDio = Dio(options());
  if (adapter != null) {
    dio.httpClientAdapter = adapter;
    refreshDio.httpClientAdapter = adapter;
  }
  dio.interceptors.add(AuthInterceptor(
    dio: dio,
    storage: storage,
    refreshDio: refreshDio,
    localeCode: localeCode,
    onSessionExpired: onSessionExpired,
  ));
  return dio;
}
