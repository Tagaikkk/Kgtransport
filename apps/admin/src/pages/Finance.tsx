import { useState } from 'react';
import { api } from '../api';
import { MODULE_LABEL, som } from '../format';
import { ActionButton, ErrorBox, Spinner, useLoad } from '../ui/kit';

interface Tariff { id: number; module: string; category_code: string | null; shift_price: number | null; shift_hours: number; commission_percent: number; commission_fixed: number; min_balance_to_work: number; is_active: boolean }
interface Summary { platform_revenue: number; gateway_clearing: number; user_balances: number; commissions_today: number; shifts_today: number; topups_today: number }

export function Finance() {
  const { data, error, reload } = useLoad(async () => ({
    tariffs: await api<Tariff[]>('/admin/tariffs'),
    summary: await api<Summary>('/admin/finance/summary'),
  }), []);
  return (
    <>
      <div className="head"><div><h1>Тарифы и касса</h1><div className="muted">Смена — безлимит заказов без комиссии; без смены — комиссия с каждой сделки</div></div></div>
      <ErrorBox error={error} />
      {!data ? !error && <Spinner /> : (
        <div className="grid" style={{ gap: 18 }}>
          <div className="grid g3">
            <div className="card stat accent"><div className="label">Выручка платформы</div><div className="value">{som(data.summary.platform_revenue)}</div><div className="hint">за всё время</div></div>
            <div className="card stat"><div className="label">Деньги водителей</div><div className="value">{som(data.summary.user_balances)}</div><div className="hint">сумма балансов кошельков</div></div>
            <div className="card stat"><div className="label">Принято агрегаторами</div><div className="value">{som(-data.summary.gateway_clearing)}</div><div className="hint">сверка с выписками Freedom Pay</div></div>
          </div>
          <div className="grid g3">
            {data.tariffs.map((t) => <TariffCard key={t.id} t={t} onSaved={reload} />)}
          </div>
        </div>
      )}
    </>
  );
}

function TariffCard({ t, onSaved }: { t: Tariff; onSaved: () => void }) {
  const toSom = (v: number | null) => (v === null ? '' : String(v / 100));
  const [f, setF] = useState({ shift: toSom(t.shift_price), hours: String(t.shift_hours), pct: String(t.commission_percent), fixed: toSom(t.commission_fixed), min: toSom(t.min_balance_to_work) });
  const [error, setError] = useState<unknown>(null);
  const set = (k: keyof typeof f) => (e: React.ChangeEvent<HTMLInputElement>) => setF({ ...f, [k]: e.target.value });
  const tyiyn = (v: string) => Math.round(Number(v.replace(',', '.')) * 100);

  return (
    <div className="card grid" style={{ gap: 12 }}>
      <div className="row"><h2 style={{ margin: 0 }}>{MODULE_LABEL[t.module]}</h2><span className="muted">{t.category_code ?? 'все категории'}</span></div>
      <label className="field">Смена, сом (пусто — не продаётся)<input value={f.shift} onChange={set('shift')} inputMode="decimal" /></label>
      <label className="field">Длительность смены, ч<input value={f.hours} onChange={set('hours')} inputMode="numeric" /></label>
      <div className="grid g2" style={{ gap: 10 }}>
        <label className="field">Комиссия, %<input value={f.pct} onChange={set('pct')} inputMode="decimal" /></label>
        <label className="field">+ фикс., сом<input value={f.fixed} onChange={set('fixed')} inputMode="decimal" /></label>
      </div>
      <label className="field">Мин. баланс для работы без смены, сом<input value={f.min} onChange={set('min')} inputMode="decimal" /></label>
      <ErrorBox error={error} />
      <ActionButton className="primary" onError={setError} onClick={async () => {
        setError(null);
        await api(`/admin/tariffs/${t.id}`, { method: 'PATCH', body: {
          shift_price: f.shift.trim() ? tyiyn(f.shift) : null,
          shift_hours: Number(f.hours),
          commission_percent: Number(f.pct.replace(',', '.')),
          commission_fixed: f.fixed.trim() ? tyiyn(f.fixed) : 0,
          min_balance_to_work: f.min.trim() ? tyiyn(f.min) : 0,
        } });
        onSaved();
      }}>Сохранить</ActionButton>
    </div>
  );
}
