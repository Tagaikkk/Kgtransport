import '../../../core/models/market.dart';

class AppNotification {
  const AppNotification({required this.id, required this.type, required this.payload, required this.read, required this.createdAt});

  factory AppNotification.fromJson(Json j) => AppNotification(
        id: j['id'] as int,
        type: j['type'] as String,
        payload: (j['payload'] as Json?) ?? const {},
        read: j['read'] as bool,
        createdAt: parseTime(j['created_at']),
      );

  final int id;

  /// intercity.booking_requested, cargo.offer_received, special.request_accepted …
  final String type;
  final Json payload;
  final bool read;
  final DateTime createdAt;
}

class NotificationPage {
  const NotificationPage({required this.unread, required this.items});

  final int unread;
  final List<AppNotification> items;
}

abstract interface class NotificationsRepository {
  Future<NotificationPage> list();
  Future<void> markRead({int? upToId});
}

abstract interface class ReviewsRepository {
  /// Отзыв по завершённой сделке: module — intercity/cargo/special, entityId — бронь/заказ/заявка.
  Future<void> leave({required ServiceModule module, required String entityId, required int rating, String? comment});
}
