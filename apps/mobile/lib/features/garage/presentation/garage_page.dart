import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/ui/widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/vehicle.dart';
import 'garage_controller.dart';
import 'spec_labels.dart';

class GaragePage extends ConsumerWidget {
  const GaragePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final garage = ref.watch(garageProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l.myGarage)),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('addVehicle'),
        onPressed: () => context.push('/garage/new'),
        icon: const Icon(Icons.add),
        label: Text(l.addVehicle),
      ),
      body: garage.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(garageProvider)),
        data: (vehicles) => vehicles.isEmpty
            ? Center(child: Text(l.emptyGarage))
            : RefreshIndicator(
                onRefresh: () => ref.read(garageProvider.notifier).reload(),
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                  itemCount: vehicles.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (_, i) => _VehicleCard(vehicle: vehicles[i]),
                ),
              ),
      ),
    );
  }
}

class _VehicleCard extends ConsumerWidget {
  const _VehicleCard({required this.vehicle});

  final Vehicle vehicle;

  Future<void> _guard(BuildContext context, Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  Future<void> _addPhoto(BuildContext context, WidgetRef ref) async {
    final file = await ImagePicker().pickImage(source: ImageSource.camera, maxWidth: 1920, imageQuality: 80);
    if (file == null || !context.mounted) return;
    await _guard(context, () => ref.read(garageProvider.notifier).addPhoto(vehicle.id, file.path));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final ctrl = ref.read(garageProvider.notifier);
    final specs = vehicle.specs.entries.where((e) => e.value != null).map((e) => '${specLabel(l, e.key)}: ${e.value}');

    return Card(
      shape: vehicle.isActive
          ? RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Theme.of(context).colorScheme.primary, width: 2))
          : null,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text('${vehicle.make} ${vehicle.model}', style: Theme.of(context).textTheme.titleMedium)),
            if (vehicle.isActive) Chip(label: Text(l.active), visualDensity: VisualDensity.compact),
            PopupMenuButton<String>(
              onSelected: (v) => switch (v) {
                'active' => _guard(context, () => ctrl.setActive(vehicle.id)),
                'photo' => _addPhoto(context, ref),
                _ => _guard(context, () => ctrl.archive(vehicle.id)),
              },
              itemBuilder: (_) => [
                if (!vehicle.isActive) PopupMenuItem(value: 'active', child: Text(l.makeActive)),
                PopupMenuItem(value: 'photo', child: Text(l.addPhoto)),
                PopupMenuItem(value: 'archive', child: Text(l.delete)),
              ],
            ),
          ]),
          Text('${vehicle.categoryName} · ${vehicle.plateNumber}${vehicle.year != null ? ' · ${vehicle.year}' : ''}'),
          if (specs.isNotEmpty) Text(specs.join(' · '), style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 8),
          if (vehicle.photos.isNotEmpty)
            SizedBox(
              height: 72,
              child: ListView(scrollDirection: Axis.horizontal, children: [
                for (final p in vehicle.photos)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(p.url, width: 96, height: 72, fit: BoxFit.cover, errorBuilder: (_, _, _) => const SizedBox(width: 96)),
                    ),
                  ),
              ]),
            ),
          Row(children: [
            StatusChip(vehicle.status),
            const SizedBox(width: 8),
            if (vehicle.rejectionReason != null) Expanded(child: Text(l.rejectedReason(vehicle.rejectionReason!), style: const TextStyle(color: Colors.red))),
          ]),
        ]),
      ),
    );
  }
}
