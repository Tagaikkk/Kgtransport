import { Body, Controller, Get, HttpCode, Param, ParseUUIDPipe, Post } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { AdminOnly, AuthAdmin, CurrentAdmin, Public } from '../../../shared/auth/auth.decorators';
import { ClientIp } from '../../../shared/http/request-context';
import { AdminAuthService } from '../application/admin-auth.service';
import { AdminLoginDto, BlockUserDto } from './admin.dto';

@ApiTags('admin: auth')
@Controller('admin')
export class AdminController {
  constructor(private readonly auth: AdminAuthService) {}

  @Public()
  @Post('auth/login')
  @HttpCode(200)
  async login(@Body() dto: AdminLoginDto, @ClientIp() ip: string) {
    const res = await this.auth.login(dto.email, dto.password, dto.totp_code, ip);
    return {
      access_token: res.accessToken,
      token_type: 'Bearer',
      expires_in: res.expiresIn,
      admin: { id: res.admin.id, email: res.admin.email, role: res.admin.role },
    };
  }

  @ApiBearerAuth()
  @AdminOnly()
  @Get('me')
  async me(@CurrentAdmin() a: AuthAdmin) {
    const admin = await this.auth.me(a.id);
    return { id: admin.id, email: admin.email, role: admin.role };
  }

  @ApiBearerAuth()
  @AdminOnly('support')
  @Post('users/:id/block')
  @HttpCode(204)
  async block(@CurrentAdmin() a: AuthAdmin, @Param('id', ParseUUIDPipe) id: string, @Body() dto: BlockUserDto): Promise<void> {
    await this.auth.setUserBlocked(a.id, id, true, dto.reason);
  }

  @ApiBearerAuth()
  @AdminOnly('support')
  @Post('users/:id/unblock')
  @HttpCode(204)
  async unblock(@CurrentAdmin() a: AuthAdmin, @Param('id', ParseUUIDPipe) id: string, @Body() dto: BlockUserDto): Promise<void> {
    await this.auth.setUserBlocked(a.id, id, false, dto.reason);
  }
}
