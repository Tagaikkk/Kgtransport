import { IsIn, IsString } from 'class-validator';

export class PresignUploadDto {
  @IsIn(['avatar', 'vehicle_photo', 'document'])
  purpose: 'avatar' | 'vehicle_photo' | 'document';

  @IsString()
  @IsIn(['image/jpeg', 'image/png', 'image/webp', 'application/pdf'])
  content_type: string;
}
