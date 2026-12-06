import { Body, Controller, Get, HttpCode, Post, Query } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import { IsInt, IsOptional, Max, Min } from 'class-validator';
import { AuthUser, CurrentUser } from '../../../shared/auth/auth.decorators';
import { NotificationsService } from '../application/notifications.service';

class ListDto {
  @IsOptional() @Type(() => Number) @IsInt() @Min(1) @Max(100)
  limit?: number;
}

class MarkReadDto {
  /** Пометить прочитанными до id включительно; без поля — все */
  @IsOptional() @IsInt() @Min(1)
  up_to_id?: number;
}

@ApiTags('notifications')
@ApiBearerAuth()
@Controller('me/notifications')
export class NotificationsController {
  constructor(private readonly notifications: NotificationsService) {}

  @Get()
  async list(@CurrentUser() u: AuthUser, @Query() q: ListDto) {
    const { items, unread } = await this.notifications.list(u.id, q.limit ?? 30);
    return {
      unread,
      items: items.map((n) => ({ id: n.id, type: n.type, payload: n.payload, read: n.readAt !== null, created_at: n.createdAt.toISOString() })),
    };
  }

  @Post('read')
  @HttpCode(204)
  async read(@CurrentUser() u: AuthUser, @Body() dto: MarkReadDto): Promise<void> {
    await this.notifications.markRead(u.id, dto.up_to_id ?? null);
  }
}
