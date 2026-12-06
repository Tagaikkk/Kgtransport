import { Module } from '@nestjs/common';
import { AdminAuthService } from './application/admin-auth.service';
import { AdminRepository } from './domain/admin';
import { DrizzleAdminRepository } from './infrastructure/drizzle-admin.repository';
import { AdminConsoleQuery } from './infrastructure/admin-console.query';
import { AdminConsoleController } from './presentation/admin-console.controller';
import { AdminController } from './presentation/admin.controller';

@Module({
  controllers: [AdminController, AdminConsoleController],
  providers: [AdminAuthService, AdminConsoleQuery, { provide: AdminRepository, useClass: DrizzleAdminRepository }],
  exports: [AdminRepository],
})
export class AdminModule {}
