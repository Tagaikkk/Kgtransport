import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/models/market.dart';
import '../../../core/ui/kit.dart';
import '../../../core/ui/map.dart';
import '../../../core/ui/theme.dart';
import '../../../core/utils/format.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/presentation/session_controller.dart';
import '../../shell/presentation/labels.dart';
import '../data/special_repository_impl.dart';
import '../domain/special.dart';
import 'special_lists.dart';

final listingProvider = FutureProvider.autoDispose.family<Listing, String>((ref, id) => ref.watch(specialRepositoryProvider).listing(id));

/// Техника подробно: фото, характеристики, цены, владелец, радиус подачи — и заявка на время.
class ListingPage extends ConsumerWidget {
  const ListingPage({super.key, required this.vehicleId});

  final String vehicleId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final names = ref.watch(categoryNamesProvider);
    final me = ref.watch(sessionProvider).value?.id;
    return Scaffold(
      appBar: AppBar(title: Text(l.equipment)),
      body: AsyncView(
        value: ref.watch(listingProvider(vehicleId)),
        onRetry: () => ref.invalidate(listingProvider(vehicleId)),
        builder: (x) {
          final s = x.specs;
          final specs = [
            if (s.liftCapacityT != null) (Icons.fitness_center, l.specLiftCapacityT, '${number(s.liftCapacityT!)} т'),
            if (s.boomReachM != null) (Icons.open_in_full, l.specBoomReachM, '${number(s.boomReachM!)} м'),
            if (s.bucketVolumeM3 != null) (Icons.agriculture_outlined, l.specBucketVolumeM3, '${number(s.bucketVolumeM3!)} м³'),
            if (s.payloadKg != null) (Icons.scale_outlined, l.specPayloadKg, '${number(s.payloadKg!)} кг'),
          ];
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(
              child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
                _Gallery(photos: x.photos, category: x.vehicle.categoryCode),
                const SizedBox(height: 14),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(names[x.vehicle.categoryCode] ?? '', style: const TextStyle(color: AppColors.ink3)),
                      Text(x.vehicle.title, style: Theme.of(context).textTheme.headlineSmall),
                    ]),
                  ),
                  equipmentStatusPill(l, x.status),
                ]),
                const SizedBox(height: 14),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 2.1,
                  children: [
                    for (final (icon, label, value) in specs)
                      AppCard(
                        padding: const EdgeInsets.all(12),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                          Row(children: [Icon(icon, size: 16, color: AppColors.orange), const SizedBox(width: 6), Expanded(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.ink3, fontSize: 12)))]),
                          const SizedBox(height: 4),
                          Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                        ]),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                AppCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    if (x.pricePerHour != null) _PriceRow(label: l.pricePerHour, value: som(x.pricePerHour!)),
                    if (x.pricePerShift != null) _PriceRow(label: l.pricePerShift, value: som(x.pricePerShift!)),
                    _PriceRow(label: l.minOrder, value: l.hoursN(x.minHours)),
                    const SizedBox(height: 6),
                    InfoRow(icon: x.withOperator ? Icons.engineering_outlined : Icons.key_outlined, text: x.withOperator ? l.withOperator : l.withoutOperator),
                    InfoRow(icon: Icons.radar, text: l.serviceRadius(x.serviceRadiusKm)),
                    if (x.base.address != null) InfoRow(icon: Icons.home_work_outlined, text: x.base.address!),
                    if (x.description != null) InfoRow(icon: Icons.notes, text: x.description!),
                  ]),
                ),
                const SizedBox(height: 12),
                AppCard(
                  child: PersonRow(
                    name: x.owner.name,
                    rating: x.owner.rating,
                    ratingCount: x.owner.ratingCount,
                    subtitle: l.ordersDone(x.owner.completedCount),
                  ),
                ),
                const SizedBox(height: 8),
                Row(children: [
                  const Icon(Icons.lock_outline, size: 16, color: AppColors.ink3),
                  const SizedBox(width: 6),
                  Expanded(child: Text(l.ownerContactsAfterAccept, style: const TextStyle(color: AppColors.ink3, fontSize: 13))),
                ]),
              ]),
            ),
            Material(
              color: Colors.white,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: FilledButton(
                    key: const Key('orderEquipment'),
                    onPressed: me == x.owner.id || x.status == EquipmentStatus.offline
                        ? null
                        : () => showModalBottomSheet<void>(context: context, isScrollControlled: true, builder: (_) => _RequestSheet(listing: x)),
                    child: Text(me == x.owner.id ? l.yourEquipment : l.orderEquipment),
                  ),
                ),
              ),
            ),
          ]);
        },
      ),
    );
  }
}

