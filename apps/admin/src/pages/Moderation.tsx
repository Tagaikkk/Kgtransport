import { useState } from 'react';
import { api } from '../api';
import { DOC_LABEL, dateTime, phone } from '../format';
import { go } from '../router';
import { ActionButton, Badge, Empty, ErrorBox, Spinner, Thumb, useLoad } from '../ui/kit';

interface QueueItem { kind: 'driver' | 'vehicle'; id: string; user: { id: string; phone: string; full_name: string | null }; submitted_at: string; plate_number: string | null; category_code: string | null }
interface Doc { id: string; type: string; status: string; url?: string; rejection_reason: string | null; created_at: string }

export function Moderation() {
  const { data, error, reload } = useLoad(() => api<QueueItem[]>('/admin/verification/queue'), []);
  return (
    <>
      <div className="head">
        <div><h1>Модерация</h1><div className="muted">Сначала самые давние заявки</div></div>
        <button className="btn" onClick={reload}>Обновить</button>
      </div>
      <ErrorBox error={error} />
      <div className="card" style={{ padding: 8 }}>
        {!data ? !error && <Spinner /> : data.length === 0 ? <Empty>Очередь пуста — все проверены 🎉</Empty> : (
          <table>
            <thead><tr><th>Объект</th><th>Пользователь</th><th>Телефон</th><th>Отправлено</th></tr></thead>
            <tbody>
              {data.map((q) => (
                <tr key={q.kind + q.id} className="click" onClick={() => go(`/moderation/${q.kind}/${q.id}`)}>
                  <td>{q.kind === 'driver' ? <Badge>Водитель</Badge> : <><Badge status="info">Машина</Badge> <span className="mono">{q.plate_number}</span> <span className="muted">{q.category_code}</span></>}</td>
                  <td>{q.user.full_name ?? <span className="muted">без имени</span>}</td>
                  <td className="mono">{phone(q.user.phone)}</td>
                  <td>{dateTime(q.submitted_at)}</td>
                </tr>
              ))}
            </tbody>
          </table>
        )}
      </div>
    </>
  );
}

interface DriverCase { user: { id: string; phone: string; full_name: string | null }; status: string; rejection_reason: string | null; license: { number: string | null; categories: string | null; expires_at: string | null }; submitted_at: string | null; documents: Doc[] }
interface VehicleCase { user: { id: string; phone: string; full_name: string | null }; vehicle: { id: string; category_code: string; make: string; model: string; year: number | null; color: string | null; plate_number: string; specs: Record<string, number | null>; status: string; rejection_reason: string | null }; photos: { id: string; url: string; kind: string }[]; documents: Doc[] }

const SPEC_LABEL: Record<string, string> = { seats: 'Мест', payload_kg: 'Грузоподъёмность, кг', cargo_volume_m3: 'Объём кузова, м³', lift_capacity_t: 'Грузоподъёмность стрелы, т', boom_reach_m: 'Вылет стрелы, м', bucket_volume_m3: 'Объём ковша, м³' };

