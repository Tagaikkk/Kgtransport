import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/ui/widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/verification.dart';
import 'verification_controller.dart';

String docLabel(AppLocalizations l, String type) => switch (type) {
      'driver_license_front' => l.docDriverLicenseFront,
      'driver_license_back' => l.docDriverLicenseBack,
      'selfie_with_license' => l.docSelfieWithLicense,
      'vehicle_reg_front' => l.docVehicleRegFront,
      'vehicle_reg_back' => l.docVehicleRegBack,
      'operator_license' => l.docOperatorLicense,
      'photos' => l.photos,
      _ => type,
    };

class VerificationPage extends ConsumerStatefulWidget {
  const VerificationPage({super.key});

  @override
  ConsumerState<VerificationPage> createState() => _VerificationPageState();
}

class _VerificationPageState extends ConsumerState<VerificationPage> {
  final _license = TextEditingController();
  DateTime? _expires;
  String? _busyKey;

  @override
  void dispose() {
    _license.dispose();
    super.dispose();
  }

  Future<void> _busy(String key, Future<void> Function() action) async {
    setState(() => _busyKey = key);
    try {
      await action();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busyKey = null);
    }
  }

  Future<String?> _pick() async {
    final l = AppLocalizations.of(context);
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(children: [
          ListTile(leading: const Icon(Icons.photo_camera), title: Text(l.camera), onTap: () => Navigator.pop(ctx, ImageSource.camera)),
          ListTile(leading: const Icon(Icons.photo_library), title: Text(l.gallery), onTap: () => Navigator.pop(ctx, ImageSource.gallery)),
        ]),
      ),
    );
    if (source == null) return null;
    return (await ImagePicker().pickImage(source: source, maxWidth: 2400, imageQuality: 85))?.path;
  }

  Future<void> _uploadDoc(String type, {String? vehicleId}) async {
    final path = await _pick();
    if (path == null) return;
    await _busy('$type:$vehicleId', () => ref.read(verificationProvider.notifier).uploadDocument(type, path, vehicleId: vehicleId));
  }

  Future<void> _addPhoto(String vehicleId) async {
    final path = await _pick();
    if (path == null) return;
    await _busy('photos:$vehicleId', () => ref.read(verificationProvider.notifier).addVehiclePhoto(vehicleId, path));
  }

  Future<void> _pickExpiry() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      firstDate: now.add(const Duration(days: 1)),
      lastDate: DateTime(now.year + 15),
      initialDate: _expires ?? DateTime(now.year + 5),
    );
    if (d != null) setState(() => _expires = d);
  }

  String? get _expiresIso => _expires == null
      ? null
      : '${_expires!.year.toString().padLeft(4, '0')}-${_expires!.month.toString().padLeft(2, '0')}-${_expires!.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final overview = ref.watch(verificationProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l.verification)),
      body: overview.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(verificationProvider)),
        data: (v) => _body(context, l, v),
      ),
    );
  }

  Widget _body(BuildContext context, AppLocalizations l, VerificationOverview v) {
    final driver = v.driver;
    _license.text = _license.text.isEmpty ? (driver.licenseNumber ?? '') : _license.text;
    final canSubmit = driver.status.isEditable || v.vehicles.any((x) => x.status.isEditable);

    return ListView(padding: const EdgeInsets.all(16), children: [
      _SectionHeader(title: l.driverSection, status: driver.status),
      if (driver.rejectionReason != null) _Reason(l.rejectedReason(driver.rejectionReason!)),
      if (driver.status == VerificationStatus.pending) _Hint(l.pendingHint),
      if (driver.status == VerificationStatus.approved) _Hint(l.approvedHint),
      if (driver.status.isEditable) ...[
        TextField(
          key: const Key('licenseNumber'),
          controller: _license,
          textCapitalization: TextCapitalization.characters,
          decoration: InputDecoration(labelText: l.licenseNumber, border: const OutlineInputBorder()),
        ),
        const SizedBox(height: 8),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.event),
          title: Text(l.licenseExpires),
          subtitle: Text(_expiresIso ?? driver.licenseExpiresAt ?? '—'),
          onTap: _pickExpiry,
        ),
      ],
      for (final type in driverRequiredDocs)
        _DocTile(
          label: docLabel(l, type),
          doc: latestDocs(driver.documents)[type],
          editable: driver.status.isEditable,
          busy: _busyKey == '$type:null',
          onUpload: () => _uploadDoc(type),
        ),
      const Divider(height: 32),
      for (final vehicle in v.vehicles) ...[
        _SectionHeader(title: '${l.vehiclesSection}: ${vehicle.plateNumber}', status: vehicle.status),
        if (vehicle.rejectionReason != null) _Reason(l.rejectedReason(vehicle.rejectionReason!)),
        for (final type in vehicleRequiredDocs)
          _DocTile(
            label: docLabel(l, type),
            doc: latestDocs(vehicle.documents)[type],
            editable: vehicle.status.isEditable,
            busy: _busyKey == '$type:${vehicle.id}',
            onUpload: () => _uploadDoc(type, vehicleId: vehicle.id),
          ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(vehicle.photosCount > 0 ? Icons.check_circle : Icons.radio_button_unchecked,
              color: vehicle.photosCount > 0 ? Colors.green : null),
          title: Text('${l.photos} (${vehicle.photosCount})'),
          trailing: _busyKey == 'photos:${vehicle.id}'
              ? const SizedBox.square(dimension: 24, child: CircularProgressIndicator(strokeWidth: 2))
              : TextButton(onPressed: () => _addPhoto(vehicle.id), child: Text(l.addPhoto)),
        ),
        const SizedBox(height: 16),
      ],
      if (canSubmit)
        FilledButton(
          key: const Key('submitVerification'),
          onPressed: _busyKey != null
              ? null
              : () => _busy('submit', () async {
                    final number = _license.text.trim();
                    await ref.read(verificationProvider.notifier).submit(
                          licenseNumber: driver.status.isEditable && number.isNotEmpty ? number : null,
                          licenseExpiresAt: driver.status.isEditable ? _expiresIso : null,
                        );
                  }),
          child: Text(l.submitForReview),
        ),
    ]);
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.status});

  final String title;
  final VerificationStatus status;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(children: [
          Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
          StatusChip(status),
        ]),
      );
}

class _Hint extends StatelessWidget {
  const _Hint(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(text));
}

class _Reason extends StatelessWidget {
  const _Reason(this.text);
  final String text;

  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(text, style: const TextStyle(color: Colors.red)));
}

class _DocTile extends StatelessWidget {
  const _DocTile({required this.label, required this.doc, required this.editable, required this.busy, required this.onUpload});

  final String label;
  final VerificationDocument? doc;
  final bool editable;
  final bool busy;
  final VoidCallback onUpload;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final d = doc;
    final (icon, color) = switch (d?.status) {
      null => (Icons.radio_button_unchecked, null),
      VerificationStatus.rejected => (Icons.error, Colors.red),
      VerificationStatus.approved => (Icons.verified, Colors.green),
      _ => (Icons.check_circle, Colors.orange),
    };
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: color),
      title: Text(label),
      subtitle: d?.rejectionReason == null ? null : Text(l.rejectedReason(d!.rejectionReason!), style: const TextStyle(color: Colors.red)),
      trailing: busy
          ? const SizedBox.square(dimension: 24, child: CircularProgressIndicator(strokeWidth: 2))
          : editable
              ? TextButton(onPressed: onUpload, child: Text(d == null ? l.upload : l.reupload))
              : null,
    );
  }
}
