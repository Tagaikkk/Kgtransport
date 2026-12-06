import { Body, Controller, Get, HttpCode, Patch, Put } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { AuthUser, CurrentUser } from '../../../shared/auth/auth.decorators';
import { RequestLocale } from '../../../shared/http/request-context';
import { Locale } from '../../../shared/i18n/locale';
import { ProfileService } from '../application/profile.service';
import { SwitchRoleDto, UpdateDeviceDto, UpdateMeDto } from './me.dto';
import { presentProfile } from './profile.presenter';

@ApiTags('profile')
@ApiBearerAuth()
@Controller('me')
export class MeController {
  constructor(private readonly profiles: ProfileService) {}

  @Get()
  async me(@CurrentUser() u: AuthUser, @RequestLocale() locale: Locale) {
    return presentProfile(await this.profiles.getProfile(u.id), locale);
  }

  @Patch()
  async update(@CurrentUser() u: AuthUser, @Body() dto: UpdateMeDto, @RequestLocale() locale: Locale) {
    const p = await this.profiles.updateProfile(u.id, { fullName: dto.full_name, locale: dto.locale, avatarKey: dto.avatar_key });
    return presentProfile(p, locale);
  }

  @Put('role')
  async switchRole(@CurrentUser() u: AuthUser, @Body() dto: SwitchRoleDto, @RequestLocale() locale: Locale) {
    return presentProfile(await this.profiles.switchRole(u.id, dto.active_role), locale);
  }

  @Put('device')
  @HttpCode(204)
  async device(@CurrentUser() u: AuthUser, @Body() dto: UpdateDeviceDto): Promise<void> {
    await this.profiles.updateDevice(u.sessionId, { fcmToken: dto.fcm_token, appVersion: dto.app_version });
  }
}
