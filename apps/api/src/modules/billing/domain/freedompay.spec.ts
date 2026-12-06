import { createHash } from 'node:crypto';
import { freedomPayResponse, freedomPaySignature, parseFreedomPayXml, parseSomAmount, verifyFreedomPay } from './freedompay';

describe('Freedom Pay signature', () => {
  it('signs script + values sorted by key + secret, ignoring pg_sig', () => {
    const params = { pg_order_id: '42', pg_amount: '150', pg_merchant_id: '777', pg_salt: 'abc', pg_sig: 'ignored' };
    const expected = createHash('md5').update('init_payment.php;150;777;42;abc;s3cret').digest('hex');
    expect(freedomPaySignature('init_payment.php', params, 's3cret')).toBe(expected);
  });

  it('verifies callback and rejects tampering', () => {
    const params: Record<string, string> = { pg_order_id: 'p1', pg_result: '1', pg_amount: '500', pg_salt: 'x' };
    params.pg_sig = freedomPaySignature('result', params, 'k');
    expect(verifyFreedomPay('result', params, 'k')).toBe(true);
    expect(verifyFreedomPay('result', { ...params, pg_amount: '5000' }, 'k')).toBe(false);
    expect(verifyFreedomPay('result', params, 'other')).toBe(false);
    expect(verifyFreedomPay('result', { ...params, pg_sig: '' }, 'k')).toBe(false);
  });

  it('builds a signed XML response that parses back', () => {
    const xml = freedomPayResponse('result', 'ok', 'Оплата принята', 'k');
    const parsed = parseFreedomPayXml(xml);
    expect(parsed.pg_status).toBe('ok');
    expect(verifyFreedomPay('result', parsed, 'k')).toBe(true);
  });

  it('parses amounts in som to tyiyn', () => {
    expect(parseSomAmount('150')).toBe(15000);
    expect(parseSomAmount('150.5')).toBe(15050);
    expect(parseSomAmount('1e3')).toBeNull();
    expect(parseSomAmount(undefined)).toBeNull();
  });
});
