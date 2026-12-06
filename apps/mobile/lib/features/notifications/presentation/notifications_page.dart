import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/ui/kit.dart';
import '../../../core/ui/theme.dart';
import '../../../core/utils/format.dart';
import '../../../l10n/app_localizations.dart';
import '../../shell/presentation/labels.dart';
import '../data/notifications_repository_impl.dart';
import '../domain/notification.dart';

final notificationsProvider = FutureProvider.autoDispose<NotificationPage>((ref) => ref.watch(notificationsRepositoryProvider).list());

/// Куда ведёт уведомление.
String? notificationRoute(AppNotification n) {
  final p = n.payload;
  return switch (n.type) {
    'intercity.booking_requested' || 'intercity.booking_cancelled' when p['trip_id'] != null => '/intercity/driver/${p['trip_id']}',
    final t when t.startsWith('intercity.') => '/activity',
    'cargo.offer_received' || 'cargo.status_changed' || 'cargo.offer_accepted' when p['order_id'] != null => '/cargo/order/${p['order_id']}',
    final t when t.startsWith('cargo.') => '/activity',
    'special.request_received' || 'special.request_cancelled' => '/special/owner',
    final t when t.startsWith('special.') => '/activity',
    _ => null,
  };
}

class NotificationsPage extends ConsumerStatefulWidget {
  const NotificationsPage({super.key});

  @override
  ConsumerState<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends ConsumerState<NotificationsPage> {
  @override
  void dispose() {
    // всё увиденное считаем прочитанным
    final items = ref.read(notificationsProvider).value?.items;
    if (items != null && items.isNotEmpty) ref.read(notificationsRepositoryProvider).markRead(upToId: items.first.id).ignore();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.notifications)),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(notificationsProvider.future),
        child: AsyncView(
          value: ref.watch(notificationsProvider),
          onRetry: () => ref.invalidate(notificationsProvider),
          builder: (page) => page.items.isEmpty
              ? ListView(children: [EmptyState(icon: Icons.notifications_none, title: l.noNotifications, subtitle: l.noNotificationsHint)])
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: page.items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final n = page.items[i];
                    final (text, icon) = notificationText(l, n);
                    final route = notificationRoute(n);
                    return AppCard(
                      color: n.read ? Colors.white : AppColors.sunSoft,
                      borderColor: n.read ? null : const Color(0xFFF3D77A),
                      onTap: route == null ? null : () => route == '/activity' ? context.go(route) : context.push(route),
                      child: Row(children: [
                        IconTile(icon, color: n.read ? AppColors.ink2 : AppColors.red, background: Colors.white),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(text, style: TextStyle(fontWeight: n.read ? FontWeight.w500 : FontWeight.w700)),
                            const SizedBox(height: 2),
                            Text(dateTimeShort(context, n.createdAt), style: const TextStyle(color: AppColors.ink3, fontSize: 12.5)),
                          ]),
                        ),
                        if (route != null) const Icon(Icons.chevron_right, color: AppColors.ink3),
                      ]),
                    );
                  },
                ),
        ),
      ),
    );
  }
}
