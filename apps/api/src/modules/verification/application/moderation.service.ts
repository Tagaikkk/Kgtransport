import { Injectable } from '@nestjs/common';
import { StorageService } from '../../../infrastructure/storage/storage.service';
import { AppError } from '../../../shared/errors/app-error';
import { VehicleRepository } from '../../garage/domain/vehicle';
import { DriverProfileRepository, UserRepository } from '../../users/domain/user';
import { latestByType, ModerationDecision, QueueItem, VerificationRepository } from '../domain/verification';

@Injectable()
export class ModerationService {
  constructor(
    private readonly repo: VerificationRepository,
    private readonly users: UserRepository,
    private readonly drivers: DriverProfileRepository,
    private readonly vehicles: VehicleRepository,
    private readonly storage: StorageService,
  ) {}

  queue(): Promise<QueueItem[]> {
    return this.repo.queue(200);
  }

  /** Карточка для модератора: актуальные документы со ссылками на 5 минут. */
  async driverCase(userId: string) {
    const [user, profile, docs] = await Promise.all([this.users.findById(userId), this.drivers.find(userId), this.repo.documents(userId)]);
    if (!user || !profile) throw new AppError('NOT_FOUND', 404);
    const current = [...latestByType(docs.filter((d) => d.vehicleId === null)).values()];
    return { user, profile, documents: await this.withUrls(current) };
  }

  async vehicleCase(vehicleId: string) {
    const vehicle = await this.vehicles.findById(vehicleId);
    if (!vehicle) throw new AppError('NOT_FOUND', 404);
    const [user, photos, docs] = await Promise.all([
      this.users.findById(vehicle.ownerId),
      this.vehicles.photos([vehicleId]),
      this.repo.documents(vehicle.ownerId),
    ]);
    const current = [...latestByType(docs.filter((d) => d.vehicleId === vehicleId)).values()];
    return {
      user: user!,
      vehicle,
      photos: photos.map((p) => ({ ...p, url: this.storage.publicUrl(p.fileKey) })),
      documents: await this.withUrls(current),
    };
  }

  decideDriver(adminId: string, userId: string, d: ModerationDecision): Promise<void> {
    return this.repo.decide({ kind: 'driver', userId }, adminId, d);
  }

  decideVehicle(adminId: string, vehicleId: string, d: ModerationDecision): Promise<void> {
    return this.repo.decide({ kind: 'vehicle', vehicleId }, adminId, d);
  }

  private withUrls<T extends { fileKey: string }>(docs: T[]) {
    return Promise.all(docs.map(async (d) => ({ ...d, url: await this.storage.signedUrl(d.fileKey, 300) })));
  }
}