class _PriceRow extends StatelessWidget {
  const _PriceRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Text(label, style: const TextStyle(color: AppColors.ink2)),
          const Spacer(),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        ]),
      );
}

class _Gallery extends StatelessWidget {
  const _Gallery({required this.photos, required this.category});

  final List<String> photos;
  final String category;

  @override
  Widget build(BuildContext context) {
    if (photos.isEmpty) {
      return Container(
        height: 170,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: const LinearGradient(colors: [Color(0xFFFFD84D), AppColors.sun], begin: Alignment.topLeft, end: Alignment.bottomRight),
        ),
        child: Stack(children: [
          Positioned(right: -10, bottom: -20, child: Icon(categoryIcon(category), size: 170, color: Colors.black.withValues(alpha: 0.08))),
          Center(child: Icon(categoryIcon(category), size: 72, color: AppColors.ink)),
        ]),
      );
    }
    return SizedBox(
      height: 200,
      child: PageView(children: [
        for (final p in photos)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Image.network(p, fit: BoxFit.cover, errorBuilder: (_, _, _) => const ColoredBox(color: AppColors.line)),
            ),
          ),
      ]),
    );
  }
}

class _RequestSheet extends ConsumerStatefulWidget {
  const _RequestSheet({required this.listing});

  final Listing listing;

  @override
  ConsumerState<_RequestSheet> createState() => _RequestSheetState();
}

class _RequestSheetState extends ConsumerState<_RequestSheet> {
  Place? _work;
  late DateTime _start = _defaultStart();
  late int _hours = widget.listing.minHours.clamp(1, 240);
  final _comment = TextEditingController();

  static DateTime _defaultStart() {
    final t = DateTime.now().add(const Duration(days: 1));
    return DateTime(t.year, t.month, t.day, 9);
  }

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _pickStart() async {
    final now = DateTime.now();
    final d = await showDatePicker(context: context, firstDate: now, lastDate: now.add(const Duration(days: 30)), initialDate: _start);
    if (d == null || !mounted) return;
    final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_start));
    if (t == null) return;
    setState(() => _start = DateTime(d.year, d.month, d.day, t.hour, t.minute));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final x = widget.listing;
    final price = estimatePrice(x, _hours);
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(l.orderEquipment, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 14),
          PickerField(
            key: const Key('workPlace'),
            label: l.workPlace,
            value: _work?.address,
            icon: Icons.place,
            onTap: () async {
              final p = await pickPlace(context, title: l.workPlace, initial: _work);
              if (p != null) setState(() => _work = p);
            },
          ),
          const SizedBox(height: 10),
          PickerField(label: l.startTime, value: '${dateLong(context, _start)}, ${timeOnly(_start)}', icon: Icons.schedule, iconColor: AppColors.ink, onTap: _pickStart),
          const SizedBox(height: 10),
          AppCard(
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(l.hoursOfWork, style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text(l.minHoursHint(x.minHours), style: const TextStyle(color: AppColors.ink3, fontSize: 12.5)),
                ]),
              ),
              Stepper2(label: 'hours', value: _hours, min: x.minHours, max: 240, onChanged: (v) => setState(() => _hours = v)),
            ]),
          ),
          const SizedBox(height: 10),
          TextField(controller: _comment, maxLines: 2, decoration: InputDecoration(labelText: l.workDescription, hintText: l.workDescriptionHint)),
          const SizedBox(height: 16),
          Row(children: [
            Text(l.estimate, style: const TextStyle(color: AppColors.ink2, fontSize: 16)),
            const Spacer(),
            Text(price == null ? '—' : som(price), key: const Key('estimate'), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          ]),
          Text(l.estimateHint, style: const TextStyle(color: AppColors.ink3, fontSize: 12.5)),
          const SizedBox(height: 14),
          BusyButton(
            key: const Key('sendEquipmentRequest'),
            enabled: _work != null && price != null,
            label: l.sendRequest,
            onPressed: () async {
              await ref.read(specialRepositoryProvider).request(
                    x.vehicleId,
                    RequestDraft(work: _work!, startAt: _start, hours: _hours, comment: _comment.text.trim().isEmpty ? null : _comment.text.trim()),
                  );
              ref.invalidate(sentRequestsProvider);
              if (!context.mounted) return;
              Navigator.pop(context);
              showToast(context, l.requestSent);
              context.go('/activity');
            },
          ),
        ]),
      ),
    );
  }
}
