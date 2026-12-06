import '../../../l10n/app_localizations.dart';

String specLabel(AppLocalizations l, String field) => switch (field) {
      'seats' => l.specSeats,
      'payload_kg' => l.specPayloadKg,
      'cargo_volume_m3' => l.specCargoVolumeM3,
      'lift_capacity_t' => l.specLiftCapacityT,
      'boom_reach_m' => l.specBoomReachM,
      'bucket_volume_m3' => l.specBucketVolumeM3,
      _ => field,
    };
