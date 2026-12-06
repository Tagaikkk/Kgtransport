/**
 * Drizzle-описание таблиц для типизированных запросов.
 * Источник истины — SQL-миграции в db/migrations (там CHECK, частичные индексы, триггеры).
 * Меняете миграцию → обновите описание здесь; e2e-тесты ловят расхождения.
 */
import {
  bigserial, boolean, date, foreignKey, integer, jsonb, numeric, pgEnum, pgTable, smallint, text, timestamp, unique, uuid, varchar,
} from 'drizzle-orm/pg-core';
import type { AdminRole } from '../../shared/auth/auth.decorators';

export const userRole = pgEnum('user_role', ['client', 'driver']);
export const appLocale = pgEnum('app_locale', ['ru', 'ky']);
export const serviceModule = pgEnum('service_module', ['intercity', 'cargo', 'special']);
export const verificationStatus = pgEnum('verification_status', ['draft', 'pending', 'approved', 'rejected']);
export const documentType = pgEnum('document_type', [
  'driver_license_front', 'driver_license_back', 'vehicle_reg_front', 'vehicle_reg_back', 'selfie_with_license', 'operator_license',
]);

export type UserRole = (typeof userRole.enumValues)[number];
export type ServiceModule = (typeof serviceModule.enumValues)[number];
export type VerificationStatus = (typeof verificationStatus.enumValues)[number];
export type DocumentType = (typeof documentType.enumValues)[number];

const tstz = (name: string) => timestamp(name, { withTimezone: true, mode: 'date' });

export const adminUsers = pgTable('admin_users', {
  id: uuid('id').primaryKey().defaultRandom(),
  email: varchar('email', { length: 120 }).notNull().unique(),
  passwordHash: text('password_hash').notNull(),
  totpSecret: text('totp_secret'),
  role: varchar('role', { length: 16 }).$type<AdminRole>().notNull(),
  isActive: boolean('is_active').notNull().default(true),
  createdAt: tstz('created_at').notNull().defaultNow(),
});

export const adminAuditLog = pgTable('admin_audit_log', {
  id: bigserial('id', { mode: 'number' }).primaryKey(),
  adminId: uuid('admin_id').notNull().references(() => adminUsers.id),
  action: varchar('action', { length: 64 }).notNull(),
  entityType: varchar('entity_type', { length: 32 }).notNull(),
  entityId: uuid('entity_id'),
  payload: jsonb('payload'),
  createdAt: tstz('created_at').notNull().defaultNow(),
});

export const users = pgTable('users', {
  id: uuid('id').primaryKey().defaultRandom(),
  phone: varchar('phone', { length: 13 }).notNull().unique(),
  fullName: varchar('full_name', { length: 120 }),
  avatarKey: text('avatar_key'),
  locale: appLocale('locale').notNull().default('ru'),
  activeRole: userRole('active_role').notNull().default('client'),
  clientRating: numeric('client_rating', { precision: 3, scale: 2, mode: 'number' }),
  clientRatingCount: integer('client_rating_count').notNull().default(0),
  isBlocked: boolean('is_blocked').notNull().default(false),
  createdAt: tstz('created_at').notNull().defaultNow(),
  updatedAt: tstz('updated_at').notNull().defaultNow(),
  deletedAt: tstz('deleted_at'),
});

export const userDevices = pgTable(
  'user_devices',
  {
    id: uuid('id').primaryKey().defaultRandom(),
    userId: uuid('user_id').notNull().references(() => users.id, { onDelete: 'cascade' }),
    deviceId: varchar('device_id', { length: 64 }).notNull(),
    platform: varchar('platform', { length: 10 }).$type<'android' | 'ios'>().notNull(),
    fcmToken: text('fcm_token'),
    appVersion: varchar('app_version', { length: 20 }),
    refreshTokenHash: text('refresh_token_hash').notNull(),
    expiresAt: tstz('expires_at').notNull(),
    revokedAt: tstz('revoked_at'),
    lastSeenAt: tstz('last_seen_at').notNull().defaultNow(),
  },
  (t) => [unique('user_devices_user_id_device_id_key').on(t.userId, t.deviceId)],
);

export const vehicleCategories = pgTable('vehicle_categories', {
  code: varchar('code', { length: 32 }).primaryKey(),
  modules: serviceModule('modules').array().notNull(),
  nameRu: varchar('name_ru', { length: 64 }).notNull(),
  nameKy: varchar('name_ky', { length: 64 }).notNull(),
  icon: varchar('icon', { length: 64 }),
  specSchema: jsonb('spec_schema').$type<{ required?: string[] }>().notNull().default({}),
  sortOrder: smallint('sort_order').notNull().default(0),
  isActive: boolean('is_active').notNull().default(true),
});

