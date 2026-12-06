import { canAdvance, isOpen } from './cargo';

describe('cargo order rules', () => {
  it('driver advances strictly step by step', () => {
    expect(canAdvance('assigned', 'arrived')).toBe(true);
    expect(canAdvance('arrived', 'loading')).toBe(true);
    expect(canAdvance('loading', 'in_transit')).toBe(true);
    expect(canAdvance('in_transit', 'completed')).toBe(true);
    expect(canAdvance('assigned', 'loading')).toBe(false);
    expect(canAdvance('completed', 'assigned')).toBe(false);
    expect(canAdvance('searching', 'assigned')).toBe(false);
  });

  it('order is open only while searching and not expired', () => {
    const now = new Date('2026-06-01T10:00:00Z');
    expect(isOpen({ status: 'searching', expiresAt: new Date('2026-06-01T10:01:00Z') }, now)).toBe(true);
    expect(isOpen({ status: 'searching', expiresAt: new Date('2026-06-01T09:59:00Z') }, now)).toBe(false);
    expect(isOpen({ status: 'assigned', expiresAt: new Date('2026-06-01T11:00:00Z') }, now)).toBe(false);
  });
});
