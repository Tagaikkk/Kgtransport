const TZ = 'Asia/Bishkek';

/** Тыйыны → «1 500 сом» / «12,50 сом». */
export function som(tyiyn: number | null | undefined): string {
  if (tyiyn === null || tyiyn === undefined) return '—';
  const v = tyiyn / 100;
  return `${v.toLocaleString('ru-RU', { minimumFractionDigits: Number.isInteger(v) ? 0 : 2, maximumFractionDigits: 2 })} сом`;
}

export function dateTime(iso: string | null | undefined): string {
  if (!iso) return '—';
  return new Date(iso).toLocaleString('ru-RU', { timeZone: TZ, day: '2-digit', month: '2-digit', year: '2-digit', hour: '2-digit', minute: '2-digit' });
}

export function date(iso: string | null | undefined): string {
  if (!iso) return '—';
  return new Date(iso).toLocaleDateString('ru-RU', { timeZone: TZ });
}

export function phone(p: string | null | undefined): string {
  if (!p) return '—';
  const m = p.match(/^\+996(\d{3})(\d{3})(\d{3})$/);
  return m ? `+996 ${m[1]} ${m[2]} ${m[3]}` : p;
}

export const MODULE_LABEL: Record<string, string> = { intercity: 'Межгород', cargo: 'Грузы', special: 'Спецтехника' };

export const STATUS_LABEL: Record<string, string> = {
  draft: 'черновик', pending: 'ожидает', approved: 'одобрен', rejected: 'отклонён',
  scheduled: 'запланирована', in_progress: 'в пути', completed: 'завершён', cancelled: 'отменён',
  searching: 'поиск', assigned: 'назначен', arrived: 'на месте', loading: 'погрузка', in_transit: 'в пути', expired: 'истёк',
  accepted: 'принят', created: 'создан', succeeded: 'оплачен', failed: 'ошибка', refunded: 'возврат',
};

export const TX_LABEL: Record<string, string> = {
  topup: 'Пополнение', shift_purchase: 'Смена', commission: 'Комиссия', commission_refund: 'Возврат комиссии', bonus: 'Начисление', adjustment: 'Списание',
};

export const DOC_LABEL: Record<string, string> = {
  driver_license_front: 'ВУ — лицевая', driver_license_back: 'ВУ — оборот', selfie_with_license: 'Селфи с ВУ',
  vehicle_reg_front: 'Техпаспорт — лицевая', vehicle_reg_back: 'Техпаспорт — оборот', operator_license: 'Удостоверение машиниста',
};

export const ROLE_LABEL: Record<string, string> = { superadmin: 'Суперадмин', moderator: 'Модератор', support: 'Поддержка', finance: 'Финансы' };
