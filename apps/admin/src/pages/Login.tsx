import { FormEvent, useState } from 'react';
import { Admin, api, session } from '../api';
import { ErrorBox, Tunduk } from '../ui/kit';

export function Login({ onLogin }: { onLogin: (a: Admin) => void }) {
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [totp, setTotp] = useState('');
  const [error, setError] = useState<unknown>(null);
  const [busy, setBusy] = useState(false);

  async function submit(e: FormEvent) {
    e.preventDefault();
    setBusy(true);
    setError(null);
    try {
      const res = await api<{ access_token: string; admin: Admin }>('/admin/auth/login', {
        method: 'POST',
        body: { email: email.trim(), password, totp_code: totp.trim() },
      });
      session.set(res.access_token);
      onLogin(res.admin);
    } catch (err) {
      setError(err);
    } finally {
      setBusy(false);
    }
  }

  return (
    <div className="login">
      <div className="art">
        <div className="row"><Tunduk size={44} /><b style={{ fontSize: 18 }}>KG Transport</b></div>
        <div style={{ position: 'relative', zIndex: 1, marginBottom: 150 }}>
          <h1>Межгород, грузы и спецтехника — под контролем.</h1>
          <p>Модерация водителей, сделки, тарифы и касса платформы в одном месте.</p>
        </div>
        <svg viewBox="0 0 600 160" style={{ position: 'absolute', bottom: 0, left: 0, width: '100%', opacity: 0.35 }} aria-hidden>
          <path d="M0 160 L90 70 L150 110 L240 30 L320 100 L390 55 L470 115 L540 60 L600 95 L600 160 Z" fill="#2a2c37" />
          <path d="M240 30 L262 50 L250 48 L240 58 L230 47 L220 52 Z" fill="#f6f3ec" />
        </svg>
      </div>
      <div className="form">
        <form onSubmit={submit}>
          <div>
            <h1>Вход</h1>
            <div className="muted">Пароль и код из приложения-аутентификатора</div>
          </div>
          <label className="field">Email<input type="email" autoComplete="username" value={email} onChange={(e) => setEmail(e.target.value)} required /></label>
          <label className="field">Пароль<input type="password" autoComplete="current-password" value={password} onChange={(e) => setPassword(e.target.value)} required /></label>
          <label className="field">Код 2FA<input inputMode="numeric" autoComplete="one-time-code" maxLength={6} value={totp} onChange={(e) => setTotp(e.target.value)} placeholder="123456" required /></label>
          <ErrorBox error={error} />
          <button className="btn primary" disabled={busy} style={{ justifyContent: 'center', padding: 12 }}>{busy ? 'Проверяем…' : 'Войти'}</button>
        </form>
      </div>
    </div>
  );
}
