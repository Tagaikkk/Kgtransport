import { auth, createTestApp, login, loginDriver, randomPlate, TestContext, upload } from './support/app';

const API = '/api/v1';
const sedan = (plate = randomPlate()) => ({ category_code: 'sedan', make: 'Toyota', model: 'Camry', year: 2018, plate_number: plate, specs: { seats: 4 } });

describe('Garage', () => {
  let ctx: TestContext;
  beforeAll(async () => (ctx = await createTestApp()));
  afterAll(() => ctx.close());

  it('serves public, localized vehicle categories with required specs', async () => {
    const ru = await ctx.http().get(`${API}/vehicle-categories?module=special`).expect(200);
    const crane = ru.body.find((c: { code: string }) => c.code === 'crane');
    expect(crane).toMatchObject({ name: 'Автокран', required_specs: ['lift_capacity_t', 'boom_reach_m'] });
    expect(ru.body.every((c: { modules: string[] }) => c.modules.includes('special'))).toBe(true);

    const ky = await ctx.http().get(`${API}/vehicle-categories`).set('Accept-Language', 'ky').expect(200);
    expect(ky.body.find((c: { code: string }) => c.code === 'sedan').name).toBe('Жеңил унаа');
  });

  it('requires driver role', async () => {
    const client = await login(ctx);
    const res = await ctx.http().post(`${API}/me/vehicles`).set(auth(client)).send(sedan()).expect(403);
    expect(res.body.code).toBe('DRIVER_ROLE_REQUIRED');
  });

  it('validates category-specific specs', async () => {
    const d = await loginDriver(ctx);
    const res = await ctx.http().post(`${API}/me/vehicles`).set(auth(d)).send({ ...sedan(), specs: {} }).expect(422);
    expect(res.body).toMatchObject({ code: 'VEHICLE_SPEC_REQUIRED', details: { fields: ['seats'] }, message: 'Заполните характеристики: seats' });

    const crane = await ctx.http().post(`${API}/me/vehicles`).set(auth(d))
      .send({ category_code: 'crane', make: 'Ивановец', model: 'КС-45717', plate_number: randomPlate(), specs: { lift_capacity_t: 25 } })
      .expect(422);
    expect(crane.body.details.fields).toEqual(['boom_reach_m']);

    await ctx.http().post(`${API}/me/vehicles`).set(auth(d)).send({ ...sedan(), category_code: 'spaceship' }).expect(422);
  });

  it('multi-vehicle garage: normalizes plates, first car is active, switching works', async () => {
    const d = await loginDriver(ctx);
    const car = await ctx.http().post(`${API}/me/vehicles`).set(auth(d)).send(sedan('01 kg 777 АВС')).expect(201);
    expect(car.body).toMatchObject({ plate_number: '01KG777ABC', is_active: true, verification_status: 'draft', category: { code: 'sedan', name: 'Легковой автомобиль' } });

    const exc = await ctx.http().post(`${API}/me/vehicles`).set(auth(d))
      .send({ category_code: 'excavator', make: 'Hyundai', model: 'R210', plate_number: randomPlate(), specs: { bucket_volume_m3: 1.2 } })
      .expect(201);
    expect(exc.body.is_active).toBe(false);
    expect(exc.body.specs.bucket_volume_m3).toBe(1.2);

    await ctx.http().put(`${API}/me/active-vehicle`).set(auth(d)).send({ vehicle_id: exc.body.id }).expect(204);
    const me = await ctx.http().get(`${API}/me`).set(auth(d)).set('Accept-Language', 'ky').expect(200);
    expect(me.body.driver.active_vehicle).toMatchObject({ id: exc.body.id, category_name: 'Экскаватор' });

    const list = await ctx.http().get(`${API}/me/vehicles`).set(auth(d)).expect(200);
    expect(list.body.map((v: { is_active: boolean }) => v.is_active)).toEqual([false, true]);
  });

  it('protects ownership: no duplicate plates, no foreign vehicles', async () => {
    const a = await loginDriver(ctx);
    const b = await loginDriver(ctx);
    const plate = randomPlate();
    const car = await ctx.http().post(`${API}/me/vehicles`).set(auth(a)).send(sedan(plate)).expect(201);

    const dup = await ctx.http().post(`${API}/me/vehicles`).set(auth(b)).send(sedan(plate.toLowerCase())).expect(409);
    expect(dup.body.code).toBe('PLATE_ALREADY_REGISTERED');

    await ctx.http().put(`${API}/me/active-vehicle`).set(auth(b)).send({ vehicle_id: car.body.id }).expect(404);
    await ctx.http().patch(`${API}/me/vehicles/${car.body.id}`).set(auth(b)).send({ color: 'red' }).expect(404);
    await ctx.http().get(`${API}/me/vehicles/${car.body.id}`).set(auth(b)).expect(404);

    // архив освобождает номер (машину продали) и снимает её с «активной»
    await ctx.http().delete(`${API}/me/vehicles/${car.body.id}`).set(auth(a)).expect(204);
    const me = await ctx.http().get(`${API}/me`).set(auth(a)).expect(200);
    expect(me.body.driver.active_vehicle).toBeNull();
    await ctx.http().post(`${API}/me/vehicles`).set(auth(b)).send(sedan(plate)).expect(201);
  });

  it('photos: only own uploaded files, up to 10', async () => {
    const d = await loginDriver(ctx);
    const other = await loginDriver(ctx);
    const car = await ctx.http().post(`${API}/me/vehicles`).set(auth(d)).send(sedan()).expect(201);

    const foreign = await upload(ctx, other, 'vehicle_photo');
    await ctx.http().post(`${API}/me/vehicles/${car.body.id}/photos`).set(auth(d)).send({ file_key: foreign }).expect(422);
    const doc = await upload(ctx, d, 'document');
    await ctx.http().post(`${API}/me/vehicles/${car.body.id}/photos`).set(auth(d)).send({ file_key: doc }).expect(422);

    for (let i = 0; i < 10; i++) {
      const key = await upload(ctx, d, 'vehicle_photo');
      await ctx.http().post(`${API}/me/vehicles/${car.body.id}/photos`).set(auth(d)).send({ file_key: key, kind: i === 0 ? 'front' : 'other' }).expect(201);
    }
    const extra = await upload(ctx, d, 'vehicle_photo');
    const res = await ctx.http().post(`${API}/me/vehicles/${car.body.id}/photos`).set(auth(d)).send({ file_key: extra }).expect(409);
    expect(res.body).toMatchObject({ code: 'PHOTO_LIMIT_REACHED', message: 'Можно загрузить не более 10 фото' });

    const view = await ctx.http().get(`${API}/me/vehicles/${car.body.id}`).set(auth(d)).expect(200);
    expect(view.body.photos).toHaveLength(10);
    expect(view.body.photos[0]).toMatchObject({ kind: 'front', sort_order: 0 });

    await ctx.http().delete(`${API}/me/vehicles/${car.body.id}/photos/${view.body.photos[9].id}`).set(auth(d)).expect(204);
  });
});