export function ModerationCase({ kind, id }: { kind: string; id: string }) {
  const path = kind === 'driver' ? `/admin/verification/drivers/${id}` : `/admin/verification/vehicles/${id}`;
  const { data, error } = useLoad(() => api<DriverCase | VehicleCase>(path), [path]);
  const [selected, setSelected] = useState<string[]>([]);
  const [reason, setReason] = useState('');
  const [actionError, setActionError] = useState<unknown>(null);
  const base = kind === 'driver' ? `/admin/verification/drivers/${id}` : `/admin/verification/vehicles/${id}`;
  const done = () => go('/moderation');

  const toggle = (docId: string) => setSelected((s) => (s.includes(docId) ? s.filter((x) => x !== docId) : [...s, docId]));
  const pending = data?.documents.filter((d) => d.status === 'pending') ?? [];

  return (
    <>
      <a className="back" href="#/moderation">← Очередь</a>
      <ErrorBox error={error} />
      {!data ? !error && <Spinner /> : (
        <div className="grid" style={{ gap: 18 }}>
          <div className="head">
            <div>
              <h1>{'vehicle' in data ? `${data.vehicle.make} ${data.vehicle.model}` : data.user.full_name ?? 'Водитель'}</h1>
              <div className="muted">{phone(data.user.phone)} · <a href={`#/users/${data.user.id}`}>карточка пользователя</a></div>
            </div>
            <Badge status={'vehicle' in data ? data.vehicle.status : data.status} />
          </div>

          <div className="card">
            {'vehicle' in data ? (
              <dl className="kv">
                <dt>Госномер</dt><dd className="mono">{data.vehicle.plate_number}</dd>
                <dt>Категория</dt><dd>{data.vehicle.category_code}</dd>
                <dt>Год / цвет</dt><dd>{data.vehicle.year ?? '—'} / {data.vehicle.color ?? '—'}</dd>
                {Object.entries(data.vehicle.specs).filter(([, v]) => v !== null).map(([k, v]) => <Fragment2 key={k} k={SPEC_LABEL[k] ?? k} v={String(v)} />)}
              </dl>
            ) : (
              <dl className="kv">
                <dt>Номер ВУ</dt><dd className="mono">{data.license.number ?? '—'}</dd>
                <dt>Категории</dt><dd>{data.license.categories ?? '—'}</dd>
                <dt>Действует до</dt><dd>{data.license.expires_at ?? '—'}</dd>
                <dt>Отправлено</dt><dd>{dateTime(data.submitted_at)}</dd>
              </dl>
            )}
          </div>

          {'photos' in data && data.photos.length > 0 && (
            <div className="card">
              <h2>Фото машины</h2>
              <div className="docs">
                {data.photos.map((p) => (
                  <a key={p.id} className="doc" href={p.url} target="_blank" rel="noreferrer">
                    <Thumb url={p.url} />
                    <div className="meta">{p.kind}</div>
                  </a>
                ))}
              </div>
            </div>
          )}

          <div className="card">
            <h2>Документы</h2>
            <div className="muted" style={{ marginBottom: 12 }}>Отметьте документы, которые нужно переснять, — остальные будут одобрены.</div>
            <div className="docs">
              {data.documents.map((d) => (
                <div key={d.id} className={`doc ${selected.includes(d.id) ? 'selected' : ''}`}>
                  <a href={d.url} target="_blank" rel="noreferrer"><Thumb url={d.url} /></a>
                  <div className="meta">
                    <b>{DOC_LABEL[d.type] ?? d.type}</b>
                    <div className="row"><Badge status={d.status} /><span className="spacer" />
                      {d.status === 'pending' && (
                        <label className="row" style={{ gap: 6, fontWeight: 500 }}>
                          <input type="checkbox" checked={selected.includes(d.id)} onChange={() => toggle(d.id)} /> переснять
                        </label>
                      )}
                    </div>
                    {d.rejection_reason && <div className="muted">{d.rejection_reason}</div>}
                  </div>
                </div>
              ))}
            </div>
          </div>

          {pending.length > 0 || ('vehicle' in data ? data.vehicle.status : data.status) === 'pending' ? (
            <div className="card">
              <h2>Решение</h2>
              <ErrorBox error={actionError} />
              <div className="row" style={{ marginTop: 8 }}>
                <input style={{ flex: 1, minWidth: 260 }} placeholder="Причина отказа — её увидит водитель" value={reason} onChange={(e) => setReason(e.target.value)} />
                <ActionButton className="danger" onError={setActionError} disabled={reason.trim().length < 3}
                  onClick={async () => { await api(`${base}/reject`, { method: 'POST', body: { reason: reason.trim(), document_ids: selected.length ? selected : undefined } }); done(); }}>
                  Отклонить{selected.length ? ` (${selected.length} док.)` : ''}
                </ActionButton>
                <ActionButton className="ok" onError={setActionError} disabled={selected.length > 0}
                  onClick={async () => { await api(`${base}/approve`, { method: 'POST' }); done(); }}>
                  Одобрить
                </ActionButton>
              </div>
            </div>
          ) : null}
        </div>
      )}
    </>
  );
}

const Fragment2 = ({ k, v }: { k: string; v: string }) => <><dt>{k}</dt><dd>{v}</dd></>;
