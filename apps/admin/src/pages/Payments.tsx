import { useState } from 'react';
import { api } from '../api';
import { dateTime, phone, som } from '../format';
import { go } from '../router';
import { Badge, Empty, ErrorBox, Spinner, useLoad } from '../ui/kit';

interface Payment { id: string; provider: string; amount: number; status: string; failure_reason: string | null; created_at: string; paid_at: string | null; user: { id: string; phone: string } }

const FILTERS = [['', 'Все'], ['succeeded', 'Оплачены'], ['pending', 'Ожидают'], ['failed', 'Ошибки']] as const;

export function Payments() {
  const [status, setStatus] = useState('');
  const { data, error } = useLoad(() => api<Payment[]>('/admin/payments', { query: { status, limit: 200 } }), [status]);
  return (
    <>
      <div className="head">
        <div><h1>Платежи</h1><div className="muted">Пополнения кошельков через агрегаторы</div></div>
        <div className="tabs">{FILTERS.map(([v, l]) => <button key={v} className={v === status ? 'on' : ''} onClick={() => setStatus(v)}>{l}</button>)}</div>
      </div>
      <ErrorBox error={error} />
      <div className="card" style={{ padding: 8 }}>
        {!data ? !error && <Spinner /> : data.length === 0 ? <Empty>Платежей нет</Empty> : (
          <table>
            <thead><tr><th>Создан</th><th>Пользователь</th><th>Провайдер</th><th>Статус</th><th>Оплачен</th><th className="num">Сумма</th></tr></thead>
            <tbody>
              {data.map((p) => (
                <tr key={p.id} className="click" onClick={() => go(`/users/${p.user.id}`)}>
                  <td>{dateTime(p.created_at)}</td><td className="mono">{phone(p.user.phone)}</td><td>{p.provider}</td>
                  <td><Badge status={p.status} />{p.failure_reason && <span className="muted"> {p.failure_reason}</span>}</td>
                  <td>{dateTime(p.paid_at)}</td><td className="num">{som(p.amount)}</td>
                </tr>
              ))}
            </tbody>
          </table>
        )}
      </div>
    </>
  );
}
