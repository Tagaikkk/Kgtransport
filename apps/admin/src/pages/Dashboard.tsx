import { Admin, api, can } from '../api';
import { som } from '../format';
import { ErrorBox, Spinner, useLoad } from '../ui/kit';

type Stats = Record<string, number>;

export function Dashboard({ admin }: { admin: Admin }) {
  const finance = can(admin, 'finance');
  const { data, error } = useLoad(async () => ({
    stats: await api<Stats>('/admin/stats'),
    money: finance ? await api<Stats>('/admin/finance/summary') : null,
  }), []);

  return (
    <>
      <div className="head">
        <div>
          <h1>Обзор</h1>
          <div className="muted">Состояние платформы сейчас</div>
        </div>
        {data && data.stats.moderation_queue > 0 && can(admin, 'moderator') && (
          <a className="btn primary" href="#/moderation">На проверке: {data.stats.moderation_queue} →</a>
        )}
      </div>
      <ErrorBox error={error} />
      {!data ? !error && <Spinner /> : (
        <div className="grid" style={{ gap: 22 }}>
          <div className="grid g4">
            <Stat accent label="Пользователи" value={data.stats.users} hint={`+${data.stats.users_new_24h} за сутки`} />
            <Stat label="Водители одобрены" value={data.stats.drivers_approved} hint={`${data.stats.drivers_online} на линии`} />
            <Stat label="Ждут модерации" value={data.stats.moderation_queue} hint="водители и машины" />
            <Stat label="Брони за сутки" value={data.stats.bookings_24h} hint="межгород" />
          </div>
          <div className="grid g3">
            <Stat label="Поездки открыты" value={data.stats.trips_open} hint="межгород, впереди" />
            <Stat label="Грузы: поиск / в работе" value={`${data.stats.cargo_searching} / ${data.stats.cargo_active}`} hint="аукцион" />
            <Stat label="Спецтехника на карте" value={data.stats.listings_published} hint={`${data.stats.listings_free} свободны`} />
          </div>
          {data.money && (
            <>
              <h2 style={{ margin: '8px 0 0' }}>Касса</h2>
              <div className="grid g3">
                <Stat label="Выручка платформы" value={som(data.money.platform_revenue)} hint="комиссии + смены за всё время" />
                <Stat label="Сегодня" value={som(data.money.commissions_today + data.money.shifts_today)} hint={`комиссии ${som(data.money.commissions_today)} · смены ${som(data.money.shifts_today)}`} />
                <Stat label="Пополнения сегодня" value={som(data.money.topups_today)} hint={`на балансах водителей ${som(data.money.user_balances)}`} />
              </div>
            </>
          )}
        </div>
      )}
    </>
  );
}

function Stat(p: { label: string; value: string | number; hint?: string; accent?: boolean }) {
  return (
    <div className={`card stat ${p.accent ? 'accent' : ''}`}>
      <div className="label">{p.label}</div>
      <div className="value">{p.value}</div>
      {p.hint && <div className="hint">{p.hint}</div>}
    </div>
  );
}
