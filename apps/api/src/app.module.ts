import { DynamicModule, Module } from '@nestjs/common';
import { ConfigModule } from './config/config.module';
import { Env } from './config/env';
import { DbModule } from './infrastructure/db/db.module';
import { OtpModule } from './infrastructure/otp/otp.module';
import { RedisModule } from './infrastructure/redis/redis.module';
import { StorageModule } from './infrastructure/storage/storage.module';
import { AdminModule } from './modules/admin/admin.module';
import { AuthModule } from './modules/auth/auth.module';
import { BillingModule } from './modules/billing/billing.module';
import { CargoModule } from './modules/cargo/cargo.module';
import { GarageModule } from './modules/garage/garage.module';
import { GeoModule } from './modules/geo/geo.module';
import { HealthModule } from './modules/health/health.controller';
import { IntercityModule } from './modules/intercity/intercity.module';
import { NotificationsModule } from './modules/notifications/notifications.module';
import { ReviewsModule } from './modules/reviews/reviews.module';
import { SpecialModule } from './modules/special/special.module';
import { UploadsModule } from './modules/uploads/uploads.module';
import { UsersModule } from './modules/users/users.module';
import { VerificationModule } from './modules/verification/verification.module';
import { SharedAuthModule } from './shared/auth/shared-auth.module';

@Module({})
export class AppModule {
  static forRoot(env: Env): DynamicModule {
    return {
      module: AppModule,
      imports: [
        ConfigModule.forRoot(env),
        DbModule,
        RedisModule,
        StorageModule,
        OtpModule,
        SharedAuthModule,
        HealthModule,
        AuthModule,
        UsersModule,
        UploadsModule,
        GarageModule,
        VerificationModule,
        AdminModule,
        GeoModule,
        NotificationsModule,
        BillingModule,
        IntercityModule,
        ReviewsModule,
        CargoModule,
        SpecialModule,
      ],
    };
  }
}
