import { GetObjectCommand, HeadObjectCommand, S3Client } from '@aws-sdk/client-s3';
import { createPresignedPost } from '@aws-sdk/s3-presigned-post';
import { getSignedUrl } from '@aws-sdk/s3-request-presigner';
import { Inject, Injectable } from '@nestjs/common';
import { randomUUID } from 'node:crypto';
import { ENV } from '../../config/config.module';
import { Env } from '../../config/env';
import { buildFileKey, PresignedUpload, purposeOfKey, StorageService, UPLOAD_RULES, UploadPurpose } from './storage.service';

@Injectable()
export class S3StorageService extends StorageService {
  private readonly s3: S3Client;

  constructor(@Inject(ENV) private readonly env: Env) {
    super();
    this.s3 = new S3Client({
      region: env.S3_REGION,
      endpoint: env.S3_ENDPOINT,
      forcePathStyle: env.S3_FORCE_PATH_STYLE,
      credentials: { accessKeyId: env.S3_ACCESS_KEY, secretAccessKey: env.S3_SECRET_KEY },
    });
  }

  private bucketFor(purpose: UploadPurpose): string {
    return UPLOAD_RULES[purpose].private ? this.env.S3_BUCKET_PRIVATE : this.env.S3_BUCKET_PUBLIC;
  }

  async createUpload({ purpose, ownerId, contentType }: { purpose: UploadPurpose; ownerId: string; contentType: string }): Promise<PresignedUpload> {
    const rules = UPLOAD_RULES[purpose];
    const fileKey = buildFileKey(purpose, ownerId, randomUUID(), contentType);
    const expiresIn = 600;
    const { url, fields } = await createPresignedPost(this.s3, {
      Bucket: this.bucketFor(purpose),
      Key: fileKey,
      Conditions: [
        ['content-length-range', 1, rules.maxBytes],
        ['eq', '$Content-Type', contentType],
      ],
      Fields: { 'Content-Type': contentType },
      Expires: expiresIn,
    });
    return { url, fields, fileKey, expiresIn, maxBytes: rules.maxBytes };
  }

  async exists(fileKey: string): Promise<boolean> {
    const purpose = purposeOfKey(fileKey);
    if (!purpose) return false;
    try {
      await this.s3.send(new HeadObjectCommand({ Bucket: this.bucketFor(purpose), Key: fileKey }));
      return true;
    } catch (e) {
      const status = (e as { $metadata?: { httpStatusCode?: number } }).$metadata?.httpStatusCode;
      if (status === 404 || status === 403) return false;
      throw e;
    }
  }

  publicUrl(fileKey: string): string {
    return `${this.env.S3_PUBLIC_BASE_URL.replace(/\/$/, '')}/${fileKey}`;
  }

  async signedUrl(fileKey: string, ttlSec = 300): Promise<string> {
    const purpose = purposeOfKey(fileKey) ?? 'document';
    return getSignedUrl(this.s3, new GetObjectCommand({ Bucket: this.bucketFor(purpose), Key: fileKey }), { expiresIn: ttlSec });
  }
}
