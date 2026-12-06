import { base32Decode, totpAt } from '../../src/shared/crypto/totp';
import { auth, createAdmin, loginDriver, randomPlate, Session, TestContext } from './app';

export const API = '/api/v1';
export const som = (n: number) => n * 100;

export async function adminToken(ctx: TestContext, role = 'moderator'): Promise<string> {
  const a = await createAdmin(ctx, role);
  const totp = totpAt(base32Decode(a.totpSecret), Date.now() / 1000);
  const res = await ctx.http().post(`${API}/admin/auth/login`).send({ email: a.email, password: a.password, totp_code: totp }).expect(200);
  return res.body.access_token;
}

const defaultSpecs: Record<string, Record<string, number>> = {
  sedan: { seats: 4 },
  minivan: { seats: 7 },
  porter: { payload_kg: 1500 },
  sprinter: { payload_kg: 3500 },
  excavator: { bucket_volume_m3: 1.2 },
  crane: { lift_capacity_t: 25, boom_reach_m: 31 },
  manipulator: { payload_kg: 5000, lift_capacity_t: 3, boom_reach_m: 12 },
};

/** Водитель с одобренными документами и одобренной машиной (модерация — напрямую в БД, её покрывает verification.e2e). */
export async function approvedDriver(ctx: TestContext, category = 'sedan', specs?: Record<string, number>): Promise<Session & { vehicleId: string }> {
  const d = await loginDriver(ctx);
  const car = await ctx.http().post(`${API}/me/vehicles`).set(auth(d))
    .send({ category_code: category, make: 'Toyota', model: 'Test', plate_number: randomPlate(), specs: specs ?? defaultSpecs[category] ?? {} })
    .expect(201);
  await ctx.pool.query(`UPDATE driver_profiles SET verification_status = 'approved', verified_at = now() WHERE user_id = $1`, [d.userId]);
  await ctx.pool.query(`UPDATE vehicles SET verification_status = 'approved' WHERE id = $1`, [car.body.id]);
  await ctx.pool.query(`UPDATE users SET full_name = 'Водитель Тест' WHERE id = $1`, [d.userId]);
  return { ...d, vehicleId: car.body.id };
}

/** Пополнение через тестовый провайдер (проходит сразу). */
export async function topUp(ctx: TestContext, s: Session, amount: number): Promise<void> {
  const res = await ctx.http().post(`${API}/me/wallet/topups`).set(auth(s)).send({ amount, provider: 'test' }).expect(201);
  if (res.body.status !== 'succeeded') throw new Error(`topup not succeeded: ${res.body.status}`);
}

export async function balance(ctx: TestContext, s: Session): Promise<number> {
  return (await ctx.http().get(`${API}/me/wallet`).set(auth(s)).expect(200)).body.balance;
}

/** Инварианты ledger: каждая транзакция сбалансирована, баланс кошелька = сумма проводок. */
export async function assertLedgerConsistent(ctx: TestContext): Promise<void> {
  const unbalanced = await ctx.pool.query('SELECT transaction_id FROM ledger_entries GROUP BY transaction_id HAVING sum(amount) <> 0');
  const drift = await ctx.pool.query(`
    SELECT w.id FROM wallets w LEFT JOIN ledger_entries e ON e.wallet_id = w.id
     GROUP BY w.id, w.balance HAVING w.balance <> coalesce(sum(e.amount), 0)`);
  expect(unbalanced.rows).toEqual([]);
  expect(drift.rows).toEqual([]);
}

export const LOC = async (ctx: TestContext, name: string): Promise<number> => {
  const { rows } = await ctx.pool.query('SELECT id FROM localities WHERE name_ru = $1', [name]);
  if (!rows[0]) throw new Error(`no locality ${name}`);
  return rows[0].id;
};
