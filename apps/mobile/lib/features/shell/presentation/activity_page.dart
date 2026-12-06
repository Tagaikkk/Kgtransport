import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/ui/theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/presentation/session_controller.dart';
import '../../cargo/presentation/cargo_lists.dart';
import '../../intercity/presentation/intercity_lists.dart';
import '../../profile/domain/profile.dart';
import '../../special/presentation/special_lists.dart';

/// «Мои»: заказчику — брони, заказы и заявки; водителю — рейсы, грузы и заявки на технику.
class ActivityPage extends ConsumerWidget {
  const ActivityPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final isDriver = ref.watch(sessionProvider).value?.activeRole == UserRole.driver;
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(isDriver ? l.myWork : l.myOrders),
          bottom: TabBar(
            labelColor: AppColors.red,
            unselectedLabelColor: AppColors.ink2,
            indicatorColor: AppColors.red,
            labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            tabs: [Tab(text: l.moduleIntercity), Tab(text: l.moduleCargoShort), Tab(text: l.moduleSpecialShort)],
          ),
        ),
        body: TabBarView(
          children: isDriver
              ? const [DriverTripsList(), CargoJobsList(), IncomingRequestsList()]
              : const [MyBookingsList(), MyCargoOrdersList(), SentRequestsList()],
        ),
      ),
    );
  }
}
