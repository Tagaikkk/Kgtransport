import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../../core/models/market.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/providers.dart';
import '../domain/locality.dart';

class ApiLocalityRepository implements LocalityRepository {
  ApiLocalityRepository(this._dio);

  final Dio _dio;

  @override
  Future<List<Locality>> search(String query) => guardApi(() async {
        final res = await _dio.get<List<dynamic>>('/localities', queryParameters: {'q': query.trim(), 'limit': 20});
        return res.data!.map((e) => Locality.fromJson(e as Json)).toList();
      });
}

/// GPS без лишних вопросов: нет разрешения или выключена геолокация — null, экран предложит карту.
class DeviceLocationService implements LocationService {
  @override
  Future<GeoPoint?> current() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) return null;
      final p = await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(timeLimit: Duration(seconds: 10)));
      return GeoPoint(p.latitude, p.longitude);
    } catch (_) {
      return null;
    }
  }
}

final localityRepositoryProvider = Provider<LocalityRepository>((ref) => ApiLocalityRepository(ref.watch(dioProvider)));
final locationServiceProvider = Provider<LocationService>((ref) => DeviceLocationService());
