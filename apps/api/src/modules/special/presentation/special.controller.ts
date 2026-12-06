import { Body, Controller, Get, HttpCode, Param, ParseUUIDPipe, Post, Put, Query } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { StorageService } from '../../../infrastructure/storage/storage.service';
import { AuthUser, CurrentUser, Public } from '../../../shared/auth/auth.decorators';
import { SpecialService } from '../application/special.service';
import { CONTACT_STATUSES, SEARCH_DEFAULT_KM } from '../domain/equipment';
import { CreateRequestDto, RejectRequestDto, SaveListingDto, SearchListingsDto, SetStatusDto } from './special.dto';
import { presentListing, presentRequest } from './special.presenter';

@ApiTags('special')
@ApiBearerAuth()
@Controller()
export class SpecialController {
  constructor(
    private readonly special: SpecialService,
    private readonly storage: StorageService,
  ) {}

  // ------------------------------- заказчик -------------------------------

  /** Карта: техника рядом с точкой работ, фильтры по тоннажу, вылету стрелы, ковшу. */
  @Public()
  @Get('special/listings')
  async search(@Query() q: SearchListingsDto) {
    const list = await this.special.search({
      point: { lat: q.lat, lng: q.lng },
      radiusKm: q.radius_km ?? SEARCH_DEFAULT_KM,
      categoryCode: q.category ?? null,
      minLiftT: q.min_lift_t ?? null,
      minBoomM: q.min_boom_m ?? null,
      minBucketM3: q.min_bucket_m3 ?? null,
      minPayloadKg: q.min_payload_kg ?? null,
      onlyFree: !!q.only_free,
      onlyServing: !!q.serves,
    });
    return list.map((l) => presentListing(l, this.storage));
  }

  @Public()
  @Get('special/listings/:vehicleId')
  async listing(@Param('vehicleId', ParseUUIDPipe) vehicleId: string) {
    const { listing, photos } = await this.special.listing(vehicleId);
    return { ...presentListing(listing, this.storage), photos: photos.map((k) => this.storage.publicUrl(k)) };
  }

  @Post('special/listings/:vehicleId/requests')
  async request(@CurrentUser() u: AuthUser, @Param('vehicleId', ParseUUIDPipe) vehicleId: string, @Body() dto: CreateRequestDto) {
    const r = await this.special.request(u.id, vehicleId, {
      work: dto.work, startAt: new Date(dto.start_at), hours: dto.hours, comment: dto.comment ?? null,
    });
    return presentRequest(r, 'customer');
  }

  /** Мои заявки; телефон владельца — после принятия. */
  @Get('me/special/requests/sent')
  async sent(@CurrentUser() u: AuthUser) {
    return (await this.special.sentRequests(u.id)).map(({ request, listing }) => ({
      ...presentRequest(request, 'customer'),
      listing: presentListing(listing, this.storage, { contacts: CONTACT_STATUSES.includes(request.status) }),
    }));
  }

  @Post('special/requests/:id/cancel')
  @HttpCode(204)
  async cancel(@CurrentUser() u: AuthUser, @Param('id', ParseUUIDPipe) id: string): Promise<void> {
    await this.special.cancel(u.id, id);
  }

  // ------------------------------- владелец -------------------------------

  @Get('me/special/listings')
  async myListings(@CurrentUser() u: AuthUser) {
    return (await this.special.ownerListings(u.id)).map((l) => presentListing(l, this.storage, { contacts: true }));
  }

  @Put('me/special/listings/:vehicleId')
  async save(@CurrentUser() u: AuthUser, @Param('vehicleId', ParseUUIDPipe) vehicleId: string, @Body() dto: SaveListingDto) {
    const l = await this.special.saveListing(u.id, vehicleId, {
      base: { lat: dto.base.lat, lng: dto.base.lng, address: dto.base.address ?? null },
      serviceRadiusKm: dto.service_radius_km,
      pricePerHour: dto.price_per_hour ?? null,
      pricePerShift: dto.price_per_shift ?? null,
      minHours: dto.min_hours ?? 2,
      withOperator: dto.with_operator ?? true,
      description: dto.description ?? null,
      isPublished: dto.is_published,
    });
    return presentListing(l, this.storage, { contacts: true });
  }

  /** Свободен / Занят / Офлайн — то, что видят заказчики на карте. */
  @Put('me/special/listings/:vehicleId/status')
  async status(@CurrentUser() u: AuthUser, @Param('vehicleId', ParseUUIDPipe) vehicleId: string, @Body() dto: SetStatusDto) {
    return presentListing(await this.special.setStatus(u.id, vehicleId, dto.status), this.storage, { contacts: true });
  }

  @Get('me/special/requests')
  async incoming(@CurrentUser() u: AuthUser) {
    return (await this.special.ownerRequests(u.id)).map((r) => presentRequest(r, 'owner'));
  }

  @Post('special/requests/:id/accept')
  async accept(@CurrentUser() u: AuthUser, @Param('id', ParseUUIDPipe) id: string) {
    return presentRequest(await this.special.decide(u.id, id, 'accept'), 'owner');
  }

  @Post('special/requests/:id/reject')
  async reject(@CurrentUser() u: AuthUser, @Param('id', ParseUUIDPipe) id: string, @Body() dto: RejectRequestDto) {
    return presentRequest(await this.special.decide(u.id, id, 'reject', dto.reason ?? null), 'owner');
  }

  @Post('special/requests/:id/start')
  async start(@CurrentUser() u: AuthUser, @Param('id', ParseUUIDPipe) id: string) {
    return presentRequest(await this.special.decide(u.id, id, 'start'), 'owner');
  }

  @Post('special/requests/:id/complete')
  async complete(@CurrentUser() u: AuthUser, @Param('id', ParseUUIDPipe) id: string) {
    return presentRequest(await this.special.decide(u.id, id, 'complete'), 'owner');
  }
}
