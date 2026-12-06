import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/providers.dart';
import '../../../core/storage/token_storage.dart';
import '../../profile/domain/profile.dart';
import '../domain/auth_repository.dart';

class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository(this._dio, this._storage, {this.appVersion = '0.1.0'});

  final Dio _dio;
  final TokenStorage _storage;
  final String appVersion;

  @override
  Future<bool> hasSession() async => await _storage.read() != null;

  @override
  Future<OtpRequestResult> requestOtp(String phone, {OtpChannel channel = OtpChannel.whatsapp}) => guardApi(() async {
        final res = await _dio.post<Map<String, dynamic>>('/auth/otp/request', data: {'phone': phone, 'channel': channel.name});
        return OtpRequestResult.fromJson(res.data!);
      });

  @override
  Future<Profile> verifyOtp(String phone, String code) => guardApi(() async {
        final res = await _dio.post<Map<String, dynamic>>('/auth/otp/verify', data: {
          'phone': phone,
          'code': code,
          'device': {'device_id': await _storage.deviceId(), 'platform': defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android', 'app_version': appVersion},
        });
        final body = res.data!;
        await _storage.write(AuthTokens.fromJson(body));
        return Profile.fromJson(body['user'] as Map<String, dynamic>);
      });

  @override
  Future<void> logout() async {
    try {
      await _dio.post<void>('/auth/logout');
    } on DioException {
      // сервер недоступен — всё равно выходим локально
    }
    await _storage.clear();
  }
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => ApiAuthRepository(ref.watch(dioProvider), ref.watch(tokenStorageProvider)),
);
