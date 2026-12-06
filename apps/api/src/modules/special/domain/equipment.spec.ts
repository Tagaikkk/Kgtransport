import { AppError } from '../../../shared/errors/app-error';
import { estimatePrice } from './equipment';

describe('equipment pricing', () => {
  it('hourly, per-shift and the cheaper of both', () => {
    expect(estimatePrice({ pricePerHour: 200000, pricePerShift: null, minHours: 2 }, 3)).toBe(600000);
    expect(estimatePrice({ pricePerHour: null, pricePerShift: 1200000, minHours: 4 }, 10)).toBe(2400000);
    expect(estimatePrice({ pricePerHour: 200000, pricePerShift: 1200000, minHours: 2 }, 8)).toBe(1200000);
    expect(estimatePrice({ pricePerHour: 200000, pricePerShift: 1200000, minHours: 2 }, 4)).toBe(800000);
  });

  it('enforces minimum hours', () => {
    try {
      estimatePrice({ pricePerHour: 100, pricePerShift: null, minHours: 4 }, 2);
      fail('expected error');
    } catch (e) {
      expect((e as AppError).code).toBe('VALIDATION_FAILED');
    }
  });
});
