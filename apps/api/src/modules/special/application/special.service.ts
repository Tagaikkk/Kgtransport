import { Inject, Injectable } from '@nestjs/common';
import { DB, Db } from '../../../infrastructure/db/db.module';
import { AppError } from '../../../shared/errors/app-error';
import { LatLng } from '../../../shared/geo/geo';
import { BillingService } from '../../billing/application/billing.service';
import { DriverEligibility } from '../../garage/application/driver-eligibility.service';
import { NotificationsService } from '../../notifications/application/notifications.service';
import { CUSTOMER_CANCELLABLE, EquipmentStatus, estimatePrice, OWNER_TRANSITIONS } from '../domain/equipment';
import { EquipmentRequest, Listing, ListingInput, SearchQuery, SpecialRepository } from '../infrastructure/special.repository';

/** Спецтехника на карте: карточка одобренной машины + заявки заказчиков; комиссия — при принятии заявки владельцем. */
@Injectable()
export class SpecialService {
  constructor(
    @Inject(DB) private readonly db: Db,
    private readonly repo: SpecialRepository,
    private readonly eligibility: DriverEligibility,
    private readonly billing: BillingService,
    private readonly notifications: NotificationsService,
  ) {}

  // ------------------------------- владелец -------------------------------

  async saveListing(ownerId: string, vehicleId: string, input: ListingInput): Promise<Listing> {
    const vehicle = await this.eligibility.require(ownerId, vehicleId, 'special');
    if (input.pricePerHour === null && input.pricePerShift === null) {
      throw new AppError('VALIDATION_FAILED', 400, { details: { fields: { price_per_hour: ['required'], price_per_shift: ['required'] } } });
    }
    // на карту — только с допуском к работе (смена или баланс)
    if (input.isPublished) await this.billing.ensureCanWork(ownerId, 'special', vehicle.categoryCode);
    await this.repo.upsertListing(ownerId, vehicleId, input);
    return (await this.repo.listing(vehicleId))!;
  }

  async setStatus(ownerId: string, vehicleId: string, status: EquipmentStatus): Promise<Listing> {
    const l = await this.repo.listing(vehicleId);
    if (!l || l.owner.id !== ownerId) throw new AppError('NOT_FOUND', 404);
    await this.repo.setStatus(this.db, vehicleId, status);
    return (await this.repo.listing(vehicleId))!;
  }

  ownerListings(ownerId: string) {
    return this.repo.ownerListings(ownerId);
  }

  ownerRequests(ownerId: string) {
    return this.repo.ownerRequests(ownerId);
  }

  async decide(ownerId: string, requestId: string, action: keyof typeof OWNER_TRANSITIONS, reason: string | null = null): Promise<EquipmentRequest> {
    const t = OWNER_TRANSITIONS[action];
    await this.db.transaction(async (tx) => {
      const r = await this.repo.lockRequest(tx, requestId);
      if (!r || r.ownerId !== ownerId) throw new AppError('NOT_FOUND', 404);
      if (!t.from.includes(r.status)) throw new AppError('INVALID_STATE', 409);
      if (action === 'accept') {
        await this.billing.chargeCommission(tx, {
          driverId: ownerId, module: 'special', categoryCode: r.categoryCode, refType: 'equipment_request', refId: r.id,
          price: r.estimatedPrice, description: 'Комиссия: заявка на спецтехнику',
        });
      }
      await this.repo.setRequestStatus(tx, r.id, t.to, action === 'reject' ? reason : null);
      if (action === 'start') await this.repo.setStatus(tx, r.vehicleId, 'busy');
      if (action === 'complete') {
        await this.repo.setStatus(tx, r.vehicleId, 'free');
        await this.repo.incrementCompleted(tx, ownerId);
      }
      const type = ({ accept: 'special.request_accepted', reject: 'special.request_rejected', start: 'special.status_changed', complete: 'special.status_changed' } as const)[action];
      await this.notifications.notify(tx, r.customerId, type, { request_id: r.id, status: t.to });
    });
    return (await this.repo.request(requestId))!;
  }

  // ------------------------------- заказчик -------------------------------

  search(q: SearchQuery) {
    return this.repo.search(q);
  }

  async listing(vehicleId: string): Promise<{ listing: Listing; photos: string[] }> {
    const l = await this.repo.listing(vehicleId);
    if (!l || !l.isPublished) throw new AppError('NOT_FOUND', 404);
    return { listing: l, photos: await this.repo.listingPhotos(vehicleId) };
  }

  async request(customerId: string, vehicleId: string, p: { work: LatLng & { address: string }; startAt: Date; hours: number; comment: string | null }): Promise<EquipmentRequest> {
    const l = await this.repo.listing(vehicleId);
    if (!l || !l.isPublished) throw new AppError('NOT_FOUND', 404);
    if (l.owner.id === customerId) throw new AppError('CANNOT_DEAL_WITH_SELF', 422);
    if (l.status === 'offline') throw new AppError('EQUIPMENT_UNAVAILABLE', 409);
    if (p.startAt.getTime() < Date.now() - 5 * 60_000) throw new AppError('DEPARTURE_IN_PAST', 422);
    const near = (await this.repo.search({
      point: p.work, radiusKm: l.serviceRadiusKm, categoryCode: null, minLiftT: null, minBoomM: null, minBucketM3: null, minPayloadKg: null,
      onlyFree: false, onlyServing: true,
    })).some((x) => x.vehicleId === vehicleId);
    if (!near) throw new AppError('OUT_OF_SERVICE_AREA', 422, { params: { radius: l.serviceRadiusKm } });

    const id = await this.repo.insertRequest({
      customerId, vehicleId, ownerId: l.owner.id, work: p.work, startAt: p.startAt, hours: p.hours, comment: p.comment,
      estimatedPrice: estimatePrice(l, p.hours),
    });
    await this.notifications.notify(this.db, l.owner.id, 'special.request_received', { request_id: id, vehicle_id: vehicleId });
    return (await this.repo.request(id))!;
  }

  async sentRequests(customerId: string): Promise<{ request: EquipmentRequest; listing: Listing }[]> {
    const requests = await this.repo.customerRequests(customerId);
    const listings = new Map<string, Listing>();
    for (const id of new Set(requests.map((r) => r.vehicleId))) listings.set(id, (await this.repo.listing(id))!);
    return requests.map((request) => ({ request, listing: listings.get(request.vehicleId)! }));
  }

  /** Отмена заказчиком: если владелец уже принял и заплатил комиссию — она возвращается. */
  async cancel(customerId: string, requestId: string): Promise<void> {
    await this.db.transaction(async (tx) => {
      const r = await this.repo.lockRequest(tx, requestId);
      if (!r || r.customerId !== customerId) throw new AppError('NOT_FOUND', 404);
      if (!CUSTOMER_CANCELLABLE.includes(r.status)) throw new AppError('INVALID_STATE', 409);
      if (r.status === 'accepted') await this.billing.refundCommission(tx, 'equipment_request', r.id, 'Возврат комиссии: заказчик отменил заявку');
      await this.repo.setRequestStatus(tx, r.id, 'cancelled');
      await this.notifications.notify(tx, r.ownerId, 'special.request_cancelled', { request_id: r.id });
    });
  }
}
