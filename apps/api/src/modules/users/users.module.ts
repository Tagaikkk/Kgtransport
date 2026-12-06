import { Module } from '@nestjs/common';
import { ProfileService } from './application/profile.service';
import { DriverProfileRepository, SessionRepository, UserRepository } from './domain/user';
import { DrizzleDriverProfileRepository, DrizzleSessionRepository, DrizzleUserRepository } from './infrastructure/drizzle-user.repository';
import { ProfileQuery } from './infrastructure/profile.query';
import { MeController } from './presentation/me.controller';

@Module({
  controllers: [MeController],
  providers: [
    { provide: UserRepository, useClass: DrizzleUserRepository },
    { provide: DriverProfileRepository, useClass: DrizzleDriverProfileRepository },
    { provide: SessionRepository, useClass: DrizzleSessionRepository },
    ProfileQuery,
    ProfileService,
  ],
  exports: [UserRepository, DriverProfileRepository, SessionRepository, ProfileService],
})
export class UsersModule {}
