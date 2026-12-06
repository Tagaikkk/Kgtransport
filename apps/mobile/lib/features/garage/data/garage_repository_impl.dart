import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/providers.dart';
import '../domain/vehicle.dart';

class ApiGarageRepository implements GarageRepository {
  ApiGarageRepository(this._dio);

  final Dio _dio;

  @override
  Future<List<VehicleCategory>> categories() => guardApi(() async {
        final res = await _dio.get<List<dynamic>>('/vehicle-categories');
        return res.data!.map((e) => VehicleCategory.fromJson(e as Map<String, dynamic>)).toList();
      });

  @override
  Future<List<Vehicle>> vehicles() => guardApi(() async {
        final res = await _dio.get<List<dynamic>>('/me/vehicles');
        return res.data!.map((e) => Vehicle.fromJson(e as Map<String, dynamic>)).toList();
      });

  @override
  Future<Vehicle> create(VehicleDraft draft) => guardApi(() async {
        final res = await _dio.post<Map<String, dynamic>>('/me/vehicles', data: draft.toJson());
        return Vehicle.fromJson(res.data!);
      });

  @override
  Future<void> setActive(String vehicleId) => guardApi(() => _dio.put<void>('/me/active-vehicle', data: {'vehicle_id': vehicleId}));

  @override
  Future<void> archive(String vehicleId) => guardApi(() => _dio.delete<void>('/me/vehicles/$vehicleId'));

  @override
  Future<Vehicle> addPhoto(String vehicleId, String fileKey, {String kind = 'other'}) => guardApi(() async {
        final res = await _dio.post<Map<String, dynamic>>('/me/vehicles/$vehicleId/photos', data: {'file_key': fileKey, 'kind': kind});
        return Vehicle.fromJson(res.data!);
      });
}

final garageRepositoryProvider = Provider<GarageRepository>((ref) => ApiGarageRepository(ref.watch(dioProvider)));
