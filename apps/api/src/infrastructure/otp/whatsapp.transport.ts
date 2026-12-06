import { Env } from '../../config/env';
import { OtpMessage, OtpTransport } from './otp-gateway';

/**
 * WhatsApp Cloud API, шаблон категории AUTHENTICATION с кнопкой «Скопировать код».
 * Шаблон создаётся и проходит модерацию в Meta Business Manager заранее.
 */
export class WhatsAppOtpTransport implements OtpTransport {
  readonly channel = 'whatsapp' as const;

  constructor(private readonly env: Env) {}

  async send({ phone, code, locale }: OtpMessage): Promise<void> {
    const res = await fetch(`${this.env.WHATSAPP_API_URL}/${this.env.WHATSAPP_PHONE_NUMBER_ID}/messages`, {
      method: 'POST',
      headers: { Authorization: `Bearer ${this.env.WHATSAPP_TOKEN}`, 'Content-Type': 'application/json' },
      body: JSON.stringify({
        messaging_product: 'whatsapp',
        to: phone.replace('+', ''),
        type: 'template',
        template: {
          name: this.env.WHATSAPP_OTP_TEMPLATE,
          language: { code: locale === 'ky' ? this.env.WHATSAPP_OTP_LANG_KY : this.env.WHATSAPP_OTP_LANG_RU },
          components: [
            { type: 'body', parameters: [{ type: 'text', text: code }] },
            { type: 'button', sub_type: 'url', index: '0', parameters: [{ type: 'text', text: code }] },
          ],
        },
      }),
      signal: AbortSignal.timeout(5000),
    });
    if (!res.ok) throw new Error(`WhatsApp API ${res.status}: ${(await res.text()).slice(0, 300)}`);
  }
}
