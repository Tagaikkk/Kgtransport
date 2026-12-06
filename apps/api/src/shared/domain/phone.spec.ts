import { formatKgPhone, normalizeKgPhone } from './phone';

describe('normalizeKgPhone', () => {
  it.each([
    ['+996 700 12-34-56', '+996700123456'],
    ['996700123456', '+996700123456'],
    ['00996700123456', '+996700123456'],
    ['0700123456', '+996700123456'],
    ['700123456', '+996700123456'],
    ['+996 (555) 123 456', '+996555123456'],
  ])('%s → %s', (input, expected) => expect(normalizeKgPhone(input)).toBe(expected));

  it.each(['', '12345', '+7 701 123 45 67', '+996 070 012 345', '9967001234567', 'abc'])('rejects %p', (input) =>
    expect(normalizeKgPhone(input)).toBeNull(),
  );

  it('formats for humans', () => expect(formatKgPhone('+996700123456')).toBe('+996 700 123 456'));
});
