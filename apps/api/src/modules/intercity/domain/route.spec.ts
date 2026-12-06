import { AppError } from '../../../shared/errors/app-error';
import { bookingPrice, buildRoute, findSegment } from './route';

const code = (fn: () => unknown) => {
  try {
    fn();
  } catch (e) {
    return (e as AppError).code;
  }
  return null;
};

describe('intercity route', () => {
  const route = buildRoute([
    { localityId: 1, priceFromOrigin: 0 },      // Бишкек
    { localityId: 14, priceFromOrigin: 40000 }, // Балыкчы
    { localityId: 15, priceFromOrigin: 60000 }, // Чолпон-Ата
    { localityId: 13, priceFromOrigin: 90000 }, // Каракол
  ]);

  it('numbers points and prices segments', () => {
    expect(route.map((p) => p.seq)).toEqual([0, 1, 2, 3]);
    expect(findSegment(route, 1, 13)?.price).toBe(90000);
    expect(findSegment(route, 14, 13)?.price).toBe(50000);
    expect(findSegment(route, 13, 1)).toBeNull();
    expect(findSegment(route, 1, 999)).toBeNull();
  });

  it('rejects broken routes', () => {
    expect(code(() => buildRoute([{ localityId: 1, priceFromOrigin: 0 }]))).toBe('ROUTE_INVALID');
    expect(code(() => buildRoute([{ localityId: 1, priceFromOrigin: 0 }, { localityId: 1, priceFromOrigin: 100 }]))).toBe('ROUTE_INVALID');
    expect(code(() => buildRoute([{ localityId: 1, priceFromOrigin: 100 }, { localityId: 2, priceFromOrigin: 200 }]))).toBe('ROUTE_INVALID');
    expect(code(() => buildRoute([{ localityId: 1, priceFromOrigin: 0 }, { localityId: 2, priceFromOrigin: 0 }]))).toBe('ROUTE_INVALID');
  });

  it('prices seats per segment and parcels flat', () => {
    expect(bookingPrice('seat', 50000, 2, null)).toBe(100000);
    expect(bookingPrice('parcel', 50000, 0, 30000)).toBe(30000);
    expect(code(() => bookingPrice('parcel', 50000, 0, null))).toBe('PARCELS_NOT_ACCEPTED');
  });
});
