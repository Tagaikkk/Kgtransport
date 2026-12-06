import { Body, Controller, HttpCode, Post } from '@nestjs/common';
import { ApiTags } from '@nestjs/swagger';
import { AuthUser, CurrentUser, Public } from '../../../shared/auth/auth.decorators';
import { ClientIp, RequestLocale } from '../../../shared/http/request-context';
import { Locale } from '../../../shared/i18n/locale';
import { ProfileService } from '../../users/application/profile.service';
import { presentProfile } from '../../users/presentation/profile.presenter';
import { AuthService, IssuedTokens } from '../application/auth.service';
import { RefreshDto, RequestOtpDto, VerifyOtpDto } from './auth.dto';

const presentTokens = (t: IssuedTokens) => ({
  access_token: t.accessToken,
  refresh_token: t.refreshToken,
  token_type: 'Bearer',
  expires_in: t.expiresIn,
});

@ApiTags('auth')
@Controller('auth')
export class AuthController {
  constructor(
    private readonly auth: AuthService,
    private readonly profiles: ProfileService,
  ) {}

  @Public()
  @Post('otp/request')
  @HttpCode(200)
  requestOtp(@Body() dto: RequestOtpDto, @ClientIp() ip: string, @RequestLocale() locale: Locale) {
    return this.auth.requestOtp(dto.phone, dto.channel ?? 'whatsapp', { ip, locale });
  }

  @Public()
  @Post('otp/verify')
  @HttpCode(200)
  async verifyOtp(@Body() dto: VerifyOtpDto, @RequestLocale() locale: Locale) {
    const { device } = dto;
    const res = await this.auth.verifyOtp(
      dto.phone,
      dto.code,
      { deviceId: device.device_id, platform: device.platform, appVersion: device.app_version, fcmToken: device.fcm_token },
      { locale },
    );
    const profile = await this.profiles.getProfile(res.userId);
    return { ...presentTokens(res.tokens), is_new: res.isNew, user: presentProfile(profile, locale) };
  }

  @Public()
  @Post('refresh')
  @HttpCode(200)
  async refresh(@Body() dto: RefreshDto) {
    return presentTokens(await this.auth.refresh(dto.refresh_token));
  }

  @Post('logout')
  @HttpCode(204)
  async logout(@CurrentUser() u: AuthUser): Promise<void> {
    await this.auth.logout(u.sessionId);
  }
}
