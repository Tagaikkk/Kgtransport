import { Module } from '@nestjs/common';
import { LocalityRepository } from './domain/locality';
import { PgLocalityRepository } from './infrastructure/pg-locality.repository';
import { LocalitiesController } from './presentation/localities.controller';

@Module({
  controllers: [LocalitiesController],
  providers: [{ provide: LocalityRepository, useClass: PgLocalityRepository }],
  exports: [LocalityRepository],
})
export class GeoModule {}
