import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/file_uploader.dart';
import '../../../core/providers.dart';
import '../../auth/presentation/session_controller.dart';
import '../../garage/presentation/garage_controller.dart';
import '../data/verification_repository_impl.dart';
import '../domain/verification.dart';

class VerificationController extends AsyncNotifier<VerificationOverview> {
  @override
  Future<VerificationOverview> build() => ref.read(verificationRepositoryProvider).overview();

  Future<void> reload() async => state = await AsyncValue.guard(ref.read(verificationRepositoryProvider).overview);

  Future<void> uploadDocument(String type, String filePath, {String? vehicleId}) async {
    final key = await ref.read(fileUploaderProvider).upload(filePath, UploadPurpose.document);
    await ref.read(verificationRepositoryProvider).addDocument(type, key, vehicleId: vehicleId);
    await reload();
  }

  Future<void> addVehiclePhoto(String vehicleId, String filePath) async {
    await ref.read(garageProvider.notifier).addPhoto(vehicleId, filePath);
    await reload();
  }

  Future<void> submit({String? licenseNumber, String? licenseExpiresAt}) async {
    state = AsyncData(await ref.read(verificationRepositoryProvider).submit(
          licenseNumber: licenseNumber,
          licenseExpiresAt: licenseExpiresAt,
        ));
    await ref.read(sessionProvider.notifier).refreshProfile();
    ref.invalidate(garageProvider);
  }
}

final verificationProvider = AsyncNotifierProvider<VerificationController, VerificationOverview>(VerificationController.new);
