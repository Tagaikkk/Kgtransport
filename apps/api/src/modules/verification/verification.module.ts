import { Module } from '@nestjs/common';
import { GarageModule } from '../garage/garage.module';
import { UsersModule } from '../users/users.module';
import { ModerationService } from './application/moderation.service';
import { VerificationService } from './application/verification.service';
import { VerificationRepository } from './domain/verification';
import { DrizzleVerificationRepository } from './infrastructure/drizzle-verification.repository';
import { AdminVerificationController, VerificationController } from './presentation/verification.controller';

@Module({
  imports: [UsersModule, GarageModule],
  controllers: [VerificationController, AdminVerificationController],
  providers: [VerificationService, ModerationService, { provide: VerificationRepository, useClass: DrizzleVerificationRepository }],
})
export class VerificationModule {}
