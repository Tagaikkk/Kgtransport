import { Controller, Get, Query } from '@nestjs/common';
import { ApiTags } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import { IsInt, IsOptional, IsString, Max, MaxLength, Min } from 'class-validator';
import { Public } from '../../../shared/auth/auth.decorators';
import { LatLngDto } from '../../../shared/geo/geo';
import { Locality, LocalityRepository } from '../domain/locality';

class SearchLocalitiesDto {
  @IsOptional() @IsString() @MaxLength(60)
  q?: string;

  @IsOptional() @Type(() => Number) @IsInt() @Min(1) @Max(50)
  limit?: number;
}

export const presentLocality = (l: Locality) => ({
  id: l.id, region_id: l.regionId, kind: l.kind, name_ru: l.nameRu, name_ky: l.nameKy,
  location: l.location, is_popular: l.isPopular,
});

@ApiTags('geo')
@Public()
@Controller()
export class LocalitiesController {
  constructor(private readonly localities: LocalityRepository) {}

  /** Автодополнение «Откуда/Куда»: пустой q — популярные направления. */
  @Get('localities')
  async search(@Query() dto: SearchLocalitiesDto) {
    return (await this.localities.search(dto.q ?? '', dto.limit ?? 20)).map(presentLocality);
  }

  /** Ближайший населённый пункт к GPS (до 30 км) — подставить «Откуда». */
  @Get('localities/nearest')
  async nearest(@Query() p: LatLngDto) {
    const l = await this.localities.nearest(p);
    return { locality: l ? presentLocality(l) : null };
  }

  @Get('regions')
  async regions() {
    return (await this.localities.regions()).map((r) => ({ id: r.id, name_ru: r.nameRu, name_ky: r.nameKy }));
  }
}
