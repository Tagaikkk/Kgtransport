import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/market.dart';
import '../../../core/ui/widgets.dart';
import '../domain/vehicle.dart';
import 'garage_controller.dart';

/// Машины водителя, которые подходят разделу (по категории) — и одобренные модерацией.
final eligibleVehiclesProvider = FutureProvider.autoDispose.family<List<Vehicle>, ServiceModule>((ref, module) async {
  final vehicles = await ref.watch(garageProvider.future);
  final categories = await ref.watch(categoriesProvider.future);
  final codes = {for (final c in categories) if (c.modules.contains(module.name)) c.code};
  return vehicles.where((v) => codes.contains(v.categoryCode)).toList()
    ..sort((a, b) => (b.status == VerificationStatus.approved ? 1 : 0) - (a.status == VerificationStatus.approved ? 1 : 0));
});
