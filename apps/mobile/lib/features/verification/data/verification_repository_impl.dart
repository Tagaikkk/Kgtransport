import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/providers.dart';
import '../domain/verification.dart';

class ApiVerificationRepository implements VerificationRepository {
  ApiVerificationRepository(this._dio);

  final Dio _dio;

  @override
  Future<VerificationOverview> overview() => guardApi(() async {
        final res = await _dio.get<Map<String, dynamic>>('/me/verification');
        return VerificationOverview.fromJson(res.data!);
      });

  @override
  Future<void> addDocument(String type, String fileKey, {String? vehicleId}) => guardApi(
        () => _dio.post<void>('/me/documents', data: {'type': type, 'file_key': fileKey, 'vehicle_id': ?vehicleId}),
      );

  @override
  Future<VerificationOverview> submit({String? licenseNumber, String? licenseExpiresAt, List<String>? vehicleIds}) =>
      guardApi(() async {
        final res = await _dio.post<Map<String, dynamic>>('/me/verification/submit', data: {
          'license_number': ?licenseNumber,
          'license_expires_at': ?licenseExpiresAt,
          'vehicle_ids': ?vehicleIds,
        });
        return VerificationOverview.fromJson(res.data!);
      });
}

final verificationRepositoryProvider =
    Provider<VerificationRepository>((ref) => ApiVerificationRepository(ref.watch(dioProvider)));
