import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/market.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/providers.dart';
import '../domain/special.dart';

class ApiSpecialRepository implements SpecialRepository {
  ApiSpecialRepository(this._dio);

  final Dio _dio;

  Future<List<T>> _list<T>(String path, T Function(Json) parse, [Map<String, dynamic>? q]) => guardApi(() async {
        final res = await _dio.get<List<dynamic>>(path, queryParameters: q);
        return res.data!.map((e) => parse(e as Json)).toList();
      });

  @override
  Future<List<Listing>> search(ListingFilter filter) => _list('/special/listings', Listing.fromJson, filter.toQuery());

  @override
  Future<Listing> listing(String vehicleId) => guardApi(() async => Listing.fromJson((await _dio.get<Json>('/special/listings/$vehicleId')).data!));

  @override
  Future<EquipmentRequest> request(String vehicleId, RequestDraft draft) => guardApi(() async {
        final res = await _dio.post<Json>('/special/listings/$vehicleId/requests', data: draft.toJson());
        return EquipmentRequest.fromJson(res.data!);
      });

  @override
  Future<List<EquipmentRequest>> sentRequests() => _list('/me/special/requests/sent', EquipmentRequest.fromJson);

  @override
  Future<void> cancelRequest(String id) => guardApi(() => _dio.post<void>('/special/requests/$id/cancel'));

  @override
  Future<List<Listing>> myListings() => _list('/me/special/listings', Listing.fromJson);

  @override
  Future<Listing> saveListing(String vehicleId, ListingDraft draft) => guardApi(() async {
        final res = await _dio.put<Json>('/me/special/listings/$vehicleId', data: draft.toJson());
        return Listing.fromJson(res.data!);
      });

  @override
  Future<Listing> setStatus(String vehicleId, EquipmentStatus status) => guardApi(() async {
        final res = await _dio.put<Json>('/me/special/listings/$vehicleId/status', data: {'status': status.name});
        return Listing.fromJson(res.data!);
      });

  @override
  Future<List<EquipmentRequest>> incomingRequests() => _list('/me/special/requests', EquipmentRequest.fromJson);

  @override
  Future<EquipmentRequest> decide(String id, OwnerAction action, {String? reason}) => guardApi(() async {
        final res = await _dio.post<Json>('/special/requests/$id/${action.name}', data: action == OwnerAction.reject ? {'reason': ?reason} : null);
        return EquipmentRequest.fromJson(res.data!);
      });
}

final specialRepositoryProvider = Provider<SpecialRepository>((ref) => ApiSpecialRepository(ref.watch(dioProvider)));
