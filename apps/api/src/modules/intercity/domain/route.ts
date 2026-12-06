import { AppError } from '../../../shared/errors/app-error';

export const MAX_ROUTE_POINTS = 10;
export const MAX_DAYS_AHEAD = 30;

export interface RoutePoint { seq: number; localityId: number; priceFromOrigin: number }

/**
 * Маршрут: от 2 до 10 разных пунктов; цена от начала — 0 в первой точке и строго растёт.
 * Цена места на отрезке = разница цен от начала (подсадка в селе по пути).
 */
export function buildRoute(points: { localityId: number; priceFromOrigin: number }[]): RoutePoint[] {
  const ids = new Set(points.map((p) => p.localityId));
  const valid =
    points.length >= 2 &&
    points.length <= MAX_ROUTE_POINTS &&
    ids.size === points.length &&
    points[0].priceFromOrigin === 0 &&
    points.every((p, i) => Number.isInteger(p.priceFromOrigin) && (i === 0 || p.priceFromOrigin > points[i - 1].priceFromOrigin));
  if (!valid) throw new AppError('ROUTE_INVALID', 422);
  return points.map((p, seq) => ({ seq, localityId: p.localityId, priceFromOrigin: p.priceFromOrigin }));
}

/** Отрезок маршрута между пунктами; null — поездка не идёт из from в to. */
export function findSegment(route: RoutePoint[], fromLocalityId: number, toLocalityId: number): { from: RoutePoint; to: RoutePoint; price: number } | null {
  const from = route.find((p) => p.localityId === fromLocalityId);
  const to = route.find((p) => p.localityId === toLocalityId);
  if (!from || !to || from.seq >= to.seq) return null;
  return { from, to, price: to.priceFromOrigin - from.priceFromOrigin };
}

export type TripStatus = 'scheduled' | 'in_progress' | 'completed' | 'cancelled';
export type BookingStatus = 'pending' | 'confirmed' | 'rejected' | 'cancelled_by_passenger' | 'cancelled_by_driver' | 'completed' | 'no_show';
export type BookingKind = 'seat' | 'parcel';

export const ACTIVE_BOOKING: BookingStatus[] = ['pending', 'confirmed'];

/** Цена брони: место — цена отрезка × мест; посылка — фиксированная цена поездки. */
export function bookingPrice(kind: BookingKind, segmentPrice: number, seats: number, parcelPrice: number | null): number {
  if (kind === 'parcel') {
    if (!parcelPrice) throw new AppError('PARCELS_NOT_ACCEPTED', 422);
    return parcelPrice;
  }
  return segmentPrice * seats;
}
