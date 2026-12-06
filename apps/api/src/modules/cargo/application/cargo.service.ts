import { Inject, Injectable, Logger, OnModuleDestroy, OnModuleInit } from '@nestjs/common';
import { ENV } from '../../../config/config.module';
import { Env } from '../../../config/env';
import { DB, Db } from '../../../infrastructure/db/db.module';
import { AppError } from '../../../shared/errors/app-error';
import { LatLng } from '../../../shared/geo/geo';
import { BillingService } from '../../billing/application/billing.service';
import { DriverEligibility } from '../../garage/application/driver-eligibility.service';
import { NotificationsService } from '../../notifications/application/notifications.service';
import { canAdvance, CargoStatus, CUSTOMER_CANCELLABLE, DRIVER_RELEASABLE, isOpen, NEARBY_DEFAULT_KM } from '../domain/cargo';
import { CargoOffer, CargoOrder, CargoRepository, NewOrder } from '../infrastructure/cargo.repository';

/**
 * Аукцион грузоперевозок: заказчик называет цену → водители рядом откликаются «за N» или своей ценой →
 * заказчик выбирает оффер → комиссия списывается с водителя в той же транзакции, что и назначение.
 * Real-time в MVP — опрос (offers / nearby); WebSocket/FCM — следующий шаг без смены модели данных.
 */
@Injectable()
export class CargoService implements OnModuleInit, OnModuleDestroy {
  private readonly logger = new Logger(CargoService.name);
  private timer: NodeJS.Timeout | null = null;

  constructor(
    @Inject(DB) private readonly db: Db,
    @Inject(ENV) private readonly env: Env,
    private readonly repo: CargoRepository,
    private readonly eligibility: DriverEligibility,
    private readonly billing: BillingService,
    private readonly notifications: NotificationsService,
  ) {}

  onModuleInit(): void {
    if (this.env.NODE_ENV === 'test') return;
    this.timer = setInterval(() => this.repo.expireStale().catch((e: Error) => this.logger.error(e.message)), 60_000);
    this.timer.unref();
  }

  onModuleDestroy(): void {
    if (this.timer) clearInterval(this.timer);
  }

  // ------------------------------ заказчик ------------------------------

  async create(o: NewOrder): Promise<CargoOrder> {
    if (o.scheduledAt && o.scheduledAt.getTime() < Date.now() - 60_000) throw new AppError('DEPARTURE_IN_PAST', 422);
    return (await this.repo.order(await this.repo.insertOrder(o)))!;
  }

  myOrders(customerId: string) {
    return this.repo.customerOrders(customerId);
  }

  /** Карточка заказа: заказчику — с активными офферами, назначенному водителю — с контактами заказчика. */
  async view(userId: string, id: string): Promise<{ order: CargoOrder; offers: CargoOffer[]; role: 'customer' | 'driver' | 'other' }> {
    const order = await this.repo.order(id);
    if (!order) throw new AppError('NOT_FOUND', 404);
    if (order.customer.id === userId) {
      return { order, offers: order.status === 'searching' ? await this.repo.offers(id, true) : await this.acceptedOffer(order), role: 'customer' };
    }
    if (order.driverId === userId) return { order, offers: await this.acceptedOffer(order), role: 'driver' };
    if (order.status !== 'searching') throw new AppError('NOT_FOUND', 404);
    const mine = (await this.repo.driverOffers(userId, [id])).get(id);
    return { order, offers: mine ? [mine] : [], role: 'other' };
  }

  private async acceptedOffer(order: CargoOrder): Promise<CargoOffer[]> {
    return (await this.repo.offers(order.id, false)).filter((f) => f.status === 'accepted');
  }

  /** «Поднять цену»: никто не откликнулся — заказчик предлагает больше, поиск продлевается. */
  async raise(customerId: string, id: string, price: number): Promise<CargoOrder> {
    await this.db.transaction(async (tx) => {
      const o = await this.repo.lockOrder(tx, id);
      if (!o || o.customerId !== customerId) throw new AppError('NOT_FOUND', 404);
      if (o.status !== 'searching') throw new AppError('ORDER_NOT_AVAILABLE', 409);
      if (price <= o.offeredPrice) throw new AppError('PRICE_MUST_INCREASE', 422);
      await this.repo.raisePrice(tx, id, price);
    });
    return (await this.repo.order(id))!;
  }

