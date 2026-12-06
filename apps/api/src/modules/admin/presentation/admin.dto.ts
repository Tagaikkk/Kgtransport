import { IsEmail, IsOptional, IsString, Length, Matches, MaxLength } from 'class-validator';

export class AdminLoginDto {
  @IsEmail() @MaxLength(120)
  email: string;

  @IsString() @Length(8, 200)
  password: string;

  @IsOptional() @Matches(/^\d{6}$/)
  totp_code?: string;
}

export class BlockUserDto {
  @IsOptional() @IsString() @Length(3, 500)
  reason?: string;
}
