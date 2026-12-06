import { useState } from 'react';
import { api } from '../api';
import { dateTime, MODULE_LABEL, phone, som } from '../format';
import { Badge, Empty, ErrorBox, Spinner, useLoad } from '../ui/kit';

interface Deal { id: string; status: string; at: string; price: number; title: string; customer_phone?: string; provider_phone?: string | null; seats_taken?: number; seats_total?: number; offers?: string }

export function Deals() {
  const [module, setModule] = useState<'intercity' | 'cargo' | 'special'>('intercity');
  const { data, error } = useLoad(() => api<Deal[]>('/admin/deals', { query: { module, limit: 100 } }), [module]);
  return (
    <>
      <div className="head">
        <div><h1>Сделки</h1><div className="muted">Последние 100 по разделу</div></div>
        <div className="tabs">
          {(['intercity', 'cargo', 'special'] as const).map((m) => (
            <button key={m} className={m === module ? 'on' : ''} onClick={() => setModule(m)}>{MODULE_LABEL[m]}</button>
          ))}
        </div>
      </div>
      <ErrorBox error={error} />
      <div className="card" style={{ padding: 8 }}>
        {!data ? !error && <Spinner /> : data.length === 0 ? <Empty>Пока пусто</Empty> : (
          <table>
            <thead><tr>
              <th>{module === 'intercity' ? 'Маршрут' : module === 'cargo' ? 'Откуда → куда' : 'Техника · адрес'}</th>
              <th>Статус</th><th>{module === 'intercity' ? 'Отправление' : 'Когда'}</th>
              {module !== 'intercity' && <th>Заказчик</th>}<th>{module === 'special' ? 'Владелец' : 'Водитель'}</th>
              <th className="num">{module === 'intercity' ? 'Мест' : module === 'cargo' ? 'Офферов' : ''}</th>
              <th className="num">{module === 'intercity' ? 'Цена места' : 'Цена'}</th>
            </tr></thead>
            <tbody>
              {data.map((d) => (
                <tr key={d.id}>
                  <td>{d.title}</td><td><Badge status={d.status} /></td><td>{dateTime(d.at)}</td>
                  {module !== 'intercity' && <td className="mono">{phone(d.customer_phone)}</td>}
                  <td className="mono">{phone(d.provider_phone)}</td>
                  <td className="num">{module === 'intercity' ? `${d.seats_taken}/${d.seats_total}` : module === 'cargo' ? d.offers : ''}</td>
                  <td className="num">{som(d.price)}</td>
                </tr>
              ))}
            </tbody>
          </table>
        )}
      </div>
    </>
  );
}
