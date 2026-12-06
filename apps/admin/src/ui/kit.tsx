import { ReactNode, useCallback, useEffect, useState } from 'react';
import { ApiError } from '../api';
import { STATUS_LABEL } from '../format';

/** Тюндюк — знак с флага Кыргызстана: солнце с перекрещёнными жердями юрты. */
export function Tunduk({ size = 34 }: { size?: number }) {
  const rays = Array.from({ length: 20 }, (_, i) => i * 18);
  return (
    <svg width={size} height={size} viewBox="0 0 64 64" aria-hidden>
      <rect width="64" height="64" rx="16" fill="#E8112D" />
      <g transform="translate(32 32)" fill="#FFC400">
        {rays.map((a) => <path key={a} d="M-2 -15 L0 -25 L2 -15 Z" transform={`rotate(${a})`} />)}
        <circle r="13" />
      </g>
      <g transform="translate(32 32)" stroke="#E8112D" strokeWidth="2.2" fill="none">
        <circle r="9.5" />
        <path d="M-9 -3 Q0 -7 9 -3 M-9 3 Q0 7 9 3 M-3 -9 Q-7 0 -3 9 M3 -9 Q7 0 3 9" />
      </g>
    </svg>
  );
}

/** Превью документа/фото: PDF — ссылкой, картинка — с заглушкой, если хранилище недоступно. */
export function Thumb({ url }: { url?: string }) {
  const [failed, setFailed] = useState(false);
  const isPdf = !!url && /\.pdf$/i.test(url.split('?')[0]);
  return (
    <div className="thumb">
      {!url ? 'нет файла' : isPdf ? 'PDF — открыть' : failed ? 'превью недоступно' : <img src={url} alt="" loading="lazy" onError={() => setFailed(true)} />}
    </div>
  );
}

export function Badge({ status, children }: { status?: string; children?: ReactNode }) {
  const tone =
    status && ['approved', 'completed', 'succeeded', 'accepted', 'free'].includes(status) ? 'ok'
    : status && ['pending', 'searching', 'created', 'scheduled', 'busy'].includes(status) ? 'warn'
    : status && ['rejected', 'cancelled', 'failed', 'expired', 'blocked', 'offline'].includes(status) ? 'bad'
    : status && ['in_progress', 'assigned', 'arrived', 'loading', 'in_transit'].includes(status) ? 'info' : '';
  return <span className={`badge ${tone}`}>{children ?? (status ? STATUS_LABEL[status] ?? status : '')}</span>;
}

export const Spinner = () => <div className="spinner" />;
export const Empty = ({ children }: { children: ReactNode }) => <div className="empty">{children}</div>;
export const ErrorBox = ({ error }: { error: unknown }) =>
  error ? <div className="alert">{error instanceof ApiError ? error.message : String(error)}</div> : null;

/** Загрузка данных с перезапросом: [data, error, loading, reload]. */
export function useLoad<T>(load: () => Promise<T>, deps: unknown[]): { data: T | null; error: unknown; loading: boolean; reload: () => void } {
  const [state, setState] = useState<{ data: T | null; error: unknown; loading: boolean }>({ data: null, error: null, loading: true });
  const [tick, setTick] = useState(0);
  useEffect(() => {
    let alive = true;
    setState((s) => ({ ...s, loading: true, error: null }));
    load().then(
      (data) => alive && setState({ data, error: null, loading: false }),
      (error) => alive && setState({ data: null, error, loading: false }),
    );
    return () => {
      alive = false;
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [...deps, tick]);
  const reload = useCallback(() => setTick((t) => t + 1), []);
  return { ...state, reload };
}

/** Кнопка с асинхронным действием: блокируется на время запроса, ошибку показывает через onError. */
export function ActionButton(props: { onClick: () => Promise<unknown>; className?: string; children: ReactNode; confirm?: string; onError?: (e: unknown) => void; disabled?: boolean }) {
  const [busy, setBusy] = useState(false);
  return (
    <button
      className={`btn ${props.className ?? ''}`}
      disabled={busy || props.disabled}
      onClick={async () => {
        if (props.confirm && !window.confirm(props.confirm)) return;
        setBusy(true);
        try {
          await props.onClick();
        } catch (e) {
          if (props.onError) props.onError(e);
          else alert(e instanceof ApiError ? e.message : String(e));
        } finally {
          setBusy(false);
        }
      }}
    >
      {props.children}
    </button>
  );
}
