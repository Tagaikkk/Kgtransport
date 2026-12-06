import { Body, Controller, Post } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { RateLimiter } from '../../infrastructure/redis/rate-limiter';
import { StorageService, UPLOAD_RULES } from '../../infrastructure/storage/storage.service';
import { AuthUser, CurrentUser } from '../../shared/auth/auth.decorators';
import { AppError } from '../../shared/errors/app-error';
import { PresignUploadDto } from './uploads.dto';

/**
 * Клиент: 1) POST /uploads/presign → 2) multipart POST файла на upload.url с upload.fields
 * → 3) передаёт file_key в нужный эндпоинт (аватар, фото машины, документ).
 */
@ApiTags('uploads')
@ApiBearerAuth()
@Controller('uploads')
export class UploadsController {
  constructor(
    private readonly storage: StorageService,
    private readonly rateLimiter: RateLimiter,
  ) {}

  @Post('presign')
  async presign(@CurrentUser() u: AuthUser, @Body() dto: PresignUploadDto) {
    if (!UPLOAD_RULES[dto.purpose].contentTypes.includes(dto.content_type)) throw new AppError('UNSUPPORTED_FILE_TYPE', 422);
    const limit = await this.rateLimiter.hit(`uploads:${u.id}`, 100, 3600);
    if (!limit.allowed) throw new AppError('TOO_MANY_REQUESTS', 429, { details: { retry_after: limit.retryAfter } });

    const up = await this.storage.createUpload({ purpose: dto.purpose, ownerId: u.id, contentType: dto.content_type });
    return {
      file_key: up.fileKey,
      upload: { method: 'POST', url: up.url, fields: up.fields },
      max_bytes: up.maxBytes,
      expires_in: up.expiresIn,
    };
  }
}
