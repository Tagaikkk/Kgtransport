import { Body, Controller, Get, HttpCode, Param, ParseUUIDPipe, Post } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { AdminOnly, AuthAdmin, AuthUser, CurrentAdmin, CurrentUser } from '../../../shared/auth/auth.decorators';
import { ModerationService } from '../application/moderation.service';
import { VerificationService } from '../application/verification.service';
import { AddDocumentDto, RejectDto, SubmitVerificationDto } from './verification.dto';
import { presentDocument, presentVerification } from './verification.presenter';

@ApiTags('verification')
@ApiBearerAuth()
@Controller('me')
export class VerificationController {
  constructor(private readonly verification: VerificationService) {}

  @Get('verification')
  async status(@CurrentUser() u: AuthUser) {
    return presentVerification(await this.verification.status(u.id));
  }

  @Post('documents')
  async addDocument(@CurrentUser() u: AuthUser, @Body() dto: AddDocumentDto) {
    return presentDocument(await this.verification.addDocument(u.id, { type: dto.type, fileKey: dto.file_key, vehicleId: dto.vehicle_id }));
  }

  @Post('verification/submit')
  @HttpCode(200)
  async submit(@CurrentUser() u: AuthUser, @Body() dto: SubmitVerificationDto) {
    await this.verification.submit(u.id, {
      licenseNumber: dto.license_number,
      licenseCategories: dto.license_categories,
      licenseExpiresAt: dto.license_expires_at,
      vehicleIds: dto.vehicle_ids,
    });
    return presentVerification(await this.verification.status(u.id));
  }
}

@ApiTags('admin: verification')
@ApiBearerAuth()
@Controller('admin/verification')
@AdminOnly('moderator')
export class AdminVerificationController {
  constructor(private readonly moderation: ModerationService) {}

  @Get('queue')
  async queue() {
    return (await this.moderation.queue()).map((q) => ({
      kind: q.kind,
      id: q.id,
      user: { id: q.userId, phone: q.phone, full_name: q.fullName },
      submitted_at: q.submittedAt.toISOString(),
      plate_number: q.plateNumber,
      category_code: q.categoryCode,
    }));
  }

  @Get('drivers/:userId')
  async driver(@Param('userId', ParseUUIDPipe) userId: string) {
    const c = await this.moderation.driverCase(userId);
    return {
      user: { id: c.user.id, phone: c.user.phone, full_name: c.user.fullName, is_blocked: c.user.isBlocked },
      status: c.profile.verificationStatus,
      rejection_reason: c.profile.rejectionReason,
      license: { number: c.profile.licenseNumber, categories: c.profile.licenseCategories, expires_at: c.profile.licenseExpiresAt },
      submitted_at: c.profile.submittedAt?.toISOString() ?? null,
      documents: c.documents.map(presentDocument),
    };
  }

  @Get('vehicles/:id')
  async vehicle(@Param('id', ParseUUIDPipe) id: string) {
    const c = await this.moderation.vehicleCase(id);
    const v = c.vehicle;
    return {
      user: { id: c.user.id, phone: c.user.phone, full_name: c.user.fullName },
      vehicle: {
        id: v.id, category_code: v.categoryCode, make: v.make, model: v.model, year: v.year, color: v.color,
        plate_number: v.plateNumber, specs: v.specs, extra_specs: v.extraSpecs,
        status: v.verificationStatus, rejection_reason: v.rejectionReason, submitted_at: v.submittedAt?.toISOString() ?? null,
      },
      photos: c.photos.map((p) => ({ id: p.id, url: p.url, kind: p.kind })),
      documents: c.documents.map(presentDocument),
    };
  }

  @Post('drivers/:userId/approve')
  @HttpCode(204)
  async approveDriver(@CurrentAdmin() a: AuthAdmin, @Param('userId', ParseUUIDPipe) userId: string): Promise<void> {
    await this.moderation.decideDriver(a.id, userId, { approve: true });
  }

  @Post('drivers/:userId/reject')
  @HttpCode(204)
  async rejectDriver(@CurrentAdmin() a: AuthAdmin, @Param('userId', ParseUUIDPipe) userId: string, @Body() dto: RejectDto): Promise<void> {
    await this.moderation.decideDriver(a.id, userId, { approve: false, reason: dto.reason, documentIds: dto.document_ids });
  }

  @Post('vehicles/:id/approve')
  @HttpCode(204)
  async approveVehicle(@CurrentAdmin() a: AuthAdmin, @Param('id', ParseUUIDPipe) id: string): Promise<void> {
    await this.moderation.decideVehicle(a.id, id, { approve: true });
  }

  @Post('vehicles/:id/reject')
  @HttpCode(204)
  async rejectVehicle(@CurrentAdmin() a: AuthAdmin, @Param('id', ParseUUIDPipe) id: string, @Body() dto: RejectDto): Promise<void> {
    await this.moderation.decideVehicle(a.id, id, { approve: false, reason: dto.reason, documentIds: dto.document_ids });
  }
}
