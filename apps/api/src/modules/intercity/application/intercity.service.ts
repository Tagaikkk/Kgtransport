import { Inject, Injectable } from '@nestjs/common';
import { DB, Db } from '../../../infrastructure/db/db.module';
import { AppError } from '../../../shared/errors/app-error';
import { LatLng } from '../../../shared/geo/geo';
import { BillingService } from '../../billing/application/billing.service';
import { DriverEligibility } from '../../garage/application/driver-eligibility.service';
import { LocalityRepository } from '../../geo/domain/locality';
import { NotificationsService } from '../../notifications/application/notifications.service';
import { BookingKind, bookingPrice, buildRoute, findSegment, MAX_DAYS_AHEAD } from '../domain/route';
import { BookingView, IntercityRepository, TripView } from '../infrastructure/intercity.repository';

export interface PublishTripInput {
  vehicleId: string;
  departureAt: Date;
  seatsTotal: number;
  route: { localityId: number; priceFromOrigin: number }[];
  acceptsParcels: boolean;
  parcelPrice: number | null;
  pickupAddress: string | null;
  pickupPoint: LatLng | null;
  comment: string | null;
}

export interface BookInput {
  kind: BookingKind;
  fromLocalityId: number;
  toLocalityId: number;
  seats: number;
  parcelDescription: string | null;
  recipientName: string | null;
  recipientPhone: string | null;
  comment: string | null;
}

@Injectable()
export class IntercityService {
  constructor(
    @Inject(DB) private readonly db: Db,
    private readonly repo: IntercityRepository,
    private readonly eligibility: DriverEligibility,
    private readonly billing: BillingService,
    private readonly localities: LocalityRepository,
    private readonly notifications: NotificationsService,
  ) {}

  // ------------------------------ водитель ------------------------------

  async publish(driverId: string, input: PublishTripInput): Promise<TripView> {
    const now = Date.now();
    if (input.departureAt.getTime() <= now) throw new AppError('DEPARTURE_IN_PAST', 422);
    if (input.departureAt.getTime() > now + MAX_DAYS_AHEAD * 86400_000) throw new AppError('VALIDATION_FAILED', 400, { details: { fields: { departure_at: ['max'] } } });
    const route = buildRoute(input.route);
    const found = await this.localities.findMany(route.map((p) => p.localityId));
    if (found.length !== route.length) throw new AppError('LOCALITY_NOT_FOUND', 422);
    if (input.acceptsParcels && !input.parcelPrice) throw new AppError('VALIDATION_FAILED', 400, { details: { fields: { parcel_price: ['required'] } } });

    const vehicle = await this.eligibility.require(driverId, input.vehicleId, 'intercity');
    // водитель не продаёт больше мест, чем есть в машине (минус место водителя уже учтено в seats)
    if (vehicle.seats && input.seatsTotal > vehicle.seats) {
      throw new AppError('VALIDATION_FAILED', 400, { details: { fields: { seats_total: ['max'] }, max: vehicle.seats } });
    }
    await this.billing.ensureCanWork(driverId, 'intercity', vehicle.categoryCode);

    const id = await this.db.transaction((tx) =>
      this.repo.insertTrip(tx, {
        driverId,
        vehicleId: vehicle.id,
        departureAt: input.departureAt,
        seatsTotal: input.seatsTotal,
        pricePerSeat: route[route.length - 1].priceFromOrigin,
        acceptsParcels: input.acceptsParcels,
        parcelPrice: input.acceptsParcels ? input.parcelPrice : null,
        pickupAddress: input.pickupAddress,
        pickupPoint: input.pickupPoint,
        comment: input.comment,
      }, route),
    );
    return (await this.repo.trip(id))!;
  }

  driverTrips(driverId: string) {
    return this.repo.driverTrips(driverId);
  }

  async driverTrip(driverId: string, tripId: string): Promise<{ trip: TripView; bookings: BookingView[] }> {
    const trip = await this.repo.trip(tripId);
    if (!trip || trip.driver.id !== driverId) throw new AppError('NOT_FOUND', 404);
    return { trip, bookings: await this.repo.tripBookings(tripId) };
  }

