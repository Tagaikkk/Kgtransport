import { AppError } from '../../../shared/errors/app-error';

export const SHIFT_HOURS = 8;
export const SEARCH_DEFAULT_KM = 50;
export const SEARCH_MAX_KM = 300;

export type EquipmentStatus = 'free' | 'busy' | 'offline';
export type RequestStatus = 'pending' | 'accepted' | 'rejected' | 'in_progress' | 'completed' | 'cancelled';

export interface Pricing { pricePerHour: number | null; pricePerShift: number | null; minHours: number }

/**
 * Оценка стоимости для заявки: почасовая цена, а если её нет — целые смены по 8 ч.
 * Если есть обе — берём выгодное заказчику.
 */
export function estimatePrice(p: Pricing, hours: number): number {
  if (hours < p.minHours) throw new AppError('VALIDATION_FAILED', 400, { details: { fields: { hours: ['min'] }, min_hours: p.minHours } });
  const byHour = p.pricePerHour ? p.pricePerHour * hours : null;
  const byShift = p.pricePerShift ? p.pricePerShift * Math.ceil(hours / SHIFT_HOURS) : null;
  const options = [byHour, byShift].filter((x): x is number => x !== null);
  if (!options.length) throw new AppError('EQUIPMENT_UNAVAILABLE', 409);
  return Math.min(...options);
}

/** Переходы заявки: кто и откуда может её двигать. */
export const OWNER_TRANSITIONS: Record<'accept' | 'reject' | 'start' | 'complete', { from: RequestStatus[]; to: RequestStatus }> = {
  accept: { from: ['pending'], to: 'accepted' },
  reject: { from: ['pending'], to: 'rejected' },
  start: { from: ['accepted'], to: 'in_progress' },
  complete: { from: ['in_progress'], to: 'completed' },
};
export const CUSTOMER_CANCELLABLE: RequestStatus[] = ['pending', 'accepted'];
export const CONTACT_STATUSES: RequestStatus[] = ['accepted', 'in_progress', 'completed'];
