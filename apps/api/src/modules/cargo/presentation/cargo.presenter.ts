import { StorageService } from '../../../infrastructure/storage/storage.service';
import { presentClient, presentDriver, presentVehicle } from '../../../shared/market/party';
import { CargoOffer, CargoOrder } from '../infrastructure/cargo.repository';

export function presentOrder(o: CargoOrder, opts: { customerContacts?: boolean } = {}) {
  return {
    id: o.id,
    status: o.status,
    category_code: o.categoryCode,
    pickup: o.pickup,
    dropoff: o.dropoff,
    distance_m: o.distanceM,
    scheduled_at: o.scheduledAt?.toISOString() ?? null,
    cargo_type: o.cargoType,
    description: o.description,
    weight_kg: o.weightKg,
    loaders_needed: o.loadersNeeded,
    offered_price: o.offeredPrice,
    final_price: o.finalPrice,
    expires_at: o.expiresAt.toISOString(),
    cancel_reason: o.cancelReason,
    created_at: o.createdAt.toISOString(),
    offers_count: o.offersCount,
    distance_to_pickup_m: o.distanceToPickupM ?? null,
    customer: presentClient(o.customer, !!opts.customerContacts),
  };
}

export function presentOffer(f: CargoOffer, storage: StorageService, opts: { contacts?: boolean } = {}) {
  return {
    id: f.id,
    order_id: f.orderId,
    price: f.price,
    eta_minutes: f.etaMinutes,
    status: f.status,
    expires_at: f.expiresAt.toISOString(),
    created_at: f.createdAt.toISOString(),
    driver: presentDriver(f.driver, !!opts.contacts),
    vehicle: presentVehicle(f.vehicle, storage, !!opts.contacts),
  };
}