  async accept(customerId: string, orderId: string, offerId: string): Promise<CargoOrder> {
    await this.db.transaction(async (tx) => {
      const o = await this.repo.lockOrder(tx, orderId);
      if (!o || o.customerId !== customerId) throw new AppError('NOT_FOUND', 404);
      if (!isOpen(o)) throw new AppError('ORDER_NOT_AVAILABLE', 409);
      const f = await this.repo.lockOffer(tx, offerId);
      if (!f || f.orderId !== orderId) throw new AppError('NOT_FOUND', 404);
      if (f.status !== 'active' || f.expiresAt <= new Date()) throw new AppError('OFFER_NOT_AVAILABLE', 409);
      if (await this.repo.hasActiveJob(tx, f.driverId)) throw new AppError('OFFER_NOT_AVAILABLE', 409);

      const vehicle = await this.eligibility.require(f.driverId, f.vehicleId, 'cargo', tx).catch(() => {
        throw new AppError('OFFER_NOT_AVAILABLE', 409);
      });
      try {
        await this.billing.chargeCommission(tx, {
          // ключ — оффер, а не заказ: после отказа водителя заказ может уйти другому, и комиссия спишется снова
          driverId: f.driverId, module: 'cargo', categoryCode: vehicle.categoryCode, refType: 'cargo_offer', refId: f.id,
          price: f.price, description: 'Комиссия: грузоперевозка',
        });
      } catch (e) {
        // баланс водителя изменился после отклика — заказчику этот оффер больше недоступен
        if (e instanceof AppError && e.code === 'INSUFFICIENT_BALANCE') throw new AppError('OFFER_NOT_AVAILABLE', 409);
        throw e;
      }
      await this.repo.assign(tx, orderId, f);
      await this.repo.setPresenceStatus(tx, f.driverId, 'busy');
      await this.notifications.notify(tx, f.driverId, 'cargo.offer_accepted', { order_id: orderId, offer_id: f.id });
    });
    return (await this.repo.order(orderId))!;
  }

  /** Отмена заказчиком до погрузки; если водитель уже назначен — комиссия ему возвращается. */
  async cancel(customerId: string, id: string, reason: string | null): Promise<void> {
    await this.db.transaction(async (tx) => {
      const o = await this.repo.lockOrder(tx, id);
      if (!o || o.customerId !== customerId) throw new AppError('NOT_FOUND', 404);
      if (!CUSTOMER_CANCELLABLE.includes(o.status)) throw new AppError('INVALID_STATE', 409);
      await this.repo.setStatus(tx, id, 'cancelled', { cancelledBy: 'client', reason });
      await this.repo.closeActiveOffers(tx, id, 'declined');
      if (o.driverId && o.acceptedOfferId) {
        await this.billing.refundCommission(tx, 'cargo_offer', o.acceptedOfferId, 'Возврат комиссии: заказчик отменил заказ');
        await this.repo.setPresenceStatus(tx, o.driverId, 'free');
        await this.notifications.notify(tx, o.driverId, 'cargo.order_cancelled', { order_id: id });
      }
    });
  }

  // ------------------------------ водитель ------------------------------

  async setPresence(driverId: string, p: { vehicleId: string; status: 'free' | 'offline'; location: LatLng }) {
    await this.eligibility.require(driverId, p.vehicleId, 'cargo');
    // на заказе водитель «занят», пока не завершит его
    const busy = p.status === 'free' && (await this.repo.hasActiveJob(this.db, driverId));
    await this.repo.upsertPresence(driverId, p.vehicleId, busy ? 'busy' : p.status, p.location);
    return (await this.repo.presence(driverId))!;
  }

