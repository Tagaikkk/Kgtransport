import { Body, Controller, Delete, Get, HttpCode, Param, ParseUUIDPipe, Patch, Post, Put, Query } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { AuthUser, CurrentUser, Public } from '../../../shared/auth/auth.decorators';
import { RequestLocale } from '../../../shared/http/request-context';
import { Locale } from '../../../shared/i18n/locale';
import { GarageService, VehicleInput } from '../application/garage.service';
import { AddPhotoDto, CategoriesQueryDto, CreateVehicleDto, SetActiveVehicleDto, UpdateVehicleDto } from './garage.dto';
import { presentCategory, presentVehicle } from './garage.presenter';

const toInput = (dto: Partial<CreateVehicleDto>): Partial<VehicleInput> => ({
  ...(dto.category_code !== undefined && { categoryCode: dto.category_code }),
  ...(dto.make !== undefined && { make: dto.make }),
  ...(dto.model !== undefined && { model: dto.model }),
  ...(dto.year !== undefined && { year: dto.year }),
  ...(dto.color !== undefined && { color: dto.color }),
  ...(dto.plate_number !== undefined && { plateNumber: dto.plate_number }),
  ...(dto.specs !== undefined && { specs: { ...dto.specs } }),
  ...(dto.extra_specs !== undefined && { extraSpecs: dto.extra_specs }),
});

@ApiTags('garage')
@Controller()
export class CategoriesController {
  constructor(private readonly garage: GarageService) {}

  /** Публичный справочник: приложение кэширует его до входа. */
  @Public()
  @Get('vehicle-categories')
  async list(@Query() q: CategoriesQueryDto, @RequestLocale() locale: Locale) {
    return (await this.garage.listCategories(q.module)).map((c) => presentCategory(c, locale));
  }
}

@ApiTags('garage')
@ApiBearerAuth()
@Controller('me')
export class GarageController {
  constructor(private readonly garage: GarageService) {}

  private async one(ownerId: string, id: string, locale: Locale) {
    const view = await this.garage.vehicleView(ownerId, id);
    return presentVehicle(view.vehicles[0], view, locale, (k) => this.garage.publicUrl(k));
  }

  @Get('vehicles')
  async list(@CurrentUser() u: AuthUser, @RequestLocale() locale: Locale) {
    const view = await this.garage.garage(u.id);
    return view.vehicles.map((v) => presentVehicle(v, view, locale, (k) => this.garage.publicUrl(k)));
  }

  @Get('vehicles/:id')
  get(@CurrentUser() u: AuthUser, @Param('id', ParseUUIDPipe) id: string, @RequestLocale() locale: Locale) {
    return this.one(u.id, id, locale);
  }

  @Post('vehicles')
  async create(@CurrentUser() u: AuthUser, @Body() dto: CreateVehicleDto, @RequestLocale() locale: Locale) {
    const v = await this.garage.create(u.id, toInput(dto) as VehicleInput);
    return this.one(u.id, v.id, locale);
  }

  @Patch('vehicles/:id')
  async update(@CurrentUser() u: AuthUser, @Param('id', ParseUUIDPipe) id: string, @Body() dto: UpdateVehicleDto, @RequestLocale() locale: Locale) {
    await this.garage.update(u.id, id, toInput(dto));
    return this.one(u.id, id, locale);
  }

  @Delete('vehicles/:id')
  @HttpCode(204)
  async archive(@CurrentUser() u: AuthUser, @Param('id', ParseUUIDPipe) id: string): Promise<void> {
    await this.garage.archive(u.id, id);
  }

  @Post('vehicles/:id/photos')
  async addPhoto(@CurrentUser() u: AuthUser, @Param('id', ParseUUIDPipe) id: string, @Body() dto: AddPhotoDto, @RequestLocale() locale: Locale) {
    await this.garage.addPhoto(u.id, id, dto.file_key, dto.kind ?? 'other');
    return this.one(u.id, id, locale);
  }

  @Delete('vehicles/:id/photos/:photoId')
  @HttpCode(204)
  async deletePhoto(
    @CurrentUser() u: AuthUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Param('photoId', ParseUUIDPipe) photoId: string,
  ): Promise<void> {
    await this.garage.deletePhoto(u.id, id, photoId);
  }

  @Put('active-vehicle')
  @HttpCode(204)
  async setActive(@CurrentUser() u: AuthUser, @Body() dto: SetActiveVehicleDto): Promise<void> {
    await this.garage.setActive(u.id, dto.vehicle_id);
  }
}
