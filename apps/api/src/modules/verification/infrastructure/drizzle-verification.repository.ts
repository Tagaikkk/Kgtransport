import { Inject, Injectable } from '@nestjs/common';
import { and, asc, eq, inArray, isNull, sql } from 'drizzle-orm';
import { DB, Db, DbTx } from '../../../infrastructure/db/db.module';
import { adminAuditLog, driverProfiles, verificationDocuments, vehicles } from '../../../infrastructure/db/schema';
import { AppError } from '../../../shared/errors/app-error';
import { ModerationDecision, QueueItem, VerificationDocument, VerificationRepository } from '../domain/verification';

const docColumns = {
  id: verificationDocuments.id,
  userId: verificationDocuments.userId,
  vehicleId: verificationDocuments.vehicleId,
  type: verificationDocuments.type,
  fileKey: verificationDocuments.fileKey,
  status: verificationDocuments.status,
  rejectionReason: verificationDocuments.rejectionReason,
  createdAt: verificationDocuments.createdAt,
};

@Injectable()
export class DrizzleVerificationRepository extends VerificationRepository {
  constructor(@Inject(DB) private readonly db: Db) {
    super();
  }

  documents(userId: string): Promise<VerificationDocument[]> {
    return this.db.select(docColumns).from(verificationDocuments).where(eq(verificationDocuments.userId, userId)).orderBy(asc(verificationDocuments.createdAt));
  }

  async addDocument(d: Pick<VerificationDocument, 'userId' | 'vehicleId' | 'type' | 'fileKey'>): Promise<VerificationDocument> {
    const [row] = await this.db.insert(verificationDocuments).values(d).returning(docColumns);
    return row;
  }

  async submit(p: Parameters<VerificationRepository['submit']>[0]): Promise<void> {
    const now = new Date();
    await this.db.transaction(async (tx) => {
      if (p.driver) {
        await tx
          .update(driverProfiles)
          .set({ ...p.driver, verificationStatus: 'pending', rejectionReason: null, submittedAt: now })
          .where(and(eq(driverProfiles.userId, p.userId), inArray(driverProfiles.verificationStatus, ['draft', 'rejected'])));
      }
      if (p.vehicleIds.length > 0) {
        await tx
          .update(vehicles)
          .set({ verificationStatus: 'pending', rejectionReason: null, submittedAt: now })
          .where(
            and(
              inArray(vehicles.id, p.vehicleIds),
              eq(vehicles.ownerId, p.userId),
              inArray(vehicles.verificationStatus, ['draft', 'rejected']),
            ),
          );
      }
    });
  }

  async queue(limit: number): Promise<QueueItem[]> {
    const res = await this.db.execute<{
      kind: 'driver' | 'vehicle'; id: string; user_id: string; phone: string; full_name: string | null;
      submitted_at: Date; plate_number: string | null; category_code: string | null;
    }>(sql`
      SELECT 'driver' AS kind, d.user_id AS id, d.user_id, u.phone, u.full_name, d.submitted_at,
             NULL::varchar AS plate_number, NULL::varchar AS category_code
        FROM driver_profiles d JOIN users u ON u.id = d.user_id
       WHERE d.verification_status = 'pending'
      UNION ALL
      SELECT 'vehicle', v.id, v.owner_id, u.phone, u.full_name, v.submitted_at, v.plate_number, v.category_code
        FROM vehicles v JOIN users u ON u.id = v.owner_id
       WHERE v.verification_status = 'pending' AND NOT v.is_archived
      ORDER BY submitted_at ASC
      LIMIT ${limit}`);
    return res.rows.map((r) => ({
      kind: r.kind,
      id: r.id,
      userId: r.user_id,
      phone: r.phone,
      fullName: r.full_name,
      submittedAt: new Date(r.submitted_at),
      plateNumber: r.plate_number,
      categoryCode: r.category_code,
    }));
  }

  async decide(
    target: { kind: 'driver'; userId: string } | { kind: 'vehicle'; vehicleId: string },
    adminId: string,
    d: ModerationDecision,
  ): Promise<void> {
    await this.db.transaction(async (tx) => {
      const { ownerId, docsScope } = await this.lockTarget(tx, target);
      const pending = await tx
        .select({ id: verificationDocuments.id })
        .from(verificationDocuments)
        .where(and(eq(verificationDocuments.userId, ownerId), docsScope, eq(verificationDocuments.status, 'pending')));
      const pendingIds = pending.map((r) => r.id);

      const rejectIds = d.approve ? [] : (d.documentIds ?? pendingIds);
      if (rejectIds.some((id) => !pendingIds.includes(id))) throw new AppError('DOCUMENT_TARGET_MISMATCH', 422);
      const approveIds = pendingIds.filter((id) => !rejectIds.includes(id));
      const reviewed = { reviewedBy: adminId, reviewedAt: new Date() };

      if (approveIds.length) {
        await tx.update(verificationDocuments).set({ status: 'approved', ...reviewed }).where(inArray(verificationDocuments.id, approveIds));
      }
      if (rejectIds.length) {
        await tx
          .update(verificationDocuments)
          .set({ status: 'rejected', rejectionReason: d.approve ? null : d.reason, ...reviewed })
          .where(inArray(verificationDocuments.id, rejectIds));
      }

      const status = d.approve ? ('approved' as const) : ('rejected' as const);
      const reason = d.approve ? null : d.reason;
      if (target.kind === 'driver') {
        await tx
          .update(driverProfiles)
          .set({ verificationStatus: status, rejectionReason: reason, ...(d.approve && { verifiedAt: new Date() }) })
          .where(eq(driverProfiles.userId, target.userId));
      } else {
        await tx.update(vehicles).set({ verificationStatus: status, rejectionReason: reason }).where(eq(vehicles.id, target.vehicleId));
      }

      await tx.insert(adminAuditLog).values({
        adminId,
        action: `${target.kind}.${d.approve ? 'approve' : 'reject'}`,
        entityType: target.kind,
        entityId: target.kind === 'driver' ? target.userId : target.vehicleId,
        payload: { reason, approved_documents: approveIds, rejected_documents: rejectIds },
      });
    });
  }

  /** SELECT ... FOR UPDATE: два модератора не примут противоречивые решения одновременно. */
  private async lockTarget(tx: DbTx, target: { kind: 'driver'; userId: string } | { kind: 'vehicle'; vehicleId: string }) {
    if (target.kind === 'driver') {
      const [p] = await tx
        .select({ status: driverProfiles.verificationStatus })
        .from(driverProfiles)
        .where(eq(driverProfiles.userId, target.userId))
        .for('update');
      if (!p) throw new AppError('NOT_FOUND', 404);
      if (p.status !== 'pending') throw new AppError('INVALID_STATE', 409);
      return { ownerId: target.userId, docsScope: isNull(verificationDocuments.vehicleId) };
    }
    const [v] = await tx
      .select({ status: vehicles.verificationStatus, ownerId: vehicles.ownerId })
      .from(vehicles)
      .where(eq(vehicles.id, target.vehicleId))
      .for('update');
    if (!v) throw new AppError('NOT_FOUND', 404);
    if (v.status !== 'pending') throw new AppError('INVALID_STATE', 409);
    return { ownerId: v.ownerId, docsScope: eq(verificationDocuments.vehicleId, target.vehicleId) };
  }
}
