import { StorageService } from '../../../infrastructure/storage/storage.service';
import { presentClient, presentDriver, presentVehicle } from '../../../shared/market/party';
import { CONTACT_STATUSES } from '../domain/equipment';
import { EquipmentRequest, Listing } from '../infrastructure/special.repository';

export function presentListing(l: Listing, storage: StorageService, opts: { contacts?: boolean } = {}) {
  return {
    vehicle_id: l.vehicleId,
    status: l.status,
    is_published: l.isPublished,
    base: l.base,
    service_radius_km: l.serviceRadiusKm,
    price_per_hour: l.pricePerHour,
    price_per_shift: l.pricePerShift,
    min_hours: l.minHours,
    with_operator: l.withOperator,
    description: l.description,
    specs: {
      payload_kg: l.specs.payloadKg, lift_capacity_t: l.specs.liftCapacityT, boom_reach_m: l.specs.boomReachM, bucket_volume_m3: l.specs.bucketVolumeM3,
    },
    distance_m: l.distanceM ?? null,
    serves_point: l.servesPoint ?? null,
    updated_at: l.updatedAt.toISOString(),
    owner: presentDriver(l.owner, !!opts.contacts),
    vehicle: presentVehicle(l.vehicle, storage, !!opts.contacts),
  };
}

export function presentRequest(r: EquipmentRequest, viewer: 'owner' | 'customer') {
  const open = CONTACT_STATUSES.includes(r.status);
  return {
    id: r.id,
    vehicle_id: r.vehicleId,
    status: r.status,
    work: r.work,
    start_at: r.startAt.toISOString(),
    hours: r.hours,
    comment: r.comment,
    estimated_price: r.estimatedPrice,
    reject_reason: r.rejectReason,
    created_at: r.createdAt.toISOString(),
    customer: viewer === 'owner' ? presentClient(r.customer, open) : undefined,
  };
}
