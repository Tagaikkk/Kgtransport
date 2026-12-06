// Кириллица, совпадающая по начертанию с латиницей на номерах КР
const CYR_TO_LAT: Record<string, string> = {
  А: 'A', В: 'B', Е: 'E', К: 'K', М: 'M', Н: 'H', О: 'O', Р: 'P', С: 'C', Т: 'T', У: 'Y', Х: 'X',
};

/**
 * "01 KG 123 АВС" / "01kg123abc" / "01-KG-123-ABC" → "01KG123ABC".
 * Нормализуем, а не валидируем строго по формату: в обращении есть старые и спецномера.
 */
export function normalizePlate(input: string): string | null {
  const mapped = input.toUpperCase().replace(/[АВЕКМНОРСТУХ]/g, (ch) => CYR_TO_LAT[ch]);
  if (/[А-ЯЁӨҮҢ]/.test(mapped)) return null; // кириллица без латинского двойника — опечатка
  const plate = mapped.replace(/[^A-Z0-9]/g, '');
  if (plate.length < 4 || plate.length > 12 || !/\d/.test(plate)) return null;
  return plate;
}
