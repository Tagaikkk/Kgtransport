import 'package:dio/dio.dart';

/// Ошибка API в контракте backend: { code, message, details }.
/// `message` уже переведён сервером по Accept-Language; логику строим по `code`.
class ApiException implements Exception {
  const ApiException({required this.code, this.message, this.status, this.details = const {}});

  /// Нет сети / таймаут — сообщение берётся из локальной l10n.
  const ApiException.network() : this(code: 'NETWORK_ERROR');

  factory ApiException.fromDio(DioException e) {
    final data = e.response?.data;
    if (data is Map && data['code'] is String) {
      return ApiException(
        code: data['code'] as String,
        message: data['message'] as String?,
        status: e.response?.statusCode,
        details: data['details'] is Map ? Map<String, dynamic>.from(data['details'] as Map) : const {},
      );
    }
    final isNetwork = switch (e.type) {
      DioExceptionType.connectionError ||
      DioExceptionType.connectionTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.sendTimeout =>
        true,
      _ => false,
    };
    return isNetwork ? const ApiException.network() : ApiException(code: 'INTERNAL_ERROR', status: e.response?.statusCode);
  }

  final String code;
  final String? message;
  final int? status;
  final Map<String, dynamic> details;

  bool get isNetwork => code == 'NETWORK_ERROR';

  /// Ошибки валидации по полям: {"fields": {"phone": ["isString"]}} или {"fields": ["seats"]}.
  Set<String> get fieldErrors {
    final f = details['fields'];
    if (f is Map) return f.keys.cast<String>().toSet();
    if (f is List) return f.cast<String>().toSet();
    return const {};
  }

  @override
  String toString() => 'ApiException($code, $status, $message)';
}

/// Выполнить запрос и привести ошибки Dio к ApiException.
Future<T> guardApi<T>(Future<T> Function() call) async {
  try {
    return await call();
  } on DioException catch (e) {
    if (e.error is ApiException) throw e.error! as ApiException;
    throw ApiException.fromDio(e);
  }
}
