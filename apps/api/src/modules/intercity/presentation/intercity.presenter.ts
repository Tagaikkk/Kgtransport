import { StorageService } from '../../../infrastructure/storage/storage.service';
import { BookingView, DriverCard, TripView, VehicleCard } from '../infrastructure/intercity.repository';

export const presentDriver = (d: DriverCard, showPhone: boolean) => ({
  id: d.id, name: d.name, rating: d.rating, rating_count: d.ratingCount, completed_count: d.completedCount,
  phone: showPhone ? d.phone : null,
});

export const presentVehicle = (v: VehicleCard, storage: StorageService, showPlate: boolean) => ({
  id: v.id, category_code: v.categoryCode, make: v.make, model: v.model, color: v.color,
  plate_number: showPlate ? v.plateNumber : null,
  photo_url: v.photoKey ? storage.publicUrl(v.photoKey) : null,
});

const place = (p: TripView['route'][number]['place']) => ({ id: p.id, name_ru: p.nameRu, name_ky: p.nameKy });

export function presentTrip(t: TripView, storage: StorageService, opts: { contacts?: boolean; from?: number; to?: number } = {}) {
  const from = t.route.find((p) => p.localityId === opts.from) ?? t.route[0];
  const to = t.route.find((p) => p.localityId === opts.to) ?? t.route[t.route.length - 1];
  return {
    id: t.id,
    status: t.status,
    departure_at: t.departureAt.toISOString(),
    from: place(from.place),
    to: place(to.place),
    /** Цена места на запрошенном отрезке */
    price: to.priceFromOrigin - from.priceFromOrigin,
    price_per_seat: t.pricePerSeat,
    seats_total: t.seatsTotal,
    seats_available: t.seatsAvailable,
    accepts_parcels: t.acceptsParcels,
    parcel_price: t.parcelPrice,
    pickup_address: t.pickupAddress,
    pickup_point: t.pickupPoint,
    comment: t.comment,
    route: t.route.map((p) => ({ seq: p.seq, price_from_origin: p.priceFromOrigin, locality: place(p.place) })),
    driver: presentDriver(t.driver, !!opts.contacts),
    vehicle: presentVehicle(t.vehicle, storage, !!opts.contacts),
  };
}

const CONTACT_STATUSES = ['confirmed', 'completed'];

export function presentBooking(b: BookingView, trip: TripView | null, viewer: 'driver' | 'passenger') {
  const open = CONTACT_STATUSES.includes(b.status);
  const at = (seq: number) => trip?.route.find((p) => p.seq === seq)?.place;
  const from = at(b.fromSeq);
  const to = at(b.toSeq);
  return {
    id: b.id,
    trip_id: b.tripId,
    kind: b.kind,
    status: b.status,
    seats: b.seats,
    price_total: b.priceTotal,
    from: from ? place(from) : null,
    to: to ? place(to) : null,
    parcel_description: b.parcelDescription,
    recipient_name: b.recipientName,
    recipient_phone: viewer === 'passenger' || open ? b.recipientPhone : null,
    comment: b.comment,
    created_at: b.createdAt.toISOString(),
    passenger: viewer === 'driver'
      ? { id: b.passenger.id, name: b.passenger.name, rating: b.passenger.rating, rating_count: b.passenger.ratingCount, phone: open ? b.passenger.phone : null }
      : undefined,
  };
}
