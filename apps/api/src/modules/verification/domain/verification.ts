import type { DocumentType, VerificationStatus } from '../../../infrastructure/db/schema';

export const DRIVER_REQUIRED_DOCS: DocumentType[] = ['driver_license_front', 'driver_license_back', 'selfie_with_license'];
export const DRIVER_OPTIONAL_DOCS: DocumentType[] = ['operator_license']; // удостоверение машиниста — для спецтехники
export const VEHICLE_REQUIRED_DOCS: DocumentType[] = ['vehicle_reg_front', 'vehicle_reg_back'];
export const MIN_VEHICLE_PHOTOS = 1;

export const isVehicleDocType = (t: DocumentType) => VEHICLE_REQUIRED_DOCS.includes(t);

export interface VerificationDocument {
  id: string;
  userId: string;
  vehicleId: string | null;
  type: DocumentType;
  fileKey: string;
  status: VerificationStatus;
  rejectionReason: string | null;
  createdAt: Date;
}

/** Менять документы можно, пока объект не на проверке и не одобрен. */
export const isEditable = (s: VerificationStatus) => s === 'draft' || s === 'rejected';

/** Актуальный документ каждого типа — последний загруженный (история сохраняется). */
export function latestByType(docs: VerificationDocument[]): Map<DocumentType, VerificationDocument> {
  const map = new Map<DocumentType, VerificationDocument>();
  for (const d of [...docs].sort((a, b) => a.createdAt.getTime() - b.createdAt.getTime())) map.set(d.type, d);
  return map;
}

/** Каких документов не хватает: нет совсем или последний отклонён модератором. */
export function missingDocuments(required: DocumentType[], docs: VerificationDocument[]): DocumentType[] {
  const latest = latestByType(docs);
  return required.filter((t) => {
    const d = latest.get(t);
    return !d || d.status === 'rejected';
  });
}

export type ModerationDecision = { approve: true } | { approve: false; reason: string; documentIds?: string[] };

export interface QueueItem {
  kind: 'driver' | 'vehicle';
  id: string;
  userId: string;
  phone: string;
  fullName: string | null;
  submittedAt: Date;
  plateNumber: string | null;
  categoryCode: string | null;
}

export abstract class VerificationRepository {
  abstract documents(userId: string): Promise<VerificationDocument[]>;
  abstract addDocument(d: Pick<VerificationDocument, 'userId' | 'vehicleId' | 'type' | 'fileKey'>): Promise<VerificationDocument>;
  abstract submit(params: {
    userId: string;
    driver?: { licenseNumber: string; licenseCategories: string | null; licenseExpiresAt: string };
    vehicleIds: string[];
  }): Promise<void>;
  abstract queue(limit: number): Promise<QueueItem[]>;
  /** Решение модератора: атомарно статусы документов + объекта + запись в аудит. */
  abstract decide(target: { kind: 'driver'; userId: string } | { kind: 'vehicle'; vehicleId: string }, adminId: string, d: ModerationDecision): Promise<void>;
}
