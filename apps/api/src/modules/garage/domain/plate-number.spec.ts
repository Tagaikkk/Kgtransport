import { normalizePlate } from './plate-number';

describe('normalizePlate', () => {
  it.each([
    ['01 KG 123 ABC', '01KG123ABC'],
    ['01kg123abc', '01KG123ABC'],
    ['01-KG-123-АВС', '01KG123ABC'], // кириллические А, В, С
    ['08 KG 777 ТХМ', '08KG777TXM'],
    ['B 1234 AB', 'B1234AB'],
  ])('%s → %s', (input, expected) => expect(normalizePlate(input)).toBe(expected));

  it.each(['', 'ABC', '01 KG 123 ДЖЗ', '1234567890123'])('rejects %p', (input) => expect(normalizePlate(input)).toBeNull());
});
