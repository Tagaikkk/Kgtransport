import { Inject, Injectable } from '@nestjs/common';
import { sql } from 'drizzle-orm';
import { DB, Db, DbOrTx } from '../../../infrastructure/db/db.module';

/**
 * Лента in-app уведомлений. type — ключ шаблона, тексты рисует клиент на языке пользователя
 * (push через FCM — следующий шаг: тот же type + payload).
 */
export type NotificationType =
  | 'intercity.booking_requested' | 'intercity.booking_confirmed' | 'intercity.booking_rejected'
  | 'intercity.booking_cancelled' | 'intercity.trip_cancelled' | 'intercity.trip_started' | 'intercity.trip_completed'
  | 'cargo.offer_received' | 'cargo.offer_accepted' | 'cargo.order_cancelled' | 'cargo.status_changed'
  | 'special.request_received' | 'special.request_accepted' | 'special.request_rejected' | 'special.request_cancelled'
  | 'special.status_changed'
  | 'wallet.topup_succeeded';

export interface Notification {
  id: number;
  type: NotificationType;
  payload: Record<string, unknown>;
  readAt: Date | null;
  createdAt: Date;
}

@Injectable()
export class NotificationsService {
  constructor(@Inject(DB) private readonly db: Db) {}

  /** Вызывается внутри транзакции сделки: уведомление появится только если сделка закоммичена. */
  async notify(tx: DbOrTx, userId: string, type: NotificationType, payload: Record<string, unknown> = {}): Promise<void> {
    await tx.execute(sql`INSERT INTO notifications (user_id, type, payload) VALUES (${userId}, ${type}, ${JSON.stringify(payload)}::jsonb)`);
  }

  async list(userId: string, limit: number): Promise<{ items: Notification[]; unread: number }> {
    const [items, unread] = await Promise.all([
      this.db.execute<{ id: string; type: NotificationType; payload: Record<string, unknown>; read_at: Date | null; created_at: Date }>(sql`
        SELECT id, type, payload, read_at, created_at FROM notifications WHERE user_id = ${userId} ORDER BY id DESC LIMIT ${limit}`),
      this.db.execute<{ n: string }>(sql`SELECT count(*) AS n FROM notifications WHERE user_id = ${userId} AND read_at IS NULL`),
    ]);
    return {
      items: items.rows.map((r) => ({
        id: Number(r.id), type: r.type, payload: r.payload, readAt: r.read_at ? new Date(r.read_at) : null, createdAt: new Date(r.created_at),
      })),
      unread: Number(unread.rows[0].n),
    };
  }

  async markRead(userId: string, upToId: number | null): Promise<void> {
    await this.db.execute(sql`
      UPDATE notifications SET read_at = now()
       WHERE user_id = ${userId} AND read_at IS NULL ${upToId ? sql`AND id <= ${upToId}` : sql``}`);
  }
}
