import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/locale_controller.dart';
import '../../../core/network/file_uploader.dart';
import '../../../core/providers.dart';
import '../../auth/presentation/session_controller.dart';
import '../data/garage_repository_impl.dart';
import '../domain/vehicle.dart';

/// Справочник категорий; перезапрашивается при смене языка (названия локализует сервер).
final categoriesProvider = FutureProvider<List<VehicleCategory>>((ref) {
  ref.watch(localeProvider);
  return ref.watch(garageRepositoryProvider).categories();
});

class GarageController extends AsyncNotifier<List<Vehicle>> {
  @override
  Future<List<Vehicle>> build() {
    ref.watch(localeProvider);
    return ref.read(garageRepositoryProvider).vehicles();
  }

  GarageRepository get _repo => ref.read(garageRepositoryProvider);

  Future<void> reload() async => state = await AsyncValue.guard(_repo.vehicles);

  /// Изменения в гараже влияют на «активную машину» в профиле — обновляем и его.
  Future<void> _afterChange() async {
    await reload();
    await ref.read(sessionProvider.notifier).refreshProfile();
  }

  Future<Vehicle> create(VehicleDraft draft) async {
    final v = await _repo.create(draft);
    await _afterChange();
    return v;
  }

  Future<void> setActive(String id) async {
    await _repo.setActive(id);
    await _afterChange();
  }

  Future<void> archive(String id) async {
    await _repo.archive(id);
    await _afterChange();
  }

  Future<void> addPhoto(String vehicleId, String filePath) async {
    final key = await ref.read(fileUploaderProvider).upload(filePath, UploadPurpose.vehiclePhoto);
    await _repo.addPhoto(vehicleId, key);
    await reload();
  }
}

final garageProvider = AsyncNotifierProvider<GarageController, List<Vehicle>>(GarageController.new);