  /** Подтверждение брони: места списываются, комиссия — одной транзакцией. */
  async confirm(driverId: string, bookingId: string): Promise<void> {
    await this.db.transaction(async (tx) => {
      const b = await this.repo.lockBooking(tx, bookingId);
      if (!b || b.driverId !== driverId) throw new AppError('NOT_FOUND', 404);
      if (b.status !== 'pending' || b.tripStatus !== 'scheduled') throw new AppError('INVALID_STATE', 409);
      if (!(await this.repo.takeSeats(tx, b.tripId, b.seats))) {
        const trip = await this.repo.lockTrip(tx, b.tripId);
        throw new AppError('NOT_ENOUGH_SEATS', 409, { params: { available: trip?.seatsAvailable ?? 0 } });
      }
      await this.billing.chargeCommission(tx, {
        driverId, module: 'intercity', categoryCode: b.categoryCode, refType: 'booking', refId: b.id, price: b.priceTotal,
        description: b.kind === 'parcel' ? 'Комиссия: посылка' : `Комиссия: бронь ${b.seats} мест`,
      });
      await this.repo.setBookingStatus(tx, b.id, 'confirmed');
      await this.notifications.notify(tx, b.passengerId, 'intercity.booking_confirmed', { booking_id: b.id, trip_id: b.tripId });
    });
  }

  async reject(driverId: string, bookingId: string): Promise<void> {
    await this.db.transaction(async (tx) => {
      const b = await this.repo.lockBooking(tx, bookingId);
      if (!b || b.driverId !== driverId) throw new AppError('NOT_FOUND', 404);
      if (b.status !== 'pending') throw new AppError('INVALID_STATE', 409);
      await this.repo.setBookingStatus(tx, b.id, 'rejected');
      await this.notifications.notify(tx, b.passengerId, 'intercity.booking_rejected', { booking_id: b.id, trip_id: b.tripId });
    });
  }

  /** Отправились: неподтверждённые заявки закрываются. */
  async start(driverId: string, tripId: string): Promise<void> {
    await this.transition(driverId, tripId, ['scheduled'], 'in_progress', async (tx) => {
      await this.repo.moveBookings(tx, tripId, ['pending'], 'rejected');
      for (const b of await this.repo.moveBookings(tx, tripId, ['confirmed'], 'confirmed')) {
        await this.notifications.notify(tx, b.passengerId, 'intercity.trip_started', { booking_id: b.id, trip_id: tripId });
      }
    });
  }

  async complete(driverId: string, tripId: string): Promise<void> {
    await this.transition(driverId, tripId, ['in_progress'], 'completed', async (tx) => {
      for (const b of await this.repo.moveBookings(tx, tripId, ['confirmed'], 'completed')) {
        await this.notifications.notify(tx, b.passengerId, 'intercity.trip_completed', { booking_id: b.id, trip_id: tripId });
      }
      await this.repo.incrementCompleted(tx, driverId);
    });
  }

  /** Отмена водителем: все брони отменяются, комиссия не возвращается (отмена по вине водителя). */
  async cancelTrip(driverId: string, tripId: string): Promise<void> {
    await this.transition(driverId, tripId, ['scheduled'], 'cancelled', async (tx) => {
      for (const b of await this.repo.moveBookings(tx, tripId, ['pending', 'confirmed'], 'cancelled_by_driver')) {
        await this.notifications.notify(tx, b.passengerId, 'intercity.trip_cancelled', { booking_id: b.id, trip_id: tripId });
      }
    });
  }

  private async transition(
    driverId: string, tripId: string, from: TripView['status'][], to: TripView['status'],
    effects: (tx: Parameters<Parameters<Db['transaction']>[0]>[0]) => Promise<void>,
  ): Promise<void> {
    await this.db.transaction(async (tx) => {
      const t = await this.repo.lockTrip(tx, tripId);
      if (!t || t.driverId !== driverId) throw new AppError('NOT_FOUND', 404);
      if (!from.includes(t.status)) throw new AppError('INVALID_STATE', 409);
      await this.repo.setTripStatus(tx, tripId, to);
      await effects(tx);
    });
  }

