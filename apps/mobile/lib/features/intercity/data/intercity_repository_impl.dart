import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/market.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/providers.dart';
import '../domain/intercity.dart';

class ApiIntercityRepository implements IntercityRepository {
  ApiIntercityRepository(this._dio);

  final Dio _dio;

  Future<List<T>> _list<T>(String path, T Function(Json) parse, [Map<String, dynamic>? query]) => guardApi(() async {
        final res = await _dio.get<List<dynamic>>(path, queryParameters: query);
        return res.data!.map((e) => parse(e as Json)).toList();
      });

  Future<Json> _get(String path) => guardApi(() async => (await _dio.get<Json>(path)).data!);
  Future<void> _post(String path, [Json? body]) => guardApi(() => _dio.post<void>(path, data: body));

  @override
  Future<List<Trip>> search(TripSearch q) => _list('/intercity/trips', Trip.fromJson, {
        'from': q.from.id,
        'to': q.to.id,
        'date': ?q.date,
        'seats': q.seats,
        if (q.parcels) 'parcels': true,
      });

  @override
  Future<Trip> trip(String id) async => Trip.fromJson(await _get('/intercity/trips/$id'));

  @override
  Future<Booking> book(String tripId, BookingDraft draft) => guardApi(() async {
        final res = await _dio.post<Json>('/intercity/trips/$tripId/bookings', data: draft.toJson());
        return Booking.fromJson(res.data!);
      });

  @override
  Future<List<Booking>> myBookings() => _list('/me/intercity/bookings', Booking.fromJson);

  @override
  Future<void> cancelBooking(String id) => _post('/me/intercity/bookings/$id/cancel');

  @override
  Future<Trip> publish(TripDraft draft) => guardApi(() async {
        final res = await _dio.post<Json>('/me/intercity/trips', data: draft.toJson());
        return Trip.fromJson(res.data!);
      });

  @override
  Future<List<Trip>> myTrips() => _list('/me/intercity/trips', Trip.fromJson);

  @override
  Future<Trip> myTrip(String id) async => Trip.fromJson(await _get('/me/intercity/trips/$id'));

  @override
  Future<void> confirmBooking(String id) => _post('/me/intercity/bookings/$id/confirm');

  @override
  Future<void> rejectBooking(String id) => _post('/me/intercity/bookings/$id/reject');

  @override
  Future<void> startTrip(String id) => _post('/me/intercity/trips/$id/start');

  @override
  Future<void> completeTrip(String id) => _post('/me/intercity/trips/$id/complete');

  @override
  Future<void> cancelTrip(String id) => _post('/me/intercity/trips/$id/cancel');
}

final intercityRepositoryProvider = Provider<IntercityRepository>((ref) => ApiIntercityRepository(ref.watch(dioProvider)));
