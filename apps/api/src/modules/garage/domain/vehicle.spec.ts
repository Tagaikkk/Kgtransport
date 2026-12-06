import { missingSpecs, touchesVerifiedData, Vehicle, VehicleSpecs } from './vehicle';

const specs = (p: Partial<VehicleSpecs> = {}): VehicleSpecs => ({
  seats: null, payload_kg: null, cargo_volume_m3: null, lift_capacity_t: null, boom_reach_m: null, bucket_volume_m3: null, ...p,
});

const vehicle: Vehicle = {
  id: 'v1', ownerId: 'u1', categoryCode: 'crane', make: 'Ivanovets', model: 'KS-45717', year: 2015, color: null,
  plateNumber: '01KG123ABC', specs: specs({ lift_capacity_t: 25, boom_reach_m: 21 }), extraSpecs: {},
  verificationStatus: 'approved', rejectionReason: null, submittedAt: null, createdAt: new Date(),
};

describe('vehicle specs', () => {
  it('reports missing required specs from category schema', () => {
    const crane = { specSchema: { required: ['lift_capacity_t', 'boom_reach_m', 'unknown_field'] } };
    expect(missingSpecs(crane, specs({ lift_capacity_t: 25 }))).toEqual(['boom_reach_m']);
    expect(missingSpecs(crane, specs({ lift_capacity_t: 25, boom_reach_m: 21 }))).toEqual([]);
    expect(missingSpecs({ specSchema: {} }, specs())).toEqual([]);
  });

  it('detects changes that require re-verification', () => {
    expect(touchesVerifiedData(vehicle, { color: 'белый' })).toBe(false);
    expect(touchesVerifiedData(vehicle, { plateNumber: '01KG123ABC' })).toBe(false);
    expect(touchesVerifiedData(vehicle, { plateNumber: '01KG999ABC' })).toBe(true);
    expect(touchesVerifiedData(vehicle, { specs: { ...vehicle.specs, boom_reach_m: 35 } })).toBe(true);
    expect(touchesVerifiedData(vehicle, { specs: { ...vehicle.specs } })).toBe(false);
  });
});
