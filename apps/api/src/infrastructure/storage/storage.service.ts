/**
 * Порт файлового хранилища. Клиент грузит файл напрямую в S3 по presigned POST
 * (лимит размера и Content-Type зашиты в политику), API получает только file_key.
 */
export type UploadPurpose = 'avatar' | 'vehicle_photo' | 'document';

export const UPLOAD_RULES: Record<UploadPurpose, { maxBytes: number; contentTypes: string[]; private: boolean }> = {
  avatar: { maxBytes: 5 * 1024 * 1024, contentTypes: ['image/jpeg', 'image/png', 'image/webp'], private: false },
  vehicle_photo: { maxBytes: 10 * 1024 * 1024, contentTypes: ['image/jpeg', 'image/png', 'image/webp'], private: false },
  document: { maxBytes: 10 * 1024 * 1024, contentTypes: ['image/jpeg', 'image/png', 'image/webp', 'application/pdf'], private: true },
};

const EXT: Record<string, string> = { 'image/jpeg': 'jpg', 'image/png': 'png', 'image/webp': 'webp', 'application/pdf': 'pdf' };
const UUID = '[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}';
const KEY_RE = new RegExp(`^(avatar|vehicle_photo|document)/(${UUID})/${UUID}\\.(jpg|png|webp|pdf)$`);

export function buildFileKey(purpose: UploadPurpose, ownerId: string, fileId: string, contentType: string): string {
  return `${purpose}/${ownerId}/${fileId}.${EXT[contentType]}`;
}

/** Ключ создан этим пользователем и для этой цели — чужие файлы привязать нельзя. */
export function isOwnedFileKey(fileKey: string, purpose: UploadPurpose, ownerId: string): boolean {
  const m = KEY_RE.exec(fileKey);
  return !!m && m[1] === purpose && m[2] === ownerId;
}

export function purposeOfKey(fileKey: string): UploadPurpose | null {
  const m = KEY_RE.exec(fileKey);
  return m ? (m[1] as UploadPurpose) : null;
}

export interface PresignedUpload {
  url: string;
  fields: Record<string, string>;
  fileKey: string;
  expiresIn: number;
  maxBytes: number;
}

export abstract class StorageService {
  abstract createUpload(params: { purpose: UploadPurpose; ownerId: string; contentType: string }): Promise<PresignedUpload>;
  abstract exists(fileKey: string): Promise<boolean>;
  abstract publicUrl(fileKey: string): string;
  /** Временная ссылка на приватный файл (документы для модератора). */
  abstract signedUrl(fileKey: string, ttlSec?: number): Promise<string>;
}
