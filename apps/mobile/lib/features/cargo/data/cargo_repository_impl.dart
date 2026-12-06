import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/market.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/providers.dart';
import '../domain/cargo.dart';

class ApiCargoRepository implements CargoRepository {
  ApiCargoRepository(this._dio);

  final Dio _dio;

  Future<List<CargoOrder>> _orders(String path, [Map<String, dynamic>? q]) => guardApi(() async {
        final res = await _dio.get<List<dynamic>>(path, queryParameters: q);
        return res.data!.map((e) => CargoOrder.fromJson(e as Json)).toList();
      });

  Future<CargoOrder> _order(Future<Response<Json>> Function() call) => guardApi(() async => CargoOrder.fromJson((await call()).data!));

  @override
  Future<CargoOrder> create(CargoOrderDraft draft) => _order(() => _dio.post<Json>('/cargo/orders', data: draft.toJson()));

  @override
  Future<List<CargoOrder>> myOrders() => _orders('/me/cargo/orders');

  @override
  Future<CargoOrder> order(String id) => _order(() => _dio.get<Json>('/cargo/orders/$id'));

  @override
  Future<CargoOrder> raise(String id, int price) => _order(() => _dio.post<Json>('/cargo/orders/$id/raise', data: {'price': price}));

  @override
  Future<CargoOrder> accept(String orderId, String offerId) => _order(() => _dio.post<Json>('/cargo/orders/$orderId/offers/$offerId/accept'));

  @override
  Future<void> cancel(String id, {String? reason}) => guardApi(() => _dio.post<void>('/cargo/orders/$id/cancel', data: {'reason': ?reason}));

  @override
  Future<Presence> setPresence({required String vehicleId, required PresenceStatus status, required GeoPoint at}) => guardApi(() async {
        final res = await _dio.put<Json>('/me/presence', data: {'vehicle_id': vehicleId, 'status': status.name, ...at.toJson()});
        return Presence.fromJson(res.data!);
      });

  @override
  Future<List<CargoOrder>> nearby(GeoPoint at, {int radiusKm = 15}) =>
      _orders('/cargo/orders/nearby', {...at.toJson(), 'radius_km': radiusKm});

  @override
  Future<CargoOffer> offer(String orderId, {required String vehicleId, int? price, int? etaMinutes}) => guardApi(() async {
        final res = await _dio.post<Json>('/cargo/orders/$orderId/offers',
            data: {'vehicle_id': vehicleId, 'price': ?price, 'eta_minutes': ?etaMinutes});
        return CargoOffer.fromJson(res.data!);
      });

  @override
  Future<void> withdraw(String offerId) => guardApi(() => _dio.post<void>('/cargo/offers/$offerId/withdraw'));

  @override
  Future<List<CargoOrder>> jobs() => _orders('/me/cargo/jobs');

  @override
  Future<CargoOrder> advance(String id, CargoStatus status) =>
      _order(() => _dio.post<Json>('/cargo/orders/$id/status', data: {'status': status.api}));

  @override
  Future<void> release(String id, {String? reason}) => guardApi(() => _dio.post<void>('/cargo/orders/$id/release', data: {'reason': ?reason}));
}

final cargoRepositoryProvider = Provider<CargoRepository>((ref) => ApiCargoRepository(ref.watch(dioProvider)));
