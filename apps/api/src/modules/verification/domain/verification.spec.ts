import { DRIVER_REQUIRED_DOCS, latestByType, missingDocuments, VerificationDocument } from './verification';

let seq = 0;
const doc = (type: VerificationDocument['type'], status: VerificationDocument['status'], minutesAgo: number): VerificationDocument => ({
  id: `d${++seq}`, userId: 'u', vehicleId: null, type, fileKey: 'k', status, rejectionReason: null,
  createdAt: new Date(Date.now() - minutesAgo * 60_000),
});

describe('verification requirements', () => {
  it('all required documents missing by default', () => {
    expect(missingDocuments(DRIVER_REQUIRED_DOCS, [])).toEqual(DRIVER_REQUIRED_DOCS);
  });

  it('rejected document counts as missing until re-uploaded', () => {
    const docs = [
      doc('driver_license_front', 'approved', 10),
      doc('driver_license_back', 'rejected', 10),
      doc('selfie_with_license', 'pending', 10),
    ];
    expect(missingDocuments(DRIVER_REQUIRED_DOCS, docs)).toEqual(['driver_license_back']);
    docs.push(doc('driver_license_back', 'pending', 1));
    expect(missingDocuments(DRIVER_REQUIRED_DOCS, docs)).toEqual([]);
  });

  it('latest upload wins', () => {
    const old = doc('driver_license_front', 'rejected', 30);
    const fresh = doc('driver_license_front', 'pending', 1);
    expect(latestByType([fresh, old]).get('driver_license_front')?.id).toBe(fresh.id);
  });
});
