import { Body, Controller, Get, HttpCode, Param, ParseUUIDPipe, Post, Query } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { StorageService } from '../../../infrastructure/storage/storage.service';
import { AuthUser, CurrentUser, Public } from '../../../shared/auth/auth.decorators';
import { IntercityService } from '../application/intercity.service';
import { BookDto, PublishTripDto, SearchTripsDto } from './intercity.dto';
import { presentBooking, presentTrip } from './intercity.presenter';

@ApiTags('intercity')
@ApiBearerAuth()
@Controller()
export class IntercityController {
  constructor(
    private readonly intercity: IntercityService,
    private readonly storage: StorageService,
  ) {}

  // ------------------------------ пассажир ------------------------------

  @Public()
  @Get('intercity/trips')
  async search(@Query() q: SearchTripsDto) {
    const trips = await this.intercity.search({ fromId: q.from, toId: q.to, date: q.date ?? null, seats: q.seats ?? 1, parcels: !!q.parcels });
    return trips.map((t) => presentTrip(t, this.storage, { from: q.from, to: q.to }));
  }

  @Public()
  @Get('intercity/trips/:id')
  async trip(@Param('id', ParseUUIDPipe) id: string) {
    return presentTrip(await this.intercity.trip(id), this.storage);
  }

  @Post('intercity/trips/:id/bookings')
  async book(@CurrentUser() u: AuthUser, @Param('id', ParseUUIDPipe) id: string, @Body() dto: BookDto) {
    const b = await this.intercity.book(u.id, id, {
      kind: dto.kind,
      fromLocalityId: dto.from_locality_id,
      toLocalityId: dto.to_locality_id,
      seats: dto.seats ?? 0,
      parcelDescription: dto.parcel_description ?? null,
      recipientName: dto.recipient_name ?? null,
      recipientPhone: dto.recipient_phone ?? null,
      comment: dto.comment ?? null,
    });
    return presentBooking(b, await this.intercity.trip(id), 'passenger');
  }

  /** Мои брони; контакты водителя — после подтверждения. */
  @Get('me/intercity/bookings')
  async myBookings(@CurrentUser() u: AuthUser) {
    return (await this.intercity.myBookings(u.id)).map(({ booking, trip }) => ({
      ...presentBooking(booking, trip, 'passenger'),
      trip: presentTrip(trip, this.storage, { contacts: ['confirmed', 'completed'].includes(booking.status) }),
    }));
  }

  @Post('me/intercity/bookings/:id/cancel')
  @HttpCode(204)
  async cancelBooking(@CurrentUser() u: AuthUser, @Param('id', ParseUUIDPipe) id: string): Promise<void> {
    await this.intercity.cancelBooking(u.id, id);
  }

  // ------------------------------ водитель ------------------------------

  @Post('me/intercity/trips')
  async publish(@CurrentUser() u: AuthUser, @Body() dto: PublishTripDto) {
    const t = await this.intercity.publish(u.id, {
      vehicleId: dto.vehicle_id,
      departureAt: new Date(dto.departure_at),
      seatsTotal: dto.seats_total,
      route: dto.route.map((p) => ({ localityId: p.locality_id, priceFromOrigin: p.price_from_origin })),
      acceptsParcels: !!dto.accepts_parcels,
      parcelPrice: dto.parcel_price ?? null,
      pickupAddress: dto.pickup_address ?? null,
      pickupPoint: dto.pickup_point ?? null,
      comment: dto.comment ?? null,
    });
    return presentTrip(t, this.storage, { contacts: true });
  }

  @Get('me/intercity/trips')
  async myTrips(@CurrentUser() u: AuthUser) {
    return (await this.intercity.driverTrips(u.id)).map((t) => ({
      ...presentTrip(t, this.storage, { contacts: true }),
      pending_count: t.pendingCount,
      confirmed_count: t.confirmedCount,
    }));
  }

  @Get('me/intercity/trips/:id')
  async myTrip(@CurrentUser() u: AuthUser, @Param('id', ParseUUIDPipe) id: string) {
    const { trip, bookings } = await this.intercity.driverTrip(u.id, id);
    return { ...presentTrip(trip, this.storage, { contacts: true }), bookings: bookings.map((b) => presentBooking(b, trip, 'driver')) };
  }

  @Post('me/intercity/bookings/:id/confirm')
  @HttpCode(204)
  async confirm(@CurrentUser() u: AuthUser, @Param('id', ParseUUIDPipe) id: string): Promise<void> {
    await this.intercity.confirm(u.id, id);
  }

  @Post('me/intercity/bookings/:id/reject')
  @HttpCode(204)
  async reject(@CurrentUser() u: AuthUser, @Param('id', ParseUUIDPipe) id: string): Promise<void> {
    await this.intercity.reject(u.id, id);
  }

  @Post('me/intercity/trips/:id/start')
  @HttpCode(204)
  async start(@CurrentUser() u: AuthUser, @Param('id', ParseUUIDPipe) id: string): Promise<void> {
    await this.intercity.start(u.id, id);
  }

  @Post('me/intercity/trips/:id/complete')
  @HttpCode(204)
  async complete(@CurrentUser() u: AuthUser, @Param('id', ParseUUIDPipe) id: string): Promise<void> {
    await this.intercity.complete(u.id, id);
  }

  @Post('me/intercity/trips/:id/cancel')
  @HttpCode(204)
  async cancel(@CurrentUser() u: AuthUser, @Param('id', ParseUUIDPipe) id: string): Promise<void> {
    await this.intercity.cancelTrip(u.id, id);
  }
}
