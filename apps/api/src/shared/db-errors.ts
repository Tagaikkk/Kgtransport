/** Postgres unique_violation (23505) на конкретном ограничении/индексе. */
export function isUniqueViolation(err: unknown, constraint?: string): boolean {
  const e = findPgError(err);
  return !!e && e.code === '23505' && (!constraint || e.constraint === constraint);
}

function findPgError(err: unknown): { code?: string; constraint?: string } | undefined {
  // drizzle оборачивает ошибку драйвера в DrizzleQueryError → cause
  let cur: unknown = err;
  for (let i = 0; i < 3 && cur && typeof cur === 'object'; i++) {
    const c = cur as { code?: unknown; constraint?: string; cause?: unknown };
    if (typeof c.code === 'string') return c as { code: string; constraint?: string };
    cur = c.cause;
  }
  return undefined;
}