  // ------------------------------ пассажир ------------------------------

  search(q: { fromId: number; toId: number; date: string | null; seats: number; parcels: boolean }) {
    return this.repo.search({ ...q, limit: 50 });
  }

  async trip(id: string): Promise<TripView> {
    const t = await this.repo.trip(id);
    if (!t) throw new AppError('NOT_FOUND', 404);
    return t;
  }

  async book(passengerId: string, tripId: string, input: BookInput): Promise<BookingView> {
    const id = await this.db.transaction(async (tx) => {
      const t = await this.repo.lockTrip(tx, tripId);
      if (!t) throw new AppError('NOT_FOUND', 404);
      if (t.driverId === passengerId) throw new AppError('CANNOT_DEAL_WITH_SELF', 422);
      if (t.status !== 'scheduled' || t.departureAt.getTime() <= Date.now()) throw new AppError('INVALID_STATE', 409);
      const segment = findSegment(await this.repo.route(tx, tripId), input.fromLocalityId, input.toLocalityId);
      if (!segment) throw new AppError('SEGMENT_NOT_ON_ROUTE', 422);

      const parcel = input.kind === 'parcel';
      if (parcel && !t.acceptsParcels) throw new AppError('PARCELS_NOT_ACCEPTED', 422);
      if (parcel && (!input.parcelDescription || !input.recipientPhone)) {
        throw new AppError('VALIDATION_FAILED', 400, { details: { fields: { parcel_description: ['required'], recipient_phone: ['required'] } } });
      }
      const seats = parcel ? 0 : input.seats;
      if (seats > t.seatsAvailable) throw new AppError('NOT_ENOUGH_SEATS', 409, { params: { available: t.seatsAvailable } });

      const bookingId = await this.repo.insertBooking(tx, {
        tripId, passengerId, kind: input.kind, fromSeq: segment.from.seq, toSeq: segment.to.seq, seats,
        priceTotal: bookingPrice(input.kind, segment.price, seats, t.parcelPrice),
        parcelDescription: parcel ? input.parcelDescription : null,
        recipientName: parcel ? input.recipientName : null,
        recipientPhone: parcel ? input.recipientPhone : null,
        comment: input.comment,
      });
      await this.notifications.notify(tx, t.driverId, 'intercity.booking_requested', { booking_id: bookingId, trip_id: tripId, kind: input.kind, seats });
      return bookingId;
    });
    return (await this.repo.booking(id))!;
  }

  async myBookings(passengerId: string) {
    const bookings = await this.repo.passengerBookings(passengerId);
    const trips = new Map<string, TripView>();
    for (const id of new Set(bookings.map((b) => b.tripId))) trips.set(id, (await this.repo.trip(id))!);
    return bookings.map((b) => ({ booking: b, trip: trips.get(b.tripId)! }));
  }

  /** Отмена пассажиром: места возвращаются; если водитель уже заплатил комиссию — она возвращается ему. */
  async cancelBooking(passengerId: string, bookingId: string): Promise<void> {
    await this.db.transaction(async (tx) => {
      const b = await this.repo.lockBooking(tx, bookingId);
      if (!b || b.passengerId !== passengerId) throw new AppError('NOT_FOUND', 404);
      if (!['pending', 'confirmed'].includes(b.status) || b.tripStatus !== 'scheduled') throw new AppError('INVALID_STATE', 409);
      if (b.status === 'confirmed') {
        await this.repo.returnSeats(tx, b.tripId, b.seats);
        await this.billing.refundCommission(tx, 'booking', b.id, 'Возврат комиссии: пассажир отменил бронь');
      }
      await this.repo.setBookingStatus(tx, b.id, 'cancelled_by_passenger');
      await this.notifications.notify(tx, b.driverId, 'intercity.booking_cancelled', { booking_id: b.id, trip_id: b.tripId });
    });
  }
}