  async nearby(driverId: string, p: LatLng, radiusKm = NEARBY_DEFAULT_KM) {
    const presence = await this.repo.presence(driverId);
    const orders = await this.repo.nearby(p, radiusKm * 1000, presence?.categoryCode ?? null, driverId);
    const mine = await this.repo.driverOffers(driverId, orders.map((o) => o.id));
    return orders.map((order) => ({ order, myOffer: mine.get(order.id) ?? null }));
  }

  /** Отклик: без цены — «Возьму за вашу цену», с ценой — встречное предложение. */
  async offer(driverId: string, orderId: string, p: { vehicleId: string; price: number | null; etaMinutes: number | null }): Promise<CargoOffer> {
    const vehicle = await this.eligibility.require(driverId, p.vehicleId, 'cargo');
    const id = await this.db.transaction(async (tx) => {
      const o = await this.repo.lockOrder(tx, orderId);
      if (!o) throw new AppError('NOT_FOUND', 404);
      if (o.customerId === driverId) throw new AppError('CANNOT_DEAL_WITH_SELF', 422);
      if (!isOpen(o)) throw new AppError('ORDER_NOT_AVAILABLE', 409);
      if (o.categoryCode && o.categoryCode !== vehicle.categoryCode) throw new AppError('VEHICLE_NOT_SUITABLE', 422);
      if (await this.repo.hasActiveJob(tx, driverId)) throw new AppError('DRIVER_HAS_ACTIVE_ORDER', 409);
      const price = p.price ?? o.offeredPrice;
      await this.billing.ensureCanTakeDeal(driverId, 'cargo', vehicle.categoryCode, price);
      const offerId = await this.repo.insertOffer(tx, { orderId, driverId, vehicleId: vehicle.id, price, etaMinutes: p.etaMinutes });
      await this.notifications.notify(tx, o.customerId, 'cargo.offer_received', { order_id: orderId, offer_id: offerId, price });
      return offerId;
    });
    return (await this.repo.offer(id))!;
  }

  async withdraw(driverId: string, offerId: string): Promise<void> {
    await this.db.transaction(async (tx) => {
      const f = await this.repo.lockOffer(tx, offerId);
      if (!f || f.driverId !== driverId) throw new AppError('NOT_FOUND', 404);
      if (f.status !== 'active') throw new AppError('OFFER_NOT_AVAILABLE', 409);
      await this.repo.setOfferStatus(tx, offerId, 'withdrawn');
    });
  }

  jobs(driverId: string) {
    return this.repo.driverJobs(driverId);
  }

  async advance(driverId: string, id: string, target: CargoStatus): Promise<CargoOrder> {
    await this.db.transaction(async (tx) => {
      const o = await this.repo.lockOrder(tx, id);
      if (!o || o.driverId !== driverId) throw new AppError('NOT_FOUND', 404);
      if (!canAdvance(o.status, target)) throw new AppError('INVALID_STATE', 409);
      await this.repo.setStatus(tx, id, target);
      if (target === 'completed') {
        await this.repo.incrementCompleted(tx, driverId);
        await this.repo.setPresenceStatus(tx, driverId, 'free');
      }
      await this.notifications.notify(tx, o.customerId, 'cargo.status_changed', { order_id: id, status: target });
    });
    return (await this.repo.order(id))!;
  }

  /** Водитель отказался до погрузки: заказ снова ищет исполнителя; комиссия не возвращается. */
  async release(driverId: string, id: string, reason: string | null): Promise<void> {
    await this.db.transaction(async (tx) => {
      const o = await this.repo.lockOrder(tx, id);
      if (!o || o.driverId !== driverId) throw new AppError('NOT_FOUND', 404);
      if (!DRIVER_RELEASABLE.includes(o.status)) throw new AppError('INVALID_STATE', 409);
      await this.repo.reopen(tx, id);
      await this.repo.setPresenceStatus(tx, driverId, 'free');
      await this.notifications.notify(tx, o.customerId, 'cargo.status_changed', { order_id: id, status: 'searching', reason });
    });
  }
}
