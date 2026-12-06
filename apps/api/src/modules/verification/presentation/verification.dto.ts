import { Transform } from 'class-transformer';
import { ArrayMaxSize, IsArray, IsDateString, IsIn, IsOptional, IsString, IsUUID, Length, Matches, MaxLength } from 'class-validator';
import { documentType, DocumentType } from '../../../infrastructure/db/schema';

const upperTrim = ({ value }: { value: unknown }) => (typeof value === 'string' ? value.trim().toUpperCase() : value);

export class AddDocumentDto {
  @IsIn(documentType.enumValues)
  type: DocumentType;

  @IsString() @MaxLength(200)
  file_key: string;

  /** Обязателен для техпаспорта (vehicle_reg_*), запрещён для документов водителя */
  @IsOptional() @IsUUID()
  vehicle_id?: string;
}

export class SubmitVerificationDto {
  @IsOptional() @Transform(upperTrim) @IsString() @Length(5, 32)
  license_number?: string;

  /** Категории ВУ: "B,C,CE" */
  @IsOptional() @Transform(upperTrim) @Matches(/^(A1?|B1?|BE|C1?|C1?E|D1?|D1?E|M|TM|TB)(,(A1?|B1?|BE|C1?|C1?E|D1?|D1?E|M|TM|TB))*$/)
  license_categories?: string;

  /** YYYY-MM-DD */
  @IsOptional() @IsDateString({ strict: true }) @Matches(/^\d{4}-\d{2}-\d{2}$/)
  license_expires_at?: string;

  /** Какие машины отправить; не указано — все черновики/отклонённые */
  @IsOptional() @IsArray() @ArrayMaxSize(20) @IsUUID('all', { each: true })
  vehicle_ids?: string[];
}

export class RejectDto {
  @IsString() @Length(3, 500)
  reason: string;

  /** Какие документы перезагрузить; не указано — все документы на проверке */
  @IsOptional() @IsArray() @ArrayMaxSize(20) @IsUUID('all', { each: true })
  document_ids?: string[];
}
