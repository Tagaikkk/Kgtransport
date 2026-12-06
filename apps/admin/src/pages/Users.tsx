import { useState } from 'react';
import { Admin, api, can } from '../api';
import { dateTime, MODULE_LABEL, phone, som, STATUS_LABEL, TX_LABEL } from '../format';
import { go } from '../router';
import { ActionButton, Badge, Empty, ErrorBox, Spinner, useLoad } from '../ui/kit';

interface UserRow { id: string; phone: string; full_name: string | null; active_role: string; is_blocked: boolean; created_at: string; driver_status: string | null; driver_rating: number | null; balance: number }

export function Users() {
  const [q, setQ] = useState('');
  const [query, setQuery] = useState('');
  const { data, error } = useLoad(() => api<UserRow[]>('/admin/users', { query: { q: query, limit: 100 } }), [query]);
  return (
    <>
      <div className="head">
        <div><h1>Пользователи</h1><div className="muted">Поиск по телефону или имени</div></div>
        <form className="row" onSubmit={(e) => { e.preventDefault(); setQuery(q); }}>
          <input placeholder="700 123 456 или Айбек" value={q} onChange={(e) => setQ(e.target.value)} style={{ width: 260 }} />
          <button className="btn primary">Найти</button>
        </form>
      </div>
      <ErrorBox error={error} />
      <div className="card" style={{ padding: 8 }}>
        {!data ? !error && <Spinner /> : data.length === 0 ? <Empty>Никого не нашли</Empty> : (
          <table>
            <thead><tr><th>Телефон</th><th>Имя</th><th>Режим</th><th>Водитель</th><th className="num">Баланс</th><th>С нами с</th></tr></thead>
            <tbody>
              {data.map((u) => (
                <tr key={u.id} className="click" onClick={() => go(`/users/${u.id}`)}>
                  <td className="mono">{phone(u.phone)} {u.is_blocked && <Badge status="blocked">заблокирован</Badge>}</td>
                  <td>{u.full_name ?? <span className="muted">—</span>}</td>
                  <td>{u.active_role === 'driver' ? 'водитель' : 'пассажир'}</td>
                  <td>{u.driver_status ? <Badge status={u.driver_status} /> : <span className="muted">—</span>}{u.driver_rating ? ` ★ ${u.driver_rating}` : ''}</td>
                  <td className="num">{som(u.balance)}</td>
                  <td>{dateTime(u.created_at)}</td>
                </tr>
              ))}
            </tbody>
          </table>
        )}
      </div>
    </>
  );
}

interface UserDetail extends UserRow {
  locale: string; client_rating: number | null; client_rating_count: number; driver_rating_count: number | null; completed_count: number | null;
  license_number: string | null; license_expires_at: string | null;
  vehicles: { id: string; category_code: string; make: string; model: string; plate_number: string; verification_status: string; is_archived: boolean }[];
  ledger: { id: number; amount: number; balance_after: number; type: string; module: string | null; description: string | null; created_at: string }[];
  shifts: { module: string; ends_at: string }[];
}

