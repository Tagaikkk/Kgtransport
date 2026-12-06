import { base32Decode, base32Encode, generateTotpSecret, totpAt, verifyTotp } from './totp';

describe('TOTP', () => {
  // RFC 6238, приложение B: секрет "12345678901234567890", SHA1, 8 цифр
  const rfcSecret = Buffer.from('12345678901234567890');
  it.each([
    [59, '94287082'],
    [1111111109, '07081804'],
    [1234567890, '89005924'],
    [2000000000, '69279037'],
  ])('RFC 6238 vector at T=%i', (t, expected) => expect(totpAt(rfcSecret, t, 8)).toBe(expected));

  it('base32 round-trip', () => {
    const buf = Buffer.from('hello totp world!');
    expect(base32Decode(base32Encode(buf))).toEqual(buf);
  });

  it('verifies current and adjacent windows, rejects others', () => {
    const secret = generateTotpSecret();
    const now = 1_800_000_000;
    const code = totpAt(base32Decode(secret), now);
    expect(verifyTotp(secret, code, now)).toBe(true);
    expect(verifyTotp(secret, code, now + 30)).toBe(true);
    expect(verifyTotp(secret, code, now + 90)).toBe(false);
    expect(verifyTotp(secret, 'abcdef', now)).toBe(false);
  });
});
