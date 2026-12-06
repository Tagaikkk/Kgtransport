export const ORDER_TTL_MIN = 30;
export const OFFER_TTL_MIN = 5;
export const NEARBY_DEFAULT_KM = 15;
export const NEARBY_MAX_KM = 50;

export const CARGO_TYPES = ['moving', 'construction', 'furniture', 'appliances', 'food', 'other'] as const;
export type CargoType = (typeof CARGO_TYPES)[number];

export type CargoStatus = 'searching' | 'assigned' | 'arrived' | 'loading' | 'in_transit' | 'completed' | 'cancelled' | 'expired';
export type OfferStatus = 'active' | 'accepted' | 'declined' | 'withdrawn' | 'expired';

/** Ход выполнения заказа водителем: строго по порядку, без пропусков. */
export const PROGRESS: CargoStatus[] = ['assigned', 'arrived', 'loading', 'in_transit', 'completed'];

export function canAdvance(current: CargoStatus, target: CargoStatus): boolean {
  const i = PROGRESS.indexOf(current);
  return i >= 0 && i < PROGRESS.length - 1 && PROGRESS[i + 1] === target;
}

/** Заказчик отменяет до погрузки; водитель отказывается от заказа — тоже до погрузки (заказ снова ищет исполнителя). */
export const CUSTOMER_CANCELLABLE: CargoStatus[] = ['searching', 'assigned', 'arrived'];
export const DRIVER_RELEASABLE: CargoStatus[] = ['assigned', 'arrived'];
export const ACTIVE_FOR_DRIVER: CargoStatus[] = ['assigned', 'arrived', 'loading', 'in_transit'];

/** Заказ виден и доступен для откликов, пока ищет исполнителя и не истёк. */
export const isOpen = (o: { status: CargoStatus; expiresAt: Date }, now = new Date()) => o.status === 'searching' && o.expiresAt > now;