export function UserCard({ id, admin }: { id: string; admin: Admin }) {
  const { data, error, reload } = useLoad(() => api<UserDetail>(`/admin/users/${id}`), [id]);
  const [reason, setReason] = useState('');
  const [amount, setAmount] = useState('');
  const [actionError, setActionError] = useState<unknown>(null);

  return (
    <>
      <a className="back" href="#/users">← Пользователи</a>
      <ErrorBox error={error} />
      {!data ? !error && <Spinner /> : (
        <div className="grid" style={{ gap: 18 }}>
          <div className="head">
            <div>
              <h1>{data.full_name ?? 'Без имени'}</h1>
              <div className="muted mono">{phone(data.phone)} · язык {data.locale} · с {dateTime(data.created_at)}</div>
            </div>
            <div className="row">
              {data.is_blocked ? <Badge status="blocked">заблокирован</Badge> : <Badge status="approved">активен</Badge>}
              {data.driver_status && <Badge status={data.driver_status}>водитель: {STATUS_LABEL[data.driver_status] ?? data.driver_status}</Badge>}
            </div>
          </div>

          <div className="grid g3">
            <div className="card stat accent"><div className="label">Баланс</div><div className="value">{som(data.balance)}</div>
              <div className="hint">{data.shifts.length ? data.shifts.map((s) => `${MODULE_LABEL[s.module]} до ${dateTime(s.ends_at)}`).join(', ') : 'смен нет'}</div></div>
            <div className="card stat"><div className="label">Рейтинг водителя</div><div className="value">{data.driver_rating ?? '—'}</div><div className="hint">{data.driver_rating_count ?? 0} отзывов · {data.completed_count ?? 0} сделок</div></div>
            <div className="card stat"><div className="label">Рейтинг как клиента</div><div className="value">{data.client_rating ?? '—'}</div><div className="hint">{data.client_rating_count} отзывов</div></div>
          </div>

          {data.vehicles.length > 0 && (
            <div className="card" style={{ padding: 8 }}>
              <h2 style={{ padding: '10px 10px 0' }}>Гараж</h2>
              <table>
                <tbody>
                  {data.vehicles.map((v) => (
                    <tr key={v.id} className="click" onClick={() => go(`/moderation/vehicle/${v.id}`)}>
                      <td>{v.make} {v.model}</td><td className="mono">{v.plate_number}</td><td>{v.category_code}</td>
                      <td><Badge status={v.verification_status} />{v.is_archived && <span className="muted"> · в архиве</span>}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )}

          <ErrorBox error={actionError} />
          <div className="grid g2">
            {can(admin, 'support') && (
              <div className="card">
                <h2>{data.is_blocked ? 'Разблокировать' : 'Заблокировать'}</h2>
                <div className="row">
                  <input style={{ flex: 1 }} placeholder="Причина (в журнал аудита)" value={reason} onChange={(e) => setReason(e.target.value)} />
                  <ActionButton className={data.is_blocked ? 'ok' : 'danger'} onError={setActionError}
                    confirm={data.is_blocked ? undefined : 'Заблокировать пользователя? Все его сессии завершатся.'}
                    onClick={async () => { await api(`/admin/users/${id}/${data.is_blocked ? 'unblock' : 'block'}`, { method: 'POST', body: { reason: reason.trim() || undefined } }); setReason(''); reload(); }}>
                    {data.is_blocked ? 'Разблокировать' : 'Заблокировать'}
                  </ActionButton>
                </div>
              </div>
            )}
            {can(admin, 'finance') && (
              <div className="card">
                <h2>Корректировка баланса</h2>
                <div className="row">
                  <input style={{ width: 130 }} placeholder="± сом" value={amount} onChange={(e) => setAmount(e.target.value)} inputMode="decimal" />
                  <input style={{ flex: 1 }} placeholder="Основание" value={reason} onChange={(e) => setReason(e.target.value)} />
                  <ActionButton className="primary" onError={setActionError} disabled={!Number(amount) || reason.trim().length < 3}
                    onClick={async () => { await api(`/admin/users/${id}/wallet/adjust`, { method: 'POST', body: { amount: Math.round(Number(amount.replace(',', '.')) * 100), reason: reason.trim() } }); setAmount(''); setReason(''); reload(); }}>
                    Провести
                  </ActionButton>
                </div>
              </div>
            )}
          </div>

          <div className="card" style={{ padding: 8 }}>
            <h2 style={{ padding: '10px 10px 0' }}>Движение по кошельку</h2>
            {data.ledger.length === 0 ? <Empty>Операций нет</Empty> : (
              <table>
                <thead><tr><th>Дата</th><th>Операция</th><th>Раздел</th><th>Описание</th><th className="num">Сумма</th><th className="num">Остаток</th></tr></thead>
                <tbody>
                  {data.ledger.map((l) => (
                    <tr key={l.id}>
                      <td>{dateTime(l.created_at)}</td><td>{TX_LABEL[l.type] ?? l.type}</td><td>{l.module ? MODULE_LABEL[l.module] : '—'}</td>
                      <td className="muted">{l.description}</td>
                      <td className={`num ${l.amount > 0 ? 'plus' : 'minus'}`}>{l.amount > 0 ? '+' : ''}{som(l.amount)}</td>
                      <td className="num">{som(l.balance_after)}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            )}
          </div>
        </div>
      )}
    </>
  );
}
