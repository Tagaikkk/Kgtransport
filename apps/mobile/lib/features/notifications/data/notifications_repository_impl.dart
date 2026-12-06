import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/market.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/providers.dart';
import '../domain/notification.dart';

class ApiNotificationsRepository implements NotificationsRepository, ReviewsRepository {
  ApiNotificationsRepository(this._dio);

  final Dio _dio;

  @override
  Future<NotificationPage> list() => guardApi(() async {
        final j = (await _dio.get<Json>('/me/notifications')).data!;
        return NotificationPage(unread: j['unread'] as int, items: jsonList(j['items']).map(AppNotification.fromJson).toList());
      });

  @override
  Future<void> markRead({int? upToId}) => guardApi(() => _dio.post<void>('/me/notifications/read', data: {'up_to_id': ?upToId}));

  @override
  Future<void> leave({required ServiceModule module, required String entityId, required int rating, String? comment}) =>
      guardApi(() => _dio.post<void>('/reviews', data: {'module': module.name, 'entity_id': entityId, 'rating': rating, 'comment': ?comment}));
}

final notificationsRepositoryProvider = Provider<NotificationsRepository>((ref) => ApiNotificationsRepository(ref.watch(dioProvider)));
final reviewsRepositoryProvider = Provider<ReviewsRepository>((ref) => ApiNotificationsRepository(ref.watch(dioProvider)));
