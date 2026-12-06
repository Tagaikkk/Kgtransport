import { Module } from '@nestjs/common';
import { AdminAuthService } from './application/admin-auth.service';
import { AdminRepository } from './domain/admin';
import { DrizzleAdminRepository } from './infrastructure/drizzle-admin.repository';
import { AdminController } from './presentation/admin.controller';

@Module({
  controllers: [AdminController],
  providers: [AdminAuthService, { provide: AdminRepository, useClass: DrizzleAdminRepository }],
  exports: [AdminRepository],
})
export class AdminModule {}