export const vehicles = pgTable('vehicles', {
  id: uuid('id').primaryKey().defaultRandom(),
  ownerId: uuid('owner_id').notNull().references(() => users.id, { onDelete: 'cascade' }),
  categoryCode: varchar('category_code', { length: 32 }).notNull().references(() => vehicleCategories.code),
  make: varchar('make', { length: 48 }).notNull(),
  model: varchar('model', { length: 48 }).notNull(),
  year: smallint('year'),
  color: varchar('color', { length: 32 }),
  plateNumber: varchar('plate_number', { length: 16 }).notNull(),
  seats: smallint('seats'),
  payloadKg: integer('payload_kg'),
  cargoVolumeM3: numeric('cargo_volume_m3', { precision: 5, scale: 1, mode: 'number' }),
  liftCapacityT: numeric('lift_capacity_t', { precision: 5, scale: 1, mode: 'number' }),
  boomReachM: numeric('boom_reach_m', { precision: 5, scale: 1, mode: 'number' }),
  bucketVolumeM3: numeric('bucket_volume_m3', { precision: 4, scale: 2, mode: 'number' }),
  specs: jsonb('specs').$type<Record<string, unknown>>().notNull().default({}),
  verificationStatus: verificationStatus('verification_status').notNull().default('draft'),
  rejectionReason: text('rejection_reason'),
  submittedAt: tstz('submitted_at'),
  isArchived: boolean('is_archived').notNull().default(false),
  createdAt: tstz('created_at').notNull().defaultNow(),
  updatedAt: tstz('updated_at').notNull().defaultNow(),
});

export const vehiclePhotos = pgTable('vehicle_photos', {
  id: uuid('id').primaryKey().defaultRandom(),
  vehicleId: uuid('vehicle_id').notNull().references(() => vehicles.id, { onDelete: 'cascade' }),
  fileKey: text('file_key').notNull(),
  kind: varchar('kind', { length: 10 }).$type<VehiclePhotoKind>().notNull().default('other'),
  sortOrder: smallint('sort_order').notNull().default(0),
  createdAt: tstz('created_at').notNull().defaultNow(),
});
export const VEHICLE_PHOTO_KINDS = ['front', 'side', 'back', 'interior', 'other'] as const;
export type VehiclePhotoKind = (typeof VEHICLE_PHOTO_KINDS)[number];

export const driverProfiles = pgTable(
  'driver_profiles',
  {
    userId: uuid('user_id').primaryKey().references(() => users.id, { onDelete: 'cascade' }),
    verificationStatus: verificationStatus('verification_status').notNull().default('draft'),
    rejectionReason: text('rejection_reason'),
    licenseNumber: varchar('license_number', { length: 32 }),
    licenseCategories: varchar('license_categories', { length: 32 }),
    licenseExpiresAt: date('license_expires_at', { mode: 'string' }),
    activeVehicleId: uuid('active_vehicle_id'),
    rating: numeric('rating', { precision: 3, scale: 2, mode: 'number' }),
    ratingCount: integer('rating_count').notNull().default(0),
    completedCount: integer('completed_count').notNull().default(0),
    submittedAt: tstz('submitted_at'),
    verifiedAt: tstz('verified_at'),
    createdAt: tstz('created_at').notNull().defaultNow(),
  },
  (t) => [foreignKey({ columns: [t.activeVehicleId, t.userId], foreignColumns: [vehicles.id, vehicles.ownerId] })],
);

export const verificationDocuments = pgTable('verification_documents', {
  id: uuid('id').primaryKey().defaultRandom(),
  userId: uuid('user_id').notNull().references(() => users.id, { onDelete: 'cascade' }),
  vehicleId: uuid('vehicle_id').references(() => vehicles.id, { onDelete: 'cascade' }),
  type: documentType('type').notNull(),
  fileKey: text('file_key').notNull(),
  status: verificationStatus('status').notNull().default('pending'),
  rejectionReason: text('rejection_reason'),
  reviewedBy: uuid('reviewed_by').references(() => adminUsers.id),
  reviewedAt: tstz('reviewed_at'),
  createdAt: tstz('created_at').notNull().defaultNow(),
});
