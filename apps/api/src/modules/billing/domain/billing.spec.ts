import { canDebit, commissionFor, nextShiftWindow, Tariff, workAccess } from './billing';

const tariff = (p: Partial<Tariff> = {}): Tariff => ({
  id: 1, module: 'cargo', categoryCode: null, shiftPrice: 30000, shiftHours: 24,
  commissionPercent: 10, commissionFixed: 0, minBalanceToWork: 20000, isActive: true, ...p,
});

describe('billing rules', () => {
  it('commission = percent (rounded to tyiyn) + fixed', () => {
    expect(commissionFor(tariff(), 150000)).toBe(15000);
    expect(commissionFor(tariff({ commissionPercent: 5 }), 12345)).toBe(617);
    expect(commissionFor(tariff({ commissionPercent: 0, commissionFixed: 20000 }), 999999)).toBe(20000);
  });

  it('next shift starts now or right after the covered period', () => {
    const now = new Date('2026-06-01T10:00:00Z');
    expect(nextShiftWindow(now, null, 24)).toEqual({ startsAt: now, endsAt: new Date('2026-06-02T10:00:00Z') });
    const until = new Date('2026-06-01T20:00:00Z');
    expect(nextShiftWindow(now, until, 24)).toEqual({ startsAt: until, endsAt: new Date('2026-06-02T20:00:00Z') });
    expect(nextShiftWindow(now, new Date('2026-05-31T00:00:00Z'), 12).startsAt).toEqual(now);
  });

  it('work access: shift > balance threshold; shift-only tariffs require a shift', () => {
    expect(workAccess(tariff(), true, 0)).toEqual({ allowed: true, via: 'shift' });
    expect(workAccess(tariff(), false, 20000)).toEqual({ allowed: true, via: 'balance' });
    expect(workAccess(tariff(), false, 19999)).toEqual({ allowed: false, reason: 'BALANCE_TOO_LOW' });
    expect(workAccess(tariff({ commissionPercent: 0 }), false, 10 ** 9)).toEqual({ allowed: false, reason: 'SHIFT_REQUIRED' });
  });

  it('debit respects credit limit', () => {
    expect(canDebit({ id: 'w', balance: 100, creditLimit: 0 }, 100)).toBe(true);
    expect(canDebit({ id: 'w', balance: 100, creditLimit: 0 }, 101)).toBe(false);
    expect(canDebit({ id: 'w', balance: 0, creditLimit: 5000 }, 5000)).toBe(true);
  });
});
