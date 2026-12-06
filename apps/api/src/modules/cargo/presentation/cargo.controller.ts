import { Body, Controller, Get, HttpCode, Param, ParseUUIDPipe, Post, Put, Query } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { StorageService } from '../../../infrastructure/storage/storage.service';
import { AuthUser, CurrentUser } from '../../../shared/auth/auth.decorators';
import { CargoService } from '../application/cargo.service';
import { ACTIVE_FOR_DRIVER } from '../domain/cargo';
import { AdvanceDto, CancelDto, CreateCargoOrderDto, NearbyDto, OfferDto, PresenceDto, RaisePriceDto } from './cargo.dto';
import { presentOffer, presentOrder } from './cargo.presenter';

@ApiTags('cargo')
@ApiBearerAuth()
@Controller()
export class CargoController {
  constructor(
    private readonly cargo: CargoService,
    private readonly storage: StorageService,
  ) {}

  // ------------------------------ заказчик ------------------------------

  @Post('cargo/orders')
  async create(@CurrentUser() u: AuthUser, @Body() dto: CreateCargoOrderDto) {
    const o = await this.cargo.create({
      customerId: u.id,
      categoryCode: dto.category_code ?? null,
      pickup: dto.pickup,
      dropoff: dto.dropoff,
      scheduledAt: dto.scheduled_at ? new Date(dto.scheduled_at) : null,
      cargoType: dto.cargo_type,
      description: dto.description ?? null,
      weightKg: dto.weight_kg ?? null,
      loadersNeeded: dto.loaders_needed ?? 0,
      offeredPrice: dto.offered_price,
    });
    return presentOrder(o);
  }

  @Get('me/cargo/orders')
  async myOrders(@CurrentUser() u: AuthUser) {
    return (await this.cargo.myOrders(u.id)).map((o) => presentOrder(o));
  }

  /** Водителю: открытые заказы рядом (маршрут объявлен до :id, иначе 'nearby' примут за id). */
  @Get('cargo/orders/nearby')
  async nearby(@CurrentUser() u: AuthUser, @Query() q: NearbyDto) {
    return (await this.cargo.nearby(u.id, { lat: q.lat, lng: q.lng }, q.radius_km)).map(({ order, myOffer }) => ({
      ...presentOrder(order),
      my_offer: myOffer && presentOffer(myOffer, this.storage),
    }));
  }

  /** Заказчик опрашивает эту карточку, чтобы видеть новые офферы (каждые 3–5 с). */
  @Get('cargo/orders/:id')
  async view(@CurrentUser() u: AuthUser, @Param('id', ParseUUIDPipe) id: string) {
    const { order, offers, role } = await this.cargo.view(u.id, id);
    const assigned = order.driverId !== null;
    return {
      ...presentOrder(order, { customerContacts: role === 'driver' && ACTIVE_FOR_DRIVER.includes(order.status) }),
      viewer_role: role,
      offers: offers.map((f) => presentOffer(f, this.storage, { contacts: role === 'customer' && assigned && f.status === 'accepted' })),
    };
  }

  @Post('cargo/orders/:id/raise')
  async raise(@CurrentUser() u: AuthUser, @Param('id', ParseUUIDPipe) id: string, @Body() dto: RaisePriceDto) {
    return presentOrder(await this.cargo.raise(u.id, id, dto.price));
  }

  @Post('cargo/orders/:id/offers/:offerId/accept')
  async accept(@CurrentUser() u: AuthUser, @Param('id', ParseUUIDPipe) id: string, @Param('offerId', ParseUUIDPipe) offerId: string) {
    return presentOrder(await this.cargo.accept(u.id, id, offerId));
  }

  @Post('cargo/orders/:id/cancel')
  @HttpCode(204)
  async cancel(@CurrentUser() u: AuthUser, @Param('id', ParseUUIDPipe) id: string, @Body() dto: CancelDto): Promise<void> {
    await this.cargo.cancel(u.id, id, dto.reason ?? null);
  }

  // ------------------------------ водитель ------------------------------

  /** Водитель на линии: геопозиция и статус Свободен/Офлайн (приложение шлёт раз в 30–60 с). */
  @Put('me/presence')
  async presence(@CurrentUser() u: AuthUser, @Body() dto: PresenceDto) {
    const p = await this.cargo.setPresence(u.id, { vehicleId: dto.vehicle_id, status: dto.status, location: { lat: dto.lat, lng: dto.lng } });
    return { vehicle_id: p.vehicleId, status: p.status, location: p.location, updated_at: p.updatedAt.toISOString() };
  }

  @Post('cargo/orders/:id/offers')
  async offer(@CurrentUser() u: AuthUser, @Param('id', ParseUUIDPipe) id: string, @Body() dto: OfferDto) {
    const f = await this.cargo.offer(u.id, id, { vehicleId: dto.vehicle_id, price: dto.price ?? null, etaMinutes: dto.eta_minutes ?? null });
    return presentOffer(f, this.storage);
  }

  @Post('cargo/offers/:id/withdraw')
  @HttpCode(204)
  async withdraw(@CurrentUser() u: AuthUser, @Param('id', ParseUUIDPipe) id: string): Promise<void> {
    await this.cargo.withdraw(u.id, id);
  }

  @Get('me/cargo/jobs')
  async jobs(@CurrentUser() u: AuthUser) {
    return (await this.cargo.jobs(u.id)).map((o) => presentOrder(o, { customerContacts: ACTIVE_FOR_DRIVER.includes(o.status) }));
  }

  @Post('cargo/orders/:id/status')
  async advance(@CurrentUser() u: AuthUser, @Param('id', ParseUUIDPipe) id: string, @Body() dto: AdvanceDto) {
    const o = await this.cargo.advance(u.id, id, dto.status);
    return presentOrder(o, { customerContacts: ACTIVE_FOR_DRIVER.includes(o.status) });
  }

  @Post('cargo/orders/:id/release')
  @HttpCode(204)
  async release(@CurrentUser() u: AuthUser, @Param('id', ParseUUIDPipe) id: string, @Body() dto: CancelDto): Promise<void> {
    await this.cargo.release(u.id, id, dto.reason ?? null);
  }
}
