import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/providers.dart';
import '../domain/profile.dart';

class ApiProfileRepository implements ProfileRepository {
  ApiProfileRepository(this._dio);

  final Dio _dio;

  @override
  Future<Profile> me() => guardApi(() async {
        final res = await _dio.get<Map<String, dynamic>>('/me');
        return Profile.fromJson(res.data!);
      });

  @override
  Future<Profile> update({String? fullName, String? locale}) => guardApi(() async {
        final res = await _dio.patch<Map<String, dynamic>>('/me', data: {
          'full_name': ?fullName,
          'locale': ?locale,
        });
        return Profile.fromJson(res.data!);
      });

  @override
  Future<Profile> switchRole(UserRole role) => guardApi(() async {
        final res = await _dio.put<Map<String, dynamic>>('/me/role', data: {'active_role': role.name});
        return Profile.fromJson(res.data!);
      });
}

final profileRepositoryProvider = Provider<ProfileRepository>((ref) => ApiProfileRepository(ref.watch(dioProvider)));
